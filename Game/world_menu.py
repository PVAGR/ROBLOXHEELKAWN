"""One private Studio play selects one durable world before simulation starts.
The menu token is ephemeral and never changes a saved world's local.key.
"""
from pathlib import Path
from datetime import datetime
import hmac, os, secrets, tempfile, threading, sqlite3, re, json
from contextlib import closing
import named_worlds as worlds
from local_checkpoint import Store

class WorldMenu:
    def __init__(self, base, token):
        self.base=Path(base); self.token=token
        self.lock=threading.RLock(); self.ready=threading.Event()
        self.folder=None; self.store=None; self.request=None
        self.run=None;self.retired=set();self.unbind=None;self.recover_pending=None
    def authenticate(self,r):
        if not isinstance(r,dict) or not isinstance(r.get('token'),str) or not hmac.compare_digest(r['token'],self.token):
            raise ValueError('unauthorized')
    def list(self,page):
        if type(page) is not int or page<1:raise ValueError('Invalid page')
        rows=[]
        for name in worlds.names(self.base):
            try:
                folder=worlds.slot(self.base,name); home=folder/'My_World'; db=home/'world.sqlite3'; key=home/'local.key'
                if any(worlds.linked(p) for p in (home,db,key,folder/'Resident_Minds')):continue
                stamp=db.stat().st_mtime if db.is_file() else folder.stat().st_mtime
                row=dict(name=name,modified=datetime.fromtimestamp(stamp).strftime('%Y-%m-%d %H:%M'),tick=None,generation=None)
                if not db.is_file():row['problem']='Checkpoint database missing'
                elif not key.is_file():row['problem']='World key missing'
                else:
                    try:
                        if not re.fullmatch('[0-9a-f]{64}',key.read_text(encoding='ascii')):raise ValueError('World key invalid')
                        with closing(sqlite3.connect(db.resolve().as_uri()+'?mode=ro',uri=True,timeout=.2)) as c:
                            val=c.execute('SELECT generation,tick FROM checkpoints ORDER BY generation DESC LIMIT 1').fetchone()
                            row.update(generation=val[0] if val else 0,tick=val[1] if val else 0)
                    except (OSError,ValueError,sqlite3.Error) as exc:row['problem']='Save metadata unavailable: '+str(exc)[:90]
                rows.append((stamp,name,row))
            except (OSError,ValueError):continue
        rows.sort(key=lambda r:(r[0],r[1]),reverse=True); pages=max(1,(len(rows)+39)//40); page=min(page,pages)
        # Select All uses the same filtered snapshot across every page.
        return dict(names=[r[1] for r in rows] if not self.folder else [],worlds=[r[2] for r in rows[(page-1)*40:page*40]],page=page,pages=pages,selected=self.folder.name if self.folder else '')
    def select(self,mode,name):
        if mode not in ('new','load') or not isinstance(name,str) or len(name)>48:raise ValueError('Invalid world selection')
        request=(mode,name)
        if self.folder is not None:
            if request==self.request or (mode=='load' and name==self.folder.name):return dict(name=self.folder.name,selected=True)
            raise ValueError('This session already has a world. Stop Play and restart the launcher to select another.')
        if mode=='new' and not name:name='World-'+datetime.now().strftime('%Y%m%d-%H%M%S')+'-'+secrets.token_hex(2)
        folder=worlds.slot(self.base,name)
        if name.casefold()=='backups':raise ValueError('Reserved world name')
        if mode=='new':
            if any(p.name.casefold()==name.casefold() for p in self.base.iterdir()):raise FileExistsError('World name already exists. Choose another name or Load.')
            with tempfile.TemporaryDirectory(prefix='.new-',dir=self.base) as tmp:
                staged=Path(tmp)/'world'; staged.mkdir(); home=staged/'My_World';home.mkdir()
                Store(home/'world.sqlite3',create=True)
                (home/'local.key').write_text(secrets.token_hex(32),encoding='ascii')
                if folder.exists() or folder.is_symlink():raise FileExistsError('World name already exists')
                staged.rename(folder)
        else:worlds.validate(folder)
        store=Store(folder/'My_World/world.sqlite3')
        self.folder=folder;self.store=store;self.request=request;self.ready.set()
        return dict(name=folder.name,selected=True)
    def delete_many(self,r):
        names=r.get('names')
        if self.folder is not None or not self.run:
            raise ValueError('Choose saves at the main menu before opening a world')
        if (not isinstance(names,list) or not 1<=len(names)<=40
                or type(r.get('confirm')) is not int or r['confirm']!=len(names)
                or any(not isinstance(n,str) or not worlds.NAME.fullmatch(n) or n.casefold()=='backups' for n in names)
                or len(set(names))!=len(names)):
            raise ValueError('Confirm the selected worlds before removal')
        # The lock is held by call(). Only explicit names are ever moved.
        # Preserve the single-slot protections, including pending Qwen turns.
        removed,failed=[],[]
        available=set(worlds.names(self.base))
        for name in names:
            try:
                self.manage(dict(op='menu_delete',name=name,confirm=name),available)
                removed.append(name)
            except (OSError,ValueError,RuntimeError) as exc:
                failed.append(dict(name=name,error=str(exc)[:180]))
        return dict(removed=removed,failed=failed)

    def _world(self,name,available=None):
        if not isinstance(name,str) or name.casefold()=='backups':raise ValueError('Choose a saved world')
        p=worlds.slot(self.base,name)
        if name not in (available if available is not None else worlds.names(self.base)):raise ValueError('Refresh the list and choose a saved world')
        if self.folder is not None and self.folder==p:raise ValueError('Save and stop Play before managing this world')
        for item in (p,p/'My_World',p/'Resident_Minds',p/'My_World'/'world.sqlite3',p/'My_World'/'local.key'):
            if worlds.linked(item):raise ValueError('Linked save paths cannot be managed')
        return p

    def manage(self,r,available=None):
        op=r['op'];name=r.get('name');p=self._world(name,available)
        if op=='menu_delete':
            if r.get('confirm')!=name:raise ValueError('Confirm the world name before removal')
            # Removal is an atomic directory rename, not a database read or destruction.
            # Corrupt and incomplete slots can therefore be removed without losing evidence.
            marker=p/'Resident_Minds'/'HK276_inference_uncertain.json'
            if not worlds.linked(marker) and marker.exists() and self.recover_pending:
                self.recover_pending(name)
            if worlds.linked(marker) or marker.exists():
                raise ValueError('Pending Qwen protection: exit Ollama once, then refresh and retry. The world has not been removed.')
            parent=self.base/'.Removed'
            if worlds.linked(parent):raise ValueError('Linked archive folder')
            parent.mkdir(exist_ok=True)
            target=parent/(name+'-'+secrets.token_hex(8))
            if target.exists() or worlds.linked(target):raise FileExistsError('Archive collision')
            try:p.rename(target)
            except OSError as exc:raise ValueError('World is still in use or cannot be moved. Close the other session and retry; nothing was deleted.') from exc
            return dict(deleted=True,archive=target.name)
        generation,tick,*_=worlds.validate(p)
        if op=='menu_info':return dict(name=name,generation=generation,tick=tick)
        if (p/'Resident_Minds'/'HK276_inference_uncertain.json').exists():
            raise ValueError('Resolve the pending Qwen turn before moving or copying this world')
        if op=='menu_backup':
            parent=self.base/'Backups'
            if worlds.linked(parent):raise ValueError('Linked backup folder')
            target,state=worlds.backup(self.base,name)
            return dict(backedUp=True,backup=target.name,generation=state[0],tick=state[1])
        if op=='menu_rename':
            label=r.get('to')
            if not isinstance(label,str) or label.casefold()=='backups':raise ValueError('Invalid new name')
            target=worlds.slot(self.base,label)
            if any(x.name.casefold()==label.casefold() for x in self.base.iterdir()):raise ValueError('Name already used')
            p.rename(target)
            return dict(renamed=True,name=label)
        raise ValueError('Invalid menu operation')

    def check_run(self,r):
        self.authenticate(r)
        if self.store is None or r.get('run')!=self.run:raise ValueError('Choose a world in this Play session first')

    def call(self,r):
        self.authenticate(r)
        with self.lock:
            op=r.get('op');run=r.get('run')
            if run is not None and (not isinstance(run,str) or not 1<=len(run)<=64):raise ValueError('Invalid Studio session')
            if run in self.retired:raise ValueError('This Play session has ended')
            if op=='menu_list' and run and run!=self.run:
                if self.folder is not None:
                    if self.run is None:raise ValueError('Older session still active')
                    if self.unbind:self.unbind()
                    self.folder=self.store=self.request=None
                    self.ready.clear()
                if self.run is not None:self.retired.add(self.run)
                self.run=run
            if self.run!=run:raise ValueError('Refresh the world list in this Play session')
            if op=='menu_list':return self.list(r.get('page',1))
            if op=='menu_select':return self.select(r.get('mode'),r.get('name'))
            if op=='menu_delete_many':return self.delete_many(r)
            return self.manage(r)

def write_private_place(target,text,root):
    """Preload the fixed starting grid in the disposable menu place.

    Keep the template's old revision so restores regenerate their original map.
    Drop its obsolete physics cache so Studio derives collision from the new grid.
    """
    import base64, zlib
    data=text.encode('utf-8')
    def bounds(key):
        marker=b'<BinaryString name="'+key+b'">'
        if data.count(marker)!=1:
            raise ValueError('Fresh terrain template mismatch')
        start=data.index(marker)
        end=data.index(b'</BinaryString>',start)+len(b'</BinaryString>')
        return start,end
    start,end=bounds(b'PhysicsGrid')
    data=data[:start]+data[end:]
    start,end=bounds(b'SmoothGrid')
    with target.open('wb') as out:
        out.write(data[:start])
        out.write(b'<BinaryString name="SmoothGrid">')
        with (root/'WideTerrain/Fresh371.zlib').open('rb') as f:
            decoder=zlib.decompressobj()
            tail=b''
            while block:=f.read(256*1024):
                chunk=tail+decoder.decompress(block)
                split=len(chunk)//3*3
                out.write(base64.b64encode(chunk[:split]))
                tail=chunk[split:]
            out.write(base64.b64encode(tail+decoder.flush()))
            if not decoder.eof or decoder.unused_data:
                raise ValueError('Incomplete fresh terrain grid')
        out.write(b'</BinaryString>')
        out.write(data[end:])


def run(base,launch,allow_tutor=True):
    """Open Studio only after all three local services have bound their ports."""
    import local_checkpoint as cp
    from session_bridge_325 import endpoints,refresh,legacy_clear
    from recovery_325 import recover
    if not legacy_clear():raise RuntimeError('Close the older HeelKawn launcher and Studio first; a legacy service is still listening.')
    token=secrets.token_hex(32);menu=WorldMenu(base,token)
    source=launch.ROOT/'HeelKawn_315_BeyondTheVeil.rbxlx'
    with tempfile.TemporaryDirectory(prefix='HeelKawn-Menu-') as tmp, endpoints(launch.b) as (proxy,http_port,actor_port), cp.start(None,token,port=0,menu=menu) as server:
        worker=threading.Thread(target=server.serve_forever,daemon=True);worker.start()
        stop=threading.Event()
        def unbind():
            svc=proxy.service
            if svc is not None:
                with svc.lock:
                    if svc.active:
                        raise ValueError('Waiting for Qwen to finish. Refresh when the current reply is complete.')
                    marker=launch.b.hold_path(svc.root)
                    if marker.exists():
                        # Only the existing proof-based recovery may archive this marker.
                        recover(base,[menu.folder.name],launch.b,own_idle=True)
                        if not marker.exists():svc.uncertain=False
                    if svc.uncertain or marker.exists():
                        raise ValueError('Qwen protection is held. Exit Ollama once, then Refresh. No save was changed.')
                    svc.external_hold=True
                    svc.retired=True
                    proxy.service=None
                    (svc.root/'HK325_live_bridge.json').unlink(missing_ok=True)
        menu.unbind=unbind
        def recover_pending(name):
            # At the unselected title menu there is no bound inference worker.
            # A previous owner/model epoch must still be proven ended by recover().
            if proxy.service is None:recover(base,[name],launch.b,own_idle=True)
        menu.recover_pending=recover_pending
        def preheat():
            try:launch.warm_model()
            except Exception as e:print('Qwen startup pending:',launch.b.safe_error(e),flush=True)
        try:
            text=source.read_text(encoding='utf-8')
            if f'Workspace:SetAttribute("HeelKawnBuild","HK{launch.b.BUILD}")' not in text:raise ValueError('Studio place and launcher versions do not match')
            for old,new,count in [('Config.LOCAL_CHECKPOINT_TOKEN = nil','Config.LOCAL_CHECKPOINT_TOKEN = "'+token+'"',1),('Config.LOCAL_WORLD_MENU = false','Config.LOCAL_WORLD_MENU = true\nConfig.FRESH_GRID_371 = true',1),('Config.HK304_TUTOR = false','Config.HK304_TUTOR = true',1),('ws://localhost:8767','ws://localhost:'+str(actor_port),1),('http://127.0.0.1:8766','http://127.0.0.1:'+str(http_port),1),('ws://localhost:8768','ws://localhost:'+str(server.socket.getsockname()[1]),2)]:
                if text.count(old)!=count:raise ValueError('World menu template mismatch: '+old)
                text=text.replace(old,new)
            target=Path(tmp)/f'HeelKawn_HK{launch.b.BUILD}_PRIVATE.rbxlx'
            write_private_place(target,text,launch.ROOT)
            threading.Thread(target=preheat,daemon=True).start()
            revision=json.loads((launch.ROOT/'MANIFEST_UNIFIED.json').read_text(encoding='utf-8')).get('development_revision',f'HK{launch.b.BUILD}')
            print(f'{revision} | Opening {target.name}. Press Play and choose a world. Keep this window open.',flush=True)
            launch.open_world(target)
            previous=None;lastWarm=0
            import time
            while True:
                if not menu.ready.wait(.5):continue
                with menu.lock:
                    if not menu.folder:continue
                    if proxy.service is None:
                        launch.b.DATA=menu.folder/'Resident_Minds'
                        service=launch.b.Service(root=launch.b.DATA,require_verified=True,startup_error='Checking installed Qwen')
                        service.external_hold=True
                        live=service.root/'HK325_live_bridge.json'
                        live.parent.mkdir(parents=True,exist_ok=True)
                        live.write_text(json.dumps(dict(port=http_port,pid=os.getpid())),encoding='utf-8')
                        proxy.run=menu.run
                        proxy.service=service
                        print('World selected:',menu.folder.name,flush=True)
                    service=proxy.service
                refresh(service,base,launch)
                if time.monotonic()-lastWarm>=60 and not service.active and service.verified_digest:
                    lastWarm=time.monotonic()
                    threading.Thread(target=preheat,daemon=True).start()
                state=service.connection_status();message=(state['connectionState'],state['connectionError'])
                if message!=previous:print('Qwen:',*message,flush=True);previous=message
                for _ in range(20):
                    if proxy.service is not service:break
                    stop.wait(.5)
        finally:
            stop.set()
            if menu.folder is not None:
                (menu.folder/'Resident_Minds'/'HK325_live_bridge.json').unlink(missing_ok=True)
            server.shutdown();worker.join(5)
