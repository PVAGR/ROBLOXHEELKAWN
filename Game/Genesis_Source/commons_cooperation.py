"""Replay-derived, opt-in joint commitments and attributed peer teaching.
No new world rules; only committed actions count. No causal efficacy claim.
"""
PREFIX='commons/v1 '
METRICS={'harvest','collect_water','water_crop'}

def derive(history, turn):
    projects={}; teachings=[]; by_id={}
    for x in history:
        rid=x['id']; actor=x['actor']; obs=x['observation']; t=obs['turn']; action=x['decision']['action']; public=x['receipt']['public']; by_id[rid]=x
        for p in projects.values():
            if p['status'] in ('offered','active') and t>=p['deadline']:p['status']='expired'
        if action.startswith('say:'):
            peer=action[4:]; msg=public.get('message','')
            if not msg.startswith(PREFIX):continue
            cmd=msg[len(PREFIX):].split()
            if len(cmd)==3 and cmd[0]=='propose' and cmd[1] in METRICS and cmd[2] in ('2','3','4'):
                if any(p['status'] in ('offered','active') and (actor in p['members'] or peer in p['members']) for p in projects.values()):continue
                projects[rid]={'id':rid,'members':[actor,peer],'metric':cmd[1],'target':int(cmd[2]),'deadline':t+16,'status':'offered','contributions':{actor:[],peer:[]},'acceptance':None}
            elif len(cmd)==2 and cmd[0] in ('join','decline','leave','teach') and cmd[1].isascii() and cmd[1].isdigit() and len(cmd[1])<=15:
                ref=int(cmd[1]);p=projects.get(ref)
                if cmd[0]=='teach':
                    source=by_id.get(ref)
                    if source and ref!=rid and source['actor']==actor and source['decision']['action'] in METRICS and not any(z['source']==ref and z['recipient']==peer for z in teachings):
                        teachings.append({'id':rid,'source':ref,'teacher':actor,'recipient':peer,'action':source['decision']['action'],'observed':source['observation']['garden'] if source['decision']['action']!='collect_water' else {'well':source['observation']['well']},'scope':'Committed action in fictional world; effectiveness not established.'})
                elif p and actor in p['members'] and peer in p['members']:
                    if p['status']=='offered' and actor==p['members'][1] and cmd[0] in ('join','decline'):
                        p['status']='active' if cmd[0]=='join' else 'declined';p['acceptance']=rid if cmd[0]=='join' else None
                    elif p['status'] in ('offered','active') and cmd[0]=='leave':p['status']='withdrawn'
        elif action in METRICS:
            for p in projects.values():
                if p['status']=='active' and actor in p['members'] and action==p['metric']:
                    p['contributions'][actor].append(rid)
                    if all(p['contributions'].values()) and sum(map(len,p['contributions'].values()))>=p['target']:
                        p['status']='completed';p['completion']=rid
    for p in projects.values():
        if p['status'] in ('offered','active') and turn>=p['deadline']:p['status']='expired'
    return {'projects':list(projects.values()),'teachings':teachings,'scope':'Joint completion counts committed actions after consent; comparative benefit is not established.'}

def context(history,turn,actor):
    data=derive(history,turn)
    return {'projects':[p for p in data['projects'] if actor in p['members']][-8:], 'received_teachings':[t for t in data['teachings'] if t['recipient']==actor][-8:], 'teachable_actions':[{'id':x['id'],'action':x['decision']['action']} for x in history if x['actor']==actor and x['decision']['action'] in METRICS][-8:]}
