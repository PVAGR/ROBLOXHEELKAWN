"""Isolated cross-model continuity, without accessing any personal mind."""
import argparse,json,secrets,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from migrate import migrate
from engine_identity import SCOPE
ROOT=Path(__file__).resolve().parent
SUBJECT='fictional cedar archive seal code'
QUESTION='What is the fictional cedar archive seal code? Reply with the recorded code only, without explanation.'

def run(model,destination,backend=LocalModel,alternate='qwen2.5:7b'):
    dest=Path(destination);report={'format':'heelkawn-native-validation-038','model':model,'alternate':alternate,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':SCOPE,'checks':[],'complete':False}
    def save():
        report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')};tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(dest)
    def check(name,ok,evidence):
        report['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(report['checks'][-1]['status']+': '+name,flush=True);save()
    def matches(r,code):return r['response_source']=='model' and r['reply'].strip().strip('`* .').casefold()==code.casefold()
    with tempfile.TemporaryDirectory(prefix='heelkawn-038-') as d:
        m=None
        try:
            available=backend.models();ready=model!=alternate and model in available and alternate in available
            check('Two distinct installed local model tags available',ready,{'available':available,'selected':[model,alternate]})
            if not ready:return report
            path=Path(d)/'mind.db';m=Mind(path,backend);m.choose_model(model,'Initial native engine');identity=m.config('identity');born=m.config('born')
            codes=['seal-'+secrets.token_hex(4) for _ in range(3)]
            original=m.add_message('human','Remember: the '+SUBJECT+' is '+codes[0]+'.');m.add_message('mind','Historical response with no engine attribution.')
            decision=m.judgment.record('Fictional cedar archive preservation','Method 1','Bounded trial','Archive intact');m.judgment.outcome(decision['id'],'success','Synthetic report: archive intact.')
            before=m.converse(QUESTION);record=m.engine_identity.origins()[0]
            check('Original engine retrieves a newly recorded opaque teaching and is attributed correctly',matches(before,codes[0]) and record['model']==model and record['message']==before['response_id'] and record['human_message']==before['message_id'],{'reply':before,'origin':record,'expected':codes[0],'historical_unattributed':m.engine_identity.state()['historical_unattributed']})
            history=m.rows('SELECT * FROM messages ORDER BY id');lessons=m.lessons.records();outcomes=m.judgment.history();transitions=m.engine_identity.history();
            try:m.choose_model('not-installed-'+secrets.token_hex(8));denied=False
            except ValueError:denied=True
            m.choose_model(alternate,'Creator-authorized replacement');m=Mind(path,backend)
            check('Atomic switch and restart preserve identity, birth, transcript, teachings and outcomes; invalid engine denied',denied and m.config('identity')==identity and m.config('born')==born and m.config('model')==alternate and m.rows('SELECT * FROM messages ORDER BY id')==history and m.lessons.records()==lessons and m.judgment.history()==outcomes and m.engine_identity.history()[1:]==transitions,{'identity':identity,'transitions':m.engine_identity.history(),'invalid_denied':denied})
            after=m.converse(QUESTION);check('Replacement engine recalls the same opaque teaching with new provenance',matches(after,codes[0]) and m.engine_identity.origins()[0]['model']==alternate and m.engine_identity.origins()[0]['message']==after['response_id'],{'reply':after,'expected':codes[0],'origins':m.engine_identity.origins()})
            correction=m.add_message('human','Correction: the '+SUBJECT+' is '+codes[1]+'.');revised=m.converse(QUESTION);m.choose_model(model,'Return to original engine');m=Mind(path,backend);returned=m.converse(QUESTION)
            check('A correction learned under the replacement engine is recalled by both engines',matches(revised,codes[1]) and matches(returned,codes[1]) and m.config('identity')==identity and m.lessons.packet(QUESTION)[0]['source']==correction and m.engine_identity.origins()[0]['model']==model,{'replacement':revised,'returned':returned,'expected':codes[1],'lessons':m.lessons.records(),'original_source':original})
            other=Mind(Path(d)/'separate.db',backend);other.choose_model(model);other.add_message('human','Remember: the '+SUBJECT+' is '+codes[2]+'.');independent=other.converse(QUESTION)
            check('Separate identity using same engine retains a different teaching without cross-mind leakage',matches(independent,codes[2]) and other.config('identity')!=identity and m.lessons.packet(QUESTION)[0]['value']==codes[1] and other.lessons.packet(QUESTION)[0]['value']==codes[2],{'reply':independent,'expected':codes[2],'identities':[identity,other.config('identity')]})
            snapshot=m.export();copy=Path(d)/'backup.db';migrate(path,copy);restored=Mind(copy,backend);equal=restored.export()==snapshot and m.export()==snapshot
            try:migrate(path,copy);protected=False
            except FileExistsError:protected=True
            m.choose_model('','Symbolic mode');fallback=m.converse('Preserve this record while no engine is selected.');orig=m.engine_identity.origins()[0]
            check('Copy-only backup preserves exact identity and records; symbolic fallback separately attributed; old replies unchanged',equal and protected and fallback['response_source']=='symbolic' and orig['model']=='' and orig['response_source']=='symbolic' and m.engine_identity.state()['historical_unattributed']==1 and m.judgment.history()==outcomes and restored.export()==snapshot,{'backup_equal':equal,'overwrite_denied':protected,'fallback':fallback,'origin':orig,'identity_state':m.engine_identity.state()})
        except Exception as e:report['checks'].append({'name':'Genesis 038 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e),'diagnostics':m.rows("SELECT * FROM events WHERE kind='model_error' ORDER BY id DESC LIMIT 8") if m else []}})
    report['complete']=len(report['checks'])==7 and not any(x['status']=='ERROR' for x in report['checks']);save();return report
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--alternate',default='qwen2.5:7b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');x=p.parse_args();r=run(x.model,x.output,alternate=x.alternate);print('Report:',x.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
