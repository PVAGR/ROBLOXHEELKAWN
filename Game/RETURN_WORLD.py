"""Copy only a closed, validated world. No deletion, in-place upgrades or fallback fresh worlds."""
import hashlib,os,sys,zipfile,subprocess,datetime,tempfile
from pathlib import Path
import hearth,verify_release
GAME=Path(__file__).resolve().parent
ZIP292='558c7216e5650c8623751119d3edb87689fe18538a8ffaab6c1a28297aa0892d'
PLACES={291:'HeelKawn_291_Hearth.rbxlx',292:'HeelKawn_292_Homecoming.rbxlx',293:'HeelKawn_293_ThreeFires.rbxlx',294:'HeelKawn_294_DeepRoad.rbxlx',295:'HeelKawn_295_SaltRoads.rbxlx',296:'HeelKawn_296_LanternWard.rbxlx',297:'HeelKawn_297_Witness.rbxlx',298:'HeelKawn_298_Homesteads.rbxlx',299:'HeelKawn_299_HighCouncil.rbxlx',300:'HeelKawn_300_OathRoads.rbxlx',301:'HeelKawn_301_Covenant.rbxlx'}
def roots():
    home=Path.home()
    yield home
    if os.name=='nt':
        import ctypes,string
        for letter in string.ascii_uppercase:
            base=Path(letter+':\\')
            if ctypes.windll.kernel32.GetDriveTypeW(str(base))==3:
                yield base
def search(root,version):
    # Walk only folder names until we find a matching game installation.
    skip={'$recycle.bin','windows','program files','program files (x86)','system volume information','node_modules','.git','__pycache__'}
    for path,dirs,files in os.walk(root,followlinks=False):
        path=Path(path)
        for d in dirs[:]:
            child=path/d
            try:
                if d.lower() in skip or child.is_symlink() or getattr(child.lstat(),'st_file_attributes',0)&1024:
                    dirs.remove(d)
            except OSError:dirs.remove(d)
        if PLACES[version] in files:
            db=path/'My_World'/'world.sqlite3'
            if db.is_file() and not db.is_symlink():
                try:yield db.stat().st_mtime,path
                except OSError:pass
def findcopy(game,version,locations=None):
    if any((game/n).exists() for n in ('My_World','Resident_Minds')):raise ValueError('Destination already has progress. Reopen it normally or extract to another folder.')
    checked=set()
    for folder in roots() if locations is None else locations:
        print('Looking for HK'+str(version)+' under',folder,flush=True)
        for _,where in sorted(search(folder,version),reverse=True):
            if where in checked:continue
            checked.add(where)
            print('Checking',where,flush=True)
            try:hearth.import291(game,where)
            except Exception as e:
                print('Could not copy:',e,flush=True)
                if (game/'Resident_Minds').exists() or (game/'My_World').exists():raise
            else:
                print('Copied a committed world from',where,flush=True)
                return where
    raise ValueError('No intact, closed HK'+str(version)+' save found. No new game was started.')
def stage292(folders=None,dest=None):
    name='GPT_HEELKAWN_292_IMPLEMENTATION'
    home=Path.home()
    for where in folders or [Path.cwd(),GAME.parent,GAME.parent.parent,home/'Downloads',home/'Desktop',home/'OneDrive'/'Desktop',home/'Documents',home]:
        for z in where.glob(name+'*.zip'):
            if z.stat().st_size!=23892255 or hashlib.sha256(z.read_bytes()).hexdigest()!=ZIP292:continue
            folder=Path(tempfile.mkdtemp(prefix='HK292-Return-',dir=dest or home))
            with zipfile.ZipFile(z) as archive:archive.extractall(folder)
            return folder/'Game'
    raise ValueError('Put the original HK292 ZIP in Downloads or beside this launcher.')
def main(mode):
    verify_release.verify()
    target=stage292() if mode=='--test-292' else GAME
    source=300 if mode=="--from-300" else 299 if mode=="--from-299" else 298 if mode=="--from-298" else 297 if mode=="--from-297" else 296 if mode=="--from-296" else 295 if mode=='--from-295' else 294 if mode=='--from-294' else 293 if mode=='--from-293' else 292 if mode=='--from-292' else 291
    findcopy(target,source)
    print('Keep this folder for later sessions:',target.parent,flush=True)
    return subprocess.call([sys.executable,'-B','-u',str(target/'launch_unified.py')],cwd=target)
if __name__=='__main__':
    try:
        if sys.argv[1:] not in (['--test-292'],['--from-291'],['--from-292'],['--from-293'],['--from-294'],['--from-295'],['--from-296'],['--from-297'],['--from-298'],['--from-299'],['--from-300']):raise ValueError('Choose --test-292, --from-291 or --from-292 , --from-293 or --from-294 or --from-295 or --from-296 or --from-297 or --from-298 or --from-299')
        sys.exit(main(sys.argv[1]))
    except Exception as exc:print('STOPPED:',exc);sys.exit(1)
