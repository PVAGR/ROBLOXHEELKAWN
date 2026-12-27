"""Model-independent application identity and forward-only engine provenance.

A model tag is a configured name, not a cryptographically pinned weight version.
Historical dialogue before this schema is deliberately left unattributed.
"""
import time

SCOPE='Persistent application identity and recorded engine tags; not continuity of model weights, personality or consciousness.'

class EngineIdentity:
    def __init__(self,m):
        self.m=m
        with m.db() as c:
            c.executescript('''CREATE TABLE IF NOT EXISTS engine_transitions(id INTEGER PRIMARY KEY, created REAL NOT NULL, previous TEXT, model TEXT NOT NULL, reason TEXT NOT NULL);
            CREATE TABLE IF NOT EXISTS dialogue_engines(message INTEGER PRIMARY KEY, human_message INTEGER NOT NULL, transition INTEGER, model TEXT NOT NULL, response_source TEXT NOT NULL);''')
            if not c.execute('SELECT 1 FROM engine_transitions LIMIT 1').fetchone():
                tag=c.execute("SELECT value FROM config WHERE key='model'").fetchone()[0]
                c.execute('INSERT INTO engine_transitions(created,previous,model,reason) VALUES(?,NULL,?,?)',(time.time(),tag,'Initial recorded setting; no retrospective authorship inferred'))
    def switch(self,name,reason):
        if not isinstance(name,str) or len(name)>512 or not isinstance(reason,str) or not 1<=len(reason.strip())<=1000:raise ValueError('Invalid model setting or reason')
        with self.m.db() as c:
            old=c.execute("SELECT value FROM config WHERE key='model'").fetchone()[0]
            last=c.execute('SELECT * FROM engine_transitions ORDER BY id DESC LIMIT 1').fetchone()
            if old==name and last['model']==name:return dict(last)
            now=time.time()
            i=c.execute('INSERT INTO engine_transitions(created,previous,model,reason) VALUES(?,?,?,?)',(now,old,name,reason.strip())).lastrowid
            c.execute("UPDATE config SET value=? WHERE key='model'",(name,))
            c.execute('INSERT INTO events(kind,detail,created) VALUES(?,?,?)',('model_setting',name or 'symbolic only',now))
            return dict(c.execute('SELECT * FROM engine_transitions WHERE id=?',(i,)).fetchone())
    def current(self):
        return self.m.rows('SELECT * FROM engine_transitions ORDER BY id DESC LIMIT 1')[0]
    def record(self,c,mid,human,model,source,transition):
        # Write in the same transaction as the assistant message. No retroactive attribution.
        row=c.execute('SELECT model FROM engine_transitions WHERE id=?',(transition,)).fetchone()
        if not row or row['model']!=model:transition=None
        c.execute('INSERT INTO dialogue_engines VALUES(?,?,?,?,?)',(mid,human,transition,model,source))
    def history(self,limit=None):
        return self.m.rows('SELECT * FROM engine_transitions ORDER BY id DESC'+(' LIMIT ?' if limit is not None else ''),(limit,) if limit is not None else ())
    def origins(self,limit=None):
        return self.m.rows('SELECT * FROM dialogue_engines ORDER BY message DESC'+(' LIMIT ?' if limit is not None else ''),(limit,) if limit is not None else ())
    def state(self,limit=20):
        return {'identity':self.m.config('identity'),'active_model':self.m.config('model'),'transitions':self.history(limit),'dialogue_origins':self.origins(None if limit is None else 100),'scope':SCOPE,'historical_unattributed':self.m.rows("SELECT COUNT(*) AS n FROM messages WHERE role='mind' AND id NOT IN (SELECT message FROM dialogue_engines)")[0]['n']}
