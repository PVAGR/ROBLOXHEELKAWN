"""Read only the selected installation's checkpoint and resident receipts. Never issue an inference."""
from pathlib import Path
import argparse,contextlib,hashlib,json,os,re,sqlite3,sys,time,urllib.request
import local_checkpoint as cp
from model_bridge import fingerprint,data_root_id,hall_name
MODEL='qwen3.5:9b'
ROOT=Path(__file__).resolve().parent

@contextlib.contextmanager
def read_db(path):
    with contextlib.closing(sqlite3.connect(path.resolve().as_uri()+'?mode=ro',uri=True,timeout=4)) as c:
        c.execute('PRAGMA query_only=ON')
        c.row_factory=sqlite3.Row
        c.execute('BEGIN')
        yield c

def require(cond,why):
    if not cond:raise ValueError(why)

def health(minds,port=8766):
    try:
        live=Path(minds)/"HK325_live_bridge.json"
        if live.is_file():
            candidate=json.loads(live.read_text(encoding="utf-8"))["port"]
            if type(candidate) is int and 1024<=candidate<=65535:port=candidate
        with urllib.request.build_opener(urllib.request.ProxyHandler({})).open(f'http://127.0.0.1:{port}/health',timeout=2) as req:
            h=json.load(req)
        require(h['dataRootId']==data_root_id(minds),'bridge belongs to another installation')
        t=h.get('inferenceTelemetry',{})
        require(h['ready'] and h['model']==MODEL and h.get('digest') and not t.get('uncertainHold'),'bridge unready or held')
        print('READY  ',h['model'],'| GPU layers',t.get('configuredGpuLayers'),'| busy',h.get('busy'),'| last error',h.get('lastError') or 'none')
        job=t.get('lastJob') or {}
        if job:
            age=max(0,round(time.time()-job.get('endedUtcEpoch',time.time())))
            print('LATEST  ',job.get('kind'),'| actor',job.get('actor'),'| tick',job.get('tick'),'|',age,'seconds ago','|','failed' if job.get('unavailable') else 'answered')
        if h.get('lastError') or job.get('unavailable'):return False
        return t.get("successfulRun") if "successfulRun" in t else "older"
    except Exception as e:
        print('OFFLINE or unmatched bridge |',e)
        return False

def checkpoint(root):
    path=root/'My_World'/'world.sqlite3'
    require(path.is_file(),'No local database in '+str(root))
    with read_db(path) as c:
        require(c.execute('PRAGMA quick_check').fetchone()[0]=='ok','SQLite quick_check failed')
        rows=c.execute('SELECT generation,tick,world,digest,raw FROM checkpoints ORDER BY generation').fetchall()
    require(0<len(rows)<=2,'Expected a committed checkpoint. Press Save and wait for confirmation.')
    previous=None
    for row in rows:
        gen,tick,world,digest,raw=row
        t,w,scope=cp.inspect_details(raw)
        require(hashlib.sha256(raw).hexdigest()==digest and (t,w)==(tick,world),'Checkpoint digest or scope mismatch')
        if previous:
            require(gen==previous[0]+1,'Generation gap')
            cp.validate_successor(previous[1],scope)
        elif gen==1:cp.validate_successor(None,scope)
        else:require(len(rows)==2,'Earlier generation missing')
        previous=gen,scope
    data=cp.decode_wire(cp.strict_json(raw.decode())['wire'])
    require(bool(data.get('accounts')),'No saved player')
    for account in data['accounts'].values():
        require(all(isinstance(account.get(k),dict) for k in ('inventory','heritage','position','skills','needs')),'Player record missing equipment, pose or progression')
    return gen,tick,world,data

def audit(root,previous=None,report=None):
    minds=root/'Resident_Minds'
    online=health(minds)
    gen,tick,world,d=checkpoint(root)
    scope=d['hostLineage'];run=scope['run'];start=scope.get('restoredTick',-1)
    if online=='older':print('HK293 bridge lacks a session tag. Decisions below refer to the saved run only.')
    elif online!=run:
        print('PENDING  live bridge has not confirmed a response in this saved run.')
        online=False
    else:print("QWEN   confirmed response for this saved run")
    require(re.fullmatch('[a-f0-9]{32}',run),'Invalid run ID')
    print('SAVED   generation',gen,'| tick',tick,'| run',run[:10],'| accounts',len(d['accounts']),'| residents',len(d['people']),'| pieces',len(d['construction']['components']))
    print('        SQLite, checkpoint digest, typed checksum and retained history verified.')
    if previous:
        require(world==previous[0] and gen>=previous[1] and tick>=previous[2],'World changed or save moved backwards')
        if run!=previous[3]:print('REOPEN  ', 'direct parent confirmed' if scope.get('parentRun')==previous[3] else 'different run, direct return unconfirmed')
        elif gen>previous[1]:print('ADVANCED  new generation committed')
        else:print('WAIT    no newer commit in this sample')
    council=d.get('riverCouncil',{})
    require(len(council.get('edges',{}))==3,'Three Fires has not yet saved all three council pairs')
    ids=council['ids'];branches=d['settlements']
    names={'founding':'The Fork'}
    owner={}
    for k in (1,2):
        sid=ids[k];town=branches[sid];names[str(sid)]=town['name']
        for name in town['members'].values():owner[name]=str(sid)
    # A proposal counts only if the installed backend stored a successful inference attempt.
    exact={}
    receipts=minds/'Exact_Receipts_252.sqlite3'
    if receipts.is_file():
        with read_db(receipts) as c:
            for row in c.execute('SELECT id,packet,entered FROM proposals WHERE entered IS NOT NULL AND entered<=?',(tick,)):
                s=json.loads(row['packet'])['scope']
                if s['run']==run and s['world']==run:exact[row['id']]=s['actor']
    results={k:dict(residents=0,votes=0,qBallots=0,proposals=0,applied=0,letters=0,delivered=0,advice=0,errors=0) for k in names}
    for e in council['edges'].values():
        for side,field in [('a','left'),('b','right')]:
            key=list(names)[e[side]-1]
            if start<e.get('last',-1)<=tick and e.get(field):
                results[key]['votes']+=1
                results[key]['qBallots']+=e[field].count(' [Q]')
        print('COUNCIL ',list(names.values())[e['a']-1],'+',list(names.values())[e['b']-1],e['status'],'| tick',e.get('last','pending'))
    board=d['creatorBoard'].get('rows',{})
    folk=d.get('deepRoad',{}).get('folk',{})
    hall={}
    if d.get('deepRoad',{}).get('version') in (2,3):
        require(len(folk)>=4 and all(folk[i]['name']==hall_name(i) for i in range(1,len(folk)+1)),'Incomplete Hall roster')
        if d['deepRoad']['version']==3:
            ward=d['deepRoad']['ward']
            lots=ward['lots']
            require(ward['expected']==sum(1 for q in lots.values() if q.get('due') is not None),'Invalid ward')
            for i,x in folk.items():
                j=x.get('partner')
                if j:require(j!=i and x['adult'] and folk[j]['partner']==i and not set(x['line']).intersection(folk[j]['line']) and folk[j]['name'] not in x['line'] and x['name'] not in folk[j]['line'],'Invalid family')
                if i>4:require(len(x['parents'])==2 and all(i in folk[k]['children'].values() for k in x['parents'].values()) and lots[x['home']]['child']==i,'Broken parent or home link')
            print('WARD',len(folk),'residents |',len(folk)-4,'births |',sum(q['stage']==3 for q in lots.values()),'buildings |',sum('since' in h for h in ward['customs'].values()),'traditions')
        for x in folk.values():
            require(x.get('identityKey')=='varkesh:'+x['name'] and len(x.get('contacts',{}))==3 and isinstance(x.get('memory'),dict),'Invalid Hall memory')
            hall[x['identityKey']]=dict(proposals=0,applied=0,letters=0,delivered=0,advice=0,errors=0)
    individuals={};entries=set();mail=set()
    learners={};samples=0;mentored=0
    forums={row.get('village') for row in board.values() if row.get('attendance') and row.get('evidence',{}).get('meeting')}
    for p in list(d['people'].values())+list(folk.values()):
        actor=p.get('identityKey')
        if not actor:continue
        k='varkesh' if actor in hall else owner.get(p['name'],'founding')
        r=hall[actor] if actor in hall else results.get(k)
        if r is None:continue
        if actor not in hall:r['residents']+=1
        if p.get('alive',True) and not p.get('isPlayer',False):individuals[actor]=False
        trials=p.get('spark',{}).get('genesis',{}).get('torres',{})
        if trials and actor in individuals:
            require(trials.get('owner')==actor,'Resident memory owner mismatch')
            count=trials.get('results',0);tutored=trials.get('mentored',0)
            require(type(count) is int and type(tutored) is int and 0<=tutored<=count<=trials.get('entered',0),'Invalid resident trial count')
            require(0<=trials.get('won',0)<=count and 0<=trials.get('teacherSuccess',0)<=tutored,'Invalid resident success count')
            if count>0:learners[actor]=count
            samples+=count;mentored+=tutored
        path=minds/run/(fingerprint(actor)+'.sqlite3')
        if not path.is_file():continue
        with read_db(path) as c:
            meta=c.execute('SELECT identity,session FROM resident_meta LIMIT 1').fetchone()
            require(meta and tuple(meta)==(actor,run),'Resident evidence has inconsistent identity or session')
            for a in c.execute("""SELECT t.id,t.kind,t.tick,t.status,t.raw,t.applied,t.digest,
                EXISTS(SELECT 1 FROM inference_attempts i WHERE i.trace=t.id AND i.error IS NULL AND length(i.raw)>0) AS inferred
                FROM traces t WHERE t.model=? AND t.tick<=?""",(MODEL,tick)):
                if a['status']=='failed':r['errors']+=1
                if not a['inferred'] or not a['raw']:continue
                if actor in individuals and a['status'] in ('proposed','letter','meeting_report','silent'):individuals[actor]=True
                if a['kind']=='action' and a['status']=='proposed':
                    r['proposals']+=1
                    if exact.get(a['id'])==actor:entries.add(actor)
                    if exact.get(a['id'])==actor or (actor not in hall and a['applied'] is not None and a['tick']<=a['applied']<=tick):r['applied']+=1
                if a['kind']=='letter' and a['status'] in ('letter','meeting_report'):
                    r['letters']+=1
                    for letter in board.values():
                        if letter.get('traceId')!=a['id'] or letter.get('authorId')!=actor or letter.get('village','founding')!=k:continue
                        if letter.get('model')!=MODEL or letter.get('contextDigest')!=a['digest'] or letter.get('observedTick')!=a['tick']:continue
                        if letter['text']!=json.loads(a['raw']).get('text'):continue
                        r['delivered']+=1;mail.add(actor)
                        if letter.get('adviceTopic') not in ('observation',None,'unclassified'):r['advice']+=1
                        break
    pending=[actor for actor,answered in individuals.items() if not answered]
    print('PERSONAL',sum(individuals.values()),'/',len(individuals),'living residents have a recorded model reply in this save')
    if pending:print('WAITING ',', '.join(pending))
    complete=not pending
    for k,name in names.items():
        r=results[k]
        ok=all(r[f]>0 for f in ('residents','votes','applied','delivered'))
        complete=complete and ok
        print('PROVEN  ' if ok else 'PENDING ',name,'|',' '.join(f'{f}={n}' for f,n in r.items()))
    if hall:
        hallOK=True
        for p in folk.values():
            r=hall[p['identityKey']]
            ok=r['applied']>0 and r['delivered']>0
            hallOK=hallOK and ok
            print('PROVEN  ' if ok else 'PENDING ',p['name'],'|',p['mode'],'| memories',len(p['memory']),'|',' '.join(f'{f}={n}' for f,n in r.items()))
        complete=complete and hallOK
        print('HALL VERIFIED  all current residents entered a model action and delivered a letter.' if hallOK else 'HALL   optional Qwen individual records incomplete. A council has one signing chair.')
    if 'deepRoad' in d:
        for aid,acc in d['accounts'].items():
            trade=acc.get('deepTrade',{})
            people={1:'Dhorai',2:'Nimari',3:'Sylven',4:'Varkesh'}
            print('PLAYER   ',people.get(acc.get('ancestry'),'Unchosen'),'| silver',trade.get('silver',0),'| hull stage',trade.get('stock',0),'| skiffs sold',trade.get('sales',0))
        state=d['deepRoad'];print('DEEP ROAD  food',state['food'],'| trust',state['trust'],'| patrol',state['mode'])
    print('All monitored communities have saved evidence.' if complete else 'External Qwen evidence incomplete. Resident records are reported separately.')
    print('Counts cover the latest saved run through its saved tick. Bridge health is live. A saved run can precede the current session.')
    print("RESIDENT",len(learners),"with outcomes,",samples,"results,",len(forums),"forums with signed reports")
    if complete and online==run:
        print('VERIFIED  live Qwen session matches all saved community checks. Check qBallots for model-backed votes.')
    else:
        print('PENDING   live Qwen and all communities have not yet been verified together.')
    if report is not None:
        report.update(learners=len(learners),samples=samples,tutorSamples=mentored,forums=len(forums))
        missing=sorted(set(individuals)-entries)
        report.update(generation=gen,tick=tick,run=run,online=online==run,total=len(individuals),entered=len(individuals)-len(missing),letters=len(set(individuals)&mail),missing=', '.join(missing[:3])[:85])
    return (world,gen,tick,run),complete and online==run

def main():
    arg=argparse.ArgumentParser()
    arg.add_argument('folder',nargs='?',type=Path,default=ROOT)
    arg.add_argument('--watch',action='store_true')
    args=arg.parse_args()
    root=args.folder.resolve()
    if (root/'Game').is_dir():root=root/'Game'
    prev=None
    while True:
        try:
            print('\n',time.strftime('%H:%M:%S'),root,flush=True)
            prev,ok=audit(root,prev)
            if not args.watch:return 0 if ok else 2
        except Exception as e:
            print('UNVERIFIED |',e)
            if not args.watch:return 1
        time.sleep(20)
if __name__=='__main__':
    try:sys.exit(main())
    except KeyboardInterrupt:print('Stopped monitoring.')
