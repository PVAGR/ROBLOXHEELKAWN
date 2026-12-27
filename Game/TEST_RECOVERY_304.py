"""Interrupted Qwen chat and model-free launcher. Controlled Ollama and Studio endpoints."""
from unittest.mock import patch
from pathlib import Path
import threading,tempfile
import launch_heelkawn as l,model_bridge as b,hearth
def test():
    with patch.object(b.LocalModel,'call',return_value={'model':b.MODEL,'message':{'content':'unfinished'}}):
        try:b.Backend.call('/api/chat',{'model':b.MODEL})
        except b.InferenceUncertain as e:assert 'lacks explicit terminal completion' in str(e)
        else:raise AssertionError('accepted truncated chat')
        assert b.chat_state.pending
    print('PASS truncated chat rejected, never counted as complete')
    servers=[]
    start=hearth.start
    def bind(store,token):
        srv=start(store,token,port=0);servers.append(srv);return srv
    with tempfile.TemporaryDirectory() as folder:
        def launched():
            text=l.WORLD.read_text(encoding='utf-8')
            assert text.count("Config.HK304_TUTOR = false")==1
            assert (Path(folder)/'My_World'/'local.key').read_text() in text
        with patch.object(l,'ensure_ollama',side_effect=RuntimeError('No Ollama installed')),patch.object(l,'bridge_status',return_value=None),patch.object(hearth,'start',bind),patch.object(l,'open_world',side_effect=launched) as opened,patch.object(l,'wait_for_close'),patch.object(b,'serve') as start_model:
            try:
                l.main(Path(folder));opened.assert_called_once();start_model.assert_not_called()
            finally:
                for srv in servers:srv.shutdown()
        print('PASS missing Ollama opens a private fresh place with tutor off and working snapshot service')
if __name__=='__main__':test()
