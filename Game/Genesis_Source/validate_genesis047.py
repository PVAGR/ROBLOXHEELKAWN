"""Optional isolated startup check, not a prerequisite for Creator dialogue."""
import argparse,json,secrets,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from release_status import status047
from migrate import migrate
from validate_genesis041 import Q,SUBJECT
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    r={'format':'heelkawn-native-validation-047','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Optional isolated startup and explicit storage receipt checks; no Creator or Android acceptance.','creator_acceptance':'pending','android_acceptance':'pending','checks':[],'complete':False}
    def check(name,ok,evidence=None):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True)
    with tempfile.TemporaryDirectory(prefix='heelkawn-047-') as d:
        try:
            status=status047();check('Fourteen archived reports intact; acceptance still open',status['archive_integrity'] and len(status['reports'])==14 and status['release']=='candidate_not_accepted',status)
            p=Path(d)/'mind.db';m=Mind(p,backend);m.choose_model(model);sid=m.pilot.start('Isolated startup check')['id'];old='token-'+secrets.token_hex(5);new='token-'+secrets.token_hex(5)
            a=m.converse('Remember: the '+SUBJECT+' is '+old+'.',deep=True,pilot=sid);b=m.converse('Remember: the '+SUBJECT+' is '+new+'.',deep=True,pilot=sid);c=m.converse('Correction: the '+SUBJECT+' is '+new+'.',deep=True,pilot=sid)
            origins=m.engine_identity.origins();check('Explicit commands are controller receipts, conflict retained, correction recorded',all(x['response_source']=='storage_receipt' and x['engine_model']=='' for x in (a,b,c)) and all(x['model']=='' and x['transition'] is None for x in origins) and 'Teaching conflict' in b['reply'] and [x['value'] for x in m.lessons.records()]==[new,old],{'receipts':[a,b,c],'origins':origins})
            m=Mind(p,backend);v=m.converse(Q,deep=True,pilot=sid);q=m.converse('What is one possible way to improve the reliability of a fictional archive? Explain a limitation.',deep=True,pilot=sid)
            check('Real model path for recall and ordinary conversation',v['response_source']=='model' and v['reply'].strip().strip('`* .')==new and q['response_source']=='model' and bool(q['reply']),{'recall':v,'expected':new,'dialogue':q})
            m.pilot.close(sid);before=m.export();copy=Path(d)/'copy.db';migrate(p,copy);restored=Mind(copy,backend);check('Backup preserves exact records and receipt provenance; no Creator approval',restored.export()==before and m.pilot.get(sid)['turns'][0]['response_source']=='storage_receipt' and not m.pilot.longitudinal(),{'backup_equal':restored.export()==before})
        except Exception as e:r['checks'].append({'name':'Startup exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e)}})
    r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};r['complete']=len(r['checks'])==4 and not r['summary']['ERROR'];dest=Path(destination);tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(dest);return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==4 else 1)
