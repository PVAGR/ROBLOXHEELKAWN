"""One entry point for normal use; migration is explicit and copy-only."""
import argparse,sqlite3,sys
from contextlib import closing
from pathlib import Path
from migrate import migrate
ROOT=Path(__file__).resolve().parent

def check_archive():
    from creator_archive import archive
    from inheritance import corpus
    a=archive();c=corpus()
    if len(a.entries)!=16 or len(c.paragraphs)!=10549 or len(c.register)!=100:raise ValueError('Intellectual archive count mismatch.')
    return {'writing_files':len(a.entries),'manuscript_paragraphs':len(c.paragraphs),'influence_entries':len(c.register)}

def inspect(source):
    source=Path(source).resolve()
    with closing(sqlite3.connect(source.as_uri()+'?mode=ro',uri=True)) as c:
        if c.execute('PRAGMA quick_check').fetchone()[0]!='ok':raise ValueError('Source database integrity check failed.')
        identity=c.execute("SELECT value FROM config WHERE key='identity'").fetchone()[0]
        count=c.execute("SELECT COUNT(*) FROM messages WHERE role='human'").fetchone()[0]
        model=c.execute("SELECT value FROM config WHERE key='model'").fetchone()[0]
    return {'identity':identity,'human_messages':count,'model':model}

def choose_source():
    print('Choose your existing PERSONAL mind.sqlite3 (not a validation database). Cancel to stop.',flush=True)
    try:
        import tkinter as tk
        from tkinter import filedialog
        root=tk.Tk();root.withdraw()
        try:
            root.attributes('-topmost',True)
            value=filedialog.askopenfilename(parent=root,title='Choose your existing personal mind.sqlite3',initialdir=str(ROOT.parent),filetypes=[('SQLite mind','*.sqlite3'),('Database','*.db'),('All files','*.*')])
        finally:root.destroy()
    except (ImportError,RuntimeError):value=input('Exact path to your existing personal mind.sqlite3 (blank cancels): ').strip().strip('"')
    except Exception as exc:
        # Headless Python or unavailable desktop dialog: ask only for the exact path.
        print('File picker unavailable:',exc,flush=True);value=input('Exact personal database path (blank cancels): ').strip().strip('"')
    return Path(value) if value else None

def prepare(target,source=None,new=False,enable=True):
    target=Path(target)
    if target.exists():
        if source is not None or new:raise FileExistsError('Existing foundation mind will not be overwritten.')
        return target
    if source is None and not new:raise ValueError('Choose your existing database or explicitly create a separate new mind.')
    if source is not None and new:raise ValueError('Choose copy OR new mind.')
    if source is not None:migrate(source,target)
    from mind import Mind
    m=Mind(target);m.ouroboros.enable(enable)
    return target

def main():
    p=argparse.ArgumentParser();p.add_argument('--source',type=Path);p.add_argument('--new',action='store_true');p.add_argument('--port',type=int,default=8765);p.add_argument('--no-browser',action='store_true');a=p.parse_args()
    target=ROOT/'data'/'mind.sqlite3'
    from operations import ensure_upgrade_committed
    ensure_upgrade_committed(target)
    print('HeelKawn Foundation: checking original archive...',flush=True);print(check_archive(),flush=True)
    if target.exists():
        if a.source is not None or a.new:raise FileExistsError('Existing foundation mind will not be overwritten.')
    else:
        source=a.source
        if source is None and not a.new:
            source=choose_source()
            if source is None:print('Cancelled. No mind created or modified.');return 0
        if source is not None:
            meta=inspect(source);print('Selected mind:',source,'\nIdentity:',meta['identity'],'\nHuman messages:',meta['human_messages'],'\nModel:',meta['model'],flush=True)
            print('A copy will be used. Original database remains unchanged.',flush=True)
        prepare(target,source,a.new)
    from app import serve
    serve(target,a.port,not a.no_browser)
    return 0

if __name__=='__main__':
    try:raise SystemExit(main())
    except Exception as exc:print('Foundation startup stopped:',exc,flush=True);raise SystemExit(1)
