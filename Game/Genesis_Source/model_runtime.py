"""Bounded local-only inference transport shared by desktop and mobile adapters."""
import json,urllib.request,urllib.parse

ENDPOINTS={'ollama':{'/api/tags','/api/chat','/api/embed'},'llama.cpp':{'/v1/models','/v1/chat/completions','/apply-template','/tokenize'}}
MAX_RESPONSE=8_000_000

def request(provider,base,path,payload=None,timeout=8,headers=None):
    if provider not in ENDPOINTS or path not in ENDPOINTS[provider]:raise ValueError('Unsupported local inference endpoint')
    u=urllib.parse.urlsplit(base)
    if u.scheme!='http' or u.hostname!='127.0.0.1' or u.username or u.password or u.path or u.query or u.fragment or not u.port:raise ValueError('Only explicit loopback HTTP inference is supported')
    class NoRedirect(urllib.request.HTTPRedirectHandler):
        def redirect_request(self,*a,**k):return None
    req=urllib.request.Request(base+path,data=None if payload is None else json.dumps(payload).encode(),headers={'Content-Type':'application/json',**(headers or {})})
    with urllib.request.build_opener(urllib.request.ProxyHandler({}),NoRedirect()).open(req,timeout=timeout) as response:
        raw=response.read(MAX_RESPONSE+1)
    if len(raw)>MAX_RESPONSE:raise ValueError('Local inference response too large')
    result=json.loads(raw)
    if not isinstance(result,dict):raise ValueError('Local inference response must be a JSON object')
    return result
