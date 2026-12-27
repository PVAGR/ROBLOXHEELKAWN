"""Local read-only, versioned observation projection of existing intelligence.
No execution, external transport, automatic sharing or new identity creation.
"""
import json
from truman import Garden, adapter, fingerprint, MAX_TURNS
from world_history import replay

FORMAT='heelkawn-living-observation-001'
SCOPE=('Local observation interface. Simulated consequences, model-authored reflections and attributed peer reports remain distinct. No external action or automatic sharing; not a test of consciousness.')
WORLD_SCOPE=('Current season replay from its recorded anchor; at a season boundary the immediately previous season is also replayed. Not a full lifetime audit or physical-world measurement.')


def world(m):
    w=m.truman._world()
    if not w:return {'status':'not_started','verification':'not_started','observation':None,'scope':WORLD_SCOPE}
    result={'status':w['status'],'version':w['version'],'verification':'invalid','observation':None,'scope':WORLD_SCOPE}
    try:
        s=json.loads(w['state']);env=adapter(w['version'],s)
        turn=s['turn'];episode=s.get('episode',0)
        if type(turn) is not int or not 0<=turn<=MAX_TURNS or type(episode) is not int or episode<0:raise ValueError('Invalid world endpoint')
        start=episode*MAX_TURNS;through=start+turn
        if turn:
            h=replay(m,through,minimum=1)
            if h[-1]['outcome']['after_sha256']!=fingerprint(s):raise ValueError('Live state does not match committed replay')
            ref=h[-1]['ref'];verification='season_segment_verified'
        elif episode:
            h=replay(m,start)
            rows=m.rows('SELECT * FROM truman_seasons WHERE identity=? AND episode=?',(m.config('identity'),episode))
            if len(rows)!=1:raise ValueError('Missing season boundary')
            row=rows[0];prev=json.loads(row['previous_state'])
            if h[-1]['ref']!='truman:'+str(row['previous_turn_id']) or h[-1]['outcome']['after_sha256']!=fingerprint(prev) or json.loads(row['initial_state'])!=s or env.carry(prev)!=s:raise ValueError('Invalid season boundary')
            ref=h[-1]['ref'];verification='season_boundary_verified'
        else:
            if s!=Garden().initial():raise ValueError('Invalid initial state')
            ref=None;verification='initial_state_verified'
        # No invented advances or uncommitted observations in the projection.
        result.update(verification=verification,observation=env.observe(s),lifetime_turn=through,last_receipt=ref)
    except (ValueError,KeyError,TypeError,IndexError,AttributeError,OverflowError):
        result['reason']='Recorded world state or replay did not verify; observation withheld.'
    return result


def snapshot(m):
    # The Mind RLock serializes cooperating writers across component reads.
    with m.lock:
        identity=m.config('identity');reflections=m.personal.current();rows=m.lattice.records()
        reviewed=[r for r in rows if r['integrity']!='invalid' and r['current'] and r['review']=='useful' and r['packet']['verdict']!='withdrawn']
        comparisons=m.collective_learning.evidence()
        c=m.civilization.state()
        commons={'status':c['status'],'scope':c['scope'],'inhabitants':[]}
        if c.get('world'):
            commons.update(turn=c['world']['turn'],inhabitants=[{'actor':actor,'committed_actions':c['counts'][actor]} for actor in c['world']['order']])
        return {'format':FORMAT,'identity':identity,'model':m.config('model'),'scope':SCOPE,
                'capabilities':{'read_only':True,'external_actions':False,'automatic_publication':False},
                'individuality':{'scope':__import__('personal_development').SCOPE,'current_count':len(reflections),'current':[{'ref':r['ref'],'kind':r['kind'],'human':r['human'],'response':r['response'],'model':r['model']} for r in reflections[:20]]},
                'world':world(m),'commons':commons,
                'lattice':{'historical_count':len(rows),'invalid_count':sum(r['integrity']=='invalid' for r in rows),'reviewed_current_count':len(reviewed),'reports':[{'ref':'lattice:'+str(r['id']),'origin':r['origin'],'decision':r['decision'],'revision':r['revision'],'digest':r['packet']['digest'],'verdict':r['packet']['verdict'],'integrity':r['integrity']} for r in reviewed[:20]],'scope':'Recipient-reviewed attributed reports, not verified truth or local experience.'},
                'collective':{'scope':__import__('collective_learning').SCOPE,'comparisons':[{'ref':r['ref'],'sources':[{'ref':s['ref'],'origin':s['origin'],'digest':s['packet']['digest']} for s in r['reports']]} for r in comparisons]}}
