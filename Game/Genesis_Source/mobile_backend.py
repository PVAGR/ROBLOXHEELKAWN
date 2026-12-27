"""Local llama.cpp adapter for the same persistent Mind. No remote endpoint or proxy."""
import json, os, urllib.request
from mind import LocalModel

class MobileModel(LocalModel):
    base='http://127.0.0.1:8080'
    context=4096
    max_output=768
    @classmethod
    def request(cls,path,payload=None,timeout=8):
        from model_runtime import request
        key=os.environ.get('HEELKAWN_MOBILE_KEY','')
        headers={'Authorization':'Bearer '+key} if key else {}
        return request('llama.cpp',cls.base,path,payload,timeout,headers)
    @classmethod
    def call(cls,path,payload=None,timeout=8):
        if path=='/api/tags' and payload is None:
            models=cls.request('/v1/models',timeout=timeout)['data']
            return {'models':[{'name':r['id']} for r in models if isinstance(r.get('id'),str)]}
        if path!='/api/chat' or not isinstance(payload,dict):raise ValueError('Unsupported mobile operation')
        if payload['model'] not in cls.models():raise ValueError('Requested mobile model is not loaded')
        opts=payload.get('options',{}); messages=payload['messages']; thinking=bool(payload.get('think',False))
        # Do not silently discard recalled teachings or current input to fit the phone.
        # This preflight uses the runtime's chat template and tokenizer; no cloud fallback.
        kwargs={'enable_thinking':thinking}
        template=cls.request('/apply-template',{'messages':messages,'chat_template_kwargs':kwargs},timeout=30)
        prompt=template['prompt']
        if not isinstance(prompt,str):raise ValueError('Invalid template response')
        tokens=cls.request('/tokenize',{'content':prompt,'add_special':True},timeout=30)['tokens']
        if not isinstance(tokens,list):raise ValueError('Invalid tokenizer response')
        limit=min(cls.context,int(opts.get('num_ctx',cls.context)))
        available=limit-len(tokens)-128
        cap=min(cls.max_output,int(opts.get('num_predict',cls.max_output)),available)
        if cap<64:raise ValueError('Mobile context budget exceeded; shorten the prompt or use desktop for this operation')
        body={'model':payload['model'],'messages':messages,'stream':False,'temperature':opts.get('temperature',0.7),'max_tokens':cap,'chat_template_kwargs':kwargs}
        if not thinking:body['reasoning_effort']='none'
        fmt=payload.get('format')
        if isinstance(fmt,dict):body['response_format']={'type':'json_schema','schema':fmt}
        elif fmt=='json':body['response_format']={'type':'json_object'}
        elif fmt is not None:raise ValueError('Unsupported structured format')
        result=cls.request('/v1/chat/completions',body,timeout=max(timeout,240))
        choice=result['choices'][0]; message=choice['message']; reason=choice.get('finish_reason')
        if not isinstance(message.get('content'),str):raise ValueError('No text from local engine')
        return {'message':{'content':message['content'],'thinking':message.get('reasoning_content')},'done_reason':'stop' if reason=='stop' else 'length','eval_count':result.get('usage',{}).get('completion_tokens')}
