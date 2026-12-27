"""Same SQLite mind, Android-oriented local browser and llama.cpp transport."""
import argparse
from pathlib import Path
from app import serve
from mobile_backend import MobileModel
from mind import Mind

def main():
    p=argparse.ArgumentParser();p.add_argument('--data',type=Path,default=Path.home()/'.heelkawn'/'mobile.sqlite3');p.add_argument('--port',type=int,default=8765);p.add_argument('--model',required=True);a=p.parse_args()
    if a.model not in MobileModel.models():p.error('Requested GGUF model is not available on local port 8080')
    a.data.parent.mkdir(mode=0o700,parents=True,exist_ok=True)
    m=Mind(a.data,MobileModel);m.choose_model(a.model,'Explicit mobile launch with local GGUF')
    # Mobile launch disables unattended work to conserve battery and avoid large queued prompts.
    for k in ('reflection','agenda_idle','learning_idle','discovery_idle','evolution_idle'):m.set_config(k,'0')
    serve(a.data,a.port,False,MobileModel,True)
if __name__=='__main__':main()
