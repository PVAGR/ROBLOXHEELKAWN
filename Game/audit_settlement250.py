"""Read-only comparison of supplied settlement reports. No simulated outcomes."""
import json,sys,math,itertools
from pathlib import Path
FLOORS={'wide_floor':(8,.5,8),'grand_floor':(16,.5,16)}
def read(path):
    lines=Path(path).read_text(encoding='utf-8-sig').splitlines()
    return json.loads(next(x for x in lines if x.startswith('{')))
def floor_pairs(r):
    rows=[c for c in r['components'] if c['type'] in FLOORS]; out=[]
    for a,b in itertools.combinations(rows,2):
        sa,sb=FLOORS[a['type']],FLOORS[b['type']]
        if all(abs(a[k]-b[k]) < (sa[i]+sb[i])/2-.1 for i,k in enumerate('xyz')):
            out.append({'a':a['id'],'b':b['id'],'delta':[round(abs(a[k]-b[k]),4) for k in 'xyz']})
    return out
def summary(r):
    counts=r['counts']; return {'build':r['build'],'tick':r['tick'],'seed':r['seed'],'components':r['componentStats']['total'],'habitation':r['habitation'],'workshopUses':r['workshop']['uses'],'stockpile':r['stockpile'],'overlappingWideGrandFloorPairs':floor_pairs(r),'directProgressStalls':counts.get('directProgressStalls',0),'standingGeometryInvalidations':counts.get('standingSearchCancelled_geometry_changed',0),'modelDecisions':counts.get('genesisModelDecision',0),'shadowSummary':r.get('integration',{}).get('shadow'),'coverage':r.get('omissions',{}),'saveAvailable':r.get('save',{}).get('available')}
if __name__=='__main__':
    for p in sys.argv[1:]:print(json.dumps(summary(read(p)),indent=2))
