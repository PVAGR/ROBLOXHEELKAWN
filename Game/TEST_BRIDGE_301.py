"""Real status checks against a temporary marker. No local model or user world touched."""
import json,tempfile,io,urllib.error
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch
import local_checkpoint as cp
import model_bridge as bridge

def main():
 with tempfile.TemporaryDirectory() as d:
  root=Path(d)
  s=cp.Session(SimpleNamespace(path=root/'My_World'/'world.sqlite3'),'local-test')
  def idle():return s.call({'op':'idle','token':'local-test'})['idle']
  assert idle()
  target=root/'Resident_Minds'
  token=bridge.claim_inference(target,'letter')
  assert not idle()
  bridge.release_inference(target,token)
  assert idle()
  print('PASS title flag follows actual inference marker ownership')
 for code,reply,expected in [(503,b'{"error":"model unavailable"}',bridge.RunnerRejected),(504,b'no response',bridge.InferenceUncertain)]:
  mock=urllib.error.HTTPError('http://127.0.0.1/',code,'test',{},io.BytesIO(reply))
  with patch.object(bridge.LocalModel,'call',side_effect=mock):
   try:bridge.Backend.call('/api/chat',{'model':bridge.MODEL})
   except expected:pass
   else:raise AssertionError('unexpected handling of runner error')
   assert bridge.chat_state.pending==(expected is bridge.InferenceUncertain)
 print('PASS terminal model error and uncertain network completion stay separate')
 meeting={'phase':'turn','turns':[{'text':'We need three more harvests before we can promise grain.'}]}
 row=dict(priority='Fields',quote=bridge.citations(meeting)[0],text='We can measure two terraces before making that promise.')
 assert bridge.parse_motion(json.dumps(row),meeting)['priority']=='Fields'
 for change in [dict(priority='unrecognized'),dict(quote='Invented quotation'),dict(text='')]:
  try:bridge.parse_motion(json.dumps({**row,**change}),meeting)
  except ValueError:pass
  else:raise AssertionError('malformed turn accepted')
 print('PASS wrong priority, invented quote and empty response refused')
if __name__=='__main__':main()
