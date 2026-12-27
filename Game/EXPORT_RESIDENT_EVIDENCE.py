"""Optional offline export of resident-only evidence, not personal databases."""
from pathlib import Path
import sqlite3,json
base=Path(__file__).resolve().parent;out=base/'RESIDENT_EVIDENCE.json'
records=[]
for p in sorted((base/'Resident_Minds').glob('*/*.sqlite3')):
    with sqlite3.connect(p.resolve().as_uri()+'?mode=ro',uri=True) as c:
        c.row_factory=sqlite3.Row
        item={'file':str(p.relative_to(base))}
        for name in ('resident_meta','traces','gut_decisions','gut_outcomes','inference_attempts'):
            if c.execute('SELECT 1 FROM sqlite_master WHERE type="table" AND name=?',(name,)).fetchone():item[name]=[dict(r) for r in c.execute('SELECT * FROM '+name)]
        records.append(item)
out.write_text(json.dumps(records,indent=2,ensure_ascii=False),encoding='utf-8');print(out)
