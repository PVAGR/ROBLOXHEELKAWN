from pathlib import Path
import tempfile, json,threading,sys,sqlite3
import hearth,local_checkpoint as cp
root=Path(__file__).resolve().parent
with tempfile.TemporaryDirectory() as tmp:
 folder=Path(tmp)
 store,token,p=hearth.prepare(folder,root/'HeelKawn_291_Hearth.rbxlx')
 assert token in p.read_text(encoding='utf-8')
 assert hearth.prepare(folder,root/'HeelKawn_291_Hearth.rbxlx')[1]==token
 server=cp.start(store,token,0)
 thread=threading.Thread(target=server.serve_forever,daemon=True);thread.start()
 from websockets.sync.client import connect
 with connect('ws://127.0.0.1:'+str(server.socket.getsockname()[1])) as ws:
  for key in ['bad',token]:
   ws.send(json.dumps(dict(op='load',token=key,id='1')))
   r=json.loads(ws.recv())['result']
   if key==token:assert r['generation']==0
   else:assert 'error' in r
 server.shutdown()
 print("PASS launcher staging, same key, real loopback WebSocket handshake, wrong-key refusal")
 path=store.path
 path.rename(path.with_suffix('.saved'))
 try:hearth.prepare(folder,root/'HeelKawn_291_Hearth.rbxlx')
 except FileNotFoundError:pass
 else:raise AssertionError('Missing world replaced')
 print("PASS missing existing database cannot be replaced by launcher")
