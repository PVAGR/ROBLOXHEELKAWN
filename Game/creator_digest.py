"""Read-only text view of the last checkpoint. No model call or network access."""
from collections import Counter
from pathlib import Path
import json,os,tempfile

def digest(data,generation):
    council=data.get('riverCouncil') or {}
    ids=council.get('ids') or {}
    branches=data.get('settlements') or {}
    village={'founding':'The Fork'}
    for i in (1,2):
        key=ids.get(i,i)
        village[str(key)]=branches.get(key,{}).get('name',['Emberfell','Lapis Ford'][i-1])
    if (data.get('deepRoad') or {}).get('folk'):village['varkesh']='Hall of Salt'
    village['concord']='High Council'
    archive=data.get('creatorBoard') or {}
    rows=list(archive.get('rows',{}).values())
    out=['HEELKAWN   /   SALT ROADS   /   CREATOR MAIL','Generation %s   /   tick %s'%(generation,data.get('simTick')),
         'Private playtest notes. A letter is one resident’s interpretation. Check the supporting observations before making changes.',
         'Repeat counts group subjects. They do not establish that an issue is a bug.']
    for key,name in village.items():
        local=[r for r in rows if r.get('village','founding')==key]
        letters=[r for r in local if r.get('evidence',{}).get('meeting') or (r.get('adviceTopic')!='observation' and all(w in r.get('text','').lower() for w in ('evidence','proposal','test')))]
        out+=['','='*50,name.upper(),'%d retained reports   /   %d for review'%(len(local),len(letters))]
        if not letters:
            out+=['No development advice has arrived yet. Open All reports in the game for ordinary observations.']
            continue
        groups=Counter(r.get('adviceTopic','other') for r in letters)
        for topic,count in groups.most_common():
            subset=[r for r in letters if r.get('adviceTopic','other')==topic]
            out+=['',topic.upper()+'   /   %d letters from %d residents'%(count,len({r.get('authorId') for r in subset}))]
            for r in reversed(subset):
                evidence=r.get('evidence') or {}
                notice=evidence.get('councilNotice') or {}
                out+=['','%s   /   tick %s   /   report %s'%(r.get('author'),r.get('observedTick'),r.get('id')),
                      'Recorded activity   '+str(evidence.get('activity','unknown'))[:90]]
                if notice:out+=['Public notice   '+str(notice.get('notice',''))]
                if r.get('civicPreference'):out+=['Council preference   '+r['civicPreference']]
                out+=[str(r.get('text','')),'Source   '+str(r.get('model',''))+'   /   '+str(r.get('traceId','older report'))]
    return '\n'.join(out)+'\n'
def write_view(home,generation,raw):
    from local_checkpoint import decode_wire
    data=decode_wire(json.loads(raw)['wire'])
    text=digest(data,generation)
    path=Path(home)/'CREATOR_REPORTS.txt'
    with tempfile.NamedTemporaryFile(mode='w',encoding='utf-8',dir=home,delete=False) as tmp:tmp.write(text)
    try:os.replace(tmp.name,path)
    finally:Path(tmp.name).unlink(missing_ok=True)
    return path
if __name__=='__main__':
    from local_checkpoint import Store
    home=Path(__file__).parent/'My_World'
    g,t,_,_,raw=Store(home/'world.sqlite3').load()
    if not g:raise SystemExit('No confirmed save yet.')
    print(write_view(home,g,raw))
