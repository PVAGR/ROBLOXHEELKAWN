"""Optional offline engineering self-check; never opens a personal mind."""
import sys,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT/'tests'))
if __name__=='__main__':
    print('Foundation engineering self-check (controller and simulated model only).',flush=True)
    suite=unittest.defaultTestLoader.discover(str(ROOT/'tests'),pattern='test_foundation058.py')
    result=unittest.TextTestRunner(verbosity=2).run(suite)
    print('No native model inference, no personal database access, no certification.',flush=True)
    raise SystemExit(0 if result.wasSuccessful() else 1)
