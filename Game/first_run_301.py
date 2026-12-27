"""HK302 startup fix for the Covenant world. Never crawl the Windows user profile."""
from pathlib import Path
from datetime import datetime
from itertools import islice
import os, sqlite3
from contextlib import closing
import RETURN_WORLD as versions
import hearth

def safe(p):
    try:
        return not p.is_symlink() and not (getattr(p.lstat(),'st_file_attributes',0)&1024)
    except OSError:
        return False

def nearby(game):
    base=game.parent.parent
    places=[base]
    if base.name.upper().startswith(('GPT_HEELKAWN','HK302','HEELKAWN')):
        places.append(base.parent)
    # Exact sibling paths only. No directory enumeration, cloud drives, or GUI startup.
    for parent in places:
        for n in (301,300):
            for name in (f'GPT_HEELKAWN_{n}_IMPLEMENTATION',f'HK{n}'):
                p=parent/name
                yield p
                yield p/name

def find_saves(roots,explicit=True):
    seen=set()
    def candidates(base):
        yield base
        if explicit and safe(base):
            try:
                with os.scandir(base) as entries:
                    for entry in islice(entries,128):
                        if entry.is_dir(follow_symlinks=False):yield Path(entry.path)
            except OSError:pass
    for base in roots:
        for p in candidates(Path(base)):
            if not safe(p):continue
            for game in (p/'Game',p):
                if game in seen or not safe(game):continue
                seen.add(game)
                db=game/'My_World'/'world.sqlite3'
                if not safe(db.parent) or not safe(db) or not db.is_file():continue
                for build,place in reversed(list(versions.PLACES.items())):
                    if (game/place).is_file():
                        yield db.stat().st_mtime,build,game
                        break

def pick(rows):
    print('\nChoose a world in this window. The old folder stays intact.',flush=True)
    for j,(mtime,build,folder) in enumerate(rows,1):
        print(f'  {j}   HK{build}   {datetime.fromtimestamp(mtime):%Y-%m-%d %H:%M}   {folder}',flush=True)
    if not rows:print('No nearby saved world selected. You can drag your old folder here and press Enter.')
    while True:
        try:answer=input('Type a number or paste the old folder path. F = fresh world, Q = exit > ').strip().strip('"')
        except EOFError:raise SystemExit(0)
        if answer.lower()=='q':raise SystemExit(0)
        if answer.lower()=='f':return None
        if answer.isdecimal() and len(answer)<5 and 1<=int(answer)<=len(rows):return rows[int(answer)-1][2]
        if answer and Path(answer).is_dir():return Path(answer)
        print('Select an existing folder, or use F or Q.',flush=True)

def adopt(game,roots=None,choose=pick):
    game=Path(game).resolve()
    if (game/'My_World').exists():return
    if (game/'Resident_Minds').exists():raise ValueError('Resident history exists without its world. Preserve this folder and use a clean extraction.')
    print('First start  /  Checking nearby HK301 and HK300 folders only...',flush=True)
    rows=sorted(find_saves(nearby(game) if roots is None else roots,explicit=roots is not None),reverse=True)
    candidates=[]
    for row in rows:
        db=row[2]/'My_World'/'world.sqlite3'
        try:
            if any(db.parent.glob('world.sqlite3-*')):raise ValueError('Close the previous Studio and launcher.')
            with closing(sqlite3.connect(db.resolve().as_uri()+'?mode=ro',uri=True,timeout=.2)) as c:
                info=c.execute('SELECT generation,tick FROM checkpoints ORDER BY generation DESC LIMIT 1').fetchone()
            if not info:
                print('No committed save in',row[2],flush=True)
                continue
            print(f'Found HK{row[1]}   /   save {info[0]}   /   tick {info[1]}   /   {row[2]}',flush=True)
            candidates.append(row)
        except (OSError,sqlite3.Error,ValueError) as exc:
            print('Cannot inspect',db,'-',exc,flush=True)
            candidates.append(row)
    source=candidates[0][2] if len(candidates)==1 and candidates[0][1] in (300,301) else choose(candidates)
    while source is not None:
        print('Copying closed world and resident records from',source,flush=True)
        try:hearth.import291(game,source)
        except (ValueError,sqlite3.Error,OSError) as exc:
            if choose is not pick or (game/'My_World').exists() or (game/'Resident_Minds').exists():raise
            print('Import stopped.',exc,flush=True)
            source=choose(candidates)
            continue
        print('World copied. Opening Studio...',flush=True)
        return source
    print('Starting fresh by explicit selection.',flush=True)
