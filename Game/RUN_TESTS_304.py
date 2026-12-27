"""Developer checks on disposable worlds. No Studio, live model or downloads required."""
import argparse,subprocess,sys,os
from pathlib import Path
root=Path(__file__).resolve().parent
def main():
 p=argparse.ArgumentParser()
 p.add_argument('--qualify',action='store_true',help='Include gameplay checks requiring the Lua 5.4 shared library')
 args=p.parse_args()
 runs=[['launch_unified.py','--check'],['TEST_RECOVERY_304.py'],['TEST_BRIDGE_301.py'],['TEST_LAUNCH_304.py'],['TEST_FRESH_304.py'],['TEST_RECEIPTS_301.py']]
 if args.qualify:
  runs+=[[x+'.py'] for x in ['Merge_FirstLight/Tests/portable','TEST_DIRECT_304','TEST_MINDS_304','TEST_CONCLAVE_301','TEST_KIN_301','TEST_LIFE_301','TEST_AUTONOMY_304']]
 env={k:v for k,v in os.environ.items() if k!='HK_SOAK_301'}
 for a in runs:
  print('Testing',a[0],flush=True)
  subprocess.run([sys.executable,'-Bu',*a],cwd=root,check=True,env=env)
 print('PASS',len(runs),'checks. Studio and live Ollama require separate testing.')
if __name__=='__main__':main()
