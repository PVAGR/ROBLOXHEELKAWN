"""Read-only live exact receipt counts; not proof of physical task success."""
import sqlite3,json,sys
from pathlib import Path
p=(Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).parent/'Resident_Minds'/'Exact_Receipts_252.sqlite3').resolve()
if not p.is_file():raise SystemExit('No exact receipt ledger yet. Launch HK252 and allow a model request to finish.')
with sqlite3.connect(p.as_uri()+'?mode=ro',uri=True) as c:
 print(json.dumps({'path':str(p),'proposal_states':dict(c.execute('select state,count(*) from proposals group by state')),'event_counts':dict(c.execute('select json_extract(packet,\'$.kind\'),count(*) from events group by 1')),'prediction_grades':dict(c.execute('select coalesce(grade,\'not graded\'),count(*) from proposals group by grade'))},indent=2))
