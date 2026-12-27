"""Read-only aggregate diagnostics; no prompts or authored text exported."""
import sqlite3,json,math,sys,contextlib
from pathlib import Path

def pct(values,q):
    return round(sorted(values)[math.ceil(len(values)*q)-1],3) if values else None

def audit(root):
    groups={};errors=[]
    for path in sorted(Path(root).glob('*/*.sqlite3')):
        try:
            with contextlib.closing(sqlite3.connect(path.resolve().as_uri()+'?mode=ro',uri=True,timeout=3)) as c:
                c.row_factory=sqlite3.Row;c.execute('BEGIN')
                meta=c.execute('SELECT identity,session FROM resident_meta').fetchone()
                if not meta:raise ValueError('missing resident identity')
                key=(meta['session'],meta['identity'])
                if key in groups:raise ValueError('duplicate actor/session ledger')
                g={'session':key[0],'identity':key[1],'traceStatus':{},'actions':{'proposed':0,'applied':0,'outcomeReceived':0,'appliedWithoutOutcome':0,'notConfirmedApplied':0},'inference':{},'tickMin':None,'tickMax':None}
                for r in c.execute('SELECT kind,status,tick,applied,outcome FROM traces'):
                    status=r['kind']+':'+r['status'];g['traceStatus'][status]=g['traceStatus'].get(status,0)+1
                    g['tickMin']=r['tick'] if g['tickMin'] is None else min(g['tickMin'],r['tick']);g['tickMax']=r['tick'] if g['tickMax'] is None else max(g['tickMax'],r['tick'])
                    if r['kind']=='action' and r['status']=='proposed':
                        a=g['actions'];a['proposed']+=1
                        if r['applied'] is None:a['notConfirmedApplied']+=1
                        else:
                            a['applied']+=1
                            if r['outcome'] is None:a['appliedWithoutOutcome']+=1
                            else:a['outcomeReceived']+=1
                attempts={}
                for r in c.execute('SELECT t.kind,a.elapsed,a.error,a.metrics FROM inference_attempts a JOIN traces t ON t.id=a.trace'):
                    b=attempts.setdefault(r['kind'],{'elapsed':[],'errors':0,'lengthStops':0,'count':0});b['count']+=1
                    if isinstance(r['elapsed'],(int,float)) and math.isfinite(r['elapsed']) and r['elapsed']>=0:b['elapsed'].append(r['elapsed'])
                    if r['error'] is not None:b['errors']+=1
                    try:metrics=json.loads(r['metrics'] or '{}')
                    except (TypeError,ValueError):metrics={}
                    if isinstance(metrics,dict) and metrics.get('done_reason')=='length':b['lengthStops']+=1
                for kind,b in attempts.items():
                    values=b.pop('elapsed');g['inference'][kind]={**b,'latencySamples':len(values),'secondsP50':pct(values,.5),'secondsP95':pct(values,.95)}
                groups[key]=g
        except (sqlite3.Error,ValueError,OSError) as e:errors.append({'file':path.name,'error':str(e)[:180]})
    return {'schema':'heelkawn.ledger.audit/1','residents':list(groups.values()),'unreadable':errors,'note':'Missing application/outcome receipt is unknown, not a failure. Latency is per inference attempt, not request or simulation time. Actor sessions kept separate. Read-only export.'}
if __name__=='__main__':
    p=Path(__file__).resolve().parent;root=Path(sys.argv[1]) if len(sys.argv)>1 else p/'Resident_Minds';out=p/'RESIDENT_LEDGER_AUDIT_250.json';out.write_text(json.dumps(audit(root),indent=2),encoding='utf-8');print(out)
