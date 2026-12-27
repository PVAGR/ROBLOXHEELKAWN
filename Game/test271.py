import unittest
from unittest.mock import patch, Mock
import managed_cpu_session as m
import model_bridge as b

class Child:
    pid=123
    stopped=False
    def poll(self):return 0 if self.stopped else None
    def terminate(self):self.stopped=True
    def wait(self,timeout=None):return 0

class Isolation(unittest.TestCase):
    def setUp(self):
        self.child=Child();self.owner=set();self.loaded=[]
        self.spawn=Mock(side_effect=self.launch)
        self.row={'name':b.MODEL,'digest':'abc','size':100,'size_vram':0}
    def launch(self,*a,**kw):
        self.owner={(m.HOST,123)};return self.child
    def read(self,path):
        if path=='/api/tags':return {'models':[self.row]}
        if path=='/api/ps':return {'models':self.loaded}
        raise AssertionError(path)
    def session(self):return m.ManagedCPU('ollama.exe',owners=lambda:self.owner,read=self.read,spawn=self.spawn)
    def start(self,s):
        with patch.object(b,'check_pin'):return s.start()
    def test_listener_parser(self):
        self.assertEqual(m.parse_listeners(' TCP 127.0.0.1:11435 0.0.0.0:0 LISTENING 123\n TCP [::]:11435 [::]:0 LISTENING 456\n TCP 127.0.0.1:11435 127.0.0.1:1234 ESTABLISHED 123'),{(m.HOST,123),('[::]:11435',456)})
    def test_existing_port_refused(self):
        self.owner={(m.HOST,999)};s=self.session()
        with self.assertRaises(RuntimeError):self.start(s)
        self.spawn.assert_not_called()
    def test_owned_process_cpu_flags(self):
        s=self.session();self.start(s);env=self.spawn.call_args.kwargs['env']
        self.assertEqual(env['CUDA_VISIBLE_DEVICES'],'-1');self.assertEqual(env['OLLAMA_HOST'],m.HOST);self.assertEqual(env['OLLAMA_NUM_PARALLEL'],'1');s.close();self.assertTrue(self.child.stopped)
    def test_wrong_listener_cleanup(self):
        self.spawn.side_effect=lambda *a,**kw:(setattr(self,'owner',{('0.0.0.0:11435',123)}) or self.child)
        s=self.session()
        with self.assertRaises(RuntimeError):self.start(s)
        self.assertTrue(self.child.stopped)
    def test_cpu_reply_and_guard(self):
        s=self.session();backend=self.start(s)
        def reply(*args,**kwargs):self.loaded=[self.row];return {'model':b.MODEL}
        with patch.object(b.Backend,'call',side_effect=reply):self.assertEqual(backend.call('/api/chat',{'model':b.MODEL}),{'model':b.MODEL})
        self.assertFalse(s.failed);s.close()
    def test_gpu_residency_refuses_reply_and_stops(self):
        s=self.session();backend=self.start(s)
        def reply(*args,**kwargs):self.loaded=[{**self.row,'size_vram':99}];return {'model':b.MODEL}
        with patch.object(b.Backend,'call',side_effect=reply):
            with self.assertRaisesRegex(RuntimeError,'CPU residency'):backend.call('/api/chat',{'model':b.MODEL})
        self.assertTrue(s.failed);self.assertTrue(self.child.stopped)
    def test_replaced_listener_refused_before_inference(self):
        s=self.session();backend=self.start(s);self.owner={(m.HOST,999)}
        with patch.object(b.Backend,'call') as call:
            with self.assertRaises(RuntimeError):backend.call('/api/chat',{'model':b.MODEL})
            call.assert_not_called()
        self.assertTrue(self.child.stopped)
    def test_inference_timeout_latches_and_stops(self):
        s=self.session();backend=self.start(s)
        with patch.object(b.Backend,'call',side_effect=TimeoutError):
            with self.assertRaises(TimeoutError):backend.call('/api/chat',{'model':b.MODEL})
        self.assertTrue(s.failed);self.assertTrue(self.child.stopped)
    def test_qualification_context_cleanup(self):
        s=self.session();self.loaded=[self.row]
        with patch.object(b,'check_pin'),patch.object(b,'preflight',return_value='abc'):
            with s.qualified() as (_,digest):self.assertEqual(digest,'abc');self.assertFalse(self.child.stopped)
        self.assertTrue(self.child.stopped)
if __name__=='__main__':unittest.main(verbosity=2)
