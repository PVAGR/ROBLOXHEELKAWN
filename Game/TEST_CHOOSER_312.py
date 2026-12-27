"""Test the Windows launcher selection logic in a temporary directory. Never access the user's worlds."""
import os,tempfile
from pathlib import Path
from unittest.mock import patch
import launch_unified as ui
with tempfile.TemporaryDirectory() as tmp,patch.dict(os.environ,HEELKAWN_WORLD_ROOT=tmp):
 base=Path(tmp)
 for name,ts in (('First',100),('Next',200),('99',110),('Backups',300)):
  folder=base/name/'My_World';folder.mkdir(parents=True)
  db=folder/'world.sqlite3';db.write_bytes(b'test');os.utime(db,(ts,ts))
 (base/'Empty').mkdir()
 assert ui.recent(base)==[(200,'Next'),(110,'99'),(100,'First'),(0,'Empty')]
 with patch('builtins.input',side_effect=['#0','#999','#1','99','NEW Long_Lake','']):
  assert ui.pick(base)==('Next',False)
  assert ui.pick(base)==('99',False)
  assert ui.pick(base)==('Long_Lake',True)
  assert ui.pick(base)==(None,False)
 assert all(p.read_bytes()==b'test' for p in base.rglob('world.sqlite3'))
 with patch.object(ui.launch,'main') as boot,patch('builtins.input',side_effect=AssertionError('unexpected import prompt')):
  assert ui.main([])==0 and boot.call_count==1
  folder=boot.call_args.args[0]
  assert folder.parent==base and folder.name.startswith('Dev-') and not boot.call_args.kwargs['allow_existing']
 with patch.object(ui.launch,'main') as boot,patch('builtins.input',return_value='#1'),patch.object(ui.worlds,'validate',return_value=(5,300)) as check:
  assert ui.main(['--choose'])==0 and boot.call_count==1
  check.assert_called_once_with(base/'Next')
  assert boot.call_args.args[0]==base/'Next' and boot.call_args.kwargs['allow_existing']
 print('PASS fresh default, explicit resume, database order, numeric names, backup exclusion, invalid selection, cancellation and validation call')
