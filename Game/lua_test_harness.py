"""Run actual WorldMemory and selected real source functions using Lua 5.4.
No Roblox simulation or physics is emulated. Only += and ..= spelling translated.
Requires system liblua5.4 (Linux); run with Python 3.
"""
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

def source(name,version='source'):
 return (P/version/(name+'.lua')).read_text()
def translate(s):
 # Scope intentionally restricted to files/excerpts verified to contain these operators.
 return re.sub(r'\b([A-Za-z_]\w*(?:\.\w+)*)\s*(\+=|\.\.=)\s*',lambda m:m[1]+' = '+m[1]+(' + ' if m[2]=='+=' else ' .. '),s)
def extract(s,start,end):return s[s.index(start):s.index(end,s.index(start))]
STUB='''local bus={FindFirstChild=function() return {} end};game={GetService=function() return bus end};warn=function()end
'''
def memory(version='source'):
 return STUB+'\nlocal M=(function()\n'+translate(source('WorldMemory',version))+'\nend)()\n'
def social(version='source'):
 return extract(source('HeelKawnWorld',version),'function Survival.socialReady(p)','function Survival.socialContact(a,b)')
class Tests(unittest.TestCase):
 def test_original_search_misses_dialogue(self):
  run(memory('original')+'''M.storeMemoryUnit({actor='A',description='Conversation',metadata={said='Rainwater improves soil'}});assert(#M.chroniclePage(nil,'rainwater').rows==0)''')
 def test_search_actual_transcript_outcome_subject_and_attempt(self):
  run(memory()+'''M.storeMemoryUnit({tick=20,type='social_conversation',category='meeting',actor='A',subject='B',position={x=2,y=3,z=4},success=true,metadata={otherName='B',said='Rainwater improves soil',reply='I will test that',outcome='Both chose to converse',attempt='A:20'}})
for _,q in ipairs({'RAINWATER','test that','Both chose','A:20','meeting','B'}) do local r=M.chroniclePage(nil,q).rows;assert(#r==1,q);assert(r[1].position.y==3 and r[1].success==true and r[1].attempt=='A:20' and r[1].outcome=='Both chose to converse') end
assert(#M.chroniclePage(nil,'invented').rows==0)''')
 def test_pagination_no_duplicate_and_cap(self):
  run(memory()+'''for i=1,5100 do M.storeMemoryUnit({tick=i,description='x'}) end
local p=M.chroniclePage(nil,'');assert(p.retained==5000 and p.evicted==100 and p.oldest==101 and #p.rows==30 and p.rows[1].id==5100 and p.more)
local seen={};local count=0
while true do for _,r in ipairs(p.rows) do assert(not seen[r.id]);seen[r.id]=true;count=count+1 end;if not p.more then break end;p=M.chroniclePage(p.rows[#p.rows].id,'') end
assert(count==5000 and seen[101] and not seen[100])''')
 def test_export_import_retains_event_and_cursor(self):
  run(memory()+'''M.storeMemoryUnit({tick=10,actor='A',metadata={outcome='accepted',attempt='id'},position={x=1,y=2,z=3}});local s=M.exportState();M.importState(s);local r=M.chroniclePage(nil,'accepted').rows[1];assert(r.id==1 and r.position.z==3 and r.attempt=='id');assert(M.storeMemoryUnit({tick=11})==2)''')
 def test_eligibility_original_excludes_reported_state(self):
  run('Survival={artisanReady=function(p)return p.needs.hunger>=.55 end}\n'+social('original')+'''\nassert(not Survival.socialReady({identityKey='a',needs={hunger=.632,energy=.7,warmth=.7}}))''')
 def test_eligibility_candidate_preserves_constraints(self):
  run('Survival={artisanReady=function(p)return not p.isChild and p.needs.hunger>=.55 end}\n'+social()+'''\nlocal p={identityKey='a',needs={hunger=.632,energy=.7,warmth=.7}};assert(Survival.socialReady(p));p.needs.hunger=.54;assert(not Survival.socialReady(p));p.needs.hunger=.632;p.needs.energy=.34;assert(not Survival.socialReady(p));p.needs.energy=.7;p.needs.warmth=.34;assert(not Survival.socialReady(p));p.needs.warmth=.7;p.isChild=true;assert(not Survival.socialReady(p));p.isChild=false;p.spark={artisan={order={status='accepted'}}};assert(not Survival.socialReady(p))''')
 def test_end_offer_actual_source_once_and_no_fake_conversation(self):
  f=extract(source('HeelKawnWorld'),'function Survival.socialFinishOffer(o,reason)','function Survival.socialPrune()')
  run(memory()+'''WorldMemory=M;simTick=25;HKDiag={enabled=false};Survival={socialOffers={},count=function()end};local a={identityKey='a',fullName=function()return 'A' end,model={PrimaryPart={Position={X=1,Y=2,Z=3}}}};local b={identityKey='b',fullName=function()return 'B' end};local o={id='offer',a={actor=a,key='a'},b={actor=b,key='b'}};Survival.socialOffers[a]=o\n'''+f+'''\nassert(Survival.socialFinishOffer(o,'declined'));assert(not Survival.socialFinishOffer(o,'declined'));assert(not Survival.socialOffers[a]);local rows=M.chroniclePage(nil,'offer').rows;assert(#rows==1 and rows[1].success==false and rows[1].outcome=='declined' and rows[1].position.z==3);local o2={a={actor=a,key='a'},b={actor=b,key='b'}};assert(Survival.socialFinishOffer(o2,'conversation'));assert(M.getMemoryUnitCount()==1)''')
 def test_scheduler_fault_actual_source_stops_autonomous_and_reports(self):
  f=extract(source('HeelKawnWorld'),'function HKDiag.schedulerFault(err)','Workspace:SetAttribute("HeelKawnStartup", "Starting simulation")')
  run('''local stopped={};local attrs={};Workspace={SetAttribute=function(_,k,v)attrs[k]=v end};warn=function()end;simTick=22;HKDiag={residentTickActive=true};Survival={tickInFlight=true,routeStop=function(p)stopped[#stopped+1]=p.id;if p.id==1 then error('bad route') end end};people={{id=1,alive=true},{id=2,alive=true,isPlayer=true},{id=3,alive=true,isPlayer=true,observerMode=true},{id=4,alive=false}}\n'''+f+'''\nHKDiag.schedulerFault('heartbeat failed');assert(Survival.clockFault and Survival.committedSpeed==0 and not Survival.tickInFlight and not HKDiag.residentTickActive);assert(#stopped==2 and stopped[1]==1 and stopped[2]==3);assert(attrs.HeelKawnStartupError=='heartbeat failed' and attrs.HeelKawnStartup=='Simulation scheduler error - paused')''')
 def test_scheduler_wiring_static(self):
  old=source('HeelKawnWorld','original');new=source('HeelKawnWorld');assert 'local ok,err=xpcall(processTick,debug.traceback)' in old;assert 'local schedulerOK,schedulerError=xpcall(function()' in new;assert 'if not schedulerOK then HKDiag.schedulerFault(schedulerError) end' in new;assert new.index('HKDiag.completedTick(started)\n   if simTick==1')>new.index('local ok,err=xpcall(processTick,debug.traceback)')
 def test_chronicle_lua_syntax_adapter(self):
  run(translate(source('Chronicle')),False)
 def test_ambient_disabled_and_actual_conversation_retained_static(self):
  self.assertIn('Config.NPC_CHAT_CHANCE = 0 --',source('Config'));s=source('HeelKawnWorld');self.assertIn('if not chatEvent or Config.NPC_CHAT_CHANCE<=0 then return end',s);self.assertIn('pcall(Survival.socialPresent,a,p,am,bm)',s)
if __name__=='__main__':unittest.main(verbosity=2)
