"""Validate Art of Living references, milestone coverage and chapter totals."""
import argparse
import re
from pathlib import Path

docs = Path(__file__).resolve().parents[1] / "docs"
plan = docs / "ART_OF_LIVING.md"
text = plan.read_text(encoding="utf8")
links = set(re.findall(r"^- \[[ x]\] ([A-Z]\d{2}) ", (docs / "ROADMAP.md").read_text(encoding="utf8"), re.M))
rows = re.findall(r"^- \[([ x])\] ([A-Z]{3}\d{2}) (.+) \(([A-Z0-9 ]+)\)$", text, re.M)
ids = {key for _, key, _, _ in rows}
groups = ["SUR", "MIN", "CIV", "MEM", "DIS"]
required = {f"{g}{i:02d}" for g in groups for i in range(1, 11)}
if not required <= ids or len(rows) != len(ids) or len(rows) != len(re.findall(r"^- \[", text, re.M)):
    raise SystemExit("Missing, malformed or duplicated checklist row")
for _, key, _, refs in rows:
    if key[:3] not in groups or not set(refs.split()) <= links:
        raise SystemExit(f"Check chapter and roadmap links for {key}")
done = {key for mark, key, _, _ in rows if mark == "x"}
gates = re.findall(r"^\| (\d+) \| [^|]+ \| ([A-Z0-9 ]+) \|$", text, re.M)
if [int(i) for i, _ in gates] != list(range(1, 11)):
    raise SystemExit("Expected ten ordered village milestones")
pending = []
for i, keys in gates:
    if not set(keys.split()) <= ids:
        raise SystemExit(f"Unknown village checklist ID at milestone {i}")
    missing = [k for k in keys.split() if k not in done]
    if missing:
        pending.append(f"Milestone {i} still needs " + ", ".join(missing))
parts = [f"{g} {sum(k.startswith(g) for k in done)}/{sum(k.startswith(g) for k in ids)}" for g in groups]
summary = f"**{len(done)} of {len(ids)} outcomes verified** · {10-len(pending)} of 10 village milestones complete\n\n"
summary += " · ".join(parts) + "\n\n"
summary += pending[0] if pending else "Village milestones complete. Review any remaining chapter rows."
a, b = "<!-- progress -->", "<!-- /progress -->"
if text.count(a) != 1 or text.count(b) != 1 or text.index(a) > text.index(b):
    raise SystemExit("Invalid progress markers")
updated = text.split(a)[0] + a + "\n" + summary + "\n" + b + text.split(b)[1]
parser = argparse.ArgumentParser()
parser.add_argument("--update", action="store_true")
if parser.parse_args().update:
    plan.write_bytes(updated.encode("utf8"))
elif updated != text:
    raise SystemExit("Run python Game/check_living_plan.py --update")
print(summary.replace("·", "|"))
