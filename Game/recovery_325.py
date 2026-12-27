"""Live recovery: no exclusive bind on ports owned by this session, no replay.
Windows process birth evidence must prove the old model epoch has ended.
"""
import os, time, json, re, stat, socket, ctypes, csv, io, subprocess
from pathlib import Path
from ctypes import wintypes as wt
from recovery_315 import _prior_session

def listening(port):
    try:
        with socket.create_connection(('127.0.0.1',port),timeout=.3):return True
    except OSError:return False

def legacy_clear():
    return not any(listening(p) for p in (8766,8767,8768))

def process_birth(pid):
    k=ctypes.WinDLL('kernel32',use_last_error=True)
    k.OpenProcess.argtypes=[wt.DWORD,wt.BOOL,wt.DWORD];k.OpenProcess.restype=wt.HANDLE
    k.CloseHandle.argtypes=[wt.HANDLE]
    k.GetProcessTimes.argtypes=[wt.HANDLE]+[ctypes.POINTER(wt.FILETIME)]*4
    h=k.OpenProcess(0x1000,False,pid)
    if not h:return None
    try:
        t=[wt.FILETIME() for _ in range(4)]
        if not k.GetProcessTimes(h,*[ctypes.byref(x) for x in t]):return None
        return (t[0].dwLowDateTime+t[0].dwHighDateTime*2**32)/1e7-11644473600
    finally:k.CloseHandle(h)

def model_epoch_ended(stamp):
    if os.name!='nt':return False
    exe=Path(os.environ['SystemRoot'])/'System32'/'tasklist.exe'
    raw=subprocess.run([str(exe),'/FO','CSV','/NH'],capture_output=True,check=True,timeout=10).stdout
    rows=list(csv.reader(io.StringIO(raw.decode('mbcs',errors='replace'))))
    if not rows or not all(len(r)>=5 and r[1].isdecimal() for r in rows):return False
    pids=[int(r[1]) for r in rows if any(w in r[0].casefold() for w in ('ollama','llama-server','llama_server'))]
    if not pids:return not listening(11434)
    births=[process_birth(p) for p in pids]
    return all(t is not None and t>stamp+2 for t in births)

def recover(base,names,bridge,own_idle=False):
    """Caller holds collection lock; own_idle only while no inference worker is active."""
    errors=[]
    for name in names:
        path=bridge.hold_path(base/name/'Resident_Minds')
        try:
            try:st=path.lstat()
            except FileNotFoundError:continue
            if os.name!='nt':raise ValueError('Windows process evidence unavailable')
            if any(getattr(x.lstat(),'st_file_attributes',0)&stat.FILE_ATTRIBUTE_REPARSE_POINT for x in (path.parent.parent,path.parent,path)):
                raise ValueError('Linked marker requires review')
            if not stat.S_ISREG(st.st_mode) or st.st_size>4096:raise ValueError('Unexpected marker format')
            raw=path.read_bytes();m=json.loads(raw)
            if (not isinstance(m,dict) or set(m)!={'token','time','kind','pid'} or not re.fullmatch('[0-9a-f]{32}',str(m['token'])) or type(m['pid']) is not int or not 0<m['pid']<2**32 or not isinstance(m['kind'],str) or not m['kind'] or type(m['time']) not in (int,float) or not 0<m['time']<=time.time()):raise ValueError('Invalid marker; retained')
            stamp=max(m['time'],st.st_mtime)
            reason='idle current bridge' if own_idle and m['pid']==os.getpid() else _prior_session(m['pid'],stamp)
            if not reason:raise ValueError('Previous inference owner may still be active')
            if reason!='earlier Windows boot' and not model_epoch_ended(stamp):raise ValueError('Previous Ollama epoch may still be active. Exit Ollama once; HeelKawn reconnects automatically.')
            if not legacy_clear():raise ValueError('An older HeelKawn service is still listening')
            after=path.lstat()
            if not os.path.samestat(st,after) or after.st_mtime_ns!=st.st_mtime_ns or path.read_bytes()!=raw:raise ValueError('Marker changed during review')
            archive=path.with_name('HK325_uncertain_'+m['token']+'.archived')
            if archive.exists():raise ValueError('Archive already exists')
            path.rename(archive)
            print('Archived uncertain turn in',name,'|',reason,'| no replay',flush=True)
        except (ValueError,OSError,TypeError,KeyError,subprocess.SubprocessError) as e:errors.append(name+': '+str(e)[:180])
    return errors
