"""Seven isolated mobile checks. Desktop transport fixtures are not Android validation."""
import argparse,json,platform,secrets,tempfile,time,os
from pathlib import Path
from mind import Mind
from mobile_backend import MobileModel
from migrate import migrate

SUBJECT='fictional mobile cedar seal code'
QUESTION='What is the fictional mobile cedar seal code? Return only the current recorded code.'

def run(model,output,backend=MobileModel,offline_attested=False):
    out=Path(output); android=bool(os.environ.get('TERMUX_VERSION')) and platform.system() in ('Linux','Android') and Path('/system/bin/getprop').exists()
    report={'format':'heelkawn-native-validation-039','backend':'live-loopback-llama.cpp' if backend is MobileModel else 'test-fixture','model':model,'platform':platform.system(),'machine':platform.machine(),'android_detected':android,'offline_user_attested':offline_attested,'scope':'Mobile transport and persistent application memory; offline status is user-attested, not independently measured. No neural learning or general intellectual superiority.','checks':[],'complete':False}
    def save():
        report['summary']={k:sum(c['status']==k for c in report['checks']) for k in ('PASS','FAIL','ERROR')};tmp=out.with_suffix('.tmp');tmp.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(out)
    def check(name,ok,evidence):
        report['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(report['checks'][-1]['status']+': '+name,flush=True);save()
    def matches(r,code):return r['response_source']=='model' and r['reply'].strip().strip('`* .')==code and r['engine_model']==model
    with tempfile.TemporaryDirectory(prefix='heelkawn-mobile-039-') as d:
        m=None
        try:
            available=backend.models();ready=model in available;check('Local mobile model available',ready,{'models':available,'fixed_endpoint':'http://127.0.0.1:8080'})
            if not ready:return report
            path=Path(d)/'mind.db';m=Mind(path,backend);m.choose_model(model);identity=m.config('identity');born=m.config('born');codes=['seal-'+secrets.token_hex(4) for _ in range(3)]
            m.add_message('human','Remember: the '+SUBJECT+' is '+codes[0]+'.');a=m.converse(QUESTION)
            check('New opaque teaching recalled through real model path, not fallback',matches(a,codes[0]),{'reply':a,'expected':codes[0]})
            history=m.rows('SELECT * FROM messages ORDER BY id');m=Mind(path,backend);b=m.converse(QUESTION)
            check('Database reopen preserves identity, birth, exact history and recall',m.config('identity')==identity and m.config('born')==born and m.rows('SELECT * FROM messages ORDER BY id')[:len(history)]==history and matches(b,codes[0]),{'reply':b,'identity':identity,'expected':codes[0]})
            m.add_message('human','Correction: the '+SUBJECT+' is '+codes[1]+'.');m=Mind(path,backend);c=m.converse(QUESTION)
            check('Correction survives reopen and old teaching remains historical',matches(c,codes[1]) and m.lessons.packet(QUESTION)[0]['value']==codes[1] and any(x['value']==codes[0] and not x['active'] for x in m.lessons.records()),{'reply':c,'lessons':m.lessons.records()})
            other=Mind(Path(d)/'other.db',backend);other.choose_model(model);other.add_message('human','Remember: the '+SUBJECT+' is '+codes[2]+'.');x=other.converse(QUESTION)
            check('Second mobile mind retains separate memory and identity',matches(x,codes[2]) and other.config('identity')!=identity and m.lessons.packet(QUESTION)[0]['value']==codes[1],{'reply':x,'expected':codes[2],'identities':[identity,other.config('identity')]})
            before=m.export();copy=Path(d)/'backup.db';migrate(path,copy);restored=Mind(copy,backend);equal=restored.export()==before and m.export()==before
            check('Copy-only recovery preserves complete export and response attribution',equal and all(r['model']==model and r['response_source']=='model' for r in m.engine_identity.origins()),{'backup_equal':equal,'origins':m.engine_identity.origins()})
            check('Android offline acceptance context recorded',android and offline_attested,{'android_detected':android,'offline_user_attested':offline_attested,'scope':'User attestation, not independent OS network proof. Desktop fixture must not be counted as mobile acceptance.'})
        except Exception as e:report['checks'].append({'name':'Mobile exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e)[:2000]}})
    report['complete']=len(report['checks'])==7 and not any(c['status']=='ERROR' for c in report['checks']);save();return report

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',required=True);p.add_argument('--output',type=Path,default=Path('NATIVE_VALIDATION_REPORT_MOBILE.json'));p.add_argument('--offline-attested',action='store_true');a=p.parse_args();r=run(a.model,a.output,offline_attested=a.offline_attested);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
