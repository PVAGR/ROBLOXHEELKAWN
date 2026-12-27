"""Local operational safeguards. Backups are private, never auto-restored."""
from contextlib import contextmanager, closing
from pathlib import Path
import os, sqlite3, time, uuid, re

@contextmanager
def instance_guard(database):
    """OS-released advisory lock, shared by server and future installer."""
    database=Path(database).resolve()
    database.parent.mkdir(parents=True,exist_ok=True)
    path=database.with_name(database.name+'.instance.lock')
    with path.open('a+b') as f:
        if f.seek(0,2)==0:f.write(b'\0');f.flush()
        f.seek(0)
        try:
            if os.name=='nt':
                import msvcrt
                msvcrt.locking(f.fileno(),msvcrt.LK_NBLCK,1)
            else:
                import fcntl
                fcntl.flock(f.fileno(),fcntl.LOCK_EX|fcntl.LOCK_NB)
        except OSError as exc:raise RuntimeError('This mind is already open in another cooperating HeelKawn process.') from exc
        try:yield
        finally:
            f.seek(0)
            if os.name=='nt':msvcrt.locking(f.fileno(),msvcrt.LK_UNLCK,1)
            else:fcntl.flock(f.fileno(),fcntl.LOCK_UN)


def inspect(path):
    path=Path(path).resolve()
    with closing(sqlite3.connect(path.as_uri()+'?mode=ro',uri=True,timeout=10)) as c:
        if c.execute('PRAGMA quick_check').fetchone()[0]!='ok':raise ValueError('Database integrity check failed')
        identity=c.execute("SELECT value FROM config WHERE key='identity'").fetchone()
        if not identity or not identity[0]:raise ValueError('Missing mind identity')
        return {'identity':identity[0], 'messages':c.execute('SELECT COUNT(*) FROM messages').fetchone()[0]}


def backup_directory(database):
    p=Path(database).resolve()
    return p.parent/(p.name+'.backups')


def _snapshots(folder):
    if not folder.is_dir():return []
    return sorted((p for p in folder.iterdir() if p.is_file() and not p.is_symlink() and re.fullmatch(r'auto-\d{20}-[0-9a-f]{12}\.sqlite3',p.name)),reverse=True)


def backup(database, *, now=None, interval=86400, retain=3, force=False):
    """SQLite online snapshot, including committed WAL data. Keep only our own verified rolling copies."""
    if retain<1:raise ValueError('At least one verified snapshot required')
    database=Path(database).resolve(); now=time.time() if now is None else now
    folder=backup_directory(database); folder.mkdir(mode=0o700,parents=True,exist_ok=True)
    if folder.is_symlink():raise ValueError('Backup directory cannot be a symlink')
    if not force:
        for p in _snapshots(folder):
            if now-int(p.name.split('-')[1])/1_000_000 < interval:
                try:
                    meta=inspect(p)
                    if meta['identity']==inspect(database)['identity']:return None
                except (sqlite3.Error,ValueError,OSError):pass
    token=uuid.uuid4().hex[:12]; dest=folder/f'auto-{int(now*1_000_000):020d}-{token}.sqlite3'
    temp=folder/(dest.name+'.partial')
    try:
        fd=os.open(temp,os.O_CREAT|os.O_EXCL|os.O_WRONLY,0o600);os.close(fd)
        with closing(sqlite3.connect(database.as_uri()+'?mode=ro',uri=True,timeout=10)) as src, closing(sqlite3.connect(temp,timeout=10)) as dst:
            src.execute('BEGIN')
            identity=src.execute("SELECT value FROM config WHERE key='identity'").fetchone()[0]
            count=src.execute('SELECT COUNT(*) FROM messages').fetchone()[0]
            src.backup(dst,pages=128,sleep=.05);dst.commit()
            src.rollback()
        meta=inspect(temp)
        if meta!={'identity':identity,'messages':count}:raise ValueError('Backup snapshot verification failed')
        # Windows FlushFileBuffers requires a write-capable descriptor.
        # r+b does not truncate the verified SQLite snapshot.
        with temp.open('r+b') as f:os.fsync(f.fileno())
        os.replace(temp,dest)
    finally:
        if temp.exists():temp.unlink()
    good=[]
    for p in _snapshots(folder):
        try:
            if inspect(p)['identity']==identity:good.append(p)
        except (sqlite3.Error,ValueError,OSError):pass
    for p in good[retain:]:p.unlink()
    return {'file':dest.name,**meta,'scope':'Verified local SQLite snapshot; no automatic restore.'}


def ensure_upgrade_committed(database):
    """Do not start a partially installed Generation One source tree."""
    import json
    folder=Path(__file__).resolve().parent/'.heelkawn_gen1_upgrade'
    if not folder.exists():return
    journal=folder/'journal.json'
    if not journal.is_file() or json.loads(journal.read_text(encoding='utf-8')).get('status')!='committed':
        raise RuntimeError('Unfinished upgrade. Do not start HeelKawn; run the installer recovery first.')
