import sys,unittest,zipfile,json,hashlib
from pathlib import Path
P=Path(__file__).resolve().parent
sys.path.insert(0,str(P.parent/'hk248_build'))
from lua_test_harness import run
U=(P/'CreatorBoardUI.luau').read_text()
PRE='math.clamp=function(n,a,b)return math.min(b,math.max(a,n))end\n'
class Reader(unittest.TestCase):
 def test_syntax(self):run(U,False)
 def test_canvas_math(self):
  f=U[U.index('local function canvasHeight'):U.index('local function measureReader')]
  run(PRE+f+'''assert(canvasHeight(100,24,300)==300);assert(canvasHeight(1000.2,24,200)==1025);assert(clampScroll(900,1025,200)==825);assert(clampScroll(-2,1025,200)==0);assert(clampScroll(24,100,200)==0)''')
 def test_actual_measure_reader(self):
  f=U[U.index('local function canvasHeight'):U.index('local rebuildingList')]
  run(PRE+'''Vector2={new=function(x,y)return {X=x,Y=y}end};UDim2={fromOffset=function(x,y)return {X={Offset=x},Y={Offset=y}}end};local body={Text=string.rep('a ',2000),TextSize=20,Font='Gotham',Position={}};local copyBody={};local scroll={AbsoluteSize={X=400},AbsoluteWindowSize={Y=200},CanvasPosition={Y=120}};local TextService={GetTextSize=function(_,text,size,font,limit)return {Y=math.ceil(#text*size/limit.X)*size}end}\n'''+f+'''\nmeasureReader();assert(scroll.CanvasSize.Y.Offset>200 and scroll.CanvasPosition.Y==120 and copyBody.Text==body.Text);local old=scroll.CanvasSize.Y.Offset;scroll.AbsoluteSize.X=200;measureReader();assert(scroll.CanvasSize.Y.Offset>old);body.Text='short';measureReader();assert(scroll.CanvasSize.Y.Offset==200 and scroll.CanvasPosition.Y==0);assert(copyBody.Text=='short');''')
 def test_list_height(self):
  f=U[U.index('local function canvasHeight'):U.index('local function measureReader')]+U[U.index('local rebuildingList'):U.index("body:GetPropertyChangedSignal('Text')")]
  run(PRE+'''Vector2={new=function(x,y)return {X=x,Y=y}end};UDim2={fromOffset=function(x,y)return {Y={Offset=y}}end};local function row(n)return {IsA=function(_,k)return k=='TextButton'end,Size={Y={Offset=n}}}end;local rows={row(60),row(60),row(60),row(60)};local list={GetChildren=function()return rows end,AbsoluteWindowSize={Y=120},CanvasPosition={Y=100}};local layout={Padding={Offset=5}}\n'''+f+'''\nmeasureList();assert(list.CanvasSize.Y.Offset==263 and list.CanvasPosition.Y==100);rebuildingList=true;rows={};measureList();assert(list.CanvasSize.Y.Offset==263);rebuildingList=false;measureList();assert(list.CanvasSize.Y.Offset==120 and list.CanvasPosition.Y==0)''')
 def test_window_clamp(self):
  f=U[U.index('local function clampWindow'):U.index('if manual then',U.index('local function clampWindow'))];run(PRE+f+'''for _,v in ipairs({{1400,900},{800,600},{460,320},{320,240}})do local x,y,w,h=clampWindow(-5,900,760,520,v[1],v[2]);assert(x>=8 and y>=8 and x+w<=v[1]-8 and y+h<=v[2]-8)end''')
 def test_interaction_wiring(self):
  for s in ["Enum.ScrollingDirection.Y","f.ScrollingEnabled=true","body.Active=false","body.Visible=not selecting","copyBody.TextEditable=false","scroll.CanvasPosition.Y<1 and list.CanvasPosition.Y<1","ManualBoardLayout","b:SetAttribute('ReportId',r.id)","measureReader();scroll.CanvasPosition=Vector2.new(0,0)","TextService:GetTextSize"]:self.assertIn(s,U)
 def test_manifest(self):
  m=json.loads((P/'MANIFEST_249.json').read_text());self.assertEqual(m['unchanged_scripts'],45);self.assertEqual(hashlib.sha256((P/'HeelKawn_249_Compact_Reader.rbxlx').read_bytes()).hexdigest(),m['candidate_sha256'])
if __name__=='__main__':unittest.main(verbosity=2)
