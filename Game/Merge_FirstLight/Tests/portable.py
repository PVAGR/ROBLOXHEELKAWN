"""Mechanical Luau subset adapter for isolated testing. Lua 5.4 is not Studio."""
from pathlib import Path
from lua_test_harness import run
import re,sys
ROOT=Path(__file__).resolve().parents[1]
S=ROOT.parent/'Complete_Embedded_Source'
W=S/'ServerScriptService/HeelKawnWorld.luau'
H=S/'ServerStorage/HeelKawn'
C=S/'StarterPlayer/StarterPlayerScripts'
TOK=re.compile(r"""--\[(=*)\[.*?\]\1\]|--[^\n]*|\[(=*)\[.*?\]\2\]|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|\b(?:function|if|for|do|end|repeat|until|while|continue)\b""",re.S)
OP=re.compile(r'\b([A-Za-z_]\w*(?:(?:\.\w+)|(?:\[[\w."]+\]))*)\s*(\+|-|\*|/|\.\.)=')
def adapt(s):
 # The codebase uses simple lvalues, no computed side effects on the LHS.
 s=OP.sub(lambda m:m[1]+'='+m[1]+m[2],s)
 for expr in ("Workspace:GetDescendants()", "playerGui:GetDescendants()"):
  s=s.replace(" in "+expr+" do"," in ipairs("+expr+") do")
 stack=[];edits=[]
 for m in TOK.finditer(s):
  t=m.group()
  if t in ('for','while','function','if','repeat'): stack.append([t,None,False])
  elif t=='do':
   if stack and stack[-1][0] in ('for','while') and stack[-1][1]==None:stack[-1][1]=m.end()
   else:stack.append(['do',None,False])
  elif t=='continue':
   e=next(k for k in reversed(stack) if k[0] in ('for','while'))
   e[2]=True;edits.append((m.start(),m.end(),'goto c'+str(e[1])))
  elif t in ('end','until'):
   a,b,c=stack.pop()
   if c:
    edits+=[(b,b,' do '),(m.start(),m.start(),' end ::c'+str(b)+':: ')]
 assert not stack
 for a,b,k in sorted(edits,reverse=True):s=s[:a]+k+s[b:]
 return s
def geo(path=H/'WorldGeo.luau'):
 # Match Luau VM double number arithmetic, including its floor-based modulo.
 s=adapt(path.read_text())
 assert 'h = (h * 1274126177) % 2147483647' in s
 return s.replace('h = (h * 1274126177) % 2147483647','local d = h * 1274126177.0; h = d - math.floor(d / 2147483647.0) * 2147483647.0')
if __name__=='__main__':
 files=sorted(S.rglob('*.luau'));fails=[]
 for p in files:
  try:run(adapt(p.read_text()),False)
  except Exception as e:fails.append((str(p.relative_to(S)),str(e)))
 print(len(files),'source chunks. Lua 5.4 parse after syntax adaptation.',len(fails),'errors')
 for x in fails: print(x)
 sys.exit(bool(fails))
