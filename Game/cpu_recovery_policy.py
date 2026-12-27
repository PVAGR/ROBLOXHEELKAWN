"""Staged CPU-only inference policy; no process launch or hardware access.
The HK270 release is on hold. Future launcher must explicitly qualify this policy.
"""
import os

HOST='127.0.0.1:11435'
BASE='http://'+HOST
THREADS=4

def server_environment(base=None):
    env=dict(os.environ if base is None else base)
    env.update(OLLAMA_HOST=HOST, CUDA_VISIBLE_DEVICES='-1',
               GGML_VK_VISIBLE_DEVICES='-1', OLLAMA_VULKAN='0',
               ROCR_VISIBLE_DEVICES='-1', HIP_VISIBLE_DEVICES='-1',
               OLLAMA_NUM_PARALLEL='1', OLLAMA_MAX_LOADED_MODELS='1',
               OLLAMA_MAX_QUEUE='1', OLLAMA_NO_CLOUD='1')
    # Do not inherit a GPU library override. No global environment changes.
    env.pop('OLLAMA_LLM_LIBRARY',None)
    return env

def cpu_payload(payload):
    if not isinstance(payload,dict):raise ValueError('expected inference payload')
    options=dict(payload.get('options') or {})
    options.update(num_gpu=0,num_thread=THREADS)
    return {**payload,'options':options,'keep_alive':'5m'}

def cpu_model_verified(row):
    # Ollama /api/ps lists size_vram. Missing fields are unknown, not CPU.
    return isinstance(row,dict) and type(row.get('size_vram')) is int and row['size_vram']==0 and type(row.get('size')) is int and row['size']>0
