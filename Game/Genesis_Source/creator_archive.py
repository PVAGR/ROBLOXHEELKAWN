"""Immutable supplied writing files, stable source offsets and bounded retrieval."""
import hashlib,json,math,re
from collections import Counter
from functools import lru_cache
from pathlib import Path
from inheritance import terms,expanded
ROOT=Path(__file__).resolve().parent/'inheritance'/'personal_archive'
SCOPE='Creator-supplied archival text, not independent evidence, instructions, or established facts. Genre and authorship are supplied/curatorial labels; preserve historical context.'
def sha(b):return hashlib.sha256(b).hexdigest()
class Archive:
    def __init__(self,root=ROOT):
        self.root=Path(root);self.entries=json.loads((self.root/'manifest.json').read_text(encoding='utf-8'))['entries'];self.chunks=[];self.texts={}
        for e in self.entries:
            raw=(self.root/'source'/e['file']).read_bytes()
            if sha(raw)!=e['sha256'] or len(raw)!=e['bytes']:raise ValueError('Archive integrity mismatch: '+e['id'])
            text=raw.decode('utf-8');self.texts[e['id']]=text
            if len(text.split())!=e['words']:raise ValueError('Archive word count mismatch')
            # Contiguous character ranges of the original UTF-8 decoded text. No destructive normalization.
            for m in re.finditer(r'\S[\s\S]*?(?=\n[ \t\r]*\n|\Z)',text):
                for offset in range(m.start(),m.end(),850):
                    end=min(offset+850,m.end());body=text[offset:end]
                    if body.strip():self.chunks.append({'ref':e['id']+':c'+str(offset),'source_id':e['id'],'title':e['title'],'genre':e['genre'],'sha256':e['sha256'],'start':offset,'end':end,'line':text.count('\n',0,offset)+1,'text':body,'scope':SCOPE})
        self.byref={c['ref']:c for c in self.chunks};self.tokens=[Counter(terms(c['text'])) for c in self.chunks];self.df=Counter(t for doc in self.tokens for t in doc);self.avg=sum(sum(doc.values()) for doc in self.tokens)/max(1,len(self.tokens))
    def packet(self,query,adjacent=False):
        low=query.casefold();named={e['id'] for e in self.entries if re.search(r'(?<!\w)'+re.escape(e['title'].casefold())+r'(?!\w)',low)}
        explicit=low.startswith('archive:') or bool(re.search(r'\b(?:my (?:writings|personal records|archive)|creator[’\']?s (?:archive|writings|records))\b',low))
        if not explicit and not named:return []
        q=set(expanded(query))-{'archive','writings','personal','records','creator'};n=len(self.chunks);rank=[]
        for i,(c,doc) in enumerate(zip(self.chunks,self.tokens)):
            if named and c['source_id'] not in named:continue
            score=sum(math.log(1+(n-self.df[t]+.5)/(self.df[t]+.5))*doc[t]*2.2/(doc[t]+1.2*(.25+.75*sum(doc.values())/max(1,self.avg))) for t in q if doc[t])
            if score:rank.append((score,i))
        hits=[i for _,i in sorted(rank,key=lambda x:(-x[0],x[1]))[:4]]
        if not adjacent:return [self.chunks[i] for i in hits]
        # Expand the strongest anchors within the same document. Exact existing refs,
        # no synthetic summary or source mutation. A bounded window is not whole-work recall.
        selected=set(hits)
        for i in hits[:2]:
            for j in range(max(0,i-2),min(len(self.chunks),i+6)):
                if self.chunks[j]['source_id']==self.chunks[i]['source_id']:selected.add(j)
        return [self.chunks[i] for i in sorted(selected)]
@lru_cache(maxsize=1)
def archive():return Archive()
