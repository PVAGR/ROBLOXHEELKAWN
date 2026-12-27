"""Windows/Linux transport contract fixture; NEVER counted as Android validation."""
import json, tempfile, threading, urllib.request, urllib.error
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
from pathlib import Path
from unittest.mock import patch
from mobile_backend import MobileModel
from validate_genesis039 import run,SUBJECT,QUESTION

class FixtureHandler(BaseHTTPRequestHandler):
    def log_message(self,*args):pass
    def send(self,body,status=200):
        b=json.dumps(body).encode();self.send_response(status);self.send_header('Content-Length',str(len(b)));self.end_headers();self.wfile.write(b)
    def do_GET(self):
        if self.path=='/v1/models':self.send({'data':[{'id':'fixture-mobile'}]})
        else:self.send({},404)
    def do_POST(self):
        body=json.loads(self.rfile.read(int(self.headers['Content-Length'])))
        self.server.calls.append((self.path,body))
        if self.path=='/apply-template':self.send({'prompt':json.dumps(body['messages'])})
        elif self.path=='/tokenize':self.send({'tokens':list(range(max(1,len(body['content'])//4)))})
        elif self.path=='/v1/chat/completions':
            # Fixture deliberately parrots current recorded teaching; no actual inference.
            answer='Fixture response.'
            if body['messages'][-1]['content']==QUESTION:
                s=body['messages'][0]['content'];records=json.JSONDecoder().raw_decode(s.split('Active teachings: ',1)[1])[0];answer=next(r['value'] for r in records if r['subject']==SUBJECT)
            if 'response_format' in body:answer='{}'
            self.send({'choices':[{'message':{'content':answer},'finish_reason':'stop'}],'usage':{'completion_tokens':3}})
        else:self.send({},404)

def transport(output):
    out=Path(output);server=ThreadingHTTPServer(('127.0.0.1',0),FixtureHandler);server.calls=[];t=threading.Thread(target=server.serve_forever,daemon=True);t.start()
    report={'format':'heelkawn-transport-validation-039','scope':'HTTP test fixture ONLY; does not validate Android, GGUF inference, or offline operation.','checks':[],'complete':False}
    def check(name,ok,evidence=None):report['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(report['checks'][-1]['status']+': '+name,flush=True)
    try:
        with patch.object(MobileModel,'base',f'http://127.0.0.1:{server.server_port}'), tempfile.TemporaryDirectory() as d:
            check('Adapter translates local model listing',MobileModel.models()==['fixture-mobile'])
            r=MobileModel.call('/api/chat',{'model':'fixture-mobile','messages':[{'role':'user','content':'hello'}],'format':{'type':'object'},'options':{'num_ctx':4096,'num_predict':1024},'think':False})
            req=server.calls[-1][1];check('Structured request, thinking disabled, bounded output',r['done_reason']=='stop' and req['response_format']['schema']=={'type':'object'} and req['max_tokens']==768 and req['chat_template_kwargs']=={'enable_thinking':False})
            try:MobileModel.call('/api/chat',{'model':'not-loaded','messages':[]});denied=False
            except ValueError:denied=True
            check('Unknown model rejected before inference',denied)
            old=len([c for c in server.calls if c[0]=='/v1/chat/completions'])
            try:MobileModel.call('/api/chat',{'model':'fixture-mobile','messages':[{'role':'user','content':'x'*20000}]});denied=False
            except ValueError:denied=True
            check('Over-budget input rejected, not silently truncated',denied and old==len([c for c in server.calls if c[0]=='/v1/chat/completions']))
            # Actual HTTP fixture behind the real adapter; override only the test label.
            r=run('fixture-mobile',Path(d)/'fixture.json',MobileModel,False);r['backend']='HTTP-fixture-not-live';r['scope']='Synthetic HTTP server; not live inference or Android.'
            check('Six functional memory checks through HTTP fixture',r['summary']=={'PASS':6,'FAIL':1,'ERROR':0},r)
            check('Desktop fixture cannot satisfy Android offline gate',r['checks'][-1]['status']=='FAIL' and not r['offline_user_attested'])
            check('All outgoing requests limited to expected loopback endpoints',all(p in ('/apply-template','/tokenize','/v1/chat/completions') for p,b in server.calls),{'post_count':len(server.calls)})
    except Exception as e:report['checks'].append({'name':'Transport fixture exception','status':'ERROR','evidence':str(e)})
    finally:server.shutdown();server.server_close();t.join()
    report['summary']={k:sum(c['status']==k for c in report['checks']) for k in ('PASS','FAIL','ERROR')};report['complete']=len(report['checks'])==7 and report['summary']['ERROR']==0
    tmp=out.with_suffix('.tmp');tmp.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(out);return report
if __name__=='__main__':
    r=transport(Path('NATIVE_VALIDATION_REPORT.json'));print('Summary:',r['summary']);raise SystemExit(0 if r['summary']['PASS']==7 else 1)
