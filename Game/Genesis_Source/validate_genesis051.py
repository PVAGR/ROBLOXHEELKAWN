"""Isolated structural and actual local model checks. Never opens a personal database."""
import argparse,json,tempfile,time,threading
from pathlib import Path
from mind import Mind,LocalModel
from release_status import status051
from black_box import completed_audit
from symbolic import solve
ROOT=Path(__file__).resolve().parent
RECALL='Without me repeating the data, recover our previous session about the fictional gate and seedling experiment. Return ONLY a JSON object with keys gate_rule (use uppercase Boolean operators and T for token, S for sash), seedling_survivors (array in order one cup six hours, two cups six hours, one cup two hours, two cups two hours), and water_effect_pp (array high sunlight then low sunlight). If a value is unavailable use null; never guess.'
EXPECTED={'gate_rule':'T AND NOT S','seedling_survivors':[16,15,14,6],'water_effect_pp':[-5,-40]}
PHILOSOPHY='Can a common symbolic language help two intelligences resolve disagreements without forcing their worldviews to become identical? Give an example of a calculable dispute and a counterexample in which calculation alone cannot settle the disagreement. Keep it concise.'
def run(model,dest,backend=LocalModel):
    report={'format':'heelkawn-native-validation-051','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'fixture-not-live','creator_acceptance':'pending','checks':[],'historical_black_box':[],'transcripts':[],'recall_expected':EXPECTED,'philosophical_assessment':'human review pending','personal_database_opened':False}
    def check(name,ok,detail=None):
        x={'name':name,'status':'PASS' if ok else 'FAIL'}
        if detail is not None:x['detail']=detail
        report['checks'].append(x);print(x['status']+': '+name,flush=True)
    try:
        s=status051();check('Historical evidence integrity',s['archive_integrity'])
        for i in (1,2):
            t=json.loads((ROOT/'records'/f'GENESIS_050_NATIVE_BLACK_BOX_{i}.json').read_text())['trial'];report['historical_black_box'].append(completed_audit(t))
        check('Historical raw versus assisted scores',[(a['raw_model_before'],a['raw_model_after'],a['assisted_correct']) for a in report['historical_black_box']]==[(4,4,8),(6,3,8)])
        available=model in backend.models();check('Local model available',available)
        if not available:raise ValueError('Select an installed local model')
        prompts=json.loads((ROOT/'records/GENESIS_051_REGRESSION_PROMPTS.json').read_text())
        with tempfile.TemporaryDirectory(prefix='heelkawn-051-') as d:
            p=Path(d)/'isolated.db';m=Mind(p,backend);m.choose_model(model);sid=m.pilot.start('Finite discovery and village evidence')['id']
            for key in ('gate','fourth','audit','machine','seedlings'):
                r=m.converse(prompts[key],deep=True,pilot=sid);report['transcripts'].append({'stage':key,'prompt':prompts[key],**r})
            a,b,c,t,f=report['transcripts'];check('Gate rule revision and XOR audit',a.get('symbolic_calculation',{}).get('compatible')==['T'] and all(x.get('symbolic_calculation',{}).get('complete_table_formula')=='T AND NOT S' for x in (b,c)) and next(x for x in b['symbolic_calculation']['candidate_checks'] if x['formula']=='T XOR S')['mismatches']==['01'])
            check('Boolean transfer and complete observations',t.get('symbolic_calculation',{}).get('complete_table_formula')=='NOT A' and t['symbolic_calculation']['observations'][0]['output']==1)
            check('Descriptive scientific calculation',f.get('factorial_calculation',{}).get('interaction_low_minus_high_pp')=='-35' and [x['percentage_points'] for x in f['factorial_calculation']['extra_water_effects']]==['-5','-40'])
            m.work.acquire();got=[];thread=threading.Thread(target=lambda:got.append(m.pilot.close(sid)),daemon=True)
            try:thread.start();thread.join(3);closed=not thread.is_alive() and bool(got) and bool(got[0]['closed'])
            finally:m.work.release();thread.join(5)
            m=Mind(p,backend);check('Session closure during unrelated work and restart',closed and m.pilot.get(sid)['closed']==got[0]['closed'] and len(m.pilot.get(sid)['turns'])==5)
            sid2=m.pilot.start('Cross-session recall')['id'];r=m.converse(RECALL,deep=True,pilot=sid2);report['transcripts'].append({'stage':'cross_session_recall','prompt':RECALL,**r});events=m.rows("SELECT detail FROM events WHERE kind='pilot_recall_sources'");report['recall_source_events']=[json.loads(x['detail']) for x in events]
            check('Cross-session source selection',bool(events) and r['response_source']=='model')
            try:actual=json.loads(r['reply'].strip().removeprefix('```json').removesuffix('```').strip())
            except (ValueError,TypeError):actual=None
            report['recall_parsed']=actual;check('Actual model cross-session exact recall',r['response_source']=='model' and actual==EXPECTED, 'Exact requested fields; format failure is a failed check, not proof of no memory.')
            r=m.converse(PHILOSOPHY,deep=True,pilot=sid2);report['transcripts'].append({'stage':'natural_philosophical_dialogue','prompt':PHILOSOPHY,**r});check('Natural model conversation path',r['response_source']=='model' and not r['model_error'] and bool(r['reply'].strip()),'Content requires separate qualitative assessment.')
    except Exception as e:report['checks'].append({'name':'Exception','status':'ERROR','detail':str(e)})
    report['summary']={k:sum(c['status']==k for c in report['checks']) for k in ('PASS','FAIL','ERROR')};report['complete']=len(report['checks'])==10 and not report['summary']['ERROR'];dest=Path(dest);tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(dest);return report
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print(r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==10 else 1)
