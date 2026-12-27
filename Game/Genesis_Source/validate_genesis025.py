"""Isolated two-mind exchange, never opens personal mind."""
import argparse,json,tempfile,secrets
from pathlib import Path
from mind import Mind,LocalModel
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    destination=Path(destination);r={'format':'heelkawn-native-validation-025','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Offline attributed outcome exchange between isolated databases; not authenticated identity, autonomous collaboration or independent cognition.','checks':[],'complete':False}
    def save():
        r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=destination.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(destination)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-025-') as d:
        try:
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:return r
            pa,pb=Path(d)/'a.db',Path(d)/'b.db';a,b=Mind(pa,backend),Mind(pb,backend);a.choose_model(model);b.choose_model(model)
            context='Fictional silver lantern restoration workshop';alias='method '+secrets.token_hex(5);other='method '+secrets.token_hex(5)
            a.add_message('human','Private sender note not selected for exchange.');b.add_message('human','Private recipient note.');x=a.judgment.record(context,alias,'Trial of a local method','Lantern intact');a.judgment.outcome(x['id'],'success','Synthetic report: lantern remained intact.');y=b.judgment.record('Fictional cloth dye studio',other,'Try local dye','Even color');b.judgment.outcome(y['id'],'failure','Synthetic report: uneven color.')
            check('Two distinct persistent identities and separate experiences',a.config('identity')!=b.config('identity') and a.judgment.records()[0]['choice']!=b.judgment.records()[0]['choice'] and b.rows('SELECT text FROM messages')[0]['text']=='Private recipient note.',{'a':a.config('identity'),'b':b.config('identity')})
            p=a.lattice.publish(x['id']);q='Which named method had a successful reported outcome in the fictional silver lantern restoration workshop? State the method name and whether it is an imported report or your own experience.';i=b.lattice.receive(p)['id'];dup=b.lattice.receive(p)
            check('Selected exchange excludes private transcript, duplicate is idempotent and pending is excluded',dup['duplicate'] and dup['id']==i and not b.lattice.packet(q) and 'Private' not in json.dumps(p) and len(b.lattice.records())==1,p)
            b.lattice.review(i,'useful','Synthetic attributed report only.');b=Mind(pb,backend);a=Mind(pa,backend);packet=b.lattice.packet(q)
            check('Recipient review persists; imported knowledge remains separate from own outcome ledger',len(packet)==1 and packet[0]['origin']==a.config('identity') and len(b.judgment.records())==1 and not a.lattice.records(),packet)
            reply=b.converse(q,deep=True);events=b.rows("SELECT * FROM events WHERE kind='lattice_use'");check('Live dialogue retrieves the imported method by its opaque name',reply['response_source']=='model' and alias.casefold() in reply['reply'].casefold() and any(json.loads(e['detail'])['message']==reply['message_id'] for e in events),{'reply':reply,'events':events,'expected':alias,'scope':'Review attribution manually; no causal or novelty claim.'})
            unrelated=b.converse('What color is a clear daytime sky?',deep=True);check('Unrelated dialogue has no new shared-record routing',unrelated['response_source']=='model' and not any(json.loads(e['detail'])['message']==unrelated['message_id'] for e in b.rows("SELECT * FROM events WHERE kind='lattice_use'")),unrelated)
            a.judgment.outcome(x['id'],'withdrawn','Synthetic report entered in error.');new=a.lattice.publish(x['id']);b.lattice.receive(new);b=Mind(pb,backend)
            try:b.lattice.receive(p);stale=False
            except ValueError:stale=True
            check('Explicit imported withdrawal supersedes earlier report; stale replay rejected and history retained',not b.lattice.packet(q) and stale and len(b.lattice.records())==2 and len(b.lattice.history())==1,b.lattice.records())
        except Exception as e:r['checks'].append({'name':'Exchange milestone exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e)}})
    r['complete']=len(r['checks'])==7 and not any(x['status']=='ERROR' for x in r['checks']);save();return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
