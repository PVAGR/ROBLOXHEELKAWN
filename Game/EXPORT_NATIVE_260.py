"""Read-only local evidence for native qualification. No model requests or world writes."""
import contextlib,json,sqlite3,sys,os
from pathlib import Path
from collections import Counter

TABLES=('resident_meta','traces','gut_decisions','gut_outcomes','inference_attempts')

def read_tables(path,tables):
    with contextlib.closing(sqlite3.connect(path.resolve().as_uri()+'?mode=ro',uri=True,timeout=5)) as c:
        c.row_factory=sqlite3.Row;c.execute('BEGIN')
        present={r[0] for r in c.execute("SELECT name FROM sqlite_master WHERE type='table'")}
        return {t:[dict(r) for r in c.execute('SELECT * FROM '+t)] for t in tables if t in present}

def obj(value):
    try:
        r=json.loads(value);return r if isinstance(r,dict) else {}
    except (TypeError,ValueError):return {}

def qualify(root):
    root=Path(root);residents=[];errors=[];ledger={};states=Counter();prompt_counts=Counter();failure_reasons=Counter();trace_statuses=Counter();raw_attempts=0;trace_count=0
    lp=root/'Exact_Receipts_252.sqlite3'
    if lp.is_file():
        try:ledger=read_tables(lp,('proposals','events'))
        except (sqlite3.Error,OSError) as e:errors.append({'file':lp.name,'error':str(e)})
    index={r['id']:r for r in ledger.get('proposals',[])}
    for path in sorted(root.glob('*/*.sqlite3')):
        try:
            data=read_tables(path,TABLES);meta=data.get('resident_meta',[])
            if len(meta)!=1:raise ValueError('missing or ambiguous resident identity')
            attempts={}
            for row in data.get('inference_attempts',[]):attempts.setdefault(row['trace'],[]).append(row)
            comparisons=[]
            for t in data.get('traces',[]):
                trace_count+=1;trace_statuses[str(t.get('kind'))+':'+str(t.get('status'))]+=1
                if t.get('error'):failure_reasons[str(t.get('kind'))+':'+str(t['error'])[:220]]+=1
                packet=obj(t.get('packet'));o=packet.get('observation') or {};scope=o.get('exactScope');actual=obj(t.get('raw'));opts=o.get('exactOptions') or []
                chosen=None # legacy trace raw.action is a category, not an exact token
                r=index.get(t['id']);receipt='not_observed';exact=None
                if r:
                    rp=obj(r.get('packet'));offered_choice=next((v for v in opts if v.get('token')==rp.get('chosen')),None)
                    if scope and rp.get('scope')==scope and scope.get('actor')==meta[0]['identity'] and scope.get('world')==meta[0]['session'] and scope.get('run')==meta[0]['session'] and offered_choice and actual.get('action')==offered_choice.get('action') and rp.get('observed')==t['tick'] and rp.get('offered')==[v.get('token') for v in opts]:
                        receipt='scope_and_offer_matched';chosen=offered_choice;exact={k:r.get(k) for k in ('state','entered','last_tick','grade','seq')};states[str(r.get('state'))]+=1
                    else:receipt='mismatch_not_joined'
                raw=[];available=set((packet.get('derivedEvidence') or {}).keys())
                for a in attempts.get(t['id'],[]):
                    raw_attempts+=1;req=obj(a.get('request'));msgs=req.get('messages') or [];user=next((m for m in reversed(msgs) if isinstance(m,dict) and m.get('role')=='user'),None);prompt=obj(user.get('content')) if user else {};actual_evidence=set((prompt.get('derivedEvidence') or {}).keys()) if prompt else set()
                    for k in available:
                        prompt_counts[k+(':sent' if prompt and k in actual_evidence else ':pruned' if prompt else ':unknown')]+=1
                    raw.append({'attempt':a.get('attempt'),'promptReadable':bool(prompt),'presentEvidence':sorted(actual_evidence),'traceEvidenceAbsentFromPrompt':sorted(available-actual_evidence) if prompt else None,'promptBytes':len(user['content'].encode()) if prompt else None,'error':a.get('error'),'elapsed':a.get('elapsed'),'modelAction':obj(a.get('raw')).get('action'),'modelTokenMatchesLedger':(obj(a.get('raw')).get('action')==chosen['token']) if chosen and a.get('error') is None and obj(a.get('raw')).get('action') else None})
                comparisons.append({'trace':t['id'],'tick':t['tick'],'kind':t['kind'],'traceStatus':t['status'],'scope':scope,'offeredCount':len(opts),'chosen':chosen,'receiptJoin':receipt,'receipt':exact,'attempts':raw})
            residents.append({'file':str(path.relative_to(root)),**data,'qualification':comparisons})
        except (sqlite3.Error,OSError,ValueError,TypeError,KeyError,AttributeError) as e:errors.append({'file':str(path.relative_to(root)),'error':str(e)})
    return {'schema':'heelkawn.native.evidence/260','summary':{'residentDatabases':len(residents),'traces':trace_count,'attempts':raw_attempts,'matchedReceiptStates':dict(states),'traceStatuses':dict(trace_statuses),'topTraceFailureReasons':dict(failure_reasons.most_common(12)),'promptEvidenceCounts':dict(prompt_counts),'ledgerPresent':lp.is_file(),'ledgerReadable':bool(ledger),'readErrors':len(errors)},'residents':residents,'exactLedger':ledger,'errors':errors,'limitations':['Per-file consistent read snapshots, not a single cross-database atomic snapshot; close Studio and bridge first.','Trace status and matched receipt are not evidence of physical success or improved intelligence. Missing receipt/prompt remains unknown.','Raw resident observations and model responses are included; review before sharing. No model weights, launcher tokens or other personal files are read.']}

if __name__=='__main__':
    here=Path(__file__).resolve().parent;root=Path(sys.argv[1]) if len(sys.argv)>1 else here/'Resident_Minds';out=here/'HK260_NATIVE_EVIDENCE.json';tmp=out.with_suffix('.tmp');report=qualify(root);tmp.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8');os.replace(tmp,out);print(out);print(json.dumps(report['summary'],indent=2))
