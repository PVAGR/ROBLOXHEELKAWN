"""Read-only export of the resident ledger, including all prior proposals and reports."""
from pathlib import Path
import sqlite3,json
root=Path(__file__).resolve().parent
out=root/'RESIDENT_ADVICE.txt'
records=[]
for path in sorted((root/'Resident_Minds').glob('*/*.sqlite3')):
    with sqlite3.connect(path.resolve().as_uri()+'?mode=ro',uri=True) as c:
        c.row_factory=sqlite3.Row
        meta=c.execute('SELECT identity,session FROM resident_meta').fetchone()
        if not meta:continue
        for r in c.execute('SELECT id,kind,tick,model,status,raw,error,applied,outcome,packet FROM traces'):
            records.append((meta['session'],r['tick'],meta['identity'],dict(r)))
with out.open('w',encoding='utf-8') as f:
    f.write('HEELKAWN RESIDENT ADVICE — original model outputs; not verified facts or execution commands.\nApplication and outcome ticks are confirmed only when received in the bridge ledger.\n\n')
    for session,tick,identity,r in sorted(records,key=lambda item:(item[0],item[1],item[2],item[3]['id'])):
        f.write(f'{identity} | tick {tick} | {r["kind"]} | {r["status"]} | {r["model"]}\nSession: {session} | trace: {r["id"]}\n')
        try:data=json.loads(r['raw'] or 'null')
        except (ValueError,TypeError):data=None
        if r['status']=='proposed' and isinstance(data,dict):
            for key in ('action','goal','prediction','reflection'):f.write(f'{key.title()}: {data.get(key, "")}\n')
            f.write(f'Application tick: {r["applied"] if r["applied"] is not None else "not confirmed"}; outcome tick: {r["outcome"] if r["outcome"] is not None else "not confirmed"}\n')
        elif r['status'] in ('letter','meeting_turn','meeting_report') and isinstance(data,dict):
            if data.get('adviceTopic'):f.write('Model-assigned topic: '+data['adviceTopic']+'\n')
            f.write(str(data.get('text',''))+'\n')
        elif r['status']=='silent':f.write('Historical silent response (no advice text was generated).\n')
        else:f.write(f'No confirmed feedback. {r["error"] or ""}\n')
        f.write('\n'+('-'*72)+'\n\n')
print(f'Exported {len(records)} trace records to {out}')
