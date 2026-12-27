"""Load local fixture source with Lua 5.4. Syntax adaptation lives in portable.py."""
import ctypes as C, ctypes.util, pathlib, re, unittest
P=pathlib.Path(__file__).resolve().parent
lib=C.CDLL(ctypes.util.find_library('lua5.4') or 'liblua5.4.so.0')
for name,restype,args in [('luaL_newstate',C.c_void_p,[]),('luaL_openlibs',None,[C.c_void_p]),('luaL_loadstring',C.c_int,[C.c_void_p,C.c_char_p]),('lua_pcallk',C.c_int,[C.c_void_p,C.c_int,C.c_int,C.c_int,C.c_longlong,C.c_void_p]),('lua_tolstring',C.c_char_p,[C.c_void_p,C.c_int,C.c_void_p]),('lua_close',None,[C.c_void_p])]:
 f=getattr(lib,name); f.restype=restype; f.argtypes=args

def run(src,execute=True):
 L=lib.luaL_newstate();lib.luaL_openlibs(L)
 try:
  status=lib.luaL_loadstring(L,src.encode());
  if not status and execute:status=lib.lua_pcallk(L,0,0,0,0,None)
  if status:raise AssertionError(lib.lua_tolstring(L,-1,None).decode(errors='replace'))
 finally:lib.lua_close(L)

