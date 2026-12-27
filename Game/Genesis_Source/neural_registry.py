"""Local, operator-controlled experimental byte-model registry. No automatic training,
chat routing, private archive access, or promotion to the general reasoning engine.
The server's status reader uses only the standard library. Offline commands use torch.
"""
import argparse
import hashlib
import json
import math
import os
import re
import tempfile
import time
import unicodedata
from pathlib import Path
from neural_development import canonical, digest, prepare, validate_corpus, read_bounded
from neural_train import CONFIG, windows

VERSION = 'heelkawn-neural-registry-v1'
SCOPE = 'Experimental byte continuation only; loss improvement is not general reasoning ability. Qwen and ordinary dialogue remain unchanged.'
NAMES = {'receipt.json', 'weights.safetensors', 'corpus.json', 'holdout.json', 'evaluation.json'}
LIMITS = {n: 5_000_000 for n in NAMES}
LIMITS.update({'receipt.json':100_000, 'evaluation.json':100_000, 'weights.safetensors':2_000_000})
MIN_TOKENS = 128
MARGIN = .05


def bounded_bytes(path, limit):
    if path.is_symlink() or not path.is_file(): raise ValueError('Expected a regular registry file')
    with path.open('rb') as f: b = f.read(limit+1)
    if len(b)>limit: raise ValueError('Registry file exceeds bound')
    return b


def source_key(value):
    return unicodedata.normalize('NFKC',value).strip().casefold()


def independent_holdout(corpus, records):
    validate_corpus(corpus)
    if not isinstance(records,list) or not records or any(not isinstance(r,dict) or r.get('split')!='eval' for r in records):
        raise ValueError('Independent evaluation records must be explicitly authorized eval records')
    original = [{k:v for k,v in r.items() if k!='sha256'} for r in corpus['records']]
    for field in ('source','group'):
        old = {source_key(r[field]) for r in original}
        if any(isinstance(r.get(field),str) and source_key(r[field]) in old for r in records):
            raise ValueError('Independent holdout overlaps original '+field)
    # Also detects normalized duplicate text, including duplicates within fresh records.
    combined = prepare(original+records)
    return combined['records'][len(original):]


def implementation():
    here = Path(__file__).resolve().parent
    return {name:digest((here/name).read_bytes()) for name in ('neural_registry.py','neural_train.py','neural_development.py')}


def evaluate(candidate, corpus, records):
    """Recompute original loss and compare fresh holdout to two baselines.
    Independent declarations cannot rule out paraphrase leakage or operator gaming.
    """
    import torch
    import torch.nn.functional as F
    from safetensors.torch import load
    from neural_train import build_model
    fresh = independent_holdout(corpus,records)
    candidate=Path(candidate)
    receipt=json.loads(bounded_bytes(candidate/'receipt.json',LIMITS['receipt.json']))
    wb=bounded_bytes(candidate/'weights.safetensors',LIMITS['weights.safetensors'])
    if receipt.get('format')!='heelkawn-neural-experiment-v1' or receipt.get('architecture')!=CONFIG or receipt.get('corpus_sha256')!=corpus['sha256'] or receipt.get('weights_sha256')!=digest(wb):
        raise ValueError('Training receipt, corpus, or weight mismatch')
    seed=receipt.get('seed')
    if type(seed) is not int or not 0<=seed<2**63: raise ValueError('Invalid training seed')
    torch.set_num_threads(1)
    # Keep explicit offline evaluation isolated from another caller's RNG state.
    with torch.random.fork_rng(devices=[]):
        torch.manual_seed(seed); initial=build_model(CONFIG).eval()
        initial_hash=digest(b''.join(v.detach().numpy().tobytes() for v in initial.state_dict().values()))
        if initial_hash!=receipt.get('initial_state_sha256'): raise ValueError('Initial state mismatch')
        model=build_model(CONFIG).eval()
        state=load(wb); template=model.state_dict()
        if set(state)!=set(template) or any(state[k].shape!=template[k].shape or state[k].dtype!=template[k].dtype or not torch.isfinite(state[k]).all() for k in template):
            raise ValueError('Invalid weight tensors')
        model.load_state_dict(state,strict=True)
    if receipt.get('parameters')!=sum(p.numel() for p in model.parameters()): raise ValueError('Parameter count mismatch')
    def loss(net, blocks):
        total=n=0
        with torch.no_grad():
            for b in blocks:
                total+=float(F.cross_entropy(net(torch.tensor(b[:-1]).unsqueeze(0))[0],torch.tensor(b[1:]),reduction='sum'))
                n+=len(b)-1
        result=total/n
        if not math.isfinite(result):raise ValueError('Nonfinite evaluation')
        return result,n
    orig=windows(corpus['records'],'eval',CONFIG['context'])[:256]
    old,n_old=loss(model,orig); before,_=loss(initial,orig)
    for key,value in [('after_cross_entropy',old),('reload_cross_entropy',old),('before_cross_entropy',before)]:
        reported=receipt.get(key)
        if type(reported) not in (int,float) or not math.isfinite(reported) or abs(value-reported)>1e-5:raise ValueError('Training loss replay mismatch: '+key)
    if receipt.get('eval_tokens')!=n_old:raise ValueError('Training token count mismatch')
    all_blocks=windows(fresh,'eval',CONFIG['context']); blocks=all_blocks[:256]
    score,n=loss(model,blocks); random_score,_=loss(initial,blocks)
    counts=[1]*256
    for r in corpus['records']:
        if r['split']=='train':
            for b in r['text'].encode('utf-8'):counts[b]+=1
    total=sum(counts)
    frequency=-sum(math.log(counts[b]/total) for block in blocks for b in block[1:])/n
    eligible=n>=MIN_TOKENS and score+MARGIN<=min(random_score,frequency) and old<before
    return {'format':VERSION,'implementation':implementation(),'corpus_sha256':corpus['sha256'],'holdout_sha256':digest(canonical(fresh)),'weights_sha256':digest(wb),'torch_version':str(torch.__version__),'parameters':receipt['parameters'],'eval_tokens':n,'eval_windows':len(blocks),'omitted_windows':len(all_blocks)-len(blocks),'candidate_loss':score,'untrained_loss':random_score,'frequency_loss':frequency,'original_loss':old,'original_initial_loss':before,'eligible':eligible,'scope':SCOPE}


def valid_id(value):
    if not isinstance(value,str) or not re.fullmatch('[0-9a-f]{64}',value):raise ValueError('Invalid candidate identifier')
    return value


def verify(root, identifier):
    identifier=valid_id(identifier); path=Path(root)/identifier
    if path.is_symlink() or not path.is_dir():raise ValueError('Candidate unavailable')
    manifest=json.loads(bounded_bytes(path/'manifest.json',100_000))
    if not isinstance(manifest,dict) or set(manifest)!=NAMES or digest(canonical(manifest))!=identifier:raise ValueError('Candidate manifest mismatch')
    for name in NAMES:
        if digest(bounded_bytes(path/name,LIMITS[name]))!=manifest[name]:raise ValueError('Candidate file mismatch: '+name)
    e=read_bounded(path/'evaluation.json',100_000)
    if e.get('format')!=VERSION or e.get('implementation')!=implementation() or e.get('weights_sha256')!=manifest['weights.safetensors'] or e.get('scope')!=SCOPE:
        raise ValueError('Evaluation implementation or weights changed')
    scores=[e.get(k) for k in ('candidate_loss','untrained_loss','frequency_loss','original_loss','original_initial_loss')]
    if any(type(v) not in (int,float) or not math.isfinite(v) or v<0 for v in scores) or type(e.get('eval_tokens')) is not int:raise ValueError('Invalid evaluation metrics')
    a,b,c,d,f=scores
    if e.get('eligible') is not (e['eval_tokens']>=MIN_TOKENS and a+MARGIN<=min(b,c) and d<f):raise ValueError('Evaluation eligibility mismatch')
    return e


def register(root,candidate,corpus,records):
    root=Path(root); root.mkdir(parents=True,exist_ok=True)
    fresh=independent_holdout(corpus,records)
    # Copy first, then evaluate that exact snapshot; avoid evaluating changed inputs.
    with tempfile.TemporaryDirectory(prefix='.register-',dir=root) as tmp:
        path=Path(tmp)/'candidate';path.mkdir()
        for n in ('receipt.json','weights.safetensors'):(path/n).write_bytes(bounded_bytes(Path(candidate)/n,LIMITS[n]))
        (path/'corpus.json').write_bytes(canonical(corpus));(path/'holdout.json').write_bytes(canonical(records))
        e=evaluate(path,corpus,records)
        assert e['holdout_sha256']==digest(canonical(fresh))
        (path/'evaluation.json').write_bytes(canonical(e))
        manifest={n:digest(bounded_bytes(path/n,LIMITS[n])) for n in sorted(NAMES)}
        identifier=digest(canonical(manifest));(path/'manifest.json').write_bytes(canonical(manifest))
        dest=root/identifier
        if dest.exists():verify(root,identifier)
        else:path.rename(dest)
    return {'id':identifier,'evaluation':verify(root,identifier)}


def active(root):
    path=Path(root)/'active.json'
    if not path.exists() and not path.is_symlink():return None
    selection=json.loads(bounded_bytes(path,100_000))
    if set(selection)!={'id','selected_at','scope'} or selection['scope']!=SCOPE:raise ValueError('Invalid selection record')
    e=verify(root,selection['id'])
    if not e['eligible']:raise ValueError('Selected candidate is not eligible')
    return {**selection,'evaluation':e}


def replay(root,identifier):
    expected=verify(root,identifier);path=Path(root)/identifier
    actual=evaluate(path,read_bounded(path/'corpus.json'),read_bounded(path/'holdout.json'))
    if expected!=actual:raise ValueError('Evaluation replay mismatch; register a fresh evaluation on this runtime')
    return actual


def select(root,identifier):
    root=Path(root);e=replay(root,identifier)
    if not e['eligible']:raise ValueError('Candidate did not meet experimental selection criteria')
    prior=active(root)
    if prior and prior['id']!=identifier:
        p=replay(root,prior['id'])
        if p['holdout_sha256']!=e['holdout_sha256'] or p['eval_tokens']!=e['eval_tokens'] or p['candidate_loss']<e['candidate_loss']:
            raise ValueError('Replacement must be no worse on the same evaluation; explicitly withdraw to change benchmark')
    selection={'id':identifier,'selected_at':time.time(),'scope':SCOPE}
    # Single-operator offline CLI; atomic pointer replacement, previous candidates retained.
    fd,tmp=tempfile.mkstemp(prefix='.active-',dir=root)
    try:
        with os.fdopen(fd,'wb') as f:f.write(canonical(selection));f.flush();os.fsync(f.fileno())
        os.replace(tmp,root/'active.json')
    finally:
        if os.path.exists(tmp):os.unlink(tmp)
    return active(root)


def withdraw(root):
    (Path(root)/'active.json').unlink(missing_ok=True)


def continuation(root,prompt,max_bytes=32):
    from neural_train import generate
    selected=active(root)
    if selected is None:raise ValueError('No selected experimental candidate')
    # Re-evaluation is intentionally offline, before explicit selection; integrity checked at use.
    output=generate(Path(root)/selected['id'],prompt,max_bytes)
    if output['weights_sha256']!=selected['evaluation']['weights_sha256']:raise ValueError('Selected weights changed')
    return {**output,'candidate':selected['id'],'scope':SCOPE}


def registry_status(root):
    try:
        current=active(root)
        return {'status':'selected' if current else 'unselected','selected':current,'scope':SCOPE,'general_reasoning_engine_changed':False}
    except (OSError,ValueError,TypeError,KeyError,AttributeError,OverflowError):
        return {'status':'integrity_error','selected':None,'scope':SCOPE,'general_reasoning_engine_changed':False}


def main():
    p=argparse.ArgumentParser(description=SCOPE);p.add_argument('--registry',required=True);sub=p.add_subparsers(dest='command',required=True)
    a=sub.add_parser('register');a.add_argument('candidate');a.add_argument('corpus');a.add_argument('holdout')
    for cmd in ('replay','select'):
        a=sub.add_parser(cmd);a.add_argument('id')
    sub.add_parser('status');sub.add_parser('withdraw')
    a=sub.add_parser('generate');a.add_argument('prompt');a.add_argument('--max-bytes',type=int,default=32)
    a=p.parse_args();root=a.registry
    if a.command=='register':out=register(root,a.candidate,read_bounded(a.corpus),read_bounded(a.holdout))
    elif a.command=='replay':out=replay(root,a.id)
    elif a.command=='select':out=select(root,a.id)
    elif a.command=='withdraw':withdraw(root);out=registry_status(root)
    elif a.command=='generate':out=continuation(root,a.prompt,a.max_bytes)
    else:out=registry_status(root)
    print(json.dumps(out,indent=2,ensure_ascii=False))

if __name__=='__main__':main()
