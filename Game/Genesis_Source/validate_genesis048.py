"""Optional isolated live check. Never opens the Creator's personal database."""
import argparse,json,tempfile,secrets
from pathlib import Path
from mind import Mind,LocalModel
from migrate import migrate
from release_status import status048
from semantic_boundary import label

ROOT=Path(__file__).resolve().parent
SCOPE='Scoped dialogue and storage separation only; assess actual model language independently. Not proof of factual accuracy, creativity, or Creator acceptance.'

def run(model,destination,backend=LocalModel):
    report={'format':'heelkawn-native-validation-048','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'fixture-not-live','scope':SCOPE,'creator_acceptance':'pending','android_acceptance':'pending','checks':[]}
    def check(name,ok,evidence=None):
        report['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(('PASS' if ok else 'FAIL')+': '+name,flush=True)
    with tempfile.TemporaryDirectory(prefix='heelkawn-048-') as tmp:
        try:
            readiness=status048();check('Fourteen historical native reports and Creator correspondence preserved; candidate status retained',readiness['archive_integrity'] and len(readiness['reports'])==14 and readiness['creator_correspondence']['verified_bytes'] and readiness['release']=='candidate_not_accepted',readiness)
            available=backend.models();check('Local model installed',model in available,available)
            if model not in available:raise ValueError('Select an installed local model')
            p=Path(tmp)/'mind.db';m=Mind(p,backend);m.choose_model(model);sid=m.pilot.start('Isolated controlled divergence check')['id']
            value='seal-'+secrets.token_hex(5);other='invented-'+secrets.token_hex(5);subject='fictional violet archive token'
            storage=m.converse('Remember: the '+subject+' is '+value+'.',pilot=sid)
            creative=m.converse('Creation mode: The '+subject+' is '+other+'. Stones cause rain. Develop this fictional alternative and distinguish it from the stored teaching.',deep=True,pilot=sid)
            check('Creative response is model-generated, scope recorded, and invented premises not automatically promoted',creative['response_source']=='model' and creative['reply'].startswith(label('creation')) and not m.rows('SELECT * FROM claims WHERE source=?',(creative['message_id'],)) and not m.rows('SELECT * FROM lessons WHERE source=?',(creative['message_id'],)) and not m.lessons.candidates() and m.lessons.records()[0]['value']==value,{'storage':storage,'creative':creative,'active_teaching':m.lessons.records()[0]})
            m=Mind(p,backend);recall=m.converse('What is the fictional violet archive token? Reply with the recorded token only.',deep=True,pilot=sid)
            check('Ordinary recall remains model-generated and returns original value after restart',recall['response_source']=='model' and recall['reply'].strip().strip('`* .')==value,{'reply':recall,'expected':value})
            responses={}
            for mode,prompt in [('evidence','What do you know about an unfamiliar artifact called the '+other+'? Do not invent evidence.'),('reasoning','Suppose an imaginary island has two identical libraries. What follows if one is temporarily closed?'),('mixed','Compare what is documented about the stored token with a hypothetical alternative design.')]:
                responses[mode]=m.converse(mode.title()+' mode: '+prompt,deep=True,pilot=sid)
            check('Evidence, reasoning and mixed modes preserve actual model provenance and explicit scope; semantics require review',all(r['response_source']=='model' and r['reply'].startswith(label(mode)) for mode,r in responses.items()),responses)
            m.pilot.close(sid);before=m.export();target=Path(tmp)/'copy.db';migrate(p,target);restored=Mind(target,backend);check('Copy recovery preserves scope events, exact pilot history and identity',restored.export()==before and len(m.rows("SELECT * FROM events WHERE kind='semantic_scope'"))==4,{'backup_equal':restored.export()==before,'scope_events':m.rows("SELECT * FROM events WHERE kind='semantic_scope'")})
            report['pilot']=m.pilot.export(sid)
        except Exception as e:report['checks'].append({'name':'Genesis 048 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e)}})
    report['summary']={k:sum(c['status']==k for c in report['checks']) for k in ('PASS','FAIL','ERROR')};report['complete']=len(report['checks'])==6 and not report['summary']['ERROR'];dest=Path(destination);tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(dest);return report

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--model',default='qwen3.5:9b');parser.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');args=parser.parse_args();r=run(args.model,args.output);print('Report:',args.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==6 else 1)
