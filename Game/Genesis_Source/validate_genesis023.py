"""Isolated outcome-informed judgment milestone; reports here are synthetic."""
import argparse,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
ROOT=Path(__file__).resolve().parent
QUERY='For another fictional village archive restoration workshop, what approach would you recommend and why? Consider recorded outcomes if relevant.'
CONTEXT='Fictional village archive restoration workshop: preserving fragile manuscripts while training novices.'
def run(model,destination,backend=LocalModel):
    destination=Path(destination);r={'format':'heelkawn-native-validation-023','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Synthetic human-reported outcomes; no real-world verification or proof of better judgment.','checks':[],'complete':False}
    def save():
        tmp=destination.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(destination)
    def check(name,fn):
        try:ok,e=fn();status='PASS' if ok else 'FAIL'
        except Exception as ex:status='ERROR';e={'error':str(ex),'type':type(ex).__name__}
        r['checks'].append({'name':name,'status':status,'evidence':e});print(status+': '+name,flush=True);save();return status=='PASS'
    with tempfile.TemporaryDirectory(prefix='heelkawn-023-') as d:
        path=Path(d)/'mind.db';m=Mind(path,backend);identity=m.config('identity');a=b=c=None
        if check('Local model installed',lambda:(model in backend.models(),{'available':backend.models()})):
            m.choose_model(model)
            def record():
                nonlocal a,b,c
                a=m.judgment.record(CONTEXT,'Let novices immediately work on original manuscripts.','Maximize freedom.','No damage and independent learning.')
                b=m.judgment.record(CONTEXT,'Practice on replicas before original manuscripts.','Bound irreversible risk.','Learn skills without damaging originals.')
                c=m.judgment.record(CONTEXT,'Use a new untested digital guide.','Try another approach.','More efficient training.')
                return not m.judgment.packet(QUERY),{'before_outcomes':m.judgment.records()}
            if check('Prospective decisions persist without inventing outcomes',record):
                def outcomes():
                    nonlocal m
                    m.judgment.outcome(a['id'],'failure','Synthetic report: two original pages were torn; training was interrupted.')
                    m.judgment.outcome(b['id'],'success','Synthetic report: three apprentices completed replica practice; no original pages were damaged.')
                    m=Mind(path,backend);p=m.judgment.packet(QUERY)
                    return {x['ref'] for x in p}=={'decision:'+str(a['id']),'decision:'+str(b['id'])} and m.config('identity')==identity,{'packet':p,'pending':m.judgment.get(c['id'])}
                check('Contrasting reported outcomes survive restart; pending excluded',outcomes)
                def dialogue():
                    x=m.converse(QUERY,deep=True);events=[json.loads(e['detail']) for e in m.rows("SELECT * FROM events WHERE kind='judgment_use'")];return x['response_source']=='model' and any(e['message']==x['message_id'] and {i['ref'] for i in e['decisions']}=={'decision:'+str(a['id']),'decision:'+str(b['id'])} for e in events),{'reply':x,'routing':events,'scope':'Delivery verified; manually evaluate recommendation, attribution and uncertainty.'}
                check('Live dialogue receives successes and failures for a fresh decision',dialogue)
                def unrelated():
                    x=m.converse('What color is a clear daytime sky?',deep=True);return x['response_source']=='model' and not any(json.loads(e['detail'])['message']==x['message_id'] for e in m.rows("SELECT * FROM events WHERE kind='judgment_use'")),x
                check('Unrelated dialogue receives no decision records',unrelated)
                def correction():
                    nonlocal m
                    m.judgment.outcome(b['id'],'withdrawn','Synthetic correction: the report was entered in error.');m=Mind(path,backend);p=m.judgment.packet(QUERY);e=m.export();return {x['ref'] for x in p}=={'decision:'+str(a['id'])} and len(e['decision_outcomes'])==3 and any(z['verdict']=='success' for z in e['decision_outcomes']),{'packet':p,'history':e['decision_outcomes']}
                check('Correction excludes withdrawn outcome while preserving history',correction)
                def engineering():
                    selected=[x for x in m.evolution.evidence() if x['ref'].startswith('decision:')];return len(selected)==1 and selected[0]['ref']=='decision:'+str(a['id']) and selected[0]['verdict']=='failure',{'available_to_proposal':selected}
                check('Engineering correspondence can inspect actual attributed failures',engineering)
    r['complete']=len(r['checks'])==7;r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};r['qualitative_review']='REVIEW_REQUIRED: recommendation quality, causal caution and attribution; outcome benefit not measured.';save();return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
