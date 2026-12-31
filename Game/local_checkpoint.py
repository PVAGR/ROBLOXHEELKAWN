"""HK280 isolated physical checkpoint service. Never touches resident minds or DataStore.
Developer-only; prepare creates a new directory, and serve opens ONLY its existing DB.
The host uses the existing WorldSave.Continuity typed envelope, not an action replay log.
"""
import argparse, hashlib, hmac, json, math, os, re, secrets, sqlite3, sys
from pathlib import Path
from contextlib import closing
from collections import OrderedDict
from threading import RLock

ROOT=Path(__file__).resolve().parent
MAX_BYTES=32*1024*1024
CHUNK=24000
FORMAT='heelkawn.local-checkpoint/1'
FIELDS={'version','checksumFormat','revision','writer','savedAt','wire','checksum'}
PHYSICAL={'people','time','stockpile','construction','landWorks','trenches','resources','wildlife','reasoningRandom','kernel','hostLineage','creatorBoard','settlements','footpaths','custodyDrops'}

def strict_json(raw):
    def pairs(rows):
        out={}
        for k,v in rows:
            if k in out:raise ValueError('duplicate JSON key')
            out[k]=v
        return out
    def bad(_):raise ValueError('nonfinite JSON number')
    return json.loads(raw,object_pairs_hook=pairs,parse_constant=bad)

def integer(n):return type(n) is int and 0<=n<9007199254740991

def scalar(v):
    if type(v) is str:
        b=v.encode('utf-8');return b's'+str(len(b)).encode()+b':'+b
    if type(v) is bool:return b'b1' if v else b'b0'
    if type(v) in (int,float):
        n=float(v)
        if not math.isfinite(n):raise ValueError('nonfinite number')
        return b'n'+format(0.0 if n==0 else n,'.17g').encode()+b';'
    raise ValueError('unsupported scalar')

def items(v):
    if isinstance(v,dict):return v.items()
    if isinstance(v,list):return enumerate(v,1)
    raise ValueError('expected table')

def checksum(data):
    """Port of actual Lua computeChecksum, sorting encoded keys bytewise."""
    h=0
    def emit(s):
        nonlocal h
        for c in s:h=(h*131+c)%2147483647
    def walk(v,depth):
        if depth>80:raise ValueError('table too deep')
        rows=sorted((scalar(k),x) for k,x in items(v) if depth or k!='checksum')
        emit(b't'+str(len(rows)).encode()+b'{')
        for k,x in rows:
            emit(k)
            if isinstance(x,(dict,list)):walk(x,depth+1)
            else:emit(scalar(x))
        emit(b'}')
    walk(data,0);return h

def decode_wire(v,depth=0):
    if not isinstance(v,(dict,list)):
        scalar(v);return v
    if depth>80 or not isinstance(v,dict) or set(v)!={'rows'}:raise ValueError('invalid typed wire table')
    rows=v['rows'];out={};prior=None
    if rows=={}:rows=[] # empty Lua tables can arrive as {} or []
    if not isinstance(rows,list):raise ValueError('invalid typed rows')
    for row in rows:
        if not isinstance(row,list) or len(row)!=2:raise ValueError('invalid typed row')
        k,val=row
        if type(k) is str:order=(1,k.encode('utf-8'))
        elif type(k) in (int,float):
            scalar(k);order=(0,k)
        else:raise ValueError('invalid typed key')
        if prior is not None and order<=prior:raise ValueError('noncanonical or duplicate typed key')
        prior=order;out[k]=decode_wire(val,depth+1)
    return out

def inspect_details(raw):
    if not isinstance(raw,bytes) or not 0<len(raw)<=MAX_BYTES:raise ValueError('checkpoint size')
    env=strict_json(raw.decode('utf-8'))
    if not isinstance(env,dict) or set(env)!=FIELDS or env['version']!=2 or type(env['version']) is not int or env['checksumFormat']!='typed-wire-v1' or not integer(env['revision']) or env['revision']<1 or not integer(env['savedAt']) or not isinstance(env['writer'],str) or not env['writer'] or not integer(env['checksum']):raise ValueError('invalid checkpoint envelope')
    if checksum(env)!=env['checksum']:raise ValueError('checkpoint checksum mismatch')
    data=decode_wire(env['wire'])
    if not isinstance(data,dict) or not integer(data.get('simTick')) or not PHYSICAL<=data.keys() or any(not isinstance(data[k],dict) for k in PHYSICAL) or 'continuity' in data:raise ValueError('not an ordinary complete world projection')
    t=data['simTick'];line=data['hostLineage'];world=line.get('world')
    if data['time'].get('tick')!=t or line.get('checkpointTick')!=t or line.get('schema')!='heelkawn.host-context/1' or any(not isinstance(line.get(k),str) or not re.fullmatch(r'[0-9a-f]{32}',line[k]) for k in ('world','branch','run')):raise ValueError('checkpoint lineage/tick mismatch')
    ids=[line[k] for k in ('world','branch','run')]
    if len(set(ids))!=3 or line.get('snapshotStorage')!='available_not_verified' or line.get('mutationJournal')!='unavailable':raise ValueError('invalid checkpoint authority')
    allowed={'schema','world','branch','run','checkpointTick','snapshotStorage','mutationJournal','origin'}
    origin=line.get('origin')
    if origin in ('fork','legacy_restore'):
        allowed.add('restoredTick')
        if not integer(line.get('restoredTick')) or line['restoredTick']>t:raise ValueError('invalid restored tick')
    elif origin!='fresh':raise ValueError('invalid checkpoint origin')
    if origin=='fork':
        allowed.update(('parentBranch','parentRun'))
        parents=[line.get(k) for k in ('parentBranch','parentRun')]
        if any(not isinstance(x,str) or not re.fullmatch(r'[0-9a-f]{32}',x) for x in parents) or len(set(ids+parents))!=5:raise ValueError('invalid checkpoint parents')
    if set(line)!=allowed:raise ValueError('invalid checkpoint scope fields')
    if not isinstance(data['construction'].get('components'),dict):raise ValueError('missing construction components')
    return t,world,line

def inspect(raw):
    t,world,_=inspect_details(raw)
    return t,world

def validate_successor(previous,current):
    """An ordinary local checkpoint may advance its own run or fork exactly
    the most recently loaded checkpoint. The caller holds the database writer
    transaction. This is consistency validation, not authenticated ownership.
    """
    if previous is None:
        if current['origin']!='fresh':raise ValueError('initial checkpoint must be fresh')
        return
    if current['world']!=previous['world'] or current['checkpointTick']<previous['checkpointTick']:
        raise ValueError('checkpoint world/tick conflict')
    if current['run']==previous['run']:
        if {k:v for k,v in current.items() if k!='checkpointTick'}!={k:v for k,v in previous.items() if k!='checkpointTick'}:
            raise ValueError('checkpoint run lineage changed')
        return
    # A restored host receives a new branch and run, linked to the snapshot
    # that it actually loaded. Never allow a stale sibling to supersede it.
    used={previous.get(k) for k in ('world','branch','run','parentBranch','parentRun')}
    if (current['origin']!='fork' or current.get('parentBranch')!=previous['branch']
            or current.get('parentRun')!=previous['run'] or current.get('restoredTick')!=previous['checkpointTick']
            or current['branch'] in used or current['run'] in used):
        raise ValueError('checkpoint fork does not descend from latest generation')

class Store:
    def __init__(self,path,create=False):
        self.path=Path(path)
        self._validated=OrderedDict()
        self._validation_lock=RLock()
        if create:
            with self.path.open('xb'):pass
            with closing(self.connect()) as c:
                c.execute('CREATE TABLE checkpoints (generation INTEGER PRIMARY KEY, tick INTEGER NOT NULL, world TEXT NOT NULL, digest TEXT NOT NULL, raw BLOB NOT NULL)');c.commit()
        elif not self.path.is_file():raise FileNotFoundError('checkpoint database absent; no replacement created')
        with closing(self.connect()) as c:
            if c.execute('PRAGMA quick_check').fetchone()!=('ok',):raise ValueError('checkpoint DB integrity failure')
            self._read(c)
    def connect(self):
        # Mode rw prevents accidentally opening a replacement empty DB on restart.
        c=sqlite3.connect(self.path.resolve().as_uri()+'?mode=rw',uri=True,timeout=5)
        try:
            c.execute('PRAGMA synchronous=FULL')
        except sqlite3.Error:
            # A corrupt DB may fail before the caller's closing() takes over.
            # Release the Windows handle so the menu can still archive the slot.
            c.close()
            raise
        return c
    def _details(self,raw,digest):
        # Every DB read still hashes its actual bytes. Only expensive typed-wire
        # parsing/checksum validation of an identical SHA-256 is reused. Keep
        # metadata only, never retain the potentially large raw checkpoint.
        with self._validation_lock:
            if digest not in self._validated:
                self._validated[digest]=inspect_details(raw)
                if len(self._validated)>3:self._validated.popitem(last=False)
            self._validated.move_to_end(digest)
            tick,world,line=self._validated[digest]
            return tick,world,dict(line)
    def _read_state(self,c):
        rows=c.execute('SELECT generation,tick,world,digest,raw FROM checkpoints ORDER BY generation ASC').fetchall()
        if len(rows)>2:raise ValueError('unexpected checkpoint generations')
        prior=None;prior_gen=0
        for gen,t,w,digest,raw in rows:
            if not integer(gen) or gen<1 or hashlib.sha256(raw).hexdigest()!=digest:raise ValueError('corrupt checkpoint; explicit recovery required')
            tick,world,line=self._details(raw,digest)
            if (tick,world)!=(t,w):raise ValueError('corrupt checkpoint; explicit recovery required')
            if prior is not None:
                if gen!=prior_gen+1:raise ValueError('checkpoint history conflict')
                validate_successor(prior,line)
            elif gen==1:validate_successor(None,line)
            elif len(rows)!=2:raise ValueError('checkpoint history conflict')
            prior=line;prior_gen=gen
        return (rows[-1],prior) if rows else ((0,0,None,None,b''),None)
    def _read(self,c):return self._read_state(c)[0]
    def load(self):
        with closing(self.connect()) as c:return self._read(c)
    def commit(self,expected,raw):
        if not integer(expected):raise ValueError('invalid generation')
        if not isinstance(raw,bytes) or not 0<len(raw)<=MAX_BYTES:raise ValueError('checkpoint size')
        digest=hashlib.sha256(raw).hexdigest();tick,world,line=self._details(raw,digest)
        with closing(self.connect()) as c:
            c.execute('BEGIN IMMEDIATE')
            (gen,oldtick,oldworld,oldhash,old),previous=self._read_state(c)
            if gen and raw==old and expected in (gen-1,gen):return gen # same bytes only
            if gen!=expected:raise ValueError('checkpoint generation conflict; writer must stop')
            validate_successor(previous,line)
            c.execute('INSERT INTO checkpoints VALUES (?,?,?,?,?)',(gen+1,tick,world,digest,raw));c.execute('DELETE FROM checkpoints WHERE generation<?',(gen,));c.commit()
            return gen+1

class Session:
    def __init__(self,store,token):self.store=store;self.token=token;self.read=None;self.upload=None
    def call(self,r):
        if not isinstance(r,dict) or not isinstance(r.get('token'),str) or not hmac.compare_digest(r['token'],self.token):raise ValueError('unauthorized')
        op=r.get('op')
        if op=='idle':
            # Read-only. An in-flight or uncertain dispatch owns its marker.
            marker=self.store.path.parent.parent/'Resident_Minds'/'HK276_inference_uncertain.json'
            return {'idle':not marker.exists()}
        if op=='keeper':
            from keeper_proof_315 import keeper
            return keeper(self.store.path.parent.parent,r.get('site'))
        if op=='chamber':
            from council_proof_301 import panel
            if type(r.get('site')) is not int or not 1<=r['site']<=5:raise ValueError('invalid hall')
            return panel(self.store.path.parent.parent,r['site'])
        if op=='audit':
            from VERIFY_WORLD import audit
            summary={}
            audit(self.store.path.parent.parent,report=summary)
            return summary
        if op=='fault':
            if not integer(r.get('tick')) or not isinstance(r.get('detail'),str):raise ValueError('invalid diagnostic')
            note=dict(build=301,tick=r['tick'],detail=r['detail'][:1800])
            self.store.path.with_name("LAST_SIMULATION_ERROR.txt").write_text("HK301   /   tick "+str(note['tick'])+"\n"+note['detail'],encoding="utf-8")
            print("HK301 simulation paused at tick",note['tick'],flush=True)
            return {'recorded':True}
        if op=='load':
            if self.upload is not None:raise ValueError('upload in progress')
            gen,t,_,_,raw=self.store.load();self.read=raw;return {'generation':gen,'tick':t,'bytes':len(raw)}
        if op=='read':
            at=r.get('offset')
            if self.read is None or not integer(at) or at>=len(self.read) or at%CHUNK:raise ValueError('invalid read offset')
            return {'offset':at,'hex':self.read[at:at+CHUNK].hex()}
        if op=='begin':
            n=r.get('bytes');g=r.get('generation')
            if self.upload is not None or not integer(n) or not 0<n<=MAX_BYTES or not integer(g):raise ValueError('invalid upload')
            self.health={k:r[k] for k in ('tick','proposals','applied','peakMs','heapKB','frameMs') if integer(r.get(k))}
            self.upload=(g,n,bytearray());return {'accepted':True}
        if op=='write':
            if self.upload is None:raise ValueError('no upload')
            g,n,buf=self.upload;s=r.get('hex');at=r.get('offset')
            if not integer(at) or at!=len(buf) or not isinstance(s,str) or len(s)!=2*min(CHUNK,n-at) or at>=n or re.fullmatch('[0-9a-f]+',s) is None:raise ValueError('invalid upload chunk')
            buf.extend(bytes.fromhex(s));return {'bytes':len(buf)}
        if op=='commit':
            if self.upload is None:raise ValueError('no upload')
            g,n,buf=self.upload;self.upload=None
            if len(buf)!=n:raise ValueError('incomplete upload')
            generation=self.store.commit(g,bytes(buf))
            check=self.store.load()
            if check[0]!=generation or check[4]!=buf:raise ValueError("checkpoint readback mismatch")
            try:
                path=self.store.path.with_name("LAST_SESSION.jsonl")
                if path.exists() and path.stat().st_size>256000:path.replace(path.with_suffix(".previous"))
                with path.open("a",encoding="utf-8") as log:
                    log.write(json.dumps(dict(self.health,generation=generation,bytes=len(buf)))+"\n")
            except OSError:pass
            try:
                from creator_digest import write_view
                write_view(self.store.path.parent,generation,bytes(buf))
            except Exception as exc:
                print('Creator report refresh skipped:',str(exc)[:160],flush=True)
            print('World committed | generation',generation,'| bytes',len(buf),flush=True)
            return {'generation':generation,'readback':True,'tick':check[1],'bytes':len(buf)}
        raise ValueError('invalid operation')

def start(store,token,port=8768,menu=None):
    sys.path.insert(0,str(ROOT/'vendor'))
    from websockets.sync.server import serve
    from websockets.exceptions import ConnectionClosed
    def handler(ws):
        # Dedicated socket. No sound request can enter a save transaction.
        if getattr(getattr(ws,"request",None),"path",None)=="/sounds":
            try:
                from Soundscape_314 import mixer
                mixer.listen(ws,token)
            except (ConnectionClosed,ValueError,TypeError):pass
            return
        s=Session(store,token) if menu is None else None
        try:
            for raw in ws:
                ident=None
                try:
                    if not isinstance(raw,str) or len(raw.encode('utf-8'))>60000:raise ValueError('invalid request size')
                    r=strict_json(raw);ident=r.get('id');
                    if not isinstance(ident,str) or not 0<len(ident)<=64:raise ValueError('request id')
                    if menu is not None and r.get('op') in ('menu_list','menu_select','menu_info','menu_rename','menu_backup','menu_delete','menu_delete_many'):
                        result=menu.call(r)
                    else:
                        if menu is None:result=s.call(r)
                        else:
                            with menu.lock:
                                menu.check_run(r)
                                if s is None:s=Session(menu.store,token)
                                if s.store is not menu.store:raise ValueError('Reopen the current world')
                                result=s.call(r)
                except Exception as e:result={'error':str(e)[:200]}
                ws.send(json.dumps({'id':ident,'result':result},ensure_ascii=True,separators=(',',':')))
        except ConnectionClosed:pass
    return serve(handler,'127.0.0.1',port,origins=[None],compression=None,max_size=60000,open_timeout=5,close_timeout=2)

def prepare(dest):
    from verify_release import verify
    verify(ROOT)
    dest=Path(dest).resolve();dest.mkdir(parents=True,exist_ok=False)
    token=secrets.token_hex(32);src=(ROOT/'HeelKawn_292_Homecoming.rbxlx').read_text(encoding='utf-8')
    anchor='Config.LOCAL_CHECKPOINT_TOKEN = nil'
    if src.count(anchor)!=1:raise ValueError('world template mismatch')
    src=src.replace(anchor,'Config.LOCAL_CHECKPOINT_TOKEN = "'+token+'"',1)
    # Dedicated full-world diagnostic, no published or ordinary player launch.
    from prepare_native_280 import variant
    src=variant(src,True)
    path=dest/'PRIVATE_HK291_LOCAL_CHECKPOINT_NO_INFERENCE.rbxlx';path.write_text(src,encoding='utf-8')
    Store(dest/'physical.sqlite3',create=True)
    (dest/'local_checkpoint_token.txt').write_text(token,encoding='ascii')
    (dest/'README.txt').write_text('PRIVATE isolated development only. Do not share the generated place, token or DB. Run local_checkpoint.py serve with this directory only on qualified developer hardware. No inference starts. This path covers ordinary world/NPC state, not separate player saves. Do not use original private saves.\n')
    return path

def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('mode',choices=('prepare','serve','inspect'));ap.add_argument('directory',type=Path);a=ap.parse_args()
    if a.mode=='prepare':print(prepare(a.directory));return
    d=a.directory.resolve();store=Store(d/'physical.sqlite3')
    if a.mode=='inspect':
        gen,t,world,digest,raw=store.load();print(json.dumps(dict(generation=gen,tick=t,world=world,sha256=digest,bytes=len(raw))));return
    token=(d/'local_checkpoint_token.txt').read_text('ascii').strip()
    if not re.fullmatch(r'[0-9a-f]{64}',token):raise ValueError('invalid private token')
    print('HK280 isolated local checkpoint service; no model or Studio launch',flush=True)
    with start(store,token) as server:server.serve_forever()
if __name__=='__main__':main()
