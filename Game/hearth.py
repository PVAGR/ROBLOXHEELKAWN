"""One private local world per extracted installation. No public storage access."""
from pathlib import Path
import os,secrets,threading
from local_checkpoint import Store,start
tutor=False
def prepare(root,source):
    home=Path(root)/'My_World'
    fresh=False
    try:
        home.mkdir(mode=0o700)
        fresh=True
    except FileExistsError:pass
    store=Store(home/'world.sqlite3',create=fresh)
    tokenfile=home/'local.key'
    if fresh:
        with tokenfile.open('x',encoding='ascii') as f:f.write(secrets.token_hex(32))
    token=tokenfile.read_text(encoding='ascii')
    if len(token)!=64 or any(c not in '0123456789abcdef' for c in token):raise ValueError('My_World key missing or damaged. Restore a matching backup.')
    text=source.read_text(encoding='utf-8')
    if tutor:
        switch='Config.HK304_TUTOR = false'
        if text.count(switch)!=1:raise ValueError('Tutor template mismatch')
        text=text.replace(switch,'Config.HK304_TUTOR = true')
    anchor='Config.LOCAL_CHECKPOINT_TOKEN = nil'
    if text.count(anchor)!=1:raise ValueError('Private world template mismatch')
    target=home/'HeelKawn_PRIVATE.rbxlx'
    temp=target.with_suffix('.tmp')
    temp.write_text(text.replace(anchor,'Config.LOCAL_CHECKPOINT_TOKEN = "'+token+'"'),encoding='utf-8')
    temp.replace(target)
    return store,token,target
def boot(root,source):
    store,token,target=prepare(root,source)
    server=start(store,token)
    threading.Thread(target=server.serve_forever,daemon=True).start()
    gen,tick=store.load()[:2]
    print('My_World ready | generation',gen,'| tick',tick,'| keep this console open through Studio Stop',flush=True)
    return target

def import291(root,source):
    """Copy from a closed installation only. Require an empty destination."""
    import shutil,tempfile
    root=Path(root).resolve()
    source=Path(source).resolve()
    if source.name=='My_World':source=source.parent
    if any((source/'Game'/n).is_file() for n in ('HeelKawn_292_Homecoming.rbxlx','HeelKawn_293_ThreeFires.rbxlx','HeelKawn_294_DeepRoad.rbxlx','HeelKawn_295_SaltRoads.rbxlx','HeelKawn_296_LanternWard.rbxlx','HeelKawn_297_Witness.rbxlx','HeelKawn_298_Homesteads.rbxlx','HeelKawn_299_HighCouncil.rbxlx','HeelKawn_300_OathRoads.rbxlx','HeelKawn_301_Covenant.rbxlx')):source=source/'Game'
    if source==root or not any((source/n).is_file() for n in ('HeelKawn_291_Hearth.rbxlx','HeelKawn_292_Homecoming.rbxlx','HeelKawn_293_ThreeFires.rbxlx','HeelKawn_294_DeepRoad.rbxlx','HeelKawn_295_SaltRoads.rbxlx','HeelKawn_296_LanternWard.rbxlx','HeelKawn_297_Witness.rbxlx','HeelKawn_298_Homesteads.rbxlx','HeelKawn_299_HighCouncil.rbxlx','HeelKawn_300_OathRoads.rbxlx','HeelKawn_301_Covenant.rbxlx')):raise ValueError('Select a closed HK291 through HK301 installation.')
    if any((root/n).exists() for n in ('My_World','Resident_Minds')):raise FileExistsError('Import requires a clean new installation. No overwrite allowed.')
    old=source/'My_World'/'world.sqlite3'
    if not old.is_file() or old.is_symlink():raise ValueError('No prior checkpoint found.')
    if any(old.parent.glob('world.sqlite3-*')):raise ValueError('Close the old launcher and Studio before import. Preserve any recovery files.')
    minds=source/'Resident_Minds'
    if (minds/'HK276_inference_uncertain.json').exists():raise ValueError('The old inference marker requires review before import.')
    with tempfile.TemporaryDirectory(dir=root) as tmp:
        staged=Path(tmp)/'My_World';staged.mkdir()
        new=staged/'world.sqlite3'
        shutil.copyfile(old,new)
        if not Store(new).load()[0]:raise ValueError('The previous installation has no committed world. Nothing imported.')
        (staged/'local.key').write_text(secrets.token_hex(32),encoding='ascii')
        if minds.is_dir():
            if any(f.is_symlink() for f in minds.rglob('*')):raise ValueError('Unsupported links in Resident_Minds')
            if any(f.name.endswith(('-wal','-journal')) and f.stat().st_size for f in minds.rglob('*')):raise ValueError('Resident ledger still in use. Close previous game.')
            print("Copying resident history...",flush=True)
            shutil.copytree(minds,Path(tmp)/'Resident_Minds')
            (Path(tmp)/'Resident_Minds').rename(root/'Resident_Minds')
        staged.rename(root/'My_World')
