"""Documented Studio-only WebSocket protocol; local loopback, no model port exposure."""
import json, sys, threading
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent/'vendor'))
from websockets.sync.server import serve
from websockets.exceptions import ConnectionClosed

def startup_report(payload):
    """HK374 read-only startup timing. Prints stage wall-clock to launcher output.

    Measurement only: it validates bounds, prints, and returns. It never starts
    inference, touches a save, or mutates world or model state.
    """
    if not isinstance(payload,dict):raise ValueError('startup report')
    rows=payload.get('stages')
    if not isinstance(rows,list) or not 1<=len(rows)<=64:raise ValueError('stage bounds')
    world=payload.get('world')
    if world is not None and (not isinstance(world,str) or len(world)>64):raise ValueError('world name')
    observe=payload.get('observeReadyMs')
    if observe is not None and (type(observe) is not int or not 0<=observe<10**9):raise ValueError('observe ms')
    out=[]
    for row in rows:
        if not isinstance(row,dict):raise ValueError('stage row')
        name,ms=row.get('name'),row.get('ms')
        if not isinstance(name,str) or not 1<=len(name)<=64:raise ValueError('stage name')
        if type(ms) is not int or not 0<=ms<10**9:raise ValueError('stage ms')
        out.append((name,ms))
    print(f'HK374 startup timing | world={world or "unnamed"} | observe_ready_ms={observe}',flush=True)
    for name,ms in out:print(f'  {name:30s} {ms:>10d} ms',flush=True)
    return {'received':True,'stages':len(out)}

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
                    elif p['path']=='startup':r=startup_report(p['data'])
                    else:raise ValueError('endpoint')
                except Exception as e:r={'unavailable':True,'error':str(e)[:220]}
                ws.send(json.dumps({'id':request_id,'result':r},ensure_ascii=True))
        except ConnectionClosed:pass
    server=serve(handler,'127.0.0.1',port,origins=[None],compression=None,max_size=64000,open_timeout=5,close_timeout=2)
    thread=threading.Thread(target=server.serve_forever,daemon=True);thread.start()
    return server
