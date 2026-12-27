"""Two independent sessions. Real Studio place staging and database creation, controlled process and model calls."""
import tempfile,sys,os,threading,json
from pathlib import Path
from unittest.mock import patch
import local_checkpoint as cp
import launch_unified as start
import launch_heelkawn as launcher
import model_bridge as bridge
import hearth
from websockets.sync.client import connect

def forbid(*args,**kwargs):
    raise AssertionError('User input, old save search or migration attempted')

def test():
    with tempfile.TemporaryDirectory() as d:
        base=Path(d)
        for n in (300,301,302,303,304):
            root=base/f'GPT_HEELKAWN_{n}_IMPLEMENTATION'/'Game'
            root.mkdir(parents=True)
            (root/'My_World').mkdir()
            (root/'My_World/world.sqlite3').write_bytes(b'broken old world')
            (root/'Resident_Minds').mkdir()
            bridge.hold_path(root/'Resident_Minds').write_bytes(b'old incomplete call')
            (root/'HeelKawn_300_OathRoads.rbxlx').touch()
        old={p:p.read_bytes() for p in base.rglob('*') if p.is_file()}
        real=launcher.ROOT
        sessions=[];keys=[];servers=[]
        def boot(folder,source):
            assert folder not in sessions and folder!=root and not any(folder.iterdir())
            assert bridge.DATA==folder/'Resident_Minds'
            sessions.append(folder)
            store,key,place=hearth.prepare(folder,real/source.name)
            assert store.load()[:2]==(0,0) and key not in keys
            keys.append(key)
            srv=cp.start(store,key,0)
            servers.append(srv)
            threading.Thread(target=srv.serve_forever,daemon=True).start()
            with connect('ws://127.0.0.1:'+str(srv.socket.getsockname()[1]),compression=None) as socket:
                socket.send(json.dumps(dict(op='load',token=key,id='1')))
                assert json.loads(socket.recv())['result']['generation']==0
            srv.shutdown()
            return place
        def serve(fp,on_ready):
            assert fp=='fixture'
            service=bridge.Service(root=bridge.DATA,verified_digest=fp)
            assert not service.uncertain and service.root.parent==sessions[-1]
            on_ready()
            if len(sessions)==1:bridge.claim_inference(bridge.DATA,'action')
        def opened():
            assert launcher.WORLD.is_file() and keys[-1] in launcher.WORLD.read_text(encoding='utf-8')
        with patch.object(launcher,'ROOT',root),patch.object(launcher,'ensure_ollama',return_value={}),patch.object(bridge,'installed_digest',return_value='fixture'),patch.object(bridge,'check_pin'),patch.object(launcher,'bridge_status',return_value=None),patch.object(hearth,'boot',boot),patch.object(bridge,'serve',serve),patch.object(launcher,'open_world',opened),patch.object(hearth,'import291',forbid),patch('builtins.input',forbid),patch('os.walk',forbid):
            try:
                assert start.main([])==0
                assert bridge.hold_path(sessions[0]/'Resident_Minds').is_file()
                assert start.main([])==0
                assert len(sessions)==2 and not sessions[1].exists()
                assert all(p.read_bytes()==v for p,v in old.items())
                print('PASS two launches at generation 0, fresh keys, isolated Qwen ledgers, no search, prompt or old-world writes')
                print('PASS unfinished test job preserved and next launch independent')
            finally:
                import shutil
                for s in sessions:shutil.rmtree(s,ignore_errors=True)
if __name__=='__main__':test()
