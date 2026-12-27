"""Run focused current checks; --portable includes the engine-mock world startup."""
import argparse,subprocess,sys
from pathlib import Path
root=Path(__file__).resolve().parent
p=argparse.ArgumentParser();p.add_argument('--portable',action='store_true');a=p.parse_args()
runs=[['launch_unified.py','--check'],['TEST_EVOLUTION_306.py'],['TEST_FIELD_305.py'],['TEST_BRIDGE_301.py'],['TEST_RECEIPTS_301.py'],['TEST_RECOVERY_304.py'],['TEST_LAUNCH_306.py']]
if a.portable:runs += [['Merge_FirstLight/Tests/portable.py'],['TEST_DIRECT_304.py']]
for r in runs:subprocess.run([sys.executable,'-Bu',*r],cwd=root,check=True)
