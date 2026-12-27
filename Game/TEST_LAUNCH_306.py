"""Exercise a session with real local HTTP and both websocket services on disposable ports."""
from pathlib import Path
from unittest.mock import patch
import threading,json,tempfile,os
import launch_unified as u, launch_heelkawn as l,model_bridge as b,hearth,studio_transport
from websockets.sync.client import connect
def run():
    ports={};ready=threading.Event();done=[]
    http=b.ThreadingHTTPServer
    def bind(addr,handler):
        ports['http']=http(('127.0.0.1',0),handler)
        return ports['http']
    def port(label,fn):
        def wrapped(*args):
            ports[label]=fn(*args,port=0)
            return ports[label]
        return wrapped
    with tempfile.TemporaryDirectory() as d, patch.dict(os.environ,{"HEELKAWN_WORLD_ROOT":d}), patch.object(l,'ensure_ollama',return_value={}),patch.object(b,'installed_digest',return_value='fixture'),patch.object(b,'check_pin'),patch.object(l,'bridge_status',return_value=None),patch.object(b,'ThreadingHTTPServer',bind),patch.object(studio_transport,'start',port('actor',studio_transport.start)),patch.object(hearth,'start',port('save',hearth.start)),patch.object(l,'open_world',ready.set):
        t=threading.Thread(target=lambda:done.append(u.main(["--new","LaunchFixture"])),daemon=True)
        t.start()
        assert ready.wait(12)
        try:
            assert l.WORLD.read_text(encoding='utf-8').count('Config.HK304_TUTOR = true')==1
            root=l.WORLD.parent.parent
            h=l.get('http://127.0.0.1:%s/health'%ports['http'].server_address[1])
            assert h['ready'] and h['bridgeBuild']==304 and h['dataRootId']==b.data_root_id(root/'Resident_Minds')
            for name,req in [('actor',dict(id='1',path='hello')),('save',dict(id='1',op='load',token=(root/'My_World/local.key').read_text()))]:
                with connect('ws://127.0.0.1:%s'%ports[name].socket.getsockname()[1],compression=None) as ws:
                    ws.send(json.dumps(req))
                    result=json.loads(ws.recv())['result']
                    if name=='actor':assert result['ready'] and result['exactDecision']
                    else:assert result['generation']==0 and result['tick']==0
            print('PASS fresh private world at tick zero and matching Qwen service. HTTP and both WebSockets connected.')
        finally:
            ports['save'].shutdown()
            ports['http'].shutdown()
            t.join(5)
        assert done==[0]
        assert (Path(d)/"LaunchFixture/My_World/world.sqlite3").is_file()
        print("PASS named checkpoint retained after launcher return")
if __name__=='__main__':run()
