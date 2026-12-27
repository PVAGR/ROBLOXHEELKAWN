"""Offline marker reconciliation under named_worlds.lock. Never dispatch a request."""
import os, json, time, ctypes, re, pathlib, socket, contextlib, subprocess, csv, io, stat
from ctypes import wintypes as wt

def _prior_session(pid,modified):
    """Return a reason only with evidence that the old owner cannot still run."""
    if os.name!='nt':return None
    k=ctypes.WinDLL('kernel32',use_last_error=True)
    k.GetTickCount64.restype=ctypes.c_ulonglong
    boot=time.time()-k.GetTickCount64()/1000
    k.OpenProcess.argtypes=[wt.DWORD,wt.BOOL,wt.DWORD]
    k.OpenProcess.restype=wt.HANDLE
    k.CloseHandle.argtypes=[wt.HANDLE]
    k.WaitForSingleObject.argtypes=[wt.HANDLE,wt.DWORD]
    k.WaitForSingleObject.restype=wt.DWORD
    k.GetProcessTimes.argtypes=[wt.HANDLE]+[ctypes.POINTER(wt.FILETIME)]*4
    h=k.OpenProcess(0x100000|0x1000,False,pid)
    if not h:
        if ctypes.get_last_error()!=87:return None
    else:
        try:
            if k.WaitForSingleObject(h,0)!=0:
                data=[wt.FILETIME() for _ in range(4)]
                if not k.GetProcessTimes(h,*[ctypes.byref(x) for x in data]):return None
                start=(data[0].dwLowDateTime+data[0].dwHighDateTime*2**32)/1e7-11644473600
                if start<=modified+2:return None # same owner could still be alive
        finally:k.CloseHandle(h)
    return 'earlier Windows boot' if modified<boot-3 else 'owner exited'

def _no_runners():
    exe=pathlib.Path(os.environ['SystemRoot'])/'System32'/'tasklist.exe'
    raw=subprocess.run([str(exe),'/FO','CSV','/NH'],capture_output=True,check=True,timeout=10).stdout
    rows=list(csv.reader(io.StringIO(raw.decode('mbcs',errors='replace'))))
    return bool(rows) and all(len(r)>=5 and r[1].isdecimal() and not any(w in r[0].casefold() for w in ('ollama','llama-server','llama_server')) for r in rows)

def _exclusive(stack,port):
    s=stack.enter_context(socket.socket(socket.AF_INET,socket.SOCK_STREAM))
    s.setsockopt(socket.SOL_SOCKET,socket.SO_EXCLUSIVEADDRUSE,1)
    s.bind(('127.0.0.1',port))

def reconcile(base,names,bridge,manual=False):
    """Never replay the uncertain turn or classify it as a success."""
    pending=False
    for name in names:
        path=bridge.hold_path(base/name/'Resident_Minds')
        try:
            try:st=path.lstat()
            except FileNotFoundError:continue
            if os.name!='nt':raise ValueError('Use the Windows launcher to review this hold.')
            if any(getattr(x.lstat(),'st_file_attributes',0)&stat.FILE_ATTRIBUTE_REPARSE_POINT for x in (path.parent.parent,path.parent,path)):
                raise ValueError('Linked marker path requires review.')
            if not stat.S_ISREG(st.st_mode) or st.st_size>4096:raise ValueError('Unexpected marker format.')
            raw=path.read_bytes();m=json.loads(raw)
            if (not isinstance(m,dict) or set(m)!={'token','time','kind','pid'} or not re.fullmatch('[0-9a-f]{32}',str(m['token']))
                or type(m['pid']) is not int or not 0<m['pid']<2**32 or not isinstance(m['kind'],str) or not m['kind']
                or type(m['time']) not in (int,float) or not 0<m['time']<=time.time()):
                raise ValueError('Incomplete or invalid marker. Leave it in place for review.')
            stamp=max(m['time'],st.st_mtime)
            reason=_prior_session(m['pid'],stamp)
            if not reason:raise ValueError('Owner is live or could not be identified.')
            with contextlib.ExitStack() as stack:
                _exclusive(stack,8766)
                _exclusive(stack,8767)
                _exclusive(stack,8768)
                if reason!='earlier Windows boot':
                    # Automatic and manual launches use identical proof. No process is killed.
                    _exclusive(stack,11434)
                    if not _no_runners():raise ValueError('Ollama or a runner is still present, or process status is unknown.')
                    reason+=' and local model stopped'
                after=path.lstat()
                if not os.path.samestat(st,after) or after.st_mtime_ns!=st.st_mtime_ns or path.read_bytes()!=raw:
                    raise ValueError('Marker changed during review.')
                archive=path.with_name('HK315_uncertain_'+m['token']+'.archived')
                if archive.exists():raise ValueError('Archive already present. Keep both files for review.')
                path.rename(archive) # Windows refuses overwrites
            print('Archived unresolved request in',name,'|',reason,'| no replay',flush=True)
        except (ValueError,OSError,TypeError,KeyError,subprocess.SubprocessError) as exc:
            pending=True
            print('Qwen paused in',name,'|',str(exc)[:220],flush=True)
    return not pending
