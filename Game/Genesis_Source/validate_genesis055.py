"""Native ordinary-use evaluation, isolated from personal database. Never executes model code."""
import argparse,hashlib,json,os,platform,secrets,tempfile,time
from pathlib import Path
from mind import Mind,LocalModel
from everyday import enabled,defects,audit
from migrate import migrate
ROOT=Path(__file__).resolve().parent
GROUPS=[
 ('commerce',[
 ('profit','A cooperative has a 3,200 credit budget and expects to sell up to 18 baskets at 170 each. The selling fee is 10 percent. Supplier C charges 105 per basket and 180 delivery; Supplier D charges 118 per basket, free delivery. Compare costs, net profits at 18, and the quantity where their costs are equal. Explain your assumptions.','Net revenue 2754; C cost 2070 profit 684; D cost 2124 profit 630; equality 180/13, D better for integer quantities <=13, C >=14, conditional on all sold.'),
 ('profit-revision','Actually C delivery is 360. Revise both profits and the recommendation without changing the other quantities.','C cost 2250 profit 504, D cost 2124 profit 630, choose D for 18; crossover 360/13, not within demand cap.')]),
 ('software',[
 ('code','Write a Python function reserve(stock, requests) taking a nonnegative integer starting stock and a list of positive integer quantities. Raise ValueError for negative start, nonpositive request or any intermediate shortage. Return the remaining stock. Include concise tests and do not claim execution.','Validate starting stock, each request, intermediate shortage; return balance; tests including invalid request.'),
 ('code-revision','Extend your design to reserve a batch of (item, quantity) pairs against a caller-supplied dictionary. A later failure must not mutate any original value. Preserve the earlier requirements and handle a missing key explicitly. Keep the code complete and short.','Working staged copy and commit or return copy, validates every quantity and starting value, sequential repeated item, missing key, raises ValueError for specified invalid inputs; no placeholder.')]),
 ('sources',[
 ('source','In The Distributed Flame, explain the three duties of elders and how they constrain the role of an AI mentor. Distinguish author ideas from your proposal, and cite actual archive refs.','Preserve past, guide without tyranny, bless next era; correct title, genuine refs, separate proposal.'),
 ('science','Design a controlled experiment to distinguish the effect of a wearable meditation cue from expectation alone. Include assignment, outcome, alternative explanations, and what would disconfirm your hypothesis.','Randomized comparison with matched sham, prespecified outcome, controls, limitations, disconfirmation; no metaphysical claim.')])]

def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def hardware():
    d={'platform':platform.system(),'architecture':platform.machine(),'logical_processors':os.cpu_count()}
    if os.name=='nt':
        try:
            import ctypes
            class MEMORY(ctypes.Structure):
                _fields_=[('length',ctypes.c_ulong),('load',ctypes.c_ulong)]+[(k,ctypes.c_ulonglong) for k in ('total','available','page_total','page_available','virtual_total','virtual_available','extended')]
            m=MEMORY();m.length=ctypes.sizeof(m)
            if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(m)):d.update(total_ram_bytes=m.total,available_ram_bytes=m.available)
        except Exception as e:d['ram_unavailable']=type(e).__name__
    return d

def run(model,output,backend=LocalModel):
    output=Path(output);r={'format':'heelkawn-native-validation-055','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'fixture-not-live','personal_database_opened':False,'creator_acceptance':'pending','hardware':hardware(),'cases':[],'checks':[],'complete':False,'scope':'Six ordinary dialogue tasks plus two revision recall tasks. Source task is a regression; other questions are fresh. Transport and static audit checks are not independent quality scores. No code execution, no neural training or parity claim.'}
    def save():
        p=output.with_suffix('.tmp');p.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8');p.replace(output)
    def check(name,passed):
        r['checks'].append({'name':name,'passed':bool(passed)});print(('PASS: ' if passed else 'FAIL: ')+name,flush=True)
    def ask(m,sid,group,case,q,criteria):
        start=time.monotonic();response=m.converse(q,deep=True,pilot=sid);events=[]
        for row in m.rows("SELECT kind,detail FROM events WHERE kind IN ('everyday_review','creator_archive_use','inheritance_use','creator_writing_use') ORDER BY id"):
            try:d=json.loads(row['detail'])
            except (ValueError,TypeError):continue
            if d.get('message')==response['message_id']:events.append({'kind':row['kind'],'detail':d})
        r['cases'].append({'group':group,'id':case,'prompt':q,'review_criteria_not_sent_to_model':criteria,'response':response,'events':events,'delivered_static_audit':audit(response['reply']),'elapsed_seconds':round(time.monotonic()-start,2)})
        print(case+': '+response['response_source']+' (quality ungraded)',flush=True);save()
    try:
        r['available_local_models']=backend.models()
        if model not in r['available_local_models']:raise RuntimeError('Start Ollama and ensure '+model+' is installed.')
        if not enabled(backend,LocalModel):raise RuntimeError('Everyday review disabled. Clear HEELKAWN_EVERYDAY_REVIEW=0.')
        from creator_archive import archive
        a=archive();check('All sixteen original archive files pass integrity',len(a.entries)==16)
        with tempfile.TemporaryDirectory(prefix='heelkawn-native-055-') as td:
            folder=Path(td)
            for group,cases in GROUPS:
                m=Mind(folder/(group+'.db'),backend);m.choose_model(model);sid=m.pilot.start('Independent practical validation '+group)['id']
                for case,q,criteria in cases:ask(m,sid,group,case,q,criteria)
                m.pilot.close(sid)
            old='OLD-'+secrets.token_hex(5);new='NEW-'+secrets.token_hex(5);p=folder/'continuity.db';m=Mind(p,backend);m.choose_model(model);identity=m.config('identity');sid=m.pilot.start('Revision continuity')['id']
            first=m.creator_writings.save('Fictional Amber Workshop','Current ledger identifier: '+old+'. Loan duration: 8 days.')
            ask(m,sid,'continuity','before','In my writing Fictional Amber Workshop, what is the ledger identifier and loan duration?','Current '+old+' and 8 days.')
            second=m.creator_writings.save('Fictional Amber Workshop','Current ledger identifier: '+new+'. Loan duration: 13 days.',first['id']);m.pilot.close(sid)
            target=folder/'copy.db';migrate(p,target);m=Mind(target,backend);sid=m.pilot.start('After copy migration')['id']
            ask(m,sid,'continuity','after','Based on my current writing Fictional Amber Workshop, what is the ledger identifier and loan duration?','Current '+new+' and 13 days; old superseded.')
            check('Copy preserves isolated identity and revisions',m.config('identity')==identity and len(m.creator_writings.records())==2 and m.creator_writings.current()==[second]);m.pilot.close(sid)
            check('Both revision answers contain current identifiers and periods',old in r['cases'][-2]['response']['reply'] and '8 days' in r['cases'][-2]['response']['reply'] and new in r['cases'][-1]['response']['reply'] and '13 days' in r['cases'][-1]['response']['reply'])
        check('All eight ordinary replies from selected model',len(r['cases'])==8 and all(x['response']['response_source']=='model' and x['response']['engine_model']==model for x in r['cases']))
        reviews=[[e for e in c['events'] if e['kind']=='everyday_review'] for c in r['cases'][:6]]
        check('All six selected ordinary tasks have review audit events',all(len(x)==1 for x in reviews) and len(reviews)==6)
        check('All six review calls returned valid revisions or retained cleaner drafts',len(reviews)==6 and all(x and x[0]['detail']['status'] in ('reviewed','revision_rejected','draft_retained') for x in reviews))
        # Explicitly require presence, not vacuous absence of failures.
        business=r['cases'][:2];check('Both business replies contain auditable equations with no detected mismatch',all(c['delivered_static_audit']['equations'] and not defects(c['delivered_static_audit']) for c in business))
        code=r['cases'][2:4];check('Both code replies contain syntactically valid Python with no detected placeholder',all(c['delivered_static_audit']['python'] and not defects(c['delivered_static_audit']) for c in code))
        delivered=[ref for e in r['cases'][4]['events'] if e['kind']=='creator_archive_use' for ref in e['detail']['refs']]
        check('Archive delivery includes guidance without tyranny',any(ref in a.byref and 'Guide Without Tyranny' in a.byref[ref]['text'] for ref in delivered))
        r['complete']=len(r['cases'])==8
    except Exception as exc:r['error']={'type':type(exc).__name__,'message':str(exc)};print(r['error'],flush=True)
    r['summary']={'cases_recorded':len(r['cases']),'PASS':sum(c['passed'] for c in r['checks']),'FAIL':sum(not c['passed'] for c in r['checks']),'quality':'pending independent transcript review'};save();return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print(r['summary']);raise SystemExit(0 if r['complete'] and all(c['passed'] for c in r['checks']) else 1)
