"""HK315: one launcher, explicit durable world selection, no automatic deletion."""
from pathlib import Path
import argparse,sys,traceback,uuid
import launch_heelkawn as launch
import named_worlds as worlds
from recovery_315 import reconcile

def recent(base):
    """Display modification order only. Validate the selected world separately."""
    def stamp(n):
        try:
            folder=worlds.slot(base,n)
            home=folder/'My_World'
            db=home/'world.sqlite3'
            if not home.is_symlink() and not db.is_symlink() and db.is_file():return db.stat().st_mtime
        except (ValueError,OSError):
            pass
        return 0
    return sorted(((stamp(n),n) for n in worlds.names(base)),reverse=True)

def restore_pick(base):
    """Restore a closed backup into a new named slot; never replace the original."""
    folder=base/'Backups'
    if folder.is_symlink():raise ValueError('Linked backup directory refused')
    rows=sorted((p for p in folder.iterdir() if p.is_dir() and not p.is_symlink()),key=lambda p:p.name) if folder.is_dir() else []
    if not rows:
        print('No backups available.');return None
    for i,p in enumerate(rows,1):print(f'  #{i}   {p.name}')
    choice=input('Backup #number, or Enter to cancel > ').strip()
    if not choice:return None
    if not choice.startswith('#') or not choice[1:].isascii() or not choice[1:].isdigit() or len(choice)>9 or not 1<=int(choice[1:])<=len(rows):raise ValueError('Choose a displayed backup #number')
    name=input('New world name (existing worlds will not be overwritten) > ').strip()
    if not name:return None
    dest=worlds.slot(base,name)
    if name.lower()=='backups':raise ValueError('Reserved name')
    state=worlds.copy_closed(rows[int(choice[1:])-1],dest)
    print('Restored copy:',dest,'generation/tick',state)
    return name

def pick(base):
    from datetime import datetime
    rows=recent(base)
    print('Local worlds, ordered by database modification time')
    for i,(ts,n) in enumerate(rows,1):
        label=datetime.fromtimestamp(ts).strftime('%Y-%m-%d %H:%M') if ts else 'No database found'
        print(f'  #{i}   {label}   {n}')
    if not rows:print('  No local worlds yet.')
    while True:
        answer=input('Enter #1 or an existing world name, NEW name, BACKUP name, RESTORE, or Enter to cancel > ').strip()
        if not answer:return None,False
        if answer.upper()=='RESTORE':
            try:
                name=restore_pick(base)
                if name:return name,False
            except (OSError,ValueError,RuntimeError) as exc:
                print('Restore not created:',launch.b.safe_error(exc))
            continue
        if answer.upper().startswith('BACKUP '):
            try:
                target,state=worlds.backup(base,answer[7:].strip())
                print('Backup:',target,'generation/tick',state)
            except (OSError,ValueError,RuntimeError) as exc:
                print('Backup not created:',launch.b.safe_error(exc))
            continue
        if answer.startswith('#'):
            key=answer[1:]
            if key.isascii() and key.isdigit() and len(key)<=8 and 1<=int(key)<=len(rows):
                return rows[int(key)-1][1],False
            print('Choose a number shown above, including the #.')
            continue
        if answer.upper()=='NEW':return 'Dev-'+uuid.uuid4().hex,True
        new=answer.upper().startswith('NEW ')
        return (answer[4:].strip() if new else answer),new

def main(args=None):
    parser=argparse.ArgumentParser(description='HeelKawn named worlds')
    group=parser.add_mutually_exclusive_group()
    group.add_argument('--fresh',action='store_true',help='Explicitly start a new isolated development world')
    group.add_argument('--choose',action='store_true',help='Prompt for a named world')
    group.add_argument('--restore-qwen',action='store_true')
    group.add_argument('--check',action='store_true')
    group.add_argument('--list',action='store_true')
    group.add_argument('--new',metavar='NAME')
    group.add_argument('--world',metavar='NAME')
    group.add_argument('--backup',metavar='NAME')
    group.add_argument('--verify',metavar='NAME',help='Read only saved and live bridge evidence')
    group.add_argument('--import',dest='source',metavar='CLOSED_WORLD_DIRECTORY')
    parser.add_argument('--as',dest='destination')
    parser.add_argument('--closed-source',action='store_true',help='Confirm source Studio and launcher are stopped')
    options=parser.parse_args(args)
    for stream in (sys.stdout,sys.stderr):
        if hasattr(stream,'reconfigure'):stream.reconfigure(errors='replace')
    try:
        if options.check:
            print('Verified',launch.verify(),'runtime files');return 0
        base=worlds.root()
        if options.verify:
            from VERIFY_WORLD import audit
            _,ok=audit(worlds.slot(base,options.verify));return 0 if ok else 2
        with worlds.lock(base):
            if options.restore_qwen:
                launch.verify()
                ready=reconcile(base,worlds.names(base),launch.b,manual=True)
                print('No unresolved holds. Start HeelKawn normally. Qwen availability is checked at launch.' if ready else 'Hold retained. Close launchers and Ollama or restart Windows. No world data was removed.')
                return 0 if ready else 1
            if options.list:
                print('\n'.join(worlds.names(base)) or 'No named worlds');return 0
            if options.backup:
                target,state=worlds.backup(base,options.backup);print('Backup:',target,'generation/tick',state);return 0
            if options.source:
                if not options.destination or not options.closed_source:raise ValueError('Import requires --as NAME and --closed-source after stopping the source launcher and Studio')
                dest=worlds.slot(base,options.destination)
                if dest.name.lower()=='backups':raise ValueError('Reserved name')
                print('Imported',worlds.copy_closed(Path(options.source),dest),'into',dest);return 0
            name=options.new or options.world
            new=options.new is not None
            if name is None and options.fresh:
                name='Dev-'+uuid.uuid4().hex;new=True
                print('Starting a fresh development world. No previous save is loaded.',flush=True)
            if name is None and not options.choose:
                launch.verify()
                from world_menu import run
                run(base,launch,allow_tutor=True)
                return 0
            if name is None:
                name,new=pick(base)
                if name is None:return 0
            folder=worlds.slot(base,name)
            if folder.name.lower()=='backups':raise ValueError('Reserved name')
            # Verify the package before creating a slot, so a damaged release
            # does not leave an empty world behind.
            launch.verify()
            if new:folder.mkdir(exist_ok=False)
            else:
                gen,tick,*_=worlds.validate(folder)
                print('Resuming',name,'generation',gen,'tick',tick,flush=True)
            print('World files:',folder,'| Never deleted on launcher exit.',flush=True)
            print('Keep this window open while playing. Stop Studio before closing it; saving is optional.',flush=True)
            # Do not evade an unresolved model request by switching world slots.
            hold=not reconcile(base,worlds.names(base),launch.b)
            launch.main(folder,allow_existing=not new,allow_tutor=not hold)
            return 0
    except KeyboardInterrupt:
        print('Session stopped; world retained.',flush=True);return 0
    except Exception as exc:
        try:(launch.ROOT/'STARTUP_ERROR.txt').write_text(traceback.format_exc(),encoding='utf-8')
        except OSError:pass
        print('STARTUP FAILED:',launch.b.safe_error(exc),flush=True);return 1
if __name__=='__main__':sys.exit(main())
