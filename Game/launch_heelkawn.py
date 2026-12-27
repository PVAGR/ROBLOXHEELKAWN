"""Local Windows launcher; never downloads, replaces or uploads model weights."""
import json, os, shutil, subprocess, sys, time, threading, urllib.request, urllib.error, secrets, re, queue, socket
from pathlib import Path
import model_bridge as b
from verify_release import verify
ROOT=Path(__file__).resolve().parent
WORLD=ROOT/'HeelKawn_315_BeyondTheVeil.rbxlx'

def get(url,timeout=3):
    with urllib.request.build_opener(urllib.request.ProxyHandler({})).open(url,timeout=timeout) as response:return json.load(response)

def locate_ollama():
    for x in [shutil.which('ollama'),str(Path(os.environ.get('LOCALAPPDATA',''))/'Programs'/'Ollama'/'ollama.exe'),str(Path(os.environ.get('ProgramFiles',''))/'Ollama'/'ollama.exe')]:
        if x and Path(x).is_file():return x
    raise RuntimeError('Ollama is not running and its executable was not found. Open your installed Ollama app, then rerun this launcher.')

_ollama_process=None

def port_listening():
    try:
        with socket.create_connection(('127.0.0.1',11434),timeout=1):return True
    except OSError:return False

def ensure_ollama():
    global _ollama_process
    url='http://127.0.0.1:11434/api/tags'
    try:return get(url)
    except (OSError,ValueError):pass
    # A slow but listening server is not a reason to spawn another runner.
    if not port_listening() and (_ollama_process is None or _ollama_process.poll() is not None):
        exe=locate_ollama();print('Starting installed Ollama...',flush=True)
        flags=getattr(subprocess,'CREATE_NO_WINDOW',0)
        log=(ROOT/'OLLAMA_STARTUP.log').open('ab')
        try:_ollama_process=subprocess.Popen([exe,'serve'],stdin=subprocess.DEVNULL,stdout=log,stderr=log,creationflags=flags)
        finally:log.close()
    for _ in range(10):
        try:return get(url,1)
        except (OSError,ValueError):time.sleep(1)
    raise RuntimeError('Ollama did not become reachable on port 11434. See OLLAMA_STARTUP.log.')

def verify_model():
    ensure_ollama()
    fp=b.installed_digest()
    b.check_pin(fp)
    return fp

_warm_lock=threading.Lock()
def warm_model():
    if not _warm_lock.acquire(blocking=False):return
    try:
        fp=verify_model()
        url='http://127.0.0.1:11434/api/'
        running=get(url+'ps',3).get('models',[])
        if any(row.get('digest')==fp and row.get('expires_at') for row in running):return
        payload=dict(model=b.MODEL,prompt='',stream=False,keep_alive='15m',
                     options=dict(num_gpu=b.gpu_layers(),num_ctx=8192))
        request=urllib.request.Request(url+'generate',data=json.dumps(payload).encode(),headers={'Content-Type':'application/json'})
        class LocalOnly(urllib.request.HTTPRedirectHandler):
            def redirect_request(self,*args):return None
        with urllib.request.build_opener(urllib.request.ProxyHandler({}),LocalOnly()).open(request,timeout=150) as response:
            result=json.load(response)
        if result.get('done') is not True:raise RuntimeError('Qwen did not finish loading')
        print('Qwen loaded locally. Requested GPU layers:',b.gpu_layers(),flush=True)
    finally:_warm_lock.release()

def bridge_status():
    try:return get('http://127.0.0.1:8766/health')
    except urllib.error.HTTPError as e:raise RuntimeError('An older or incompatible bridge is running on port 8766. Close its window, then rerun.') from e
    except (OSError,ValueError):return None

def open_world(world=None):
    world=world or WORLD
    if '--bridge-only' in sys.argv:return
    if not world.is_file():raise RuntimeError('World missing: '+str(world))
    if os.name!='nt':print('Open this world in Studio:',world,flush=True);return
    try:os.startfile(str(world))
    except OSError:print('Open this file manually in Roblox Studio:',world,flush=True)

def wait_for_close():
    threading.Event().wait()

def main(session,allow_existing=False,allow_tutor=True):
    global WORLD
    import hearth
    print(f"Release integrity verified: {verify()} files",flush=True)
    # Named slots reuse their validated checkpoint and private access token.
    session=Path(session)
    if not session.is_dir() or (not allow_existing and any(session.iterdir())):
        raise RuntimeError('A new world slot must be empty; existing worlds require explicit resume.')
    if allow_existing:
        from named_worlds import validate
        validate(session)
    if bridge_status() is not None:
        raise RuntimeError('A HeelKawn bridge is already open. Close its Studio test and launcher, then start HeelKawn again.')
    b.DATA=session/'Resident_Minds'
    hearth.tutor=allow_tutor and not b.hold_path(b.DATA).exists()
    fp=None;startup_error=None
    if hearth.tutor:
        try:fp=verify_model()
        except (OSError,RuntimeError,ValueError,KeyError,TypeError) as exc:
            startup_error=b.safe_error(exc)
            print('Qwen not ready yet. Automatic connection retry is enabled:',startup_error,flush=True)
        else:print('Qwen identity verified:',b.MODEL,'| 12 GPU layers. Live generation not yet confirmed.',flush=True)
    else:
        print('Qwen safety hold retained. Stop Studio and launcher, exit Ollama, then use the normal launcher again. No uncertain request will be replayed.',flush=True)
    source=ROOT/'HeelKawn_315_BeyondTheVeil.rbxlx'
    WORLD=hearth.boot(session,source)
    print('World ready. Opening Studio. Press Play, then choose the available world entry.',flush=True)
    if hearth.tutor:
        b.serve(fp,on_ready=open_world,readiness_probe=verify_model,startup_error=startup_error)
    else:
        open_world()
        wait_for_close()
