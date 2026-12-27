"""Explicitly authorized, offline model-development inputs. No conversation export.
The ordinary server imports only this standard-library module, never a trainer.
"""
import hashlib
import json
import re
import unicodedata
from pathlib import Path

SCOPE = 'Experimental independent byte model; no Qwen weights copied, no capability parity, no automatic production promotion.'
MAX_BYTES = 2_000_000

def canonical(obj):
    return json.dumps(obj, sort_keys=True, ensure_ascii=False, separators=(',', ':'), allow_nan=False).encode('utf-8')

def digest(data):
    return hashlib.sha256(data).hexdigest()

def text_key(text):
    return digest(' '.join(unicodedata.normalize('NFKC', text).casefold().split()).encode('utf-8'))

def prepare(records):
    """Accept explicit split/group/source/rights declarations; reject known leakage.
    Rights declarations are supplied by the operator, not legally verified here.
    """
    if not isinstance(records, list) or not 2 <= len(records) <= 4096:
        raise ValueError('Provide 2 to 4096 explicit source records')
    seen, groups, sources, out = set(), {}, {}, []
    total = 0
    for record in records:
        if not isinstance(record, dict) or set(record) != {'text','source','group','split','rights','authorized'}:
            raise ValueError('Explicit source, group, split, rights and authorization required')
        if record['authorized'] is not True or record['rights'] not in ('original_authorized','public_domain','licensed_for_training'):
            raise ValueError('Training authorization required')
        for k in ('source','group','text'):
            if not isinstance(record[k],str) or not record[k].strip(): raise ValueError('Empty or invalid '+k)
        if len(record['source'])>500 or len(record['group'])>200 or record['split'] not in ('train','eval'):
            raise ValueError('Invalid source metadata or split')
        text=record['text']; raw=text.encode('utf-8'); total+=len(raw)
        if not 2<=len(raw)<=100_000 or total>MAX_BYTES: raise ValueError('Dataset exceeds bounds')
        key=text_key(text)
        if key in seen: raise ValueError('Duplicate normalized text')
        seen.add(key)
        for field,table in [('group',groups),('source',sources)]:
            k=unicodedata.normalize('NFKC',record[field]).strip().casefold()
            if table.setdefault(k,record['split'])!=record['split']: raise ValueError(field+' crosses train/eval boundary')
        out.append({**record,'sha256':digest(raw)})
    if set(groups.values())!={'train','eval'}: raise ValueError('Both splits required')
    return {'format':'heelkawn-corpus-v1','records':out,'sha256':digest(canonical(out)),'scope':'Declared provenance; normalized exact duplicates and shared source/group rejected, not a proof of absence of paraphrase leakage.'}

def validate_corpus(corpus):
    rebuilt=prepare([{k:v for k,v in r.items() if k!='sha256'} for r in corpus['records']])
    if rebuilt!=corpus:raise ValueError('Corpus hash or record mismatch')
    return rebuilt

def read_bounded(path, limit=5_000_000):
    with Path(path).open('rb') as f:
        raw=f.read(limit+1)
    if len(raw)>limit:raise ValueError('File too large')
    return json.loads(raw)

def status():
    return {'scope':SCOPE,'production_model_unchanged':True,'trainer':'neural_train.py','corpus':'Explicit JSON records, training authorization required; no automatic personal archive access','architecture':'Small causal Transformer, UTF-8 byte tokenizer','training_mode':'Explicit offline CLI; optional PyTorch and safetensors','native_training_verified':False,'independent_production_weights':False,'automatic_activation':False,'experimental_registry':'neural_registry.py --registry data/neural_registry; explicit offline registration, evaluation, selection and withdrawal'}
