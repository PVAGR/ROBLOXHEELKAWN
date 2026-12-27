"""Developer-only preparation of matched Studio places. No launch or inference."""
from pathlib import Path
import sys, hashlib, json
from verify_release import verify
ROOT=Path(__file__).resolve().parent
WORLD='HeelKawn_290_Unified_FirstLight.rbxlx'
ANCHOR='local Workspace = game:GetService("Workspace")\nlocal ReplicatedStorage = game:GetService("ReplicatedStorage")\nWorkspace:SetAttribute("HeelKawnStartup", "Loading modules")'

def variant(source,no_inference):
    if source.count(ANCHOR)!=1:raise ValueError('Unexpected place source')
    flag='true' if no_inference else 'false'
    inverse='false' if no_inference else 'true'
    addition='\nassert(game:GetService("RunService"):IsStudio(), "Development qualification is Studio-only")\n'
    addition+=f'Workspace:SetAttribute("HeelKawnQualificationNoInference", {flag})\nWorkspace:SetAttribute("HeelKawnGenesisModel", {inverse})\nWorkspace:SetAttribute("HeelKawnCreatorBoardDisabled", {flag})\n'
    # Keep the Genesis deterministic/local choice path enabled in both modes.
    addition+='Workspace:SetAttribute("HeelKawnGenesisDisabled", false)\nWorkspace:SetAttribute("HeelKawnAllowTestMutations", false)\n'
    return source.replace(ANCHOR,ANCHOR+addition,1)

def prepare(root,dest):
    root=Path(root);dest=Path(dest)
    verify(root)
    source=(root/WORLD).read_text(encoding='utf-8')
    if dest.exists():raise FileExistsError('Use a new empty destination; no overwrite')
    dest.mkdir(parents=True)
    out={}
    for name,disabled in [('A_full_world_no_inference.rbxlx',True),('B_full_world_mixed_inference.rbxlx',False)]:
        data=variant(source,disabled).encode('utf-8');(dest/name).write_bytes(data);out[name]=hashlib.sha256(data).hexdigest()
    (dest/'qualification_manifest.json').write_text(json.dumps({'native_verified':False,'source_sha256':hashlib.sha256((root/WORLD).read_bytes()).hexdigest(),'variants':out,'purpose':'Development only; no launch performed'},indent=2)+'\n')
    return out

if __name__=='__main__':
    if len(sys.argv)!=2:raise SystemExit('Developer only: python prepare_native_280.py NEW_DIRECTORY')
    print(json.dumps(prepare(ROOT,sys.argv[1]),indent=2));print('No application or model started. Not a player assignment.')
