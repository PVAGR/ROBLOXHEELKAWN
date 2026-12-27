"""Reserve private ephemeral endpoints before opening Studio; bind only selected world."""
import threading
from contextlib import contextmanager
from recovery_325 import recover,legacy_clear
import named_worlds as worlds

class Deferred:
    def __init__(self):self.service=None
    def connection_status(self):
        return self.service.connection_status() if self.service else dict(modelReady=False,connectionState='connecting',connectionError='Choose a world first')
    def submit(self,*a):return self.service.submit(*a) if self.service else {'unavailable':True,'error':'Choose a world first'}
    def poll(self,*a):return self.service.poll(*a) if self.service else {'unavailable':True}
    def receipt(self,*a):return self.service.receipt(*a) if self.service else {'unavailable':True,'error':'Choose a world first'}

@contextmanager
def endpoints(b):
    from studio_transport import start
    # HTTP fallback uses the same deferred service. No fixed port can collide.
    proxy=Deferred()
    class Handler(b.Handler):
        def do_GET(self):
            if self.path!='/health':return self.send_json(404,{'error':'endpoint'})
            state=proxy.connection_status();svc=proxy.service
            self.send_json(200,{'protocol':b.PROTOCOL,'bridgeBuild':b.BUILD,'ready':state['modelReady'],'model':b.MODEL,'digest':svc.verified_digest if svc else None,'dataRootId':b.data_root_id(svc.root) if svc else None,'busy':bool(svc and svc.active),'lastError':svc.last_error if svc else None,'inferenceTelemetry':svc.status() if svc else {},**state})
        def do_POST(self):
            # Existing Handler uses module SERVICE; set once to the proxy for this session.
            super().do_POST()
    old,auth=b.SERVICE,b.AUTH_TOKEN;b.SERVICE=proxy;b.AUTH_TOKEN=None
    try:
        with b.ThreadingHTTPServer(('127.0.0.1',0),Handler) as http:
            ws=start(proxy,port=0)
            worker=threading.Thread(target=http.serve_forever,daemon=True);worker.start()
            try:yield proxy,http.server_address[1],ws.socket.getsockname()[1]
            finally:http.shutdown();worker.join(5);ws.shutdown()
    finally:b.SERVICE=old;b.AUTH_TOKEN=auth

def refresh(service,base,launch):
    # This gate is checked while the Service lock is held, so no new inference
    # can start during marker recovery. A running worker is never interrupted.
    with service.lock:
        if service.active or getattr(service,'retired',False):return False
        had_marker=launch.b.hold_path(service.root).exists()
        errors=recover(base,worlds.names(base),launch.b,own_idle=True)
        if errors:
            service.external_hold=True;service.connection_error=errors[0];return False
        if service.external_hold:service.verified_digest=None
        service.external_hold=False
        if service.uncertain and had_marker and not launch.b.hold_path(service.root).exists():
            service.uncertain=False;service.verified_digest=None
    # Check a previously ready server while idle, too. No chat is dispatched.
    with service.lock:
        if service.active or service.uncertain or getattr(service,'retired',False):return False
        if service.verified_digest is not None:
            try:
                fp=launch.verify_model()
                if fp!=service.verified_digest:raise ValueError('Installed Qwen identity changed')
                return True
            except Exception as e:
                service.verified_digest=None;service.connection_error=launch.b.safe_error(e)
                return False
    return service.refresh_connection(launch.verify_model)
