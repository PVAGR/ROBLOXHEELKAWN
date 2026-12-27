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
parts.append("""
local P=worldFixture.person
local a,b=P.new('A',0),P.new('B',0)
a:adjustStress(1,3,'cold')
assert(a.stress==3 and a.stressCauses.cold==3 and next(a.relationships)==nil)
a:adjustStress(2,-1,'rest')
assert(a.stress==2 and a.stressCauses.rest==-1)
a:adjustTrust(3,b,2,'helped')
local row=assert(P.relationshipFor(a,b))
assert(row.lastTrustTick==3 and row.lastTrustReason=='helped' and row.lastTrustDelta==2)
a:adjustTrust(4,b,0,'no change')
assert(row.lastTrustTick==3)
a:adjustTrust(5,b,-1,'broken promise')
assert(row.lastTrustTick==5 and row.lastTrustDelta==-1)
a:adjustStress(6,1,'cold')
assert(row.lastTrustTick==5 and row.lastTrustDelta==-1)
print('PASS stress independent of relationships; actual trust changes retain reason')
local remote=game.ReplicatedStorage.HeelKawnPlayerAction
remote:FireServer('openWorld','MODE')
assert(workspace:GetAttribute('HKTitle')==false,'world did not open')
pump(880)
assert((workspace:GetAttribute('HeelKawnCompletedTick') or 0)>=100,'simulation did not advance')
print('PASS completed simulation tick',workspace:GetAttribute('HeelKawnCompletedTick'))
""")
run('\n'.join(parts).replace("'MODE'", "'active'" if '--active' in sys.argv else "'observer'"))
