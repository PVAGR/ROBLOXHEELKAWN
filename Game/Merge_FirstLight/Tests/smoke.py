"""Run real server and HUD source in a narrow Lua 5.4 test double. No Roblox VM or physics."""
import sys
from portable import *
from pathlib import Path
T=ROOT/'Tests'
def submit(files):
 parts=[(T/'engine.lua').read_text()]
 for f in files:
  path=f.relative_to(S).with_suffix('').as_posix()
  s=geo() if f==H/'WorldGeo.luau' else adapt(f.read_text())
  if f==W:
   anchor='Players.PlayerAdded:Connect(onPlayerAdded)'
   assert s.count(anchor)==1
   s=s.replace(anchor,anchor+'''\nworldFixture={people=people,players=playerPeople,trees=trees,bushes=bushes,stones=stones,pile=stockpilePart,stock=stockpile,construction=Construction,save=WorldSave,person=Person}''')
  assert ']=======]' not in s
  parts.append('source("'+path+'",[=======['+s+']=======])')
 parts.append((T/'play.lua').read_text())
 run('\n'.join(parts))
if __name__=='__main__':submit(sorted(S.rglob('*.luau')))
