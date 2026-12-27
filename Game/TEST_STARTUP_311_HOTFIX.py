"""Exercise real server initialization and player registration in the typed portable fixture."""
from pathlib import Path
import sys
sys.path.insert(0,'Merge_FirstLight/Tests')
from smoke import T,S,W,H,geo,adapt,run
parts=[(T/'engine.lua').read_text()]
for f in sorted(S.rglob('*.luau')):
    path=f.relative_to(S).with_suffix('').as_posix()
    s=geo() if f==H/'WorldGeo.luau' else adapt(f.read_text())
    if f==W:
        anchor='Players.PlayerAdded:Connect(onPlayerAdded)'
        assert s.count(anchor)==1
        s=s.replace(anchor,anchor+'\nworldFixture={people=people,players=playerPeople,trees=trees,bushes=bushes,stones=stones,pile=stockpilePart,stock=stockpile,construction=Construction,save=WorldSave,person=Person}')
    parts.append('source("'+path+'",[=======['+s+']=======])')
parts.append((T/'play.lua').read_text().split('local function snapshot()')[0])
parts.append('''
local horses,hounds,prompts=0,0,0
for _,m in ipairs(workspace:GetDescendants()) do
 if m.ClassName=='Model' and m.Name:match('^Horse ') then horses=horses+1 end
 if m.ClassName=='Model' and m.Name:match('^Hound ') then hounds=hounds+1 end
 if m.ClassName=='ProximityPrompt' and m.UIOffset then assert(typeof(m.UIOffset)=='Vector2');prompts=prompts+1 end
end
assert(horses>0 and hounds>0 and prompts>=2*(horses+hounds))
print('PASS startup animal models and typed prompts',horses,hounds,prompts)
''')
run('\n'.join(parts))
