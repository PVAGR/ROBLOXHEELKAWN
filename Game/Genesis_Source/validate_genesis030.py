"""Isolated paired collaboration milestone; never opens a personal database."""
import argparse,json,tempfile,secrets,copy
from pathlib import Path
from mind import Mind,LocalModel
from peer import pair_local,exchange
from lattice import digest
ROOT=Path(__file__).resolve().parent

def rejects(fn,*args):
    try:fn(*args)
    except ValueError:return True
    return False

def run(model,destination,backend=LocalModel):
    dest=Path(destination);r={'format':'heelkawn-native-validation-030','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Explicit local shared-key exchange; bounded reciprocal model critique; not truth verification, independent consciousness or unattended collaboration.','checks':[],'complete':False}
    def save():
        r['summary']={k:sum(c['status']==k for c in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(dest)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-030-') as d:
        try:
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:return r
            pa,pb,pc=[Path(d)/(s+'.db') for s in ('a','b','c')];a,b,c=[Mind(p,backend) for p in (pa,pb,pc)]
            for m in (a,b):m.choose_model(model)
            q='Fictional amber textile preservation workshop';a.add_message('human','PRIVATE A '+secrets.token_hex(12));b.add_message('human','PRIVATE B '+secrets.token_hex(12));x=a.judgment.record(q,'method '+secrets.token_hex(5),'Try a bounded trial','Fabric intact');y=b.judgment.record(q,'method '+secrets.token_hex(5),'Try a contrasting trial','Fabric intact');a.judgment.outcome(x['id'],'success','Synthetic report: fabric intact.');b.judgment.outcome(y['id'],'failure','Synthetic report: fabric torn.');pair=pair_local(a,b);a,b=Mind(pa,backend),Mind(pb,backend)
            check('Explicit pairing survives restart, separate identities and keys excluded from export',a.peer.peers()==[{'origin':pair['b']}] and b.peer.peers()==[{'origin':pair['a']}] and not c.peer.peers() and all('secret' not in json.dumps(m.export()) for m in (a,b)),pair)
            p=a.peer.seal(pair['b'],x['id']);fake=copy.deepcopy(p);fake['packet']['observation']='Forged report';fake['packet']['digest']=digest({k:v for k,v in fake['packet'].items() if k!='digest'});wrong=copy.deepcopy(p);wrong['recipient']=c.config('identity')
            check('Tampering with recomputed checksum, unsigned bypass and wrong recipient rejected',rejects(b.peer.receive,fake) and rejects(b.lattice.receive,p['packet']) and rejects(c.peer.receive,p) and rejects(c.peer.receive,wrong) and not b.lattice.records() and not c.lattice.records(),{'tamper':'recomputed checksum but unchanged MAC','recipient_bound':True})
            rr=exchange(a,b,x['id'],y['id']);r['round']=rr;save();ar,br=a.lattice.records(),b.lattice.records()
            check('One authorized reciprocal round shares selected records only, never private transcript',len(ar)==len(br)==1 and ar[0]['authenticated'] and br[0]['authenticated'] and ar[0]['origin']==pair['b'] and br[0]['origin']==pair['a'] and 'PRIVATE' not in json.dumps([ar,br,rr]) and len(a.judgment.records())==len(b.judgment.records())==1,{'a':ar,'b':br})
            check('Each live model authors a sourced critique with a limitation, alternative and test',rr['a_critique']['critique']['record_ref']=='lattice:'+str(ar[0]['id']) and rr['b_critique']['critique']['record_ref']=='lattice:'+str(br[0]['id']) and not a.lattice.packet(q) and not b.lattice.packet(q),{'a':rr['a_critique'],'b':rr['b_critique'],'scope':'Structural source attribution checked; qualitative critique quality requires review.'})
            a,b=Mind(pa,backend),Mind(pb,backend);dup=exchange(a,b,x['id'],y['id']);b.lattice.review(br[0]['id'],'useful','Synthetic attributed report, not independently verified.');packet=b.lattice.packet(q)
            check('Restart and replay preserve critiques; explicit recipient review unlocks only attributed data',dup['a_received']['duplicate'] and dup['b_received']['duplicate'] and dup['a_critique']==rr['a_critique'] and dup['b_critique']==rr['b_critique'] and len(packet)==1 and 'shared-key authentication' in packet[0]['scope'] and len(b.peer.evidence())==1 and b.peer.evidence()[0] in b.evolution.evidence(),{'packet':packet,'peer_evidence':b.peer.evidence()})
            a.judgment.outcome(x['id'],'withdrawn','Synthetic correction: entered in error.');new=a.peer.seal(pair['b'],x['id']);b.peer.receive(new);b=Mind(pb,backend)
            check('Signed withdrawal supersedes stale reports and removes critique from active evidence',not b.lattice.packet(q) and not b.peer.evidence() and len(b.peer.records())==1 and len(b.lattice.records())==2 and rejects(b.peer.receive,p),b.lattice.records())
        except Exception as e:
            diagnostics=[]
            for m in [locals().get('a'),locals().get('b')]:
                if m:diagnostics.extend(m.rows("SELECT * FROM events WHERE kind='peer_critique_invalid' ORDER BY id"))
            r['checks'].append({'name':'Genesis 030 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e),'diagnostics':diagnostics}})
    r['complete']=len(r['checks'])==7 and not any(c['status']=='ERROR' for c in r['checks']);save();return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
