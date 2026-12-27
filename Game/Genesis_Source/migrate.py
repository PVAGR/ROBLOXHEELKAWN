"""Copy an existing mind using SQLite's backup API; never overwrite either mind."""
import sqlite3, sys, os
from contextlib import closing
from pathlib import Path
ROOT=Path(__file__).resolve().parent

def migrate(source, target):
    source=Path(source).resolve(); target=Path(target).resolve()
    if not source.is_file(): raise FileNotFoundError(source)
    if target.exists(): raise FileExistsError('Destination already exists; refusing to overwrite '+str(target))
    target.parent.mkdir(parents=True,exist_ok=True)
    tmp=target.with_name(target.name+'.migration.tmp')
    if tmp.exists(): raise FileExistsError(tmp)
    try:
        with closing(sqlite3.connect(source.as_uri()+'?mode=ro',uri=True)) as src, closing(sqlite3.connect(tmp)) as dst:
            identity=src.execute("SELECT value FROM config WHERE key='identity'").fetchone()[0]
            src.backup(dst)
            if dst.execute('PRAGMA integrity_check').fetchone()[0]!='ok': raise ValueError('Backup integrity failed')
            if dst.execute("SELECT value FROM config WHERE key='identity'").fetchone()[0]!=identity: raise ValueError('Identity mismatch')
        # Close explicitly before rename on Windows.
        # Hard link provides no-overwrite atomic installation on local NTFS/ext4.
        os.link(tmp,target)
        print('Preserved identity:',identity)
    finally:
        if tmp.exists(): tmp.unlink()
    return identity

if __name__=='__main__':
    target=ROOT/'data'/'mind.sqlite3'
    # Never guess which of multiple personal minds is authoritative. Explicit source required.
    try:
        if target.exists(): print('A mind already exists in HeelKawn Foundation. No migration performed.'); sys.exit(1)
        print('Close any previous Genesis before continuing. Enter the most recent personal database (choose your actual most recent personal mind, not a validator database). Original database will not be modified.')
        value=input('Exact personal database path: ').strip().strip('"')
        if not value: raise ValueError('No source path supplied; no migration performed.')
        migrate(Path(value),target)
    except Exception as e: print('Migration stopped:',e); sys.exit(1)
