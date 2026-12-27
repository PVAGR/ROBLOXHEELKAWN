"""Explicit source manifest; copy exact files supplied by the Creator. Not a web crawl."""
import json,sys,shutil
from pathlib import Path
from creator_archive import ROOT,sha,Archive
TITLES=[('Master Integration','archive index'),('The Man from Taured - Part 1','fiction'),('The Man from Taured - Part 2','fiction'),('The Nature of God and Consciousness','spiritual reflection / dialogue'),('Religious Texts Manipulation','religious commentary'),('Spiritual Core: Asha vs Druj','philosophy'),('The Dharmic Quest','spiritual philosophy'),('The Distributed Flame','spiritual doctrine'),('The Unsettled Soul & Demiurge','philosophy and governance proposal'),('The Bioharmonic Suit','speculative engineering'),('Vimana Technology','speculative engineering'),('Essays & Reflections','personal essays'),('PVA Bazaar Business Model','business proposal'),('Simulation, Reality & Consciousness','metaphysical speculation'),("The Hermit's Journey",'autobiographical reflection'),('Ziggurat Hub Architecture','conceptual architecture')]
def build(source):
    (ROOT/'source').mkdir(parents=True,exist_ok=True);entries=[]
    for i,(title,genre) in enumerate(TITLES,1):
        name='Pasted text.txt' if i==1 else 'Pasted markdown (4).md' if i==4 else f'Pasted text ({i}).txt';raw=(source/name).read_bytes();text=raw.decode('utf-8');h=sha(raw);file=f'{i:02d}-{h[:16]}'+Path(name).suffix
        (ROOT/'source'/file).write_bytes(raw);entries.append({'id':f'writing-{i:02d}-{h[:16]}','title':title,'genre':genre,'original_filename':name,'file':file,'sha256':h,'bytes':len(raw),'words':len(text.split()),'source_scope':'Exact supplied file; completeness of any earlier original or website not established.'})
    (ROOT/'manifest.json').write_text(json.dumps({'entries':entries,'source_count':len(entries),'bytes':sum(e['bytes'] for e in entries),'words':sum(e['words'] for e in entries)},ensure_ascii=False,indent=2)+'\n',encoding='utf-8');a=Archive();data=json.dumps([dict(e,text=a.texts[e['id']]) for e in entries],ensure_ascii=False).replace('<','\\u003c').replace('>','\\u003e').replace('&','\\u0026');template=(ROOT/'template.html').read_text(encoding='utf-8');(ROOT/'index.html').write_text(template.replace('@@DATA@@',data),encoding='utf-8');print(len(entries),sum(e['words'] for e in entries),len(a.chunks))
if __name__=='__main__':build(Path(sys.argv[1]))
