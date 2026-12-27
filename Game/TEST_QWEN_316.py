"""Focused executable tests. No actual Ollama or Roblox calls."""
import tempfile, time, unittest, json, os
from pathlib import Path
from unittest.mock import patch, Mock
import model_bridge as b
import launch_heelkawn as launch
import recovery_315 as recovery
import hearth

class QwenConnection(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory();self.root=Path(self.tmp.name)
        self.p={'identity':'resident','worldSession':'run','tick':1}
        self.addCleanup(self.tmp.cleanup)
    def result(self,s,job):
        for _ in range(200):
            r=s.poll(job)
            if not r.get('pending'):return r
            time.sleep(.01)
        self.fail('worker did not finish')
    def test_connecting_never_dispatches_and_recovers(self):
        s=b.Service(self.root,backend=Mock(),require_verified=True,startup_error='not installed yet')
        with patch.object(b,'validate'),patch.object(b,'claim_inference',wraps=b.claim_inference) as claim:
            self.assertFalse(s.connection_status()['modelReady'])
            self.assertTrue(s.submit('watch',self.p)['unavailable']);claim.assert_not_called()
            self.assertFalse(s.refresh_connection(Mock(side_effect=OSError('offline'))))
            self.assertTrue(s.refresh_connection(lambda:'digest'))
            self.assertTrue(s.connection_status()['modelReady'])
            with patch.object(b,'installed_digest',return_value='digest'),patch.object(b,'watch_review',return_value={'traceId':'test'}) as work:
                self.assertEqual(self.result(s,s.submit('watch',self.p)['job'])['traceId'],'test');work.assert_called_once()
            claim.assert_called_once();self.assertFalse(b.hold_path(self.root).exists())
    def test_metadata_timeout_before_dispatch_is_not_uncertain(self):
        s=b.Service(self.root,backend=Mock(),verified_digest='digest',require_verified=True)
        with patch.object(b,'validate'),patch.object(b,'installed_digest',side_effect=TimeoutError('tags timeout')),patch.object(b,'watch_review') as work:
            self.assertTrue(self.result(s,s.submit('watch',self.p)['job'])['unavailable']);work.assert_not_called()
        self.assertFalse(s.uncertain);self.assertFalse(b.hold_path(self.root).exists());self.assertIsNone(s.verified_digest)
        self.assertFalse(s.refresh_connection(lambda:'different'));self.assertIsNone(s.verified_digest)
        self.assertTrue(s.refresh_connection(lambda:'digest'))
    def test_uncertain_chat_remains_held(self):
        s=b.Service(self.root,backend=Mock(),verified_digest='digest',require_verified=True)
        with patch.object(b,'validate'),patch.object(b,'installed_digest',return_value='digest'),patch.object(b,'watch_review',side_effect=b.InferenceUncertain('lost chat')):
            self.assertTrue(self.result(s,s.submit('watch',self.p)['job'])['unavailable'])
        self.assertTrue(s.uncertain);self.assertTrue(b.hold_path(self.root).exists());self.assertFalse(s.connection_status()['modelReady'])
        probe=Mock(return_value='digest');self.assertFalse(s.refresh_connection(probe));probe.assert_not_called()
    def test_metadata_timeout_after_terminal_does_not_replay(self):
        s=b.Service(self.root,backend=Mock(),verified_digest='digest',require_verified=True)
        with patch.object(b,'validate'),patch.object(b,'installed_digest',side_effect=['digest',TimeoutError('tags timeout')]),patch.object(b,'watch_review',return_value={'traceId':'test'}) as work:
            self.assertTrue(self.result(s,s.submit('watch',self.p)['job'])['unavailable']);work.assert_called_once()
        self.assertFalse(s.uncertain);self.assertFalse(b.hold_path(self.root).exists());self.assertTrue(s.refresh_connection(lambda:'digest'))
    def test_marker_prevents_connection_probe(self):
        b.claim_inference(self.root,'watch');s=b.Service(self.root,require_verified=True);probe=Mock(return_value='digest')
        self.assertFalse(s.refresh_connection(probe));probe.assert_not_called();self.assertTrue(b.hold_path(self.root).exists())
    def test_real_websocket_reports_connection_transition(self):
        from studio_transport import start
        from websockets.sync.client import connect
        s=b.Service(self.root,require_verified=True,startup_error='starting')
        server=start(s,port=0)
        try:
            with connect('ws://127.0.0.1:'+str(server.socket.getsockname()[1]),compression=None) as ws:
                def hello():
                    ws.send(json.dumps({'id':'test','path':'hello','data':{}}))
                    return json.loads(ws.recv(timeout=3))['result']
                self.assertEqual(hello()['connectionState'],'connecting')
                self.assertFalse(hello()['modelReady'])
                self.assertTrue(s.refresh_connection(lambda:'digest'))
                self.assertTrue(hello()['modelReady'])
                self.assertEqual(hello()['connectionState'],'ready')
        finally:server.shutdown()
    def test_slow_server_not_spawned_again(self):
        with patch.object(launch,'get',side_effect=[TimeoutError(),{'models':[]}]),patch.object(launch,'port_listening',return_value=True),patch.object(launch.subprocess,'Popen') as popen:
            self.assertEqual(launch.ensure_ollama(),{'models':[]});popen.assert_not_called()
    def test_primary_launcher_keeps_bridge_enabled_on_transient_failure(self):
        with patch.object(launch,'verify',return_value=1),patch.object(launch,'bridge_status',return_value=None),patch.object(launch,'verify_model',side_effect=TimeoutError('starting')),patch.object(hearth,'boot',return_value=self.root/'world.rbxlx'),patch.object(b,'serve') as serve,patch.object(launch,'open_world') as open_world,patch.object(launch,'wait_for_close') as wait,patch.object(b,'DATA',self.root/'Resident_Minds'),patch.object(launch,'WORLD',self.root/'old.rbxlx'),patch.object(hearth,'tutor',False):
            launch.main(self.root);self.assertTrue(hearth.tutor);serve.assert_called_once();self.assertIsNone(serve.call_args.args[0]);self.assertIsNotNone(serve.call_args.kwargs['readiness_probe']);wait.assert_not_called();open_world.assert_not_called()
    def test_hold_blocks_model_even_on_primary_launcher(self):
        with patch.object(launch,'verify',return_value=1),patch.object(launch,'bridge_status',return_value=None),patch.object(launch,'verify_model') as verify,patch.object(hearth,'boot',return_value=self.root/'world.rbxlx'),patch.object(b,'serve') as serve,patch.object(launch,'open_world'),patch.object(launch,'wait_for_close'),patch.object(b,'DATA',self.root/'Resident_Minds'),patch.object(launch,'WORLD',self.root/'old.rbxlx'),patch.object(hearth,'tutor',False):
            launch.main(self.root,allow_tutor=False);self.assertFalse(hearth.tutor);verify.assert_not_called();serve.assert_not_called()
    def test_automatic_recovery_same_boot_requires_stopped_runner(self):
        # Mock Windows process/port evidence, not the filesystem marker checks.
        path=b.hold_path(self.root/'world'/'Resident_Minds');b.claim_inference(path.parent,'watch')
        with patch.object(b,'hold_path',return_value=path),patch.object(recovery.os,'name','nt'),patch.object(recovery,'_prior_session',return_value='owner exited'),patch.object(recovery,'_exclusive') as ports,patch.object(recovery,'_no_runners',return_value=False):
            self.assertFalse(recovery.reconcile(self.root,['world'],b));self.assertTrue(path.exists())
        with patch.object(b,'hold_path',return_value=path),patch.object(recovery.os,'name','nt'),patch.object(recovery,'_prior_session',return_value='owner exited'),patch.object(recovery,'_exclusive') as ports,patch.object(recovery,'_no_runners',return_value=True):
            self.assertTrue(recovery.reconcile(self.root,['world'],b));self.assertEqual([c.args[1] for c in ports.call_args_list],[8766,8767,8768,11434])
        self.assertFalse(path.exists());self.assertEqual(len(list(path.parent.glob('*.archived'))),1)

if __name__=='__main__':unittest.main(verbosity=2)
