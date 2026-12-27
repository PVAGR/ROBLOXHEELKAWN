"""Read the actual local checkpoint and submitted model prompts. Never starts an inference."""
from VERIFY_WORLD import checkpoint,read_db,require,MODEL
from model_bridge import fingerprint,parse_motion,parse_report,discussion,check_text
import json,re,sqlite3

def series(v):
    if isinstance(v,list):return v
    return [v[k] for k in range(1,len(v)+1)]

def verify_trace(minds,session,meeting,who,prior,evidence,phase):
    trace=evidence.get('traceId')
    require(isinstance(trace,str) and re.fullmatch('[0-9a-f]{32}',trace),'Missing reply ID')
    path=minds/session/(fingerprint(who['identity'])+'.sqlite3')
    require(path.is_file(),'Missing resident ledger')
    with read_db(path) as c:
        s=c.execute('SELECT * FROM traces WHERE id=?',(trace,)).fetchone()
        require(s and s['kind']=='letter' and s['status']=='meeting_'+phase and s['model']==MODEL,'No matching Qwen turn')
        require(s['digest']==evidence['contextDigest'],'Context mismatch')
        packet=json.loads(s['packet'])
        require(fingerprint(packet)==s['digest'],'Stored observation changed')
        obs=packet['observation']
        require(obs['worldSession']==session and obs['identity']==who['identity'] and obs['name']==who['name'],'Wrong resident or session')
        require(obs['tick']==s['tick'] and s['tick']<=evidence.get('tick',evidence.get('observedTick',-1)),'Wrong turn tick')
        m=obs['meeting']
        require(m['id']==meeting['id'] and m['phase']==phase and m['componentId']==meeting['componentId'] and m['participants']==meeting['participants'],'Different council')
        require(m['turns']==prior,'Different sequence of prior replies')
        attempt=c.execute('SELECT request,raw FROM inference_attempts WHERE trace=? AND error IS NULL ORDER BY attempt DESC LIMIT 1',(trace,)).fetchone()
        require(attempt and attempt['raw'],'No completed inference attempt')
        request=json.loads(attempt['request'])
        sent=json.loads(request['messages'][-1]['content'])['observation']
        require(sent['meeting']==m and sent['identity']==who['identity'] and request['model']==MODEL,'Sent prompt differs')
        raw=json.loads(s['raw'])
        if discussion(m):
            reply=parse_motion(attempt['raw'],m)
            require(reply['quote']==evidence.get('quote') and reply['priority']==evidence.get('priority'),'Changed citation or decision')
        else:reply=parse_report(attempt['raw'],True)
        require(reply==raw and reply['text']==evidence['text'],'Changed testimony')
    return True

def panel(root,site):
    gen,tick,world,d=checkpoint(root)
    numbers=d.get('riverCouncil',{}).get('ids',{})
    village={1:'founding',2:str(numbers.get(1)),3:str(numbers.get(2)),4:'varkesh',5:'concord'}[site]
    rows=series(d.get('creatorBoard',{}).get('rows',{}))
    out=dict(generation=gen,tick=tick,people=len(d['people']),players=len(d['accounts']),goblins=len(d.get('deepRoad',{}).get('folk',{})),parts=len(d['construction']['components']),letters=len(rows),speakers=[],matched=0,resident=0)
    row=next((r for r in reversed(rows) if r.get('village')==village and r.get('evidence',{}).get('meeting')),None)
    if not row:
        out.update(note='No saved dispatch for this hall. Save after the chair signs.');return out
    from keeper_proof_315 import outcome
    out['workResult']=outcome(d,site,row)
    e=row['evidence'];m=dict(e['meeting'])
    m['participants']=series(m['participants']);turns=series(m['turns'])
    run=e['worldSession']
    require(re.fullmatch('[0-9a-f]{32}',run) and m['componentId']==90000+site,'Different session or site')
    require(len(turns)==len(m['participants']) and 2<=len(turns)<=8,'Incomplete roll')
    require(len({who['identity'] for who in m['participants']})==len(turns),'Duplicate resident')
    if site==5:require(len(turns)==4,'Expected four delegates')
    out.update(id=m['id'],trace=row['traceId'],posted=row.get('attendance',{}).get('posted',row['observedTick']),links=discussion(m))
    for i,who in enumerate(m['participants']+[m['participants'][0]]):
        report=i==len(turns)
        ev=row if report else turns[i]
        rec={'name':who['name'],'prior':i,'chair':report,'ok':False}
        try:
            require(ev.get('authorId' if report else 'identity')==who['identity'],'Speaker mismatch')
            roll=series(row['attendance']['roll'])
            seat=roll[0 if report else i]
            require(len(roll)==len(turns) and len(set(r['seat'] for r in roll))==len(turns),'Invalid seating')
            require(seat['id']==who['identity'] and seat['name']==who['name'],'Wrong seat')
            if site==5:require(len(set(r['home'] for r in roll))==4,'Four distinct communities required')
            if ev.get('origin')=='Resident':
                rec['resident']=True
                require(ev.get('author' if report else 'name')==who['name'] and ev['prior']==i,'Changed speaker or context length')
                require(re.fullmatch('R-[0-9a-fA-F]{24}',ev['traceId']) and ev['contextDigest']=='resident','Wrong source')
                require(ev['priority'] in ('Homes','Works','Fields','Repairs') and ev['text'].strip(),'Missing proposal')
                require(ev.get('observedTick',ev.get('tick'))<=out['posted'],'Future turn')
                require((not i and ev['quote']=='') or (i>0 and ev['quote'] and ev['quote'] in ' '.join(turns[i-1]['text'].split())),'Wrong quotation')
                if report:
                    require(row['model']=='HeelKawn resident' and e['identity']==who['identity'],'Incorrect chair')
                    scores={k:sum(x['priority']==k for x in turns) for k in ('Fields','Homes','Works','Repairs')}
                    leader=turns[0]['priority']
                    for k,v in scores.items():
                        if v>scores[leader]:leader=k
                    require(leader==ev['priority'],'Vote count differs')
                else:
                    require(isinstance(ev.get('register'),dict) and ev['register']['at']<=ev['tick'],'Missing resident observation')
                out['resident']+=1
            else:
                verify_trace(root/'Resident_Minds',run,m,who,turns[:i],ev,'report' if report else 'turn')
                out['matched']+=1
            rec['ok']=True
        except (AssertionError,ValueError,RuntimeError,OSError,sqlite3.Error,KeyError,TypeError,IndexError) as err:
            rec['issue']=str(err)[:96]
        out['speakers'].append(rec)
    out['complete']=out['matched']+out['resident']==len(turns)+1
    out['allQwen']=out['complete'] and out['resident']==0 and out['matched']==len(turns)+1
    out['currentRun']=run==d.get('hostLineage',{}).get('run')
    return out
