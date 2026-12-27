"""Gut Choice foundation: prospective decisions, attributed outcomes and bounded recall.
No outcome is inferred from model text; only explicitly entered human reports.
"""
import time
from experience import tokens

SCOPE='Human-reported experience, not independently verified or proof of causation.'

def text(value,limit):
    if not isinstance(value,str) or not 1<=len(value.strip())<=limit:
        raise ValueError('Enter nonempty text up to '+str(limit)+' characters.')
    return value.strip()

class Judgment:
    def __init__(self,mind):
        self.m=mind
        with mind.db() as c:
            c.executescript('''CREATE TABLE IF NOT EXISTS gut_decisions(id INTEGER PRIMARY KEY, created REAL NOT NULL, context TEXT NOT NULL, choice TEXT NOT NULL, rationale TEXT NOT NULL, expected TEXT NOT NULL, source_message INTEGER);
            CREATE TABLE IF NOT EXISTS gut_outcomes(id INTEGER PRIMARY KEY, decision INTEGER NOT NULL, created REAL NOT NULL, verdict TEXT NOT NULL, observation TEXT NOT NULL);''')
    def record(self,context,choice,rationale,expected,source_message=None):
        vals=[text(x,2000) for x in (context,choice,rationale,expected)]
        with self.m.db() as c:
            if source_message is not None and (type(source_message) is not int or not c.execute("SELECT id FROM messages WHERE id=? AND role='mind'",(source_message,)).fetchone()):
                raise ValueError('Source must be an existing mind response ID or empty.')
            ident=c.execute('INSERT INTO gut_decisions(created,context,choice,rationale,expected,source_message) VALUES(?,?,?,?,?,?)',(time.time(),*vals,source_message)).lastrowid
        return self.get(ident)
    def outcome(self,ident,verdict,observation):
        if type(ident) is not int or verdict not in ('success','mixed','failure','withdrawn'):raise ValueError('Invalid outcome.')
        observation=text(observation,2000)
        with self.m.db() as c:
            if not c.execute('SELECT id FROM gut_decisions WHERE id=?',(ident,)).fetchone():raise ValueError('Unknown decision.')
            c.execute('INSERT INTO gut_outcomes(decision,created,verdict,observation) VALUES(?,?,?,?)',(ident,time.time(),verdict,observation))
        return self.get(ident)
    def records(self,limit=None):
        rows=self.m.rows('SELECT d.*, o.id AS outcome_id, o.verdict, o.observation, o.created AS outcome_created FROM gut_decisions d LEFT JOIN gut_outcomes o ON o.id=(SELECT MAX(id) FROM gut_outcomes WHERE decision=d.id) ORDER BY d.id DESC'+(' LIMIT ?' if limit is not None else ''),(limit,) if limit is not None else ())
        # Explicit imported origin, without injecting archived private messages.
        origins={r['decision']:r for r in self.m.rows('SELECT decision,branch,original_decision FROM history_decision_sources')}
        for r in rows:
            if r['id'] in origins:r['imported_origin']=origins[r['id']]
        return rows
    def get(self,ident):return next(r for r in self.records() if r['id']==ident)
    def history(self):return self.m.rows('SELECT * FROM gut_outcomes ORDER BY id')
    def packet(self,query,limit=4):
        q=tokens(query);ranked=[]
        for r in self.records():
            if r['verdict'] not in ('success','mixed','failure'):continue
            overlap=q & tokens(r['context']);
            if len(overlap)<2:continue
            ranked.append((len(overlap),r['id'],r))
        # Include contrasting outcomes where available, rather than privileging success.
        ranked.sort(key=lambda x:x[:2],reverse=True)
        chosen=[]
        for verdict in ('failure','success','mixed'):
            match=next((r for _,_,r in ranked if r['verdict']==verdict),None)
            if match is not None and len(chosen)<limit:chosen.append(match)
        for _,_,r in ranked:
            if len(chosen)>=limit:break
            if r not in chosen:chosen.append(r)
        return [self.view(r) for r in chosen]
    @staticmethod
    def view(r):
        return {'ref':'decision:'+str(r['id']),'outcome_id':r['outcome_id'],'context':r['context'][:600],'choice':r['choice'][:500],'rationale':r['rationale'][:500],'expected':r['expected'][:500],'verdict':r['verdict'],'observation':r['observation'][:700],'source_message':r['source_message'],'scope':SCOPE,**({'imported_origin':r['imported_origin']} if 'imported_origin' in r else {})}
