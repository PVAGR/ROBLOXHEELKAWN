"""Bounded, inspectable contextual recall for explicitly dependent follow-ups.
This is a lexical heuristic, not a semantic resolver or a learning model.
"""
import re

# Do not inherit topic merely because a question is short. Require an explicit
# backwards reference or a narrow elliptical numeric follow-up.
DEPENDENT=re.compile(r"^(?:(?:and|what about|how about)\s+(?:at|under|with)\s+[-+]?\d+(?:\.\d+)?(?:\s+(?:units?|degrees?|percent))?\s*[?.!]?|(?:and\s+)?(?:why|how so|what do you mean|go on|continue|please continue|explain further|tell me more)\s*[?.!]?|(?:can|could|would) you (?:explain|expand on|elaborate on) (?:that|this|it)\s*[?.!]?|what (?:about|does) (?:that|this|it|those|these)(?: mean)?\s*[?.!]?)$",re.I)

def dependent(text):
    return bool(DEPENDENT.fullmatch(' '.join(text.split())))

def anchor(mind,text,mid):
    if not dependent(text): return None
    rows=mind.rows("SELECT id,text FROM messages WHERE role='human' AND id<? ORDER BY id DESC LIMIT 6",(mid,))
    scoped=__import__('scientific_dialogue').scoped_ids(mind)
    for row in rows:
        if row['id'] in scoped:return None
        if dependent(row['text']): continue
        if len(re.findall(r'\w+',row['text']))<3: return None
        return row
    return None

def query(mind,text,mid):
    row=anchor(mind,text,mid)
    return (text+'\n'+row['text'],row) if row else (text,None)


# Inherit an explicit terminal choice-only instruction for numeric ellipses,
# not for open-ended questions or unrelated topics. Never infer the answer.
NUMERIC=re.compile(r"^(?:and|what about|how about)\s+(?:at|under|with)\s+[-+]?\d+(?:\.\d+)?(?:\s+(?:units?|degrees?|percent))?\s*[?.!]?$",re.I)
CHOICES=re.compile(r"(?:^|[.!?]\s+)Reply only ([A-Z][A-Z0-9_-]{0,23}) or ([A-Z][A-Z0-9_-]{0,23})[.]?$")

def inherited_choices(text,row):
    if not row or not NUMERIC.fullmatch(' '.join(text.split())): return ()
    m=CHOICES.search(row['text'].strip())
    return m.groups() if m and m[1]!=m[2] else ()
