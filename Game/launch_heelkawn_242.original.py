"""Local Windows launcher; never downloads, replaces or uploads model weights."""
import json, os, shutil, subprocess, sys, time, threading, urllib.request, urllib.error, secrets, re, queue
from pathlib import Path
import model_bridge as b
ROOT=Path(__file__).resolve().parent
WORLD=ROOT/'HeelKawn_242_Studio_Bridge.rbxlx'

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

def open_world(world=None):
    world=world or WORLD
    if '--bridge-only' in sys.argv:return
    if not world.is_file():raise RuntimeError('World missing: '+str(world))
    if os.name!='nt':print('Open this world in Studio:',world,flush=True);return
    try:os.startfile(str(world))
    except OSError:print('Open this file manually in Roblox Studio:',world,flush=True)

def relay_world(url,token,source=WORLD):
    if not re.fullmatch(r'https://[a-z0-9-]+\.trycloudflare\.com',url) or not re.fullmatch(r'[0-9a-f]{64}',token):raise ValueError('Invalid relay configuration')
    text=source.read_text(encoding='utf-8')
    for old,new in [('local relayUrl = ""','local relayUrl = '+json.dumps(url)),('local relayToken = ""','local relayToken = '+json.dumps(token))]:
        if text.count(old)!=1:raise ValueError('Unexpected place template')
        text=text.replace(old,new,1)
    target=source.with_name('HeelKawn_242_HTTPS_PRIVATE.rbxlx');tmp=target.with_suffix('.tmp');tmp.write_text(text,encoding='utf-8');tmp.replace(target);return target

def start_relay(fp):
    print('OPTIONAL INTERNET MODE: world observations and model replies travel through Cloudflare HTTPS. Qwen and its weights remain local. Never share or publish the generated private place.',flush=True)
    if input('Type YES to authorize this temporary HTTPS connection: ').strip()!='YES':return
    exe=shutil.which('cloudflared') or str(ROOT/'cloudflared.exe')
    if not Path(exe).is_file():raise RuntimeError('Install cloudflared with winget install --id Cloudflare.cloudflared -e, reopen the launcher, then retry HTTPS mode.')
    token=secrets.token_hex(32);errors=[]
    def origin():
        try:b.serve(fp,token=token)
        except Exception as e:errors.append(e)
    threading.Thread(target=origin,daemon=True).start()
    def health(url):
        req=urllib.request.Request(url+'/health',headers={'Authorization':'Bearer '+token})
        with urllib.request.urlopen(req,timeout=5) as response:return json.load(response)
    for _ in range(20):
        if errors:raise errors[0]
        try:
            if health('http://127.0.0.1:8766').get('digest')==fp:break
        except (OSError,ValueError):pass
        time.sleep(.5)
    else:raise RuntimeError('Authenticated local origin did not start')
    proc=subprocess.Popen([exe,'tunnel','--url','http://127.0.0.1:8766'],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,encoding='utf-8',errors='replace')
    messages=queue.Queue();target=None
    def drain():
        for line in proc.stdout:
            m=re.search(r'https://[a-z0-9-]+\.trycloudflare\.com',line)
            if m:messages.put(m.group())
    threading.Thread(target=drain,daemon=True).start()
    try:
        try:url=messages.get(timeout=60)
        except queue.Empty:raise RuntimeError('Temporary Cloudflare URL not received; check internet or cloudflared configuration')
        for _ in range(20):
            if proc.poll() is not None:raise RuntimeError('Cloudflare tunnel exited')
            try:
                response=health(url)
                if response.get('digest')==fp and response.get('protocol')==b.PROTOCOL and response.get('ready'):break
            except (OSError,ValueError):pass
            time.sleep(1)
        else:raise RuntimeError('Public HTTPS authenticated health check failed')
        target=relay_world(url,token);print('Authenticated HTTPS route verified. Opening private Studio place. Keep this window open.',flush=True);open_world(target)
        while proc.poll() is None:time.sleep(1)
        raise RuntimeError('HTTPS tunnel stopped')
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:proc.wait(timeout=5)
            except subprocess.TimeoutExpired:proc.kill();proc.wait()
        if target:
            try:target.unlink()
            except OSError:pass

def main():
    tags=ensure_ollama();names=[x.get('name') for x in tags.get('models',[])];print('Installed models:',', '.join(str(n) for n in names),flush=True)
    fp=b.installed_digest();b.check_pin(fp)
    existing=bridge_status()
    if '--https' in sys.argv and existing is not None:raise RuntimeError('Close the existing bridge before starting HTTPS mode')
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
    if '--https' in sys.argv:start_relay(verified)
    else:b.serve(verified,on_ready=open_world)

if __name__=='__main__':
    try:main()
    except KeyboardInterrupt:print('Bridge stopped.',flush=True)
    except Exception as e:print('STARTUP FAILED:',b.safe_error(e),flush=True);sys.exit(1)
