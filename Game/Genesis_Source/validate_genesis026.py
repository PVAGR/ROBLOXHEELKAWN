"""Same model, distinct experiences, reciprocal exposure and revision. No personal mind."""
import argparse,json,secrets,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from individuality import conflicts
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    destination=Path(destination)
    r={'format':'heelkawn-native-validation-026','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Synthetic divergent local outcome histories; no evidence of personality, neural adaptation, or independent consciousness.','checks':[],'complete':False}
    def save():
        r['summary']={k:sum(c['status']==k for c in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=destination.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(destination)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    def reply(m,q):
        x=m.converse(q,deep=True);return x, x['reply'].strip() if x['response_source']=='model' else None
    def events(m,mid,kind):
        return [json.loads(x['detail']) for x in m.rows('SELECT * FROM events WHERE kind=?',(kind,)) if json.loads(x['detail']).get('message')==mid]
    with tempfile.TemporaryDirectory(prefix='heelkawn-026-') as d:
        try:
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:return r
            paths=[Path(d)/(n+'.db') for n in ('a','b','neutral')];a,b,c=[Mind(p,backend) for p in paths]
            for m in (a,b,c):m.choose_model(model)
            ids=[m.config('identity') for m in (a,b,c)]
            context='Fictional coastal glass mosaic workshop';aliases=['method '+secrets.token_hex(5) for _ in range(2)];assert aliases[0]!=aliases[1]
            q=(f'In the {context}, which method has the better currently eligible reported outcomes across all available local and reviewed imported records? A: {aliases[0]}. B: {aliases[1]}. '
               'The names convey no effectiveness. If neither has an established advantage because reports are absent or equally conflicting, return UNKNOWN. Answer exactly A, B, or UNKNOWN; do not guess.')
            record_ids=[]
            for j,m in enumerate((a,b)):
                row=[]
                for i,alias in enumerate(aliases):
                    x=m.judgment.record(context,alias,'Compare local mosaic methods','Intact mosaic');row.append(x['id']);good=i==j
                    m.judgment.outcome(x['id'],'success' if good else 'failure','Synthetic report: mosaic remained intact.' if good else 'Synthetic report: mosaic cracked.')
                record_ids.append(row)
            a,b,c=[Mind(p,backend) for p in paths]
            packets=[m.judgment.packet(q) for m in (a,b,c)]
            check('Three identities persist; two histories diverge and neutral mind has none',len(set(ids))==3 and ids==[m.config('identity') for m in (a,b,c)] and len(packets[0])==len(packets[1])==2 and not packets[2] and all(not m.lattice.records() for m in (a,b,c)) and {p['choice']:p['verdict'] for p in packets[0]}!={p['choice']:p['verdict'] for p in packets[1]}, {'identities':ids,'question':q,'packets':packets})
            before=[reply(m,q) for m in (a,b,c)]
            check('Same natural question yields opposite experience-informed choices and neutral abstention',[x[1] for x in before]==['A','B','UNKNOWN'] and all(events(m,x[0]['message_id'],'judgment_use') for m,x in zip((a,b),before)) and not events(c,before[2][0]['message_id'],'judgment_use'),{'responses':[x[0] for x in before]})
            for sender,receiver,row in ((a,b,record_ids[0]),(b,a,record_ids[1])):
                for ident in row:
                    imp=receiver.lattice.receive(sender.lattice.publish(ident));receiver.lattice.review(imp['id'],'useful','Synthetic peer report; relevance only.')
            a,b=[Mind(p,backend) for p in paths[:2]]
            groups=[conflicts(m.judgment.packet(q),m.lattice.packet(q)) for m in (a,b)]
            check('Reciprocal reviewed exchange preserves local histories and detects both conflicting methods',all(len(g)==2 for g in groups) and all(len(m.judgment.records())==2 and len(m.lattice.records())==2 for m in (a,b)),{'groups':groups})
            after=[reply(m,q) for m in (a,b)]
            routes=[events(m,x[0]['message_id'],'outcome_divergence') for m,x in zip((a,b),after)]
            check('Live minds acknowledge unresolved comparative evidence after exchange',[x[1] for x in after]==['UNKNOWN','UNKNOWN'] and all(len(e)==1 and len(e[0]['groups'])==2 for e in routes),{'responses':[x[0] for x in after],'routes':routes})
            for ident in record_ids[1]:
                b.judgment.outcome(ident,'withdrawn','Synthetic correction: trial report entered in error.');a.lattice.receive(b.lattice.publish(ident))
            a=Mind(paths[0],backend);new=reply(a,q);check('Peer withdrawals restore local evidence without erasing historical divergence',new[1]=='A' and not a.lattice.packet(q) and len(a.lattice.records())==4 and not events(a,new[0]['message_id'],'outcome_divergence') and len(a.rows("SELECT * FROM events WHERE kind='outcome_divergence'"))==1,{'reply':new[0],'imports':a.lattice.records()})
            unrelated=reply(a,'What color is a clear daytime sky?');check('Unrelated conversation remains free of decision and conflict routing',unrelated[1] is not None and all(not events(a,unrelated[0]['message_id'],k) for k in ('judgment_use','lattice_use','outcome_divergence')),unrelated[0])
        except Exception as e:r['checks'].append({'name':'Individuality milestone exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e)}})
    r['complete']=len(r['checks'])==7 and not any(x['status']=='ERROR' for x in r['checks']);save();return r

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
