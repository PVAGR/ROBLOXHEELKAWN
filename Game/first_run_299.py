"""Windows startup. Only a clean extraction may adopt a prior installation."""
from pathlib import Path
import os
import RETURN_WORLD as versions
import hearth

def find_saves(roots):
    seen=set()
    for base in roots:
        if not base.is_dir():continue
        for folder,dirs,files in os.walk(base,followlinks=False):
            current=Path(folder)
            for name in dirs[:]:
                p=current/name
                try:
                    if name.lower() in {'.git','node_modules','resident_minds','complete_embedded_source','vendor','my_world','$recycle.bin'} or p.is_symlink() or getattr(p.lstat(),'st_file_attributes',0)&1024:dirs.remove(name)
                except OSError:dirs.remove(name)
            if not any(n.endswith('.rbxlx') for n in files):continue
            db=current/'My_World'/'world.sqlite3'
            if not db.is_file() or db.is_symlink() or db.parent.is_symlink():continue
            for build,place in reversed(list(versions.PLACES.items())):
                if place in files and current.resolve() not in seen:
                    seen.add(current.resolve())
                    yield db.stat().st_mtime,build,current
                    break

def pick(rows):
    # No special GUI package needed for the usual single HK298 migration.
    import tkinter as tk
    from tkinter import filedialog
    win=tk.Tk();win.title('HeelKawn   /   Choose a world');win.geometry('735x365')
    win.configure(bg='#14292b');win.resizable(True,False)
    def label(text,size=11):
        tk.Label(win,text=text,font=('Segoe UI',size),bg='#14292b',fg='#f7e8c8',anchor='w').pack(fill='x',padx=20,pady=6)
    label('Choose a local world',19)
    label('Your original stays in its folder. The copy will open in the game menu.')
    box=tk.Listbox(win,height=6,bg='#203d3f',fg='#f7e8c8',font=('Segoe UI',10),selectbackground='#427466',borderwidth=0,exportselection=False)
    import datetime
    for m,b,p in rows:box.insert('end',f"  HK{b}     {datetime.datetime.fromtimestamp(m):%d %b %Y  %H:%M}     {p}")
    box.pack(fill='x',padx=20,pady=6)
    if rows:box.selection_set(0)
    else:box.insert('end','  No earlier worlds found here. Browse to a game folder or start fresh.')
    bar=tk.Frame(win,bg='#14292b');bar.pack(fill='x',padx=20,pady=20)
    choice=[]
    def use(folder):
        choice.append(folder)
        win.destroy()
    def browse():
        folder=filedialog.askdirectory(parent=win,title='Select the previous HeelKawn folder')
        if folder:use(Path(folder))
    def accept():
        if rows and box.curselection():use(rows[box.curselection()[0]][2])
    def button(text,command):
        tk.Button(bar,text=text,command=command,padx=14,pady=9,font=('Segoe UI',10,'bold'),bg='#edc27c',fg='#13252b').pack(side='left',padx=5)
    if rows:button('Continue selected',accept)
    button('Browse folders',browse)
    button('Start fresh',lambda:use(None))
    win.mainloop()
    if not choice:raise SystemExit(0)
    return choice[0]

def adopt(game,roots=None,choose=pick):
    game=Path(game).resolve()
    if (game/'My_World').exists() or (game/'Resident_Minds').exists():return
    print('First start  /  Looking for your earlier worlds...',flush=True)
    if roots is None:
        home=Path.home()
        roots=[home]
        sibling=game.parent.parent
        if sibling==sibling.parent:
            # Common D: drive layout. Check only adjacent game folders on this drive.
            try:
                roots.extend(p for p in sibling.iterdir() if p.name.upper().startswith(('GPT_HEELKAWN_', 'HK29', 'HEELKAWN')) and not p.is_symlink() and p!=game.parent)
            except OSError:pass
        elif home not in sibling.parents and sibling!=home:roots.append(sibling)
    rows=sorted(find_saves(roots),reverse=True)
    previous=[r for r in rows if r[1]==298]
    if len(previous)==1:
        source=previous[0][2]
    else:
        source=choose(rows)
    if source is None:return
    print('Opening a private copy of',source,flush=True)
    hearth.import291(game,source)
    return source
