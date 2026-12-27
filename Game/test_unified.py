import unittest, tempfile, os, sys
from pathlib import Path
from unittest.mock import patch
import launch_unified as u
import launch_heelkawn as l

class Unified(unittest.TestCase):
    def test_default_qwen_and_single_world(self):
        with patch.object(l.b,'hold_path',return_value=Path('/nonexistent/hk_marker')),patch.object(l,'main',side_effect=lambda: self.assertEqual(sys.argv[1:],[])) as m,patch.dict(os.environ,{'HK276_DEV_CPU_ISOLATION':'0'}):
            self.assertEqual(u.main([]),0);m.assert_called_once()
        self.assertEqual(l.b.MODEL,'qwen3.5:9b');self.assertEqual(l.b.GPU_LAYERS,12)
        self.assertEqual(list(l.ROOT.glob('*.rbxlx')),[l.WORLD])
    def test_hold_and_cpu_override(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/'hold';p.touch()
            with patch.object(l.b,'hold_path',return_value=p),patch.object(l,'main') as m,patch.dict(os.environ,{'HK276_DEV_CPU_ISOLATION':'0'}):
                self.assertEqual(u.main([]),1);m.assert_not_called()
        with patch.object(l,'main') as m,patch.dict(os.environ,{'HK276_DEV_CPU_ISOLATION':'1'}):
            self.assertEqual(u.main([]),1);m.assert_not_called()
    def test_optional_https_no_download(self):
        with patch.object(u.shutil,'which',return_value=None),patch.object(l,'ROOT',Path('/nonexistent')),patch.object(l,'main') as m,patch.dict(os.environ,{'HK276_DEV_CPU_ISOLATION':'0'}):
            self.assertEqual(u.main(['--https']),1);m.assert_not_called()
    def test_https_and_reconnect_same_entry(self):
        with tempfile.TemporaryDirectory() as d:
            exe=Path(d)/'cloudflared.exe';exe.touch()
            with patch.object(u.shutil,'which',return_value=str(exe)),patch.object(l.b,'hold_path',return_value=Path(d)/'hold'),patch.object(l,'main',side_effect=lambda: self.assertIn(sys.argv[1:], [['--https'],['--bridge-only']])) as m,patch.dict(os.environ,{'HK276_DEV_CPU_ISOLATION':'0'}):
                self.assertEqual(u.main(['--https']),0);self.assertEqual(u.main(['--bridge-only']),0);self.assertEqual(m.call_count,2)
    def test_existing_bridge_scope_and_gpu(self):
        b=l.b; base={'bridgeBuild':b.BUILD,'protocol':b.PROTOCOL,'ready':True,'exactDecision':True,'digest':'digest','model':b.MODEL,'dataRootId':b.data_root_id(b.DATA),'inferenceTelemetry':{'configuredGpuLayers':12,'uncertainHold':False}}
        for overrides,error in [({'dataRootId':'other'},'directory'),({'inferenceTelemetry':{'configuredGpuLayers':0}},'12 GPU'),({},'already has an active bridge')]:
            with patch.object(l,'verify',return_value=1),patch.object(l,'ensure_ollama',return_value={'models':[]}),patch.object(b,'installed_digest',return_value='digest'),patch.object(b,'check_pin'),patch.object(l,'bridge_status',return_value={**base,**overrides}),patch.object(l,'open_world') as op,patch.object(sys,'argv',['launch_unified.py']):
                if error:
                    with self.assertRaisesRegex(RuntimeError,error):l.main()
                    op.assert_not_called()
                else:l.main();op.assert_called_once()
    def test_feedback_read_only(self):
        with tempfile.TemporaryDirectory() as d,patch.object(l,'ROOT',Path(d)),patch.object(l,'verify'),patch.object(l,'main') as m,patch('EXPORT_NATIVE_260.qualify',return_value={'summary':{}}):
            self.assertEqual(u.main(['--feedback']),0);m.assert_not_called();self.assertTrue((Path(d)/'HK301_NATIVE_EVIDENCE.json').is_file())
    def test_data_root_identity(self):
        self.assertEqual(l.b.data_root_id(l.b.DATA),l.b.data_root_id(l.b.DATA/'.'))
        self.assertNotEqual(l.b.data_root_id(l.b.DATA),l.b.data_root_id(l.b.DATA/'other'))

if __name__=='__main__':unittest.main(verbosity=2)
