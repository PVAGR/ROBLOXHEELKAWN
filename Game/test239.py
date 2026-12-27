import unittest,json,hashlib,re,math
from pathlib import Path
from lxml import etree as E
from lua_test_harness import run,extract
P=Path(__file__).resolve().parent
S=P/'Complete_Embedded_Source/StarterPlayer/StarterPlayerScripts'
def src(n):return (S/(n+'.luau')).read_text()
POL='local P=(function()\n'+src('InterfacePolicy')+'\nend)()\n'
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
SERVER='local Survival={};math.clamp=function(n,a,b)return math.max(a,math.min(b,n))end\n'+extract(W,'function Survival.interfaceSettings(value)','-- Serializes a Person')
def adapt(s):
 return re.sub(r'\b([A-Za-z_]\w*(?:\.\w+)*)\s*(\+=|-=|\*=|/=|\.\.=)\s*',lambda m:m[1]+' = '+m[1]+' '+m[2][:-1]+' ',s)
class UI(unittest.TestCase):
 def test_defaults(self):run(POL+'''local p=P.preferences(nil);assert(p.windowScale==1 and p.hudScale==1 and p.toolbarScale==1 and p.showHUD and p.showTracker and p.showNotices)''')
 def test_bounds_and_invalid_input(self):run(POL+'''local p=P.preferences({windowScale=-99,hudScale=99,toolbarScale=0/0,showHUD=false,showTracker=false,showNotices=false});assert(p.windowScale==.5 and p.hudScale==1.4 and p.toolbarScale==1 and not p.showHUD and not p.showTracker and not p.showNotices);assert(P.preferences({windowScale=.56}).windowScale==.6)''')
 def test_server_roundtrip_parity(self):run(POL+SERVER+'''for _,n in ipairs({-1,.5,.56,.8,1,1.4,50,math.huge,0/0}) do local p={windowScale=n,hudScale=n,toolbarScale=n,showHUD=false,showTracker=false,showNotices=false,soundLevel=n,toolbarDensity='compact',panelPlacement='center',reducedMotion=true};local a,b=P.preferences(p),Survival.interfaceSettings(p);for k,v in pairs(a)do assert(v==b[k],k)end;for k,v in pairs(b)do assert(v==a[k],k)end;assert(P.samePreferences(a,b))end''')
 def test_layout_geometry(self):run(POL+'''for _,w in ipairs({320,480,640,800,1024,1920,3840}) do for _,h in ipairs({480,720,1080}) do for _,n in ipairs({.5,1,1.4}) do for _,expanded in ipairs({true,false}) do for _,count in ipairs({11,14})do local l=P.layout(w,h,true,{toolbarScale=n,windowScale=n,hudScale=n},count,expanded);assert(l.deckWidth*l.toolbarScale<=w);assert(l.columns>=1);assert(l.rows==(expanded and math.ceil(count/l.columns) or 0));assert(l.top==l.headerPixels+16);for _,d in ipairs({{620,664},{860,620},{420,460},{510,450},{752,470}}) do local scale=P.fit(l,d[1],d[2],n);assert(scale*d[1]<=l.modalWidth+.001 and scale*d[2]<=l.modalHeight+.001)end end end end end end''')
 def test_hud_and_menu(self):run(POL+'''assert(P.hudVisible({},nil));assert(P.hudVisible({},'Inventory'));assert(not P.hudVisible({},'CreatorBoard'));assert(not P.hudVisible({showHUD=false},nil));local a=P.layout(1280,720,true,{},14,true);local b=P.layout(1280,720,true,{showHUD=false},14,false);assert(b.top<a.top and b.bottom==18 and b.modalHeight>a.modalHeight)''')
 def test_board_lifecycle_source(self):
  s=src('CreatorBoardUI');self.assertIn("if #Players:GetPlayers()~=1 then return end",s);self.assertIn("frame:GetPropertyChangedSignal('Visible')",s);self.assertIn('pending=false;requestId=requestId+1',s);self.assertIn("if frame.Visible then last=-100;request(nil) end",s);self.assertIn("c=='CreatorBoard' then toggle()",s);self.assertIn("not gui:GetAttribute('ManagedByInterface')",s)
 def test_navigation_wiring(self):
  s=src('HeelKawnInterface');self.assertIn('observeEntry("CreatorBoard",f)',s);self.assertIn('observeEntry("Relationships",f)',s);self.assertIn('closeAll(key);current=key',s);self.assertIn('buttons.Settings=settingsButton',s);self.assertIn('local expanded=false',s);self.assertIn('b.Visible=expanded',s);self.assertIn('nav:Fire(key)',s);self.assertIn('if RunService:IsStudio() then\n table.insert(mainItems,{"CreatorBoard"',s)
 def test_visibility_wiring(self):
  self.assertIn('P.hudVisible(preferences,current)',src('HeelKawnInterface'));self.assertEqual(src('HeelKawnPlayerUI').count('screenGui:GetAttribute("InterfaceShowHUD")~=false'),2);self.assertIn('core:GetAttributeChangedSignal("InterfaceShowTracker"):Connect(update)',src('HeelKawnOnboarding'));self.assertIn('and canShowNotice()',src('Chronicle'));self.assertIn("if available() then panel.Visible=not panel.Visible end",src('HeelKawnAmbience'))
 def test_client_syntax(self):
  for n in ['InterfacePolicy','HeelKawnInterface','CreatorBoardUI','HeelKawnAmbience','HeelKawnPlayerUI','HeelKawnOnboarding','Chronicle']:
   with self.subTest(n=n):run(adapt(src(n)),False)
 def test_xml_and_manifest(self):
  m=json.loads((P/'MANIFEST_239.json').read_text());self.assertEqual(m['unchanged_existing'],38);self.assertEqual(len(m['changed_existing']),8);self.assertEqual(hashlib.sha256((P/'HeelKawn_239_Interface.rbxlx').read_bytes()).hexdigest(),m['candidate_sha256']);t=E.parse(str(P/'HeelKawn_239_Interface.rbxlx'));self.assertEqual(len(t.xpath('//Item/Properties/ProtectedString[@name="Source"]')),46)
  for k,h in m['source_sha256'].items():self.assertEqual(hashlib.sha256((P/'Complete_Embedded_Source'/(k+'.luau')).read_bytes()).hexdigest(),h)
if __name__=='__main__':unittest.main(verbosity=2)
