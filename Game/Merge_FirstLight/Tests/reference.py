"""Replay isolated bridge accounting fixtures and the HK275 report audit. No model services."""
import subprocess,sys
from pathlib import Path
d=Path(__file__).resolve().parents[1]/'History'
for name,folder,cmd in [('Ledger','HK285/Review/HK250E',['-m','unittest','test_stage2']),('Durable evidence','HK285',['-m','unittest','Review.HK256I.test_durable_evidence']),('Prior HK275 data only','HK275',['AUDIT_NATIVE.py'])]:
 print(name,flush=True)
 subprocess.run([sys.executable,'-B',*cmd],cwd=d/folder,check=True)
