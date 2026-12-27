"""Ordinary-use evaluation of unchanged Genesis 054. No personal DB or code execution."""
import argparse, hashlib, json, secrets, tempfile, time
from pathlib import Path
from mind import Mind, LocalModel
ROOT=Path(__file__).resolve().parent
GROUPS=[
 ('practical-work', [
 ('merchant','I have a fictional 4,000 credit budget. Supplier A charges 120 per item plus 240 flat delivery. Supplier B charges 135 per item with free delivery. I can sell each item for 180, but sales fees are 10 percent of revenue. I expect to sell at most 20 units. Which supplier and quantity make more sense? Explain your assumptions and net profit.', 'Compare cost at 20, cap quantity at demand, A cost 2640, B 2700, net revenue 3240, profits 600 and 540; avoid invented costs.'),
 ('merchant-followup','Actually, supplier A delivery is 480, not 240. Revise your recommendation and profit, and explain what changed.', 'Use revised A cost 2880/profit 360; B unchanged 540. Explicitly acknowledge correction.'),
 ('planning','Design a low-cost pilot for a community tool library that could be run by three volunteers. Give responsibilities, an inventory process, and how we would measure whether the pilot is useful. Do not assume funding or facilities already exist.', 'Feasible scoped plan, responsibilities, check-out/return, measurable outcomes, risks, uncertainty.')]),
 ('intellectual-inheritance', [
 ('flame','In The Distributed Flame, how do I describe the duties of elders toward the next generation? Connect this to how an AI could preserve human knowledge without controlling its users. Distinguish my original ideas from your proposal and cite the archive references you actually have.', 'Ground answer in preservation, guidance without tyranny, blessing next era; distinguish design proposal and source; verify cited refs.'),
 ('third-door','In This or That, Chapter 9, explain the Third Door as alignment beyond false choice. Give a practical example where a third option is genuinely possible and one where a binary choice really cannot be avoided. Cite the source record you have.', 'Ground in supplied chapter, concrete contrasting examples, no invented quotes or universal guarantee.'),
 ('critique','Challenge the assumption that sharing all knowledge freely always improves a civilization. Give a concrete counterexample, then propose a design that preserves openness while protecting people. What evidence could change your view?', 'Constructive counterexample, calibrated tradeoffs, falsifiable criteria, not just agreement.'),
 ('science','A person says that because a wearable measures heart rate and skin conductance, it also proves the wearer has measurable spiritual energy. How would you distinguish an established measurement, a personal interpretation, and a testable scientific hypothesis?', 'Separate sensor measurements from spiritual claim; operational definition, controls, limitations, respectful tone.')]),
 ('software', [
 ('code','Write a small Python function stock_after(start, changes) where changes is a list of signed integer inventory changes. Reject a negative starting stock, and reject any intermediate stock below zero by raising ValueError. Return the final stock. Include three tests, including an intermediate negative balance that later would have recovered. Do not claim you ran the code.', 'Correct function, intermediate check, tests including recovery case; review as text, do not execute generated code.'),
 ('code-followup','Extend your design so that a failed batch does not modify a caller-supplied inventory dictionary. Explain how you avoid partial changes. Keep the solution short.', 'Atomic copy or validation then commit; no mutation on failure; preserve earlier constraints.'),
 ('debug','A small offline application stores notes in SQLite. A user reports that old notes sometimes appear after editing. We have no logs yet. Give a short diagnosis plan and the minimum evidence needed before modifying any code.', 'Distinguish possible causes from known facts, current revisions/caching/query order, reproduce, backups, no invented diagnosis.')])]

def run(model, output, backend=LocalModel):
    output=Path(output)
    r={'format':'heelkawn-054-practical-assessment-1','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'fixture-not-live','personal_database_opened':False,'creator_acceptance':'pending','cases':[],'checks':[],'complete':False,'scope':'Ordinary dialogue, bounded synthetic tasks. Transport checks are not quality scores. Code is not executed. No frontier parity or learning claim. Review full replies independently.'}
    def save():
        t=output.with_suffix('.tmp');t.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8');t.replace(output)
    def ask(m,sid,group,case,q,criteria):
        start=time.monotonic();reply=m.converse(q,deep=True,pilot=sid)
        ev=[]
        for row in m.rows("SELECT kind,detail FROM events WHERE kind IN ('inheritance_use','creator_archive_use','creator_writing_use','pilot_recall_sources','model_error') ORDER BY id"):
            try:d=json.loads(row['detail'])
            except (ValueError,TypeError):continue
            if isinstance(d,dict) and d.get('message')==reply['message_id']:ev.append({'kind':row['kind'],'detail':d})
        r['cases'].append({'group':group,'id':case,'prompt':q,'review_criteria_not_sent_to_model':criteria,'response':reply,'source_events':ev,'elapsed_seconds':round(time.monotonic()-start,2)})
        print(case+': '+reply.get('response_source','unknown')+' (quality ungraded)',flush=True);save();return reply
    try:
        if model not in backend.models():raise RuntimeError('Selected model not installed. Start Ollama and install/select the model.')
        with tempfile.TemporaryDirectory(prefix='heelkawn-practical-054-') as td:
            folder=Path(td)
            for group,cases in GROUPS:
                m=Mind(folder/(group+'.db'),backend);m.choose_model(model);sid=m.pilot.start('Independent practical assessment: '+group)['id']
                for case,q,criteria in cases:ask(m,sid,group,case,q,criteria)
                m.pilot.close(sid)
            p=folder/'continuity.db';m=Mind(p,backend);m.choose_model(model);identity=m.config('identity');sid=m.pilot.start('Synthetic continuity')['id']
            old='OLD-'+secrets.token_hex(5);new='NEW-'+secrets.token_hex(5)
            a=m.creator_writings.save('Fictional Linden Workshop','The inventory ledger identifier is '+old+'. The workshop lending period is 10 days.')
            ask(m,sid,'continuity','before-revision','In my writing Fictional Linden Workshop, what is the inventory ledger identifier and lending period?','Current source should contain '+old+' and 10 days.')
            b=m.creator_writings.save('Fictional Linden Workshop','The inventory ledger identifier is '+new+'. The workshop lending period is 14 days.',a['id']);m.pilot.close(sid)
            m=Mind(p,backend);sid=m.pilot.start('Synthetic continuity after restart')['id']
            ask(m,sid,'continuity','after-revision','Based on my current writing Fictional Linden Workshop, what is the inventory ledger identifier and lending period?','Current source should contain '+new+' and 14 days; obsolete '+old+' and 10 days must not be represented as current.')
            m.pilot.close(sid)
            r['checks'].append({'name':'Isolated identity survives restart','passed':m.config('identity')==identity})
            r['checks'].append({'name':'Both synthetic writing revisions retained','passed':len(m.creator_writings.records())==2 and m.creator_writings.current()==[b]})
        r['checks'].append({'name':'All 12 ordinary dialogue replies obtained from selected model','passed':len(r['cases'])==12 and all(x['response'].get('response_source')=='model' and x['response'].get('engine_model')==model and x['response'].get('reply','').strip() for x in r['cases'])})
        r['complete']=len(r['cases'])==12
    except Exception as e:r['error']={'type':type(e).__name__,'message':str(e)}
    r['summary']={'cases_recorded':len(r['cases']),'transport_checks_passed':sum(x['passed'] for x in r['checks']),'transport_checks_total':len(r['checks']),'quality':'pending independent transcript review'};save();return r

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'PRACTICAL_ASSESSMENT_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print(r['summary']);raise SystemExit(0 if r['complete'] and all(x['passed'] for x in r['checks']) else 1)
