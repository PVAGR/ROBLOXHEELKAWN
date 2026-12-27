"""Exact, attributed local identifier recall. Never classifies arbitrary text as noise."""
import re

# Only a standalone question about an exact, current taught subject qualifies.
QUERY=re.compile(r'^What is (?:the )?([\w -]{2,100})\?$',re.I)
SUFFIX=re.compile(r'\b(?:verification code|test code|test token|identifier)$',re.I)
BOUNDARY=('A string by itself is not evidence of a function, origin, authentication mechanism, or definition. '
          'For a request about an unfamiliar identifier, distinguish exact local attribution, ordinary known terminology, and speculation. '
          'Do not infer cryptographic or causal properties from a label or substring match. '
          'If the meaning is not established, say so without claiming to have searched training data. '
          'An explicitly invented meaning remains welcome as a hypothetical; do not classify all strings as meaningless.')

def exact_record(mind,text):
    match=QUERY.fullmatch(text.strip())
    if not match:return None
    subject=' '.join(match.group(1).casefold().split())
    if not SUFFIX.search(subject):return None
    rows=mind.rows('SELECT source,subject,value FROM lessons WHERE subject=? ORDER BY source DESC LIMIT 1',(subject,))
    return rows[0] if rows else None

def receipt(record):
    return ('Recorded value: '+record['value']+'\n[Exact local teaching #'+str(record['source'])+
            '; attributed to the human. This lookup does not establish its meaning or function.]')
