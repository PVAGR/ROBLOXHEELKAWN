"""Founder-facing inbox and explicitly requested export. Records are hypotheses, never instructions."""
import json,re

def brief(mind):
    return {'scope':'Local model-authored suggestions and attributed feedback; not verified discoveries.',
            'discoveries':[{'id':r['id'],'question':r['draft']['question'],'suggestion':r['draft']['suggestion_for_creator'],'critique':(r['review'] or {}).get('strongest_objection'),'verdict':r['verdict'],'feedback':r['feedback']} for r in mind.discovery.records(5)],
            'proposals':[{'id':r['id'],'proposal':r['proposal']['proposal'],'question':r['proposal']['question_for_creator'],'request':r['proposal']['request_for_engineer'],'verdict':r['verdict'],'feedback':r['feedback']} for r in mind.evolution.records(5)]}

def correspondence(mind):
    text='# HeelKawn founder correspondence\nLocal hypotheses and model-authored requests. Review cited excerpts before sharing; no automatic execution.\n'
    for r in mind.discovery.records(5):text+='\n'+mind.discovery.correspondence(r['id'])['text']+'\n'
    for r in mind.evolution.records(5):text+='\n'+mind.evolution.correspondence(r['id'])['text']+'\n'
    return {'text':text}

def dialogue_packet(mind,text):
    # Explicit inquiry about the mind's own developments, not an unrelated request for advice.
    explicit=re.search(r'(?i)\b(?:your|heelkawn.s)\b.{0,45}\b(?:discover\w*|investigat\w*|proposal\w*|development|suggestion\w*|architecture)\b|\b(?:you|heelkawn)\b.{0,30}\b(?:discover\w*|propos\w*|investigat\w*)\b|\bimprove\w*\b.{0,20}\b(?:yourself|your own|heelkawn)\b',text)
    if not explicit:return []
    b=brief(mind)
    return [{'ref':'discovery:'+str(r['id']),**r} for r in b['discoveries'][:2]]+[{'ref':'proposal:'+str(r['id']),**r} for r in b['proposals'][:2]]
