"""Explicit, durable local world slots. Never search for or delete old sessions."""
import os, re, sqlite3, shutil, tempfile, uuid, hashlib, stat
from contextlib import contextmanager, closing
from pathlib import Path
from local_checkpoint import Store

NAME = re.compile(r'[A-Za-z0-9][A-Za-z0-9_-]{0,47}\Z')

def root():
    return Path(os.environ.get('HEELKAWN_WORLD_ROOT') or Path(os.environ.get('LOCALAPPDATA') or Path.home())/'HeelKawn'/'Worlds')

def linked(p):
    """Reject symlinks and Windows reparse points, even on Python 3.10/3.11."""
    try:
        s=Path(p).lstat()
    except FileNotFoundError:
        return False
    return stat.S_ISLNK(s.st_mode) or bool(getattr(s,'st_file_attributes',0)&stat.FILE_ATTRIBUTE_REPARSE_POINT)

def slot(base, name):
    if not NAME.fullmatch(name) or name.lower() in {'con','prn','aux','nul',*[f'com{i}' for i in range(1,10)],*[f'lpt{i}' for i in range(1,10)]}:
        raise ValueError('Use a world name of 1-48 letters, numbers, underscores or hyphens.')
    p=Path(base)/name
    if linked(p):raise ValueError('Linked world directories are not supported')
    return p

@contextmanager
def lock(base):
    """OS-owned lock, automatically released after process exit; never unlink it."""
    base=Path(base);base.mkdir(parents=True,exist_ok=True)
    with (base/'.launcher.lock').open('a+b') as f:
        f.seek(0,2)
        if f.tell()==0:f.write(b'0');f.flush()
        f.seek(0)
        if os.name=='nt':
            import msvcrt
            try:msvcrt.locking(f.fileno(),msvcrt.LK_NBLCK,1)
            except OSError as e:raise RuntimeError('Another HeelKawn launcher is using this world collection.') from e
            try:yield
            finally:f.seek(0);msvcrt.locking(f.fileno(),msvcrt.LK_UNLCK,1)
        else:
            import fcntl
            try:fcntl.flock(f,fcntl.LOCK_EX|fcntl.LOCK_NB)
            except OSError as e:raise RuntimeError('Another HeelKawn launcher is using this world collection.') from e
            try:yield
            finally:fcntl.flock(f,fcntl.LOCK_UN)

def validate(p, committed=False):
    p=Path(p)
    if linked(p) or not p.is_dir():raise ValueError('World directory missing or linked')
    home=p/'My_World'; db=home/'world.sqlite3'; key=home/'local.key'
    if any(linked(x) for x in (home,db,key,p/'Resident_Minds')):raise ValueError('Linked save files are not supported')
    if not key.is_file() or not re.fullmatch('[0-9a-f]{64}',key.read_text(encoding='ascii')):raise ValueError('World key missing or invalid; no replacement created')
    state=Store(db).load()
    if committed and not state[0]:raise ValueError('No committed physical checkpoint in this source')
    return state

def names(base):
    return sorted(p.name for p in Path(base).iterdir() if not linked(p) and p.is_dir() and NAME.fullmatch(p.name) and p.name.casefold()!='backups')

def history_manifest(folder):
    """Hash the complete closed resident ledger tree, not just the physical save."""
    folder=Path(folder)
    if folder.is_symlink():raise ValueError('Linked resident history refused')
    if not folder.exists():return None
    if not folder.is_dir():raise ValueError('Resident history is not a directory')
    result={}
    for f in sorted(folder.rglob('*')):
        if f.is_symlink() or f.name.endswith(('-wal','-journal','-shm')):
            raise ValueError('Resident history linked or still in use; close the source')
        key=f.relative_to(folder).as_posix()
        if f.is_dir():result[key]=None;continue
        if not f.is_file():raise ValueError('Unsupported resident history entry')
        digest=hashlib.sha256()
        with f.open('rb') as stream:
            for block in iter(lambda:stream.read(1024*1024),b''):digest.update(block)
        result[key]=digest.hexdigest()
    return result

def copy_closed(source, dest):
    """Copy a user-selected, closed world into a new slot. Never overwrite."""
    source=Path(source);dest=Path(dest)
    if dest.exists() or dest.is_symlink():raise FileExistsError('Destination exists; choose a new name')
    state=validate(source,committed=True)
    # Legacy launchers have no collection lock. Caller must stop them first.
    for top in (source/'My_World',source/'Resident_Minds'):
        if top.exists():
            for f in top.rglob('*'):
                if f.is_symlink():raise ValueError('Linked source file refused')
                if f.name.endswith(('-wal','-journal','-shm')):raise ValueError('Database sidecar present; close the source and preserve recovery files')
    history=history_manifest(source/'Resident_Minds')
    if dest.parent.is_symlink():raise ValueError('Linked backup directory refused')
    dest.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='.copy-',dir=dest.parent) as d:
        staged=Path(d)/'world';staged.mkdir();home=staged/'My_World';home.mkdir()
        shutil.copy2(source/'My_World/world.sqlite3',home/'world.sqlite3')
        # Key is local access only; preserve the physical envelope and lineage.
        import secrets
        (home/'local.key').write_text(secrets.token_hex(32),encoding='ascii')
        if (source/'Resident_Minds').is_dir():shutil.copytree(source/'Resident_Minds',staged/'Resident_Minds')
        if (validate(staged,True)!=state or validate(source,True)!=state
                or history_manifest(staged/'Resident_Minds')!=history
                or history_manifest(source/'Resident_Minds')!=history):
            raise ValueError('Physical checkpoint or resident history changed during copy; nothing imported')
        # All cooperating writers hold collection lock; never replace an existing slot.
        if dest.exists() or dest.is_symlink():raise FileExistsError('Destination exists; choose a new name')
        staged.rename(dest) # one same-filesystem publication under the collection lock
    return state[:2]

def backup(base,name):
    p=slot(base,name); target=Path(base)/'Backups'/(name+'-'+uuid.uuid4().hex[:12])
    return target,copy_closed(p,target)
