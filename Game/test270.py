import json,subprocess,sys,threading,unittest
from pathlib import Path
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
from unittest.mock import patch
import cpu_recovery_policy as p
import model_bridge as b
import launch_heelkawn as launch
import CHECK_RECOVERY_READY as check
R=Path(__file__).parent
class Fixture(BaseHTTPRequestHandler):
    seen=[]
    def log_message(self,*args):pass
    def do_POST(self):
        self.seen.append(json.loads(self.rfile.read(int(self.headers['Content-Length']))))
        data=json.dumps({'model':b.MODEL,'message':{'content':'fixture'},'done_reason':'stop'}).encode()
        self.send_response(200);self.send_header('Content-Length',str(len(data)));self.end_headers();self.wfile.write(data)
class Recovery(unittest.TestCase):
    def test_environment_overrides_gpu_and_concurrency(self):
        original={'CUDA_VISIBLE_DEVICES':'0','OLLAMA_HOST':'0.0.0.0:11434','OLLAMA_VULKAN':'1','OLLAMA_NUM_PARALLEL':'4','OLLAMA_LLM_LIBRARY':'cuda','OLLAMA_MODELS':'existing'}
        env=p.server_environment(original)
        self.assertEqual(env['CUDA_VISIBLE_DEVICES'],'-1');self.assertEqual(env['GGML_VK_VISIBLE_DEVICES'],'-1');self.assertEqual(env['OLLAMA_VULKAN'],'0');self.assertEqual(env['OLLAMA_HOST'],'127.0.0.1:11435');self.assertEqual(env['OLLAMA_MAX_LOADED_MODELS'],'1');self.assertEqual(env['OLLAMA_NUM_PARALLEL'],'1');self.assertEqual(env['OLLAMA_MODELS'],'existing');self.assertNotIn('OLLAMA_LLM_LIBRARY',env);self.assertEqual(original['CUDA_VISIBLE_DEVICES'],'0')
    def test_payload_preserves_prompt_and_overrides_gpu(self):
        q={'model':b.MODEL,'messages':[{'content':'same'}],'options':{'num_ctx':8192,'num_gpu':99,'num_thread':99,'temperature':.2}}
        r=p.cpu_payload(q);self.assertEqual(r['options'],{'num_ctx':8192,'num_gpu':0,'num_thread':4,'temperature':.2});self.assertEqual(q['options']['num_gpu'],99);self.assertEqual(r['messages'],q['messages'])
    def test_real_bridge_http_fixture_cpu_options(self):
        Fixture.seen=[];s=ThreadingHTTPServer(('127.0.0.1',0),Fixture);t=threading.Thread(target=s.serve_forever,daemon=True);t.start()
        try:
            C=type('FixtureBackend',(b.Backend,),{'base':'http://127.0.0.1:'+str(s.server_port)})
            self.assertEqual(C.call('/api/chat',{'model':b.MODEL,'options':{'num_gpu':99,'num_ctx':8192}})['model'],b.MODEL)
            self.assertEqual(Fixture.seen[0]['options']['num_gpu'],0);self.assertEqual(Fixture.seen[0]['options']['num_ctx'],8192)
        finally:s.shutdown();s.server_close();t.join()
    def test_no_default_server_or_autostart(self):
        self.assertEqual(b.Backend.base,'http://127.0.0.1:11435')
        with patch.object(launch.subprocess,'Popen') as spawn,patch.object(launch,'get') as get:
            with self.assertRaisesRegex(RuntimeError,'stability hold'):launch.ensure_ollama()
            spawn.assert_not_called();get.assert_not_called()
    def test_unknown_gpu_residency_fails_closed(self):
        for row in ({},{'size':100,'size_vram':1},{'size':100,'size_vram':False},{'size':0,'size_vram':0}):self.assertFalse(p.cpu_model_verified(row))
        self.assertTrue(p.cpu_model_verified({'size':100,'size_vram':0}))
    def test_launchers_hold(self):
        for f in ('launch_heelkawn.py','model_bridge.py'):
            r=subprocess.run([sys.executable,str(R/f)],capture_output=True,text=True,timeout=10);self.assertEqual(r.returncode,0);self.assertIn('stability hold',r.stdout.lower())
        for f in ('START_HEELKAWN.bat','START_HEELKAWN_HTTPS.bat','RECONNECT_CURRENT_WORLD.bat'):
            text=(R/f).read_text().lower();self.assertIn('stability hold',text);self.assertNotIn('ollama serve',text);self.assertNotIn('python launch',text)
    def test_snapshot_commands_read_only(self):
        for cmd in check.COMMANDS.values():
            self.assertNotRegex(cmd.lower(),r'start-process|stop-process|set-item|reg add|invoke-webrequest|ollama serve')
        self.assertIn('NOT a stability clearance',(R/'CHECK_RECOVERY_READY.py').read_text())
if __name__=='__main__':unittest.main(verbosity=2)
