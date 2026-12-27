"""Read the committed world and its local model log. No chat, probes or writes."""
import re,json,sqlite3
from VERIFY_WORLD import read_db, checkpoint, require, MODEL
from model_bridge import WATCH_NAMES

def _array(x):
    return x if isinstance(x,list) else [x[k] for k in range(1,len(x)+1)]

def _observed(x):
    if isinstance(x,dict):
        if x and all(type(k) is int for k in x):
            return [_observed(v) for v in _array(x)]
        return {k:_observed(v) for k,v in x.items()}
    if isinstance(x,list):
        return [_observed(v) for v in x]
    return x

def keeper(root,site):
    require(type(site) is int and 1<=site<=8,'Unknown ward')
    gen,tick,_,save=checkpoint(root)
    result={'generation':gen,'tick':tick,'verified':False}
    try:
        veil=save['riverCouncil']['districts']['veil']
        keepers=_array(veil['keepers'])
        require(len(keepers)==8,'Keeper roll incomplete')
        k=keepers[site-1]
        require('last' in k,'No saved review. Ask Qwen, wait for the reply and save again.')
        r=k['last']
        trace=r['traceId'];result['trace']=trace
        require(re.fullmatch('[0-9a-f]{32}',trace) and r['observed']<=tick,'Invalid review time or ID')
        path=root/'Resident_Minds'/'Amarith_Reviews.sqlite3'
        require(path.is_file(),'Missing local review ledger')
        with read_db(path) as db:
            row=db.execute('SELECT * FROM reviews WHERE id=?',(trace,)).fetchone()
        require(row is not None,'No matching review ID')
        require(row['watcher']==r['watcher']=='watch:'+str(site),'Different community')
        require(row['run']==r['run'] and row['tick']==r['observed'],'Different review session or time')
        require(row['model']==r['model']==MODEL and row['fingerprint']==r['fingerprint'],'Different model')
        prompt=json.loads(row['observation'])
        require(prompt['name']==WATCH_NAMES[site-1] and prompt['tick']==r['observed'],'Observer changed')
        facts=_observed(k['lastFacts'])
        if facts.get('people')=={}:facts['people']=[]
        require(prompt['facts']==facts,'Saved village observations differ')
        reply=json.loads(row['response'])
        require(reply=={key:r[key] for key in ('priority','advice','check')} and reply['priority'] in prompt['options'],'Stored advice differs')
        result.update(verified=True,run=r['run'],currentRun=r['run']==save['hostLineage']['run'],priority=r['priority'])
    except (KeyError,ValueError,RuntimeError,TypeError,IndexError,AssertionError,OSError,sqlite3.Error) as exc:
        result['problem']=str(exc)[:130]
    return result

def outcome(save,site,row):
    """A saved job must have a matching concrete completion within the signed window."""
    try:
        h=_array(save['riverCouncil']['districts']['works'])[site-1]
        job=row.get('project') or {}
        if not job.get('action'):return 'No single measurable job on this letter.'
        trials=_array(h.get('trials',{}))+[h.get('review') or {}]
        test=next((a for a in trials if a.get('trace')==row['traceId']),None)
        if not test:return 'No retained work record linked to this letter.'
        if test.get('withdrawn'):return 'Withdrawn. No completion certified.'
        if test.get('count',0)<1:return 'No saved completion yet. '+str(test.get('note') or job.get('work',''))
        proof=test.get('event') or {}
        require(proof.get('trace')==row['traceId'],'No linked completion event')
        require(proof['action']==job['action']==test['action'] and proof['home']==job['home']==test['home'],'Wrong job or village')
        require(test['started']>=row['attendance']['posted'] and test['started']<proof['tick']==test['finished']<=min(test['ends'],save['simTick']),'Outside the decision window')
        require(proof['actor'] and proof['actor']==test['recent'],'Missing worker')
        for key,observed in (('partner','partner'),('forResident','actor')):
            if job.get(key) is not None:require(job[key]==proof.get(observed),'Different worker or trade partner')
        if proof.get('orderTrace'):require(proof['orderTrace']==test['trace'],'Order changed')
        if job['action'] in ('tradeSalt','packTrade'):
            d=proof['delivery']
            require(d['actor']==proof['actor'] and d['trace']==proof['orderTrace']==test['trace'],'Not this shipment')
            require(d['partner']==proof['partner'] and test['started']<=d['departed']<d['tick']==proof['tick'] and d['units']>0,'No matching returned goods')
            if job['action']=='tradeSalt':require(d['goods']=='salt' and d['paid']=='food','Wrong exchange')
        if job['action'] in ('sawBoards','dressStone','weaveCloth','cutTools','fitSeat','fitHoist','bindWrap'):
            batch=proof['batch']
            require(proof['orderTrace']==test['trace'] and batch['output']==job['action'] and batch['quantity']>0 and batch['bench'] and batch['life'],'No matching workshop output')
        if proof.get('kit'):
            kit=proof['kit']
            require(kit['by']==proof['actor'] and kit['tick']==proof['tick'] and kit['before']<kit['after'] and kit['left']>=0,'No matching kit use')
        return 'Matched work   ·   '+proof['name']+' in '+proof['where']+'   ·   '+str(job['work'])+'   ·   tick '+str(proof['tick'])
    except (ValueError,KeyError,TypeError,IndexError,AssertionError,RuntimeError) as exc:
        return 'No verified completion. '+str(exc)[:90]
