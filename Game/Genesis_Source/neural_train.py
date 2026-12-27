"""Small from-scratch CPU causal Transformer. Explicit offline invocation only."""
import argparse, json, math, random, platform, sys
from pathlib import Path
from neural_development import prepare,validate_corpus,read_bounded,digest,canonical,SCOPE

CONFIG={'vocab_size':256,'context':32,'width':32,'heads':4,'layers':1}

def encode(text):return list(text.encode('utf-8'))
def decode(tokens):return bytes(tokens).decode('utf-8',errors='replace')

def windows(records,split,context):
    out=[]
    for r in records:
        if r['split']!=split:continue
        x=encode(r['text'])
        # Disjoint within each document. Never construct cross-document contexts.
        for i in range(0,len(x)-1,context):
            block=x[i:i+context+1]
            if len(block)>=2:out.append(block)
    if not out:raise ValueError('Empty split')
    return out

def build_model(cfg):
    import torch
    from torch import nn
    class Model(nn.Module):
        def __init__(self):
            super().__init__();self.tokens=nn.Embedding(256,cfg['width']);self.positions=nn.Embedding(cfg['context'],cfg['width'])
            self.blocks=nn.ModuleList(nn.TransformerEncoderLayer(cfg['width'],cfg['heads'],dim_feedforward=64,dropout=0,batch_first=True,norm_first=True) for _ in range(cfg['layers']))
            self.norm=nn.LayerNorm(cfg['width']);self.head=nn.Linear(cfg['width'],256)
        def forward(self,x):
            n=x.shape[1];h=self.tokens(x)+self.positions(torch.arange(n,device=x.device));mask=torch.triu(torch.ones(n,n,dtype=torch.bool,device=x.device),diagonal=1)
            for layer in self.blocks:h=layer(h,src_mask=mask)
            return self.head(self.norm(h))
    return Model()

def train(corpus,output,steps=80,seed=42):
    validate_corpus(corpus)
    if type(steps) is not int or not 1<=steps<=2000:raise ValueError('Invalid step budget')
    import torch
    from torch import nn
    from safetensors.torch import save_file,load_file
    output=Path(output); output.mkdir(parents=True,exist_ok=False)
    torch.set_num_threads(1); torch.manual_seed(seed); rng=random.Random(seed)
    cfg=CONFIG.copy()
    model=build_model(cfg); opt=torch.optim.AdamW(model.parameters(),lr=.003)
    tr=windows(corpus['records'],'train',cfg['context']); ev=windows(corpus['records'],'eval',cfg['context'])
    # Resource cap: deterministic sample of evaluation windows, disclosed in receipt.
    ev=ev[:256]
    def loss(block):
        x=torch.tensor(block[:-1]).unsqueeze(0);y=torch.tensor(block[1:]);return nn.functional.cross_entropy(model(x)[0],y,reduction='sum'),len(block)-1
    def evaluate():
        model.eval();total=n=0
        with torch.no_grad():
            for block in ev:
                l,k=loss(block);total+=l.item();n+=k
        return total/n,n
    before,n=evaluate(); initial=digest(b''.join(v.detach().numpy().tobytes() for v in model.state_dict().values()))
    model.train()
    for _ in range(steps):
        opt.zero_grad();l,k=loss(rng.choice(tr));(l/k).backward();torch.nn.utils.clip_grad_norm_(model.parameters(),1);opt.step()
    after,n=evaluate()
    weights=output/'weights.safetensors';save_file({k:v.detach().contiguous() for k,v in model.state_dict().items()},str(weights))
    # Test real reload, not just file existence.
    reloaded=build_model(cfg);reloaded.load_state_dict(load_file(str(weights)));model=reloaded;recheck,_=evaluate()
    if abs(recheck-after)>1e-7:raise RuntimeError('Reload evaluation mismatch')
    receipt={'format':'heelkawn-neural-experiment-v1','architecture':cfg,'parameters':sum(p.numel() for p in model.parameters()),'tokenizer':'UTF-8 bytes 0..255','seed':seed,'steps':steps,'train_windows':len(tr),'eval_windows':len(ev),'eval_tokens':n,'initial_state_sha256':initial,'corpus_sha256':corpus['sha256'],'weights_sha256':digest(weights.read_bytes()),'before_cross_entropy':before,'after_cross_entropy':after,'before_perplexity':math.exp(before),'after_perplexity':math.exp(after),'reload_cross_entropy':recheck,'torch_version':str(torch.__version__),'python_version':platform.python_version(),'scope':SCOPE,'promotion':'none'}
    (output/'receipt.json').write_bytes(canonical(receipt));return receipt

def generate(candidate,prompt,max_bytes=32):
    """Greedy byte continuation from a verified local candidate, not a chat model."""
    if not isinstance(prompt,str) or not 1<=len(prompt.encode('utf-8'))<=4096 or type(max_bytes) is not int or not 1<=max_bytes<=128:raise ValueError('Invalid generation budget')
    import torch
    from safetensors.torch import load_file
    candidate=Path(candidate);r=read_bounded(candidate/'receipt.json',100_000);weights=candidate/'weights.safetensors'
    if r.get('architecture')!=CONFIG or weights.stat().st_size>2_000_000 or digest(weights.read_bytes())!=r.get('weights_sha256'):raise ValueError('Candidate fingerprint or architecture mismatch')
    torch.set_num_threads(1);model=build_model(CONFIG);model.load_state_dict(load_file(str(weights)));model.eval();tokens=encode(prompt);out=[]
    with torch.no_grad():
        for _ in range(max_bytes):
            value=int(model(torch.tensor(tokens[-CONFIG['context']:]).unsqueeze(0))[0,-1].argmax());tokens.append(value);out.append(value)
    return {'continuation':decode(out),'byte_values':out,'weights_sha256':r['weights_sha256'],'scope':SCOPE}

def main():
    p=argparse.ArgumentParser(); sub=p.add_subparsers(dest='command',required=True)
    a=sub.add_parser('prepare');a.add_argument('records');a.add_argument('corpus')
    a=sub.add_parser('train');a.add_argument('corpus');a.add_argument('output');a.add_argument('--steps',type=int,default=80);a.add_argument('--seed',type=int,default=42)
    a=sub.add_parser('generate');a.add_argument('candidate');a.add_argument('prompt');a.add_argument('--max-bytes',type=int,default=32)
    a=p.parse_args()
    if a.command=='prepare':
        corpus=prepare(read_bounded(a.records));
        with Path(a.corpus).open('xb') as f:f.write(canonical(corpus))
        print(corpus['sha256'])
    elif a.command=='generate': print(json.dumps(generate(a.candidate,a.prompt,a.max_bytes),ensure_ascii=False,indent=2))
    else: print(json.dumps(train(read_bounded(a.corpus),a.output,a.steps,a.seed),indent=2))
if __name__=='__main__':main()
