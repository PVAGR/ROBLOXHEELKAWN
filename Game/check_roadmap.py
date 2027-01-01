"""Validate the repository checklist and derive its totals."""
import re
import sys
from pathlib import Path

path = Path(__file__).resolve().parents[1] / "docs/ROADMAP.md"
source = path.read_text(encoding="utf8")
rows = re.findall(r"^- \[([ x])\] ([A-Z]\d{2}) (.+)$", source, re.M)
ids = [row[1] for row in rows]
if not rows or len(set(ids)) != len(rows) or len(rows) != len(re.findall(r"^- \[[^\]]?\] ", source, re.M)):
    raise SystemExit("Missing, duplicate or malformed work item")
todo = [key for state, key, _ in rows if state == " "]
summary = f"**{len(rows)} deliverables - {len(rows)-len(todo)} complete - {len(todo)} open**"
if todo:
    summary += f" - Next up **{todo[0]}**"
updated = re.sub(r"<!-- tally -->.*?<!-- /tally -->", "<!-- tally -->\n"+summary+"\n<!-- /tally -->", source, flags=re.S)
if source.count("<!-- tally -->") != 1 or source.count("<!-- /tally -->") != 1:
    raise SystemExit("Missing or duplicate summary block")
if "--update" in sys.argv:
    path.write_text(updated, encoding="utf8")
elif source != updated:
    raise SystemExit("Totals out of date. Run with --update")
print(summary)
