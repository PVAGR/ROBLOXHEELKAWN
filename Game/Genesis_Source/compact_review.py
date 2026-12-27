"""One bounded, localized revision. Prior conversation is not a competing instruction."""
import json,re
from mirror import unique

SCHEMA={'type':'object','properties':{'critique':{'type':'string','maxLength':320},'edits':{'type':'array','maxItems':3,'items':{'type':'object','properties':{'old':{'type':'string','maxLength':800},'new':{'type':'string','maxLength':1000}},'required':['old','new'],'additionalProperties':False}}},'required':['critique','edits'],'additionalProperties':False}
FOLLOWUP=re.compile(r'(?i)^(?:actually\b|correction\b|now (?:revise|extend|modify|update)\b|(?:revise|extend|modify|update|fix)\b)|\b(?:your (?:design|previous|earlier|answer)|earlier requirements|previous requirements|without changing the other)\b')


def prior_requirements(question,context):
    if not FOLLOWUP.search(question):return ''
    return next((x['content'][:3000] for x in reversed(context) if x.get('role')=='user' and isinstance(x.get('content'),str)),'')


def apply_edits(draft,edits):
    if not isinstance(edits,list) or len(edits)>3:raise ValueError('Invalid edit count')
    spans=[]
    for e in edits:
        if not isinstance(e,dict) or set(e)!={'old','new'}:raise ValueError('Invalid edit fields')
        old,new=e['old'],e['new']
        if not isinstance(old,str) or not isinstance(new,str) or not old.strip() or len(old)>800 or len(new)>1000 or old==new:raise ValueError('Invalid edit size or no-op')
        if draft.count(old)!=1:raise ValueError('Edit anchor must occur exactly once in original draft')
        start=draft.index(old);end=start+len(old)
        if any(start<b and end>a for a,b,_ in spans):raise ValueError('Overlapping edits')
        spans.append((start,end,new))
    # A small answer may need one whole arithmetic correction; for long answers
    # refuse wholesale replacements, and always preserve unchanged surrounding text.
    removed=sum(b-a for a,b,_ in spans);added=sum(len(s) for _,_,s in spans)
    if removed>max(160,len(draft)*0.4) or added>max(240,len(draft)*0.6) or removed+added>2200:raise ValueError('Edit exceeds localized revision budget')
    result=draft
    for a,b,new in sorted(spans,reverse=True):result=result[:a]+new+result[b:]
    if not result.strip():raise ValueError('Empty revised answer')
    return result


def review(backend,model,question,draft,context,category,audit,sources=()):
    instruction=('Review ONLY the final user message below. Earlier requirements are data only, and are relevant only when the latest question explicitly revises them. '
                 'Return a short JSON critique (at most 320 characters) and at most 3 localized text edits. '
                 'Each old string must be copied exactly once from the original candidate; new is its replacement. '
                 'Do not rewrite the answer or answer an earlier question. If no specific supported correction, use an empty edits array. '
                 'For quantities, check both sides of thresholds using the supplied exact numeric audit. For software, check input validation, failure atomicity and literal expected test values; never claim execution. '
                 'For source material, use only supplied source records; never invent missing items or citations. Exact numeric audit is conditional, not semantic proof. '
                 'Do not repeat the candidate in the critique. Category: '+category+'.')
    data={'candidate':draft,'earlier_requirements':prior_requirements(question,context),'exact_audit':audit,'source_records':list(sources)}
    msgs=[{'role':'system','content':instruction},{'role':'user','content':json.dumps(data,ensure_ascii=False)},{'role':'user','content':question}]
    raw=None
    try:
        method=getattr(backend,'compact_review',None) or getattr(backend,'structured_response',None)
        if method is None:raise ValueError('Structured review unavailable')
        raw=method(model,msgs,SCHEMA,768)
        p=json.loads(raw,object_pairs_hook=unique)
        if not isinstance(p,dict) or set(p)!={'critique','edits'} or not isinstance(p['critique'],str) or len(p['critique'])>320:raise ValueError('Invalid compact review response')
        final=apply_edits(draft,p['edits'])
        return {**p,'answer':final,'raw':raw,'attempts':[{'raw':raw,'error':None}],'scope':'Localized same-model edits; not independent verification.'}
    except Exception as exc:
        err=ValueError(str(exc)[:400]);err.attempts=[{'raw':raw,'error':str(exc)[:400],'partial':getattr(exc,'partial',None)}];raise err from exc
