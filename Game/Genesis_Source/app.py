"""Local browser interface. No external hosting or agent tools."""
import argparse, json, secrets, threading, time, webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit
from mind import Mind

ROOT=Path(__file__).resolve().parent

def idle_step(mind, now=None):
    """One scheduler tick, shared by the real background loop and deterministic tests."""
    if mind.config('reflection')!='1' or not mind.work.acquire(blocking=False): return None
    try:
        if not mind.config('model'): return mind._reflect('idle')
        now=time.time() if now is None else now
        recent=mind.rows("SELECT MAX(created) AS t FROM messages WHERE role='human'")[0]['t']
        if recent is None or now-recent<120 or now-float(mind.config('last_reflection'))<120: return None
        if mind.rows("SELECT COUNT(*) AS n FROM events WHERE kind='idle_attempt' AND created>?",(now-3600,))[0]['n']>=6: return None
        mind.set_config('last_reflection',now); mind.event('idle_attempt','Bounded investigation step')
        if mind.config('agenda_idle')=='1':
            last=mind.rows("SELECT MAX(created) AS t FROM events WHERE kind='agenda_idle_attempt'")[0]['t']
            if last is None or now-last>=600:
                mind.event('agenda_idle_attempt','Bounded intellectual pursuit step')
                result=mind.agenda.advance()
                if result['status'] not in ('awaiting_creator','already_examined','insufficient_evidence','duplicate_question','original_model_required'):return result
        if mind.config('learning_idle')=='1':
            last=mind.rows("SELECT MAX(created) AS t FROM events WHERE kind='learning_idle_attempt'")[0]['t']
            if last is None or now-last>=3600:
                mind.event('learning_idle_attempt','Bounded self-directed consolidation attempt')
                return mind.learning.advance()
        if mind.config('discovery_idle')=='1':
            last=mind.rows("SELECT MAX(created) AS t FROM events WHERE kind='discovery_idle_attempt'")[0]['t']
            unfinished=mind.rows('SELECT id FROM discoveries WHERE review IS NULL LIMIT 1')
            if last is None or now-last>=(120 if unfinished else 3600):
                mind.event('discovery_idle_attempt','Bounded independent inquiry or critical review')
                return mind.discovery.advance()
        if mind.config('evolution_idle')=='1':
            last=mind.rows("SELECT MAX(created) AS t FROM events WHERE kind='evolution_idle_attempt'")[0]['t']
            if last is None or now-last>=3600:
                mind.event('evolution_idle_attempt','Bounded independent correspondence attempt')
                return mind.evolution.generate('Reflect on recent experience and identify a concrete improvement.')
        return mind.research.advance()
    except Exception as e: mind.event('reflection_error',str(e)[:250]); return None
    finally: mind.work.release()

def verified_idle_step(mind, now=None):
    """Independent local learning tick, disabled in legacy minds until enabled."""
    if not mind.ouroboros.enabled() or not mind.work.acquire(blocking=False):return None
    try:
        now=time.time() if now is None else now
        recent=mind.rows("SELECT MAX(created) AS t FROM messages WHERE role='human'")[0]['t']
        if recent is not None and now-recent<300:return None
        last=mind.rows("SELECT MAX(created) AS t FROM events WHERE kind='verified_idle_attempt'")[0]['t']
        if last is not None and now-last<300:return None
        with mind.db() as c:c.execute('INSERT INTO events(kind,detail,created) VALUES(?,?,?)',('verified_idle_attempt','One bounded local learning step',now))
        print('Verified learning: checking one bounded controller step...',flush=True)
        trial=mind.ouroboros.advance()
        if trial['status']!='saturated':
            print('Verified learning:',trial['status'],flush=True);return trial
        print('Verified learning: one short local model call (if a trial is available)...',flush=True)
        result=mind.adaptive.advance();print('Verified learning:',result['status'],flush=True);return result
    except Exception as exc:
        mind.event('verified_idle_error',str(exc)[:250]);return None
    finally:mind.work.release()

def serve(data, port, browser=True, backend=None, mobile=False, *, background_interval=10):
    from operations import instance_guard, backup, ensure_upgrade_committed
    with instance_guard(data):
        ensure_upgrade_committed(data)
        if Path(data).is_file():
            backup(data)
        return _serve(data,port,browser,backend,mobile,background_interval=background_interval)

def _serve(data, port, browser=True, backend=None, mobile=False, *, background_interval=10):
    from coordinator import recover
    mind=Mind(data) if backend is None else Mind(data,backend); token=secrets.token_urlsafe(32); stop=threading.Event()
    recover(mind)
    class Handler(BaseHTTPRequestHandler):
        def log_message(self,*args): pass
        def send(self,data,code=200,kind='application/json; charset=utf-8'):
            b=data.encode('utf-8') if isinstance(data,str) else json.dumps(data,ensure_ascii=False).encode('utf-8')
            try:
                self.send_response(code); self.send_header('Content-Type',kind); self.send_header('Content-Length',str(len(b))); self.send_header('Cache-Control','no-store'); self.send_header('X-Content-Type-Options','nosniff'); self.send_header('Referrer-Policy','no-referrer'); self.send_header('X-Frame-Options','DENY'); self.end_headers(); self.wfile.write(b)
            except (BrokenPipeError,ConnectionResetError,ConnectionAbortedError):
                # The operation may already be committed. Do not send again or
                # falsely report a model failure because the browser disconnected.
                self.close_connection=True
                return
        def authorized_host(self): return self.headers.get('Host') in (f'127.0.0.1:{server.server_port}',f'localhost:{server.server_port}')
        def do_GET(self):
            if not self.authorized_host(): self.send({'error':'Invalid host'},403); return
            path=urlsplit(self.path).path
            if path=='/work-evidence':
                self.send((ROOT/'work_evidence.html').read_text(encoding='utf-8').replace('__LOCAL_TOKEN__',token),kind='text/html; charset=utf-8');return
            if path=='/learning':
                self.send((ROOT/'learning.html').read_text(encoding='utf-8').replace('__LOCAL_TOKEN__',token),kind='text/html; charset=utf-8');return
            if path=='/creator-writings':
                self.send((ROOT/'creator_writings.html').read_text(encoding='utf-8').replace('__LOCAL_TOKEN__',token),kind='text/html; charset=utf-8'); return
            if path=='/creator-archive':
                self.send((ROOT/'inheritance/personal_archive/index.html').read_text(encoding='utf-8'),kind='text/html; charset=utf-8'); return
            if path=='/creator-records':
                self.send((ROOT/'inheritance/site/index.html').read_text(encoding='utf-8'),kind='text/html; charset=utf-8'); return
            if path in ('/','/pilot','/black-box','/symbolic'): self.send((ROOT/('symbolic.html' if path=='/symbolic' else 'black_box.html' if path=='/black-box' else 'pilot.html' if path=='/pilot' else ('mobile.html' if mobile else 'index.html'))).read_text(encoding='utf-8').replace('__LOCAL_TOKEN__',token),kind='text/html; charset=utf-8'); return
            if self.headers.get('X-Mind-Token')!=token: self.send({'error':'Unauthorized'},403); return
            if path=='/api/state': self.send(mind.snapshot())
            elif path=='/api/cognitive_activity':
                from coordinator import state
                self.send(state(mind))
            elif path=='/api/intelligence_benchmark': self.send({'runs':mind.intelligence_benchmark.records(),'scope':__import__('intelligence_benchmark').SCOPE})
            elif path=='/api/external_research': self.send({'tasks':mind.research.external.records()})
            elif path=='/api/workshop': self.send({'projects':mind.workshop.records(),'reviews':mind.critical.records(),'corrections':mind.corrections.records()})
            elif path=='/api/solutions': self.send({'tasks':mind.solutions.records()})
            elif path=='/api/instrument': self.send({'tasks':mind.instrument.records(),'scope':__import__('instrument').SCOPE})
            elif path=='/api/living_memory': self.send(mind.living_memory.state())
            elif path=='/api/commons': self.send(mind.civilization.state())
            elif path=='/api/truman': self.send({**mind.truman.state(),'embodied_policy':mind.embodied.state(),'independent_will':mind.will.state()})
            elif path=='/api/scientific_inquiry': self.send({'inquiries':mind.science.records()})
            elif path=='/api/gen1_lab': self.send({'records':mind.lab.records(),'experiential':mind.experiential.records()[:20],'world_history':__import__('world_history').catalog(mind)})
            elif path=='/api/gen1_research':
                d=mind.research.discernment
                current={r['id'] for r in d.documents()}
                self.send({'documents':[{**r,'current':r['id'] in current} for r in d.documents(False)],'comparisons':d.records(),'reviews':mind.research.document_review.records(),'syntheses':mind.research.synthesis.records(),'external':mind.research.external.records()})
            elif path=='/api/collective_learning': self.send(mind.collective_learning.state())
            elif path=='/api/individuality': self.send(mind.personal.state())
            elif path=='/api/living_intelligence':
                from living_intelligence import snapshot
                self.send(snapshot(mind))
            elif path=='/api/neural_development':
                from neural_development import status
                from neural_registry import registry_status
                self.send({**status(),'registry':registry_status(Path(mind.path).parent/'neural_registry')})
            elif path=='/api/engineering': self.send({'candidates':mind.engineering.records(),'algorithms':mind.creation.records(),'transfers':mind.engineering_transfer.records(),'scope':__import__('engineering').SCOPE})
            elif path=='/api/work_evidence':
                from work_evidence import report
                self.send(report(mind))
            elif path=='/api/release_status':
                from release_status import status_final as status
                self.send(status(ROOT))
            elif path=='/api/verified_learning': self.send({'controller':mind.ouroboros.status(),'dialogue':mind.adaptive.status()})
            elif path=='/api/creator_writings': self.send({'current':mind.creator_writings.current(),'history':mind.creator_writings.records()})
            elif path=='/api/black_box': self.send(mind.black_box.records())
            elif path=='/api/pilot_longitudinal': self.send(mind.pilot.longitudinal())
            elif path=='/api/pilot': self.send({'sessions':mind.pilot.summaries(),'model':mind.config('model'),'identity':mind.config('identity')})
            elif path=='/api/founder':
                from founder import brief
                self.send(brief(mind))
            elif path=='/api/mobile_state' and mobile:
                self.send({'identity':mind.config('identity'),'model':mind.config('model'),'messages':mind.rows('SELECT id,role,text FROM messages ORDER BY id DESC LIMIT 30')[::-1],'engines':mind.engine_identity.origins(30),'sync_sources':mind.rows('SELECT message,run,original_source FROM device_sync_sources WHERE message IN (SELECT id FROM messages ORDER BY id DESC LIMIT 30)')})
            elif path=='/api/history_sync':
                from history_sync import inventory
                self.send(inventory(mind))
            elif path=='/api/device_sync':
                from device_sync import history
                self.send(history(mind))
            elif path=='/api/models': self.send({'models':mind.backend.models()})
            elif path=='/api/export': self.send(mind.export())
            else: self.send({'error':'Not found'},404)
        def do_POST(self):
            if not self.authorized_host() or self.headers.get('X-Mind-Token')!=token: self.send({'error':'Unauthorized'},403); return
            origin=self.headers.get('Origin')
            if origin and origin not in (f'http://127.0.0.1:{server.server_port}',f'http://localhost:{server.server_port}'): self.send({'error':'Invalid origin'},403); return
            try:
                n=int(self.headers.get('Content-Length','0'))
                path=urlsplit(self.path).path
                if not 0<n<=(1500000 if path=='/api/gen1_document_save' else 100000): raise ValueError('Invalid request size')
                body=json.loads(self.rfile.read(n))
                if path=='/api/chat': result=mind.converse(body['text'],body.get('inquiry'),body.get('deep') is True)
                elif path=='/api/intelligence_benchmark_queue':
                    with mind.work: result={'id':mind.intelligence_benchmark.queue()}
                elif path=='/api/intelligence_benchmark_cancel':
                    with mind.work: result={'cancelled':mind.intelligence_benchmark.cancel(body['id'])}
                elif path=='/api/external_research_queue':
                    with mind.work: result={'id':mind.research.external.queue(body['question'],body['sources'])}
                elif path=='/api/external_research_cancel':
                    with mind.work: result={'cancelled':mind.research.external.cancel(body['id'])}
                elif path=='/api/workshop_queue':
                    with mind.work: result={'id':mind.workshop.queue(body['title'],body['brief'],body['questions'],body.get('documents',[]),body.get('checks'),body.get('auto_correct',False))}
                elif path=='/api/workshop_cancel':
                    with mind.work: result={'cancelled':mind.workshop.cancel(body['id'])}
                elif path=='/api/workshop_report':
                    with mind.work: result=mind.workshop.report(body['id'])
                elif path=='/api/solution_queue':
                    with mind.work: result={'id':mind.solutions.queue(body['question'],body.get('documents',[]),body.get('scientific_inquiries',[]))}
                elif path=='/api/solution_cancel':
                    with mind.work: result={'cancelled':mind.solutions.cancel(body['id'])}
                elif path=='/api/scientific_queue':
                    with mind.work: result={'id':mind.science.queue(body['title'],body['observations'],body.get('budget',5),body.get('parent'))}
                elif path=='/api/scientific_cancel':
                    with mind.work: result={'cancelled':mind.science.cancel(body['id'])}
                elif path=='/api/instrument_queue':
                    with mind.work: result={'id':mind.instrument.queue(body['question'],body.get('documents',[]))}
                elif path=='/api/instrument_cancel':
                    with mind.work: result={'cancelled':mind.instrument.cancel(body['id'])}
                elif path=='/api/gen1_document_save':
                    with mind.work: result={'id':mind.research.discernment.add_document(body['title'],body['attribution'],body['body'],body.get('replaces'))}
                elif path=='/api/gen1_document_review':
                    with mind.work: result={'id':mind.research.document_review.queue(body['document'],body['question'])}
                elif path=='/api/commons_control':
                    with mind.work:result=mind.civilization.control(body['paused'],body.get('count',3))
                elif path=='/api/truman_pause':
                    with mind.work:result=mind.truman.pause(body['paused'],body.get('continuous'))
                elif path=='/api/verified_learning_enable':
                    mind.ouroboros.enable(body['enabled']);result={'enabled':mind.ouroboros.enabled()}
                elif path=='/api/verified_learning_step':
                    with mind.work:result=mind.ouroboros.advance()
                elif path=='/api/adaptive_learning_step':
                    with mind.work:result=mind.adaptive.advance()
                elif path=='/api/verified_learning_rollback':
                    with mind.work:result=mind.ouroboros.rollback(body['domain'],body['reason'])
                elif path=='/api/adaptive_learning_rollback':
                    with mind.work:mind.adaptive.rollback(body['trial'],body['reason']);result=mind.adaptive.status()
                elif path=='/api/verified_decision':
                    with mind.work:result=mind.ouroboros.decide(body['domain'],body['rows'],body.get('capacity'),body.get('exact',True))
                elif path=='/api/creator_writing_save':
                    with mind.work: result=mind.creator_writings.save(body['title'],body['body'],body.get('replaces'))
                elif path=='/api/black_box_create':
                    with mind.work: result=mind.black_box.create()
                elif path=='/api/black_box_audit':
                    from black_box import completed_audit
                    result=completed_audit(mind.black_box.get(body['id']))
                elif path=='/api/black_box_advance':
                    with mind.work: result=mind.black_box.advance(body['id'])
                elif path=='/api/pilot_start':
                    result=mind.pilot.start(body['goal'])
                elif path=='/api/pilot_chat': result=mind.converse(body['text'],deep=True,pilot=body['id'])
                elif path=='/api/symbolic':
                    from symbolic import solve
                    result=solve(body)
                elif path=='/api/pilot_get': result=mind.pilot.get(body['id'])
                elif path=='/api/pilot_review':
                    with mind.work: result=mind.pilot.review(body['id'],body['response'],body['ratings'],body.get('note',''))
                elif path=='/api/pilot_assess':
                    with mind.work: result=mind.pilot.assess(body['id'],body['verdict'],body['examples'],body['note'])
                elif path=='/api/pilot_close':
                    result=mind.pilot.close(body['id'])
                elif path=='/api/pilot_propose':
                    with mind.work: result=mind.pilot.propose(body['id'])
                elif path=='/api/pilot_propose_full':
                    with mind.work: result=mind.pilot.propose_full(body['id'],body['review'])
                elif path=='/api/pilot_longitudinal':
                    with mind.work: result=mind.pilot.assess_longitudinal(body['reviews'],body['verdict'],body['note'])
                elif path=='/api/pilot_export': result=mind.pilot.export(body['id'])
                elif path=='/api/founder_export':
                    from founder import correspondence
                    with mind.work: result=correspondence(mind)
                elif path=='/api/work_investigate':
                    from work_evidence import investigate
                    result=investigate(mind,body.get('focus',''))
                elif path=='/api/work_friction_pilot':
                    from work_evidence import friction_pilot
                    result=friction_pilot(mind)
                elif path=='/api/discovery':
                    with mind.work: result=mind.discovery.advance(body.get('focus',''))
                elif path=='/api/discovery_review':
                    with mind.work: mind.discovery.review(int(body['id']),body['verdict'],body.get('feedback','')); result={'ok':True}
                elif path=='/api/discovery_export': result=mind.discovery.correspondence(int(body['id']))
                elif path=='/api/peer_pair':
                    with mind.work: result=mind.peer.pair(body['origin'],body['key'])
                elif path=='/api/peer_seal':
                    with mind.work: result=mind.peer.seal(body['origin'],body['id'])
                elif path=='/api/peer_receive':
                    with mind.work: result=mind.peer.receive(body['envelope'])
                elif path=='/api/peer_feedback_seal':
                    with mind.work: result=mind.reciprocal.seal(body['id'])
                elif path=='/api/peer_feedback_receive':
                    with mind.work: result=mind.reciprocal.receive(body['envelope'])
                elif path=='/api/peer_reconsider':
                    with mind.work: result=mind.reciprocal.reconsider(body['id'])
                elif path=='/api/peer_critique':
                    with mind.work: result=mind.peer.critique(body['id'])
                elif path=='/api/lattice_publish':
                    with mind.work: result=mind.lattice.publish(body['id'])
                elif path=='/api/lattice_receive':
                    with mind.work: result=mind.lattice.receive(body['packet'])
                elif path=='/api/lattice_review':
                    with mind.work: result=mind.lattice.review(body['id'],body['verdict'],body.get('feedback',''))
                elif path=='/api/decision':
                    with mind.work: result=mind.judgment.record(body['context'],body['choice'],body['rationale'],body['expected'],body.get('source_message'))
                elif path=='/api/decision_outcome':
                    with mind.work: result=mind.judgment.outcome(body['id'],body['verdict'],body['observation'])
                elif path=='/api/practical_create':
                    with mind.work: result=mind.practical_gut.create(protocol=2)
                elif path=='/api/practical_decide':
                    with mind.work: result=mind.practical_gut.decide(body['id'])
                elif path=='/api/practical_execute':
                    with mind.work: result=mind.practical_gut.execute(body['id'])
                elif path=='/api/gut_create':
                    with mind.work: result=mind.gut_trial.create()
                elif path=='/api/gut_decide':
                    with mind.work: result=mind.gut_trial.decide(body['id'])
                elif path=='/api/gut_execute':
                    with mind.work: result=mind.gut_trial.execute(body['id'])
                elif path=='/api/computational_plan':
                    with mind.work: result=mind.computational.plan(body['domain'])
                elif path=='/api/computational_execute':
                    with mind.work: result=mind.computational.execute(body['id'])
                elif path=='/api/computational_review':
                    with mind.work: result=mind.computational.review(body['id'])
                elif path=='/api/agenda_advance':
                    with mind.work: result=mind.agenda.advance()
                elif path=='/api/agenda_control':
                    with mind.work: result=mind.agenda.control(body['id'],body['action'],body['reason'])
                elif path=='/api/learning_advance':
                    with mind.work: result=mind.learning.advance()
                elif path=='/api/consolidation':
                    with mind.work: result=mind.consolidation.generate(body['focus'],body['refs'])
                elif path=='/api/consolidation_review':
                    with mind.work: mind.consolidation.review(body['id'],body['verdict'],body['feedback']); result={'ok':True}
                elif path=='/api/experience':
                    with mind.work: result=mind.experience.generate(body.get('focus',''))
                elif path=='/api/experience_review':
                    with mind.work: mind.experience.review(int(body['id']),body['verdict'],body.get('feedback','')); result={'ok':True}
                elif path=='/api/evolution':
                    with mind.work: result=mind.evolution.generate(body.get('focus',''))
                elif path=='/api/evolution_review':
                    with mind.work: mind.evolution.review(int(body['id']),body['verdict'],body.get('feedback','')); result={'ok':True}
                elif path=='/api/evolution_export': result=mind.evolution.correspondence(int(body['id']))
                elif path=='/api/lesson_review':
                    with mind.work: result={'status':mind.lessons.resolve(int(body['source']),body['action'])}
                elif path=='/api/reflect': result={'inquiry':mind.reflect()}
                elif path=='/api/study':
                    with mind.work: result={'study':mind.research.advance()}
                elif path=='/api/study_feedback':
                    mind.research.feedback(int(body['id']),body['verdict'],body.get('note','')); result={'ok':True}
                elif path=='/api/prospective_plan':
                    with mind.work: result=mind.prospective.plan()
                elif path=='/api/prospective_execute':
                    with mind.work: result=mind.prospective.execute(int(body['id']))
                elif path=='/api/prospective_review':
                    with mind.work: result=mind.prospective.revise(int(body['id']))
                elif path=='/api/semantic_trial':
                    with mind.work:
                        plans=mind.prospective.records(1)
                        if not plans or not plans[0]['result']:raise ValueError('Execute latest prospective experiment first')
                        result=mind.semantic_trial.run(plans[0]['plan']['policy'])
                elif path=='/api/archive_trial':
                    with mind.work: result=mind.archive_trial.run()
                elif path=='/api/experiment':
                    with mind.work: result=mind.experiments.run()
                elif path=='/api/scheduling':
                    with mind.work: result=mind.scheduling.run()
                elif path=='/api/compare':
                    with mind.work: result=mind.research.compare(body['prompt'],body.get('mode','memory'))
                elif path=='/api/rate': result=mind.research.rate(int(body['id']),body['verdict'],body.get('note',''))
                elif path=='/api/feedback': mind.feedback(int(body['id']),body['verdict']); result={'ok':True}
                elif path=='/api/settings':
                    if 'model' in body: mind.choose_model(body['model'],body.get('model_reason','Explicit local model selection'))
                    if 'agenda_idle' in body: mind.set_config('agenda_idle','1' if body['agenda_idle'] is True else '0')
                    if 'learning_idle' in body: mind.set_config('learning_idle','1' if body['learning_idle'] is True else '0')
                    if 'discovery_idle' in body: mind.set_config('discovery_idle','1' if body['discovery_idle'] is True else '0')
                    if 'evolution_idle' in body: mind.set_config('evolution_idle','1' if body['evolution_idle'] is True else '0')
                    if 'reflection' in body: mind.set_config('reflection','1' if body['reflection'] is True else '0')
                    result={'ok':True}
                else: self.send({'error':'Not found'},404); return
                self.send(result)
            except (ValueError,KeyError,TypeError) as e: self.send({'error':str(e)},400)
            except Exception as e: mind.event('server_error',str(e)[:300]); self.send({'error':'Operation failed; see activity log.'},500)
    server=ThreadingHTTPServer(('127.0.0.1',port),Handler)
    def idle():
        from coordinator import tick
        from operations import backup
        last_backup_check=0
        while not stop.wait(background_interval):
            try:
                if time.monotonic()-last_backup_check>=300 or not last_backup_check:
                    last_backup_check=time.monotonic()
                    receipt=backup(data)
                    if receipt:mind.event('local_backup',json.dumps(receipt))
                tick(mind)
            except Exception as exc:
                mind.event('coordinator_error',str(exc)[:600])
    worker=threading.Thread(target=idle,daemon=True);worker.start()
    url=f'http://127.0.0.1:{server.server_port}/'; print(f'HeelKawn Intelligence | Foundation (Genesis 058)\n{url}\nData: {data}\nKeep this window open. Ctrl+C stops the program.',flush=True)
    if browser: webbrowser.open(url)
    try: server.serve_forever(poll_interval=.5)
    except KeyboardInterrupt: pass
    finally:
        stop.set(); server.server_close(); worker.join()

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--data',type=Path,default=ROOT/'data'/'mind.sqlite3'); p.add_argument('--port',type=int,default=8765); p.add_argument('--no-browser',action='store_true'); a=p.parse_args(); serve(a.data,a.port,not a.no_browser)
