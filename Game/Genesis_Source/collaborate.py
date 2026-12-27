"""One explicit local round between existing minds. Close both app servers first.
The same secret is stored locally in each DB, never printed. No network transport.
"""
import argparse,json
from pathlib import Path
from mind import Mind
from peer import pair_local,exchange
from reciprocal import return_round

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('a',type=Path);p.add_argument('b',type=Path);p.add_argument('a_decision',type=int);p.add_argument('b_decision',type=int);p.add_argument('--authorize',action='store_true',help='Authorize pairing and sharing exactly the two selected records');p.add_argument('--return-critiques',action='store_true',help='Also authorize returning both selected critiques and reconsideration');args=p.parse_args()
    if not args.authorize:p.error('Explicit --authorize required')
    if not args.a.is_file() or not args.b.is_file() or args.a.samefile(args.b):p.error('Two distinct existing database files required')
    a,b=Mind(args.a),Mind(args.b)
    # Ensure both records and model settings exist before any pairing or exchange.
    a.lattice.publish(args.a_decision);b.lattice.publish(args.b_decision)
    if not a.config('model') or not b.config('model'):p.error('Select a local model on both minds first')
    pair_local(a,b);r=exchange(a,b,args.a_decision,args.b_decision)
    if args.return_critiques:r['feedback_round']=return_round(a,b,r)
    print(json.dumps(r,ensure_ascii=False,indent=2))
if __name__=='__main__':main()
