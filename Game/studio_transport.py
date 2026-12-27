"""Documented Studio-only WebSocket protocol; local loopback, no model port exposure."""
import json, sys, threading
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent/'vendor'))
from websockets.sync.server import serve
from websockets.exceptions import ConnectionClosed

def start(service, port=8767):
    def handler(ws):
        try:
            for raw in ws:
                request_id=None
                try:
                    if not isinstance(raw,str) or len(raw.encode())>64000:raise ValueError('body')
                    p=json.loads(raw);request_id=p['id']
                    if not isinstance(request_id,str) or len(request_id)>64:raise ValueError('request id')
                    if getattr(service,'run',None) and p.get('run')!=service.run:
                        raise ValueError('Studio session has changed')
                    if p['path']=='hello':r={'ready':True,'protocol':242,'exactDecision':True,**service.connection_status()}
                    elif p['path']=='submit':r=service.submit(p['data']['kind'],p['data']['record'])
                    elif p['path']=='poll':r=service.poll(p['data']['job'])
                    elif p['path']=='receipt':r=service.receipt(p['data']['events'])
                    else:raise ValueError('endpoint')
                except Exception as e:r={'unavailable':True,'error':str(e)[:220]}
                ws.send(json.dumps({'id':request_id,'result':r},ensure_ascii=True))
        except ConnectionClosed:pass
    server=serve(handler,'127.0.0.1',port,origins=[None],compression=None,max_size=64000,open_timeout=5,close_timeout=2)
    thread=threading.Thread(target=server.serve_forever,daemon=True);thread.start()
    return server
