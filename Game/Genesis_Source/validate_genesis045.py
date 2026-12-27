"""Isolated branch archive, reconciliation, and live recall check."""
import argparse,json,secrets,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from migrate import migrate
from history_sync import plan,reconcile,recover,inventory,inspect,SCOPE
from release_status import status045
from validate_genesis038 import QUESTION,SUBJECT
ROOT=Path(__file__).resolve().parent

def setup(d,backend,model):
    d=Path(d);b=d/'base.db';t=d/'target.db';i=d/'incoming.db';m=Mind(b,backend);m.choose_model(model)
    m.add_message('human','Remember: the '+SUBJECT+' is original-code.')
    shared=m.judgment.record('Shared archive test','Keep','Trial','Success');m.judgment.outcome(shared['id'],'success','Shared prior observation.')
    migrate(b,t);migrate(b,i);tm=Mind(t,backend);im=Mind(i,backend)
    code='seal-'+secrets.token_hex(4);tm.add_message('human','Correction: the '+SUBJECT+' is desktop-code.');im.add_message('human','Correction: the '+SUBJECT+' is '+code+'.')
    im.judgment.outcome(shared['id'],'withdrawn','Incoming revision of shared report.')
    tm.judgment.outcome(shared['id'],'mixed','Desktop revision of shared report.')
    tm.judgment.record('Desktop workshop trial','A','Trial','Success')
    source=im.add_message('mind','Private source response for the incoming decision.')
    # add_message returns integer; retain source linkage in archive.
    new=im.judgment.record('Fictional ceramic archive trial','Glazed replica','Trial','Preserve record',source)
    im.judgment.outcome(new['id'],'failure','First observed failure.');im.judgment.outcome(new['id'],'success','Second reported outcome.')
    other=im.judgment.record('Private unrelated workshop trial','B','Trial','Success');im.judgment.outcome(other['id'],'success','Unselected private outcome.')
    im.add_message('human','PRIVATE_BRANCH_MARKER_'+secrets.token_hex(6));im.pilot.start('Archived mobile pilot');im.research.advance();im.practical_gut.create(protocol=2)
    return b,t,i,tm,im,code,new['id']

def run(model,destination,backend=LocalModel):
    r={'format':'heelkawn-native-validation-045','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':SCOPE,'checks':[],'complete':False}
    def check(n,ok,e=None):r['checks'].append({'name':n,'status':'PASS' if ok else 'FAIL','evidence':e});print(r['checks'][-1]['status']+': '+n,flush=True)
    def deny(fn,exc=ValueError):
        try:fn();return False
        except exc:return True
    with tempfile.TemporaryDirectory(prefix='heelkawn-045-') as d:
        try:
            check('Local model installed and historical evidence retained',model in backend.models() and status045()['archive_integrity'],{'available':backend.models(),'readiness':status045()})
            b,t,i,tm,im,code,ident=setup(d,backend,model);p=plan(b,t,i);out=Path(d)/'merged.db';chosen=[str(ident)];res={SUBJECT:'incoming'};original=[x.read_bytes() for x in (b,t,i)]
            check('Shared ancestor verified; new decisions and conflicting shared revisions identified',p['archived_shared_revisions']==[1] and set(p['eligible_decisions'])=={'2','3'} and p['teaching']['entries'][SUBJECT]['status']=='conflict',{'eligible':list(p['eligible_decisions']),'shared_revisions':p['archived_shared_revisions'],'inventory':p['incoming_inventory']})
            check('Explicit authorization, reviewed full fingerprint and selection required',deny(lambda:reconcile(b,t,i,out,p,res,chosen)) and deny(lambda:reconcile(b,t,i,out,{**p,'digest':'bad'},res,chosen,True)) and deny(lambda:reconcile(b,t,i,out,p,res,['1'],True)) and not out.exists())
            result=reconcile(b,t,i,out,p,res,chosen,True);m=Mind(out,backend);h=inventory(m);imported=m.judgment.get(h['decision_sources'][0]['decision']);packet=m.judgment.packet('Fictional ceramic archive trial')
            check('Selected new outcome history remapped with source attribution; target and unselected data untouched',imported['id']!=ident and imported['verdict']=='success' and imported['source_message'] is None and len([x for x in m.judgment.history() if x['decision']==imported['id']])==2 and m.judgment.get(1)['verdict']=='mixed' and any(x.get('imported_origin',{}).get('branch')==result['archive'] for x in packet) and not any('PRIVATE_BRANCH_MARKER_' in x['text'] for x in m.rows('SELECT text FROM messages')) and [x.read_bytes() for x in (b,t,i)]==original,{'imported':imported,'archive':h,'packet':packet})
            restored=Path(d)/'recovered.db';recover(out,result['archive'],restored,True)
            check('Complete incoming branch recovered, including populated research, pilot and experiment records',inspect(restored)['fingerprint']==inspect(i)['fingerprint'] and inspect(restored)['inventory']['studies']>0 and inspect(restored)['inventory']['practical_gut']>0 and Mind(restored,backend).export()==im.export() and deny(lambda:recover(out,result['archive'],restored,True),FileExistsError),{'fingerprint':inspect(restored)['fingerprint'],'inventory':inspect(restored)['inventory']})
            answer=m.converse(QUESTION);check('Resolved teaching recalled by local model after broader reconciliation',answer['response_source']=='model' and answer['reply'].strip().strip('`* .').casefold()==code.casefold(),{'reply':answer,'expected':code})
            copy=Path(d)/'backup.db';migrate(out,copy);replay=plan(b,out,i);check('Restart and copy preserve archive and no duplicate selected decision; release remains candidate',Mind(copy,backend).export()==m.export() and replay['already_archived'] and str(ident) not in replay['eligible_decisions'] and status045()['release']=='candidate_not_accepted',{'remaining_eligible':list(replay['eligible_decisions']),'already_archived':replay['already_archived'],'readiness':status045()['gates']})
        except Exception as e:r['checks'].append({'name':'Genesis 045 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e)}})
    r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};r['complete']=len(r['checks'])==7 and not r['summary']['ERROR'];dest=Path(destination);tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(dest);return r
if __name__=='__main__':
    a=argparse.ArgumentParser();a.add_argument('--model',default='qwen3.5:9b');a.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');x=a.parse_args();r=run(x.model,x.output);print('Report:',x.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
