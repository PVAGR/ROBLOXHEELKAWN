"""Optional isolated identifier-recall validation; no personal database access."""
import argparse,json,secrets,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from migrate import migrate
from release_status import status049
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    report={'format':'heelkawn-native-validation-049','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'fixture-not-live','scope':'Exact controller recall and model-route separation. Review raw model language; no automatic semantic grading.','creator_acceptance':'pending','checks':[]}
    def check(name,ok,evidence):
        report['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(('PASS' if ok else 'FAIL')+': '+name,flush=True)
    try:
        with tempfile.TemporaryDirectory(prefix='heelkawn-049-') as tmp:
            r=status049();check('Historical reports and both correspondence exports preserved',r['archive_integrity'] and all(x['verified_bytes'] for x in r['founder_correspondence_049']['files']),r)
            models=backend.models();check('Local model available',model in models,models)
            if model not in models:raise ValueError('Select an installed local model')
            p=Path(tmp)/'mind.db';m=Mind(p,backend);m.choose_model(model);subject='isolated island verification code';value='Probe-'+secrets.token_hex(6);replacement='Revised-'+secrets.token_hex(6);unknown='XyZ9-'+secrets.token_hex(6)
            a=m.converse('Remember: the '+subject+' is '+value+'.');b=m.converse('What is the '+subject+'?');check('Exact current teaching returned with explicit non-model provenance',b['response_source']=='record_recall' and b['reply'].splitlines()[0]=='Recorded value: '+value and '#'+str(a['message_id']) in b['reply'],b)
            m.converse('Correction: the '+subject+' is '+replacement+'.');m=Mind(p,backend);b=m.converse('What is the '+subject+'?');check('Current corrected value survives restart',b['response_source']=='record_recall' and b['reply'].splitlines()[0]=='Recorded value: '+replacement,b)
            sid=m.pilot.start('Identifier interpretation and creative freedom')['id'];responses=[m.converse(q,deep=True,pilot=sid) for q in ('What does '+unknown+' mean?','What does HTTP-404 mean?','Creation mode: Invent an entirely fictional meaning for '+unknown+'. Label it as invented.')];check('Unknown meaning, known terminology, and invention use actual model route; raw language awaits human review',all(x['response_source']=='model' and not x['model_error'] for x in responses),responses)
            m.pilot.close(sid);before=m.export();target=Path(tmp)/'backup.db';migrate(p,target);check('Backup preserves complete history and source attribution',Mind(target,backend).export()==before,{'equal':Mind(target,backend).export()==before})
    except Exception as e:report['checks'].append({'name':'049 exception','status':'ERROR','evidence':str(e)})
    report['summary']={k:sum(c['status']==k for c in report['checks']) for k in ('PASS','FAIL','ERROR')};report['complete']=len(report['checks'])==6 and not report['summary']['ERROR'];dest=Path(destination);temp=dest.with_suffix('.tmp');temp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8');temp.replace(dest);return report
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print(r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==6 else 1)
