import unittest
from unittest.mock import patch
import launch_preview as p
class Launch(unittest.TestCase):
 def test_explicit_opt_in(self):
  with patch.object(p.launch,'main') as m:
   self.assertEqual(p.main([]),2);m.assert_not_called();self.assertEqual(p.main(['--with-qwen']),0);m.assert_called_once()
 def test_existing_model(self):
  self.assertEqual(p.launch.b.MODEL,'qwen3.5:9b');self.assertEqual(p.launch.b.GPU_LAYERS,12)
if __name__=='__main__':unittest.main()
