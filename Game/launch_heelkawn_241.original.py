"""Local Windows launcher; never downloads, replaces or uploads model weights."""
import json, os, shutil, subprocess, sys, time, threading, urllib.request, urllib.error
from pathlib import Path
import model_bridge as b
ROOT=Path(__file__).resolve().parent
WORLD=ROOT/'HeelKawn_241_Connected.rbxlx'

def get(url,timeout=3):
    with urllib.request.build_opener(urllib.request.ProxyHandler({})).open(url,timeout=timeout) as response:return json.load(response)

def locate_ollama():
    for x in [shutil.which('ollama'),str(Path(os.environ.get('LOCALAPPDATA',''))/'Programs'/'Ollama'/'ollama.exe'),str(Path(os.environ.get('ProgramFiles',''))/'Ollama'/'ollama.exe')]:
        if x and Path(x).is_file():return x
    raise RuntimeError('Ollama is not running and its executable was not found. Open your installed Ollama app, then rerun this launcher.')

def ensure_ollama():
    url='http://127.0.0.1:11434/api/tags'
    try:return get(url)
    except (OSError,ValueError):pass
    exe=locate_ollama();print('Starting installed Ollama...',flush=True)
    flags=getattr(subprocess,'CREATE_NO_WINDOW',0)
    # Ollama retains its normal user model directory. No replacement or pull.
    log=(ROOT/'OLLAMA_STARTUP.log').open('ab')
    try:subprocess.Popen([exe,'serve'],stdin=subprocess.DEVNULL,stdout=log,stderr=log,creationflags=flags)
    finally:log.close()
    for _ in range(40):
        try:return get(url,1)
        except (OSError,ValueError):time.sleep(1)
    raise RuntimeError('Ollama did not become reachable on port 11434. See OLLAMA_STARTUP.log.')

def bridge_status():
    try:return get('http://127.0.0.1:8766/health')
    except urllib.error.HTTPError as e:raise RuntimeError('An older or incompatible bridge is running on port 8766. Close its window, then rerun.') from e
    except (OSError,ValueError):return None

def open_world():
    if '--bridge-only' in sys.argv:return
    if not WORLD.is_file():raise RuntimeError('World missing: '+str(WORLD))
    if os.name!='nt':print('Open this world in Studio:',WORLD,flush=True);return
    try:os.startfile(str(WORLD))
    except OSError:print('Open this file manually in Roblox Studio:',WORLD,flush=True)

def main():
    tags=ensure_ollama();names=[x.get('name') for x in tags.get('models',[])];print('Installed models:',', '.join(str(n) for n in names),flush=True)
    fp=b.installed_digest();b.check_pin(fp)
    existing=bridge_status()
    if existing is not None:
        if existing.get('protocol')!=b.PROTOCOL or not existing.get('ready') or existing.get('digest')!=fp or existing.get('model')!=b.MODEL:raise RuntimeError('Existing bridge incompatible or model identity differs. Close the old bridge window and rerun.')
        print('Verified bridge already running; reusing it.',flush=True);open_world();return
    print('Checking real Qwen structured inference (no letter will be created)...',flush=True)
    stop=threading.Event()
    def pulse():
        while not stop.wait(10):print('Still checking local Qwen inference...',flush=True)
    threading.Thread(target=pulse,daemon=True).start()
    try:verified=b.preflight()
    finally:stop.set()
    print('Qwen verified:',b.MODEL,verified,flush=True)
    # Do not open the place before the listening socket has been bound.
    b.serve(verified,on_ready=open_world)

if __name__=='__main__':
    try:main()
    except KeyboardInterrupt:print('Bridge stopped.',flush=True)
    except Exception as e:print('STARTUP FAILED:',b.safe_error(e),flush=True);sys.exit(1)
