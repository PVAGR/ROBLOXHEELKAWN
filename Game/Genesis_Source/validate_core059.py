"""Run the existing adaptive-learning state machine on isolated, synthetic tasks.
No live mind, model downloads, model replacement, or promotion into live dialogue.
"""
import argparse,json,secrets,tempfile,time
from pathlib import Path
from mind import Mind,LocalModel
import adaptive_dialogue as ad

MODEL='qwen3.5:9b'
SCOPE='Native same-model paired policy trials; exact finite-choice tasks with separate topic banks. Policies and oracle are developer-authored. No autonomous invention, model-weight learning, or general intelligence claim.'

def save(path,r):
    path=Path(path);path.parent.mkdir(parents=True,exist_ok=True)
    temp=path.with_name(path.name+'.tmp');temp.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8');temp.replace(path)

def run(destination,backend=LocalModel,rounds=2,seed=None,progress=None):
    if type(rounds) is not int or rounds not in (1,2):raise ValueError('Choose one or two predeclared policy trials.')
    if seed is None:seed=secrets.randbits(64)
    if type(seed) is not int or not 0<=seed<2**64:raise ValueError('Invalid seed.')
    plans=[{'candidate':k,'seed':(seed+i*0xd1b54a32d192ed03)%(2**64)} for i,k in enumerate(ad.policies_for('selection')[1:1+rounds])]
    report={'format':'heelkawn-core059-native-v1','backend':'live-loopback-ollama' if backend is LocalModel else 'fixture-not-live','model':MODEL,'scope':SCOPE,'started':time.time(),'state':'running','seed':seed,'predeclared':plans,'trials':[],'personal_database_opened':False}
    def checkpoint():
        save(destination,report)
        if progress:progress(report)
    checkpoint()
    try:
        if MODEL not in backend.models():raise RuntimeError('Original qwen3.5:9b is not available. No other model selected.')
        fp=backend.model_fingerprint(MODEL)
        if not fp:raise RuntimeError('Original model fingerprint unavailable.')
        report['fingerprint']=fp
        with tempfile.TemporaryDirectory(prefix='heelkawn-core059-') as folder:
            for i,p in enumerate(plans):
                path=Path(folder)/f'trial-{i}.sqlite3';m=Mind(path,backend);m.choose_model(MODEL)
                ident=m.config('identity');t={'candidate':p['candidate'],'seed':p['seed'],'state':'running','calls':0,'records':[],'cases':ad.trial_cases({'family':'selection','seed':p['seed']})};report['trials'].append(t);checkpoint()
                for _ in range(24):
                    result=m.adaptive.advance('selection',p['candidate'],p['seed']);t['records']=m.adaptive.records();t['calls']=sum(len(r['answers']) for r in t['records']);t['state']=result['status'];checkpoint()
                    if result['status'] not in ('committed','adopted','rejected'):raise RuntimeError('Trial interrupted: '+result['status'])
                    if any(a['error'] for r in t['records'] for a in r['answers']):raise RuntimeError('Inference failed; evidence retained. No model substitution or automatic retry.')
                    if result['status'] in ('adopted','rejected'):break
                if t['calls']!=24 or t['state'] not in ('adopted','rejected'):raise RuntimeError('Incomplete trial.')
                reopened=Mind(path,backend);policy,trial=reopened.adaptive.active('selection',MODEL,fp)
                t['persistence']={'identity_preserved':reopened.config('identity')==ident,'policy':policy,'trial':trial,'records_equal':reopened.adaptive.records()==t['records']}
                if not t['persistence']['identity_preserved'] or not t['persistence']['records_equal'] or (policy!=p['candidate'] if t['state']=='adopted' else policy!='baseline'):raise RuntimeError('Persistent evidence replay failed.')
                # Exercise the existing ordinary conversation route on a third seed.
                # The oracle-corrected answer is distinguished from the model's answer.
                reopened.ouroboros.enable(True);fresh_seed=p['seed']^0x243f6a8885a308d3
                fresh=ad.cases('selection',fresh_seed)[2];result=reopened.converse(fresh['question']);t['dialogue_check']={'case':fresh,'response':result,'active_after':reopened.adaptive.active('selection',MODEL,fp)}
                if result.get('model_error'):raise RuntimeError('Native dialogue inference failed.')
                if result.get('reply')!=fresh['expected'] or not result.get('adaptive_policy'):raise RuntimeError('Exact dialogue integration failed.')
                checkpoint()
        report['ending_fingerprint']=backend.model_fingerprint(MODEL)
        if report['ending_fingerprint']!=fp:raise RuntimeError('Model changed during the native comparison.')
        report['state']='complete'
        report['summary']={'trials':len(report['trials']),'retained':sum(t['state']=='adopted' and t['dialogue_check']['active_after'][1] is not None for t in report['trials']),'native_gain_demonstrated':backend is LocalModel and any(t['state']=='adopted' and t['dialogue_check']['active_after'][1] is not None for t in report['trials']),'production_promotion':False}
    except Exception as exc:
        report['state']='error';report['error']=str(exc)[:1000]
    finally:
        report['finished']=time.time();checkpoint()
    return report

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--output',type=Path,default=Path(__file__).resolve().parent/'CORE059_NATIVE_EVIDENCE.json');parser.add_argument('--rounds',type=int,choices=(1,2),default=2);parser.add_argument('--seed',type=int);args=parser.parse_args()
    if args.output.exists():
        old=args.output.with_name(args.output.stem+'-'+str(time.time_ns())+args.output.suffix);args.output.replace(old)
    def progress(r):
        t=r['trials'][-1] if r['trials'] else {};print(f"{r['state']}: {t.get('candidate','preflight')} | {t.get('calls',0)}/24 paired inference calls | report {args.output.name}",flush=True)
    report=run(args.output,rounds=args.rounds,seed=args.seed,progress=progress)
    print(json.dumps(report.get('summary',{'error':report.get('error')}),indent=2),flush=True)
    return 0 if report['state']=='complete' else 1
if __name__=='__main__':raise SystemExit(main())
