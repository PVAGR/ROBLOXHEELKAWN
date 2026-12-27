"""Immutable creator inheritance, offline ranked retrieval; no authority or truth promotion."""
import hashlib,json,math,re
from collections import Counter,defaultdict
from functools import lru_cache
from pathlib import Path
ROOT=Path(__file__).resolve().parent/'inheritance'/'records'
STOP=set('a an and are as at be but by can could did do does for from had has have how i in is it its me my of on or our please should tell than that the their them then there these they this to was we were what when where which who why will with would you your about explain according book creator manuscript inheritance'.split())
# Explicit, inspectable query expansion, not neural embeddings. Keep alternatives small.
CONCEPTS=(('third door','false binary','alternative path','false dilemma'),('grey door','gray door','moral ambiguity','uncertainty'),('purpose vs occupation','vocation','calling'),('cause and effect','consequence','causality'),('akashic lattice','shared memory','collective memory'),('asha and druj','truth and deception'),('semantic anchor chain','knowledge consolidation','conceptual continuity'))
def terms(s):return [x for x in re.findall(r'[^\W_]+',s.casefold()) if x not in STOP and len(x)>1]
def concept_ids(s):
    low=s.casefold()
    return {i for i,g in enumerate(CONCEPTS) if any(' ' in a and re.search(r'(?<!\w)'+re.escape(a)+r'(?!\w)',low) for a in g)}
def expanded(s):
    q=set(terms(s)); low=s.casefold()
    for group in CONCEPTS:
        if any(re.search(r'(?<!\w)'+re.escape(a)+r'(?!\w)',low) for a in group):
            q.update(terms(' '.join(group)))
    return q
class Corpus:
    def __init__(self,root=ROOT):
        self.root=Path(root)
        data=json.loads((self.root/'manuscript.json').read_text(encoding='utf-8'))
        source=self.root.parent/data['source']
        if hashlib.sha256(source.read_bytes()).hexdigest()!=data['source_sha256']:raise ValueError('Creator manuscript integrity mismatch')
        self.sha=data['source_sha256'];self.sections={s['id']:s['title'] for s in data['sections']};self.paragraphs=data['paragraphs'];self.byid={p['id']:p for p in self.paragraphs};self.register=json.loads((self.root/'influences.json').read_text(encoding='utf-8'))['entries'];self.website=json.loads((self.root/'website.json').read_text(encoding='utf-8'));self.dossiers=json.loads((self.root/'dossiers.json').read_text(encoding='utf-8'))
        self.docs=[];self.post=defaultdict(list)
        for i,p in enumerate(self.paragraphs):
            if p['section']=='front' or not p['text'].strip():continue
            c=Counter(terms(p['text'])); length=sum(c.values());self.docs.append((i,length))
            for t,n in c.items():self.post[t].append((i,n,length))
        self.avg=sum(n for i,n in self.docs)/max(1,len(self.docs))
    def relevant(self,q):
        low=q.casefold()
        return bool(re.search(r'\b(?:inheritance\s*:|this or that|my (?:book|manuscript|writings|intellectual influences)|creator[’\']?s (?:records|book|writings)|pva bazaar|pvabazaar\.org|third door|grey door|gray door|asha and druj)\b',low) or low.startswith('inheritance:') or self.influences(q) or self.research(q))
    def influences(self,q):
        low=' '.join(re.findall(r'[^\W_]+',q.casefold()))
        if re.search(r'\b(?:influence register|intellectual influences|all influences)\b',low):return self.register[:8]
        return [r for r in self.register if len(terms(r['original']))>=2 and len(r['original'])<=100 and ' '+(' '.join(re.findall(r'[^\W_]+',r['original'].casefold())))+' ' in ' '+low+' '][:5]
    def research(self,q):
        low=q.casefold()
        return [r for r in self.dossiers if any(re.search(r'(?<!\w)'+re.escape(a.casefold())+r'(?!\w)',low) for a in [r['name']]+r['aliases'])][:5]
    def search(self,q,limit=5):
        if not isinstance(q,str) or not 1<=len(q)<=12000:raise ValueError('Query must be 1 to 12000 characters')
        raw=set(terms(q));query=expanded(q);scores=defaultdict(float);n=len(self.docs)
        for t in query:
            postings=self.post.get(t,[]);idf=math.log(1+(n-len(postings)+.5)/(len(postings)+.5))
            for i,f,l in postings:scores[i]+=idf*(f*2.2)/(f+1.2*(.25+.75*l/max(1,self.avg)))*(1 if t in raw else .35)
        match=re.search(r'\bchapter\s+(\d{1,2})\b',q,re.I);section='chapter-'+match[1] if match else None
        if section:
            if section not in self.sections:return []
            for i,l in self.docs:
                if self.paragraphs[i]['section']==section:scores[i]+=3
        for i in scores:
            if raw and raw<=set(terms(self.sections[self.paragraphs[i]['section']])):scores[i]+=2
        ordered=sorted(scores,key=lambda i:(-scores[i],i));out=[]
        for i in ordered:
            p=self.paragraphs[i]
            if section and p['section']!=section:continue
            if any(abs(i-x['ordinal']+1)<=1 for x in out):continue
            out.append({'id':p['id'],'ordinal':p['ordinal'],'chapter':self.sections[p['section']],'text':p['text'][:950],'excerpt':len(p['text'])>950,'status':p['status']})
            if len(out)>=max(1,min(10,limit)):break
        return out
    def packet(self,q):
        if not self.relevant(q):return None
        website=self.website if re.search(r'pva\s*bazaar|pvabazaar|pura vida',q,re.I) else []
        influences=self.influences(q)
        dossiers=self.research(q)
        passages=self.search(q,4)
        return {'dossiers':dossiers,'register_scope':'Complete register is available in Creator records; dialogue returns only matching entries or a limited preview. Dossiers are initial source-based notes, proposed applications are hypotheses, not implemented guarantees.','source_sha256':self.sha,'passages':passages,'influences':influences,'website':website,'scope':'Selected author text and inquiry register, not verified facts. Search-indexed website summaries only. No whole-book comprehension or external research implied.'}
@lru_cache(maxsize=1)
def corpus():return Corpus()

def packet(q):
    # One cached read-only corpus per application process; no database mutation.
    return corpus().packet(q)
