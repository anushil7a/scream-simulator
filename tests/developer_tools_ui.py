"""Actual test-tool button list with synthetic layout/events; no native UI claim."""
from pathlib import Path
import argparse, subprocess, tempfile
root=Path(__file__).resolve().parents[1]
source=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text(encoding='utf-8')
start=source.index('local testCommands=')
fragment=source[start:source.index('\n end\n testContent.XP.Modal=true',start)]
visibility=source[source.index('function academy.canShowTestLauncher()'):source.index('\n-- Flight controls exist only',source.index('function academy.canShowTestLauncher()'))]+'\nacademy.refreshTestLauncher()'
setup="""
local checks=0;local function check(ok,message)assert(ok,message);checks+=1 end
local clientDestroyed=false
local devPanel={Visible=true}
local Color3={fromRGB=function(r,g,b)return {r,g,b}end}
local GuiService={MenuIsOpen=false};local modal={Visible=false};local conversationPanel={Visible=false}
local Config={MaxLevel=100};local studio=false;local Run={IsStudio=function()return studio end}
local contentWidth=196
local UDim2={fromOffset=function(x,y)return {X=x,Y=y}end,new=function(xs,x,ys,y)return {X=contentWidth*(xs or 0)+(x or 0),Y=y or 0}end}
local localFlightTools=false
local capability
local data={devAccess=true,testBeamAvailable=true}
local remotes={GetAttribute=function()return capability end}
local academy={}
local testContent={};local calls={};local buttons={}
local action={FireServer=function(_,verb,arg)table.insert(calls,{verb,arg})end}
local function button(parent,key,text,size,pos,callback)
 local b={text=text,size=size,Position=pos,call=callback};buttons[key]=b;return b
end
local function render(isStudio,flight,online,hall)
 Config.ResonanceLayout=hall and {} or nil
 capability=online;data.devAccess=true;data.testBeamAvailable=true
 localFlightTools=flight==true;studio=isStudio;buttons={};calls={};academy.testerToolsVisible=nil
"""
capability_helper=source[source.index('function academy.testToolsAllowed()'):source.index('\ndevPanel=frame',source.index('function academy.testToolsAllowed()'))]
setup=setup.replace('local testContent={}',capability_helper+'\nlocal testContent={}')
checks="""
 academy.layoutTestCommands(academy.testToolsAllowed())
end
for _,isStudio in ipairs({false,true}) do
 render(isStudio)
 check(buttons.AddLevels~=nil,'Missing +10 test-level control')
 check(buttons.AddLevels.text=='+10 levels','Wrong +10 label')
 buttons.AddLevels.call()
 check(#calls==1 and calls[1][1]=='DevCommand' and calls[1][2]=='AddLevels','Button sends wrong command or client amount')
 check((buttons.StudioMovement~=nil)==isStudio,'Studio-only movement exposed incorrectly')
 check((buttons.ResetBots~=nil)==isStudio,'Live reset-bots control exposed')
 local n=0;for _,b in pairs(buttons)do
  if b.Visible==false then continue end
  n+=1;check(b.size.X>=44 and b.size.Y>=44,'Test target below minimum touch size')
  check(b.Position.Y+b.size.Y<=testContent.CanvasSize.Y,'Test control outside scroll canvas')
  check(b.Position.X+b.size.X<=contentWidth,'Test control clipped on narrow panel')
 end
 check(n==(isStudio and 12 or 10),'Existing test tools lost or duplicated')
end
local testButton={Visible=false}
local function update(data)
"""
endchecks="""
end
for _,value in ipairs({false,true,1,'true'})do
 update({devAccess=value});check(testButton.Visible==(value==true),'Test-tools visibility trusts nonboolean access')
end
update({});check(testButton.Visible==false,'Missing authorization leaves test tools visible')
render(true,true);check(buttons.Fly.Position.Y==164,'Fly not visible beneath Beam Test');check(buttons.Fly~=nil,'Guarded fixture Fly missing');buttons.Fly.call();check(calls[1][1]=='DevCommand' and calls[1][2]=='Fly','Fly command changed')
render(false,false,true);check(buttons.Fly.Visible and buttons.Fly.Position.Y==164,'Online capability did not add Fly with original Beam spacing')
check(buttons.InfiniteStamina.Visible and buttons.InfiniteStamina.Text:find('OFF',1,true),'No clear stamina control')
buttons.InfiniteStamina.call()
check(#calls==1 and calls[1][2]=='InfiniteStamina' and buttons.InfiniteStamina.Text:find('OFF',1,true),'Client granted stamina')
calls={};data.infiniteStamina=true;academy.layoutTestCommands(true)
check(buttons.InfiniteStamina.Text:find('ON',1,true),'Missing stamina state')
data.infiniteStamina=false
capability=false;buttons.Fly.call();check(#calls==0,'Queued Fly dispatched after capability revoke')
academy.layoutTestCommands(academy.testToolsAllowed());check(not buttons.Fly.Visible and buttons.XP.Position.Y==0,'Revoke did not restore original normal-command layout')
for _,v in ipairs({false,1,'true'})do render(false,false,v);check(not buttons.Fly.Visible,'Malformed/missing online capability showed Fly')end
render(false,false,true);data.devAccess=false;buttons.Fly.call();check(#calls==0,'Fly bypassed per-user State gate')
for _,localHall in ipairs({false,true}) do
 render(localHall,localHall,not localHall,true)
 check(buttons.Beach==nil,'Hall advertised the absent Beach destination')
 check(buttons.Arena~=nil and buttons.Hub~=nil,'Hall lost supported destinations')
 buttons.Arena.call();check(calls[1][1]=='DevCommand' and calls[1][2]=='Arena','Hall Arena sends the wrong command')
end
render(false,false,true)
buttons.Beach.call();check(calls[1][1]=='DevCommand' and calls[1][2]=='Beach','Overworld Beach control changed')
for _,hall in ipairs({false,true})do
 render(false,false,true,hall)
 local toggle=buttons.TestPasses
 check(toggle and toggle.Visible==false,'Missing or unapproved pass toggle')
 local ordinary=testContent.CanvasSize.Y
 for _,invalid in {false,1,"true"} do
  data.canTestPasses=invalid
  academy.layoutTestCommands(academy.testToolsAllowed())
  toggle.call()
  check(not toggle.Visible and #calls==0,'Permissive pass testing flag')
 end
 data.canTestPasses=true;data.testingPasses=false
 academy.layoutTestCommands(academy.testToolsAllowed())
 check(toggle.Visible and toggle.Text:find('11 PASSES · OFF',1,true) and toggle.Text:find('Temporary · No purchase',1,true),'Test pass offer implies purchase or omits OFF')
 check(toggle.size.Y>=44 and toggle.Position.Y>=164 and toggle.size.X<=196
  and buttons.Fly.Position.Y>=toggle.Position.Y+toggle.size.Y+8,'Test passes overlap a command')
 check(testContent.CanvasSize.Y>=ordinary+toggle.size.Y+8,'Test passes clipped commands')
 toggle.call()
 check(#calls==1 and calls[1][1]=='DevCommand' and calls[1][2]=='TestPasses' and toggle.Text:find('OFF',1,true),'Test pass dispatch or premature change')
 data.testingPasses=true;academy.layoutTestCommands(academy.testToolsAllowed())
 check(toggle.Text:find('11 PASSES · ON',1,true) and toggle.Text:find('Temporary · No purchase',1,true),'Missing server ON indication')
 toggle.call()
 check(#calls==2 and calls[2][2]=='TestPasses','Toggle back unavailable')
 devPanel.Visible=false;toggle.call();devPanel.Visible=true
 data.canTestPasses=false;toggle.call()
 academy.layoutTestCommands(academy.testToolsAllowed())
 check(#calls==2 and not toggle.Visible and testContent.CanvasSize.Y==ordinary and buttons.Fly.Position.Y==164,'Stale pass test survived closure or revoke')
 data.canTestPasses=nil;data.testingPasses=nil
end
print('PASS '..checks..' actual test-tool UI checks; synthetic geometry and events only')
"""
def run(code,expected=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',encoding='utf-8',delete=False) as f:
  path=Path(f.name);f.write(code)
 try:
  r=subprocess.run(['luau',str(path)],capture_output=True,text=True,encoding='utf-8');out=r.stdout+r.stderr
  if expected:
   assert r.returncode and expected in out,out
   print('PASS negative control:',expected)
  else:
   print(out,end='');assert r.returncode==0,out
 finally:path.unlink()
if __name__=='__main__':
 parser=argparse.ArgumentParser();parser.add_argument('--negative-controls',action='store_true');args=parser.parse_args()
 code=setup+fragment+checks+visibility+endchecks
 run(code)
 rail=source[source.index("function academy.portraitRail("):source.index("function academy.trackerLayout(")]
 rail+=source[source.index(" local compactTestWidth="):source.index(" testButton.Size=UDim2.fromOffset(testWidth,44)")]
 panel=source[source.index(" local testBottom="):source.index("\n end\n academy.placeActions(viewport,touch,gameplayVisible,layoutChanged)")]
 sizing=source[source.index(" function academy.sizeTestList"):source.index("\n do\n  local testCommands=")]
 help_line=next(line for line in source.splitlines() if line.startswith(' local testHelp=label(devPanel,'))
 fixture=setup.split("local function render(")[0]+"""
local viewport={X=749,Y=330};local touch=true;local testTop=66;local miniLayout={available=true,width=90}
 local devPanel={};local testTitle={}
 local function label(_,text,size,pos)return {Size=size,Position=pos,Text=text}end
 contentWidth=212
 """+help_line+"""
 check(testHelp.Position.X==10 and testHelp.Position.X+testHelp.Size.X<=contentWidth-10,"Test help overflows the phone panel")
local NoticeLayout={CompactTouchTestWidth=function()end}
"""+sizing+"""
local function apply()
"""+rail+panel+"""
end
apply()
check(devPanel.Size.Y+testContent.Size.Y>=91 and testContent.Position.Y>=25 and not testHelp.Visible,"Phone test list clips every command")
check(devPanel.Position.X>=392 and devPanel.Position.X+devPanel.Size.X<=viewport.X-miniLayout.width-22,"Phone test panel crowded the notice or launcher")
viewport={X=666,Y=316};apply()
check(devPanel.Position.Y+devPanel.Size.Y<=121 and devPanel.Size.Y+testContent.Size.Y>=44,"Test commands cover phone actions")
for _,w in ipairs({600,640,666,749,812}) do
 viewport={X=w,Y=316};miniLayout={available=true,width=90,height=44,expanded=false};apply()
 check(devPanel.Position.X>=w/2+math.min(32,w/2-288),"Test panel covers the boss at center aim")
 check(miniLayout.width>=44 and devPanel.Position.X+devPanel.Size.X<=w-miniLayout.width-22,"Test panel hits MAP")
 data.devAccess=false;miniLayout.width=90;apply()
 check(miniLayout.width==90,"Ordinary player lost normal map width")
 data.devAccess=true
end
viewport={X=1024,Y=768};apply()
check(testHelp.Visible and testContent.Position.Y==76 and testContent.Size.Y==-84,"Large test panel did not restore instructions")
"""
 run(fixture)
 if args.negative_controls:
  run(fixture.replace("if narrowTools then","if false then"),"Test panel covers the boss at center aim")
  run(fixture.replace("viewport.Y-bottomReserve-panelTop,73,330","viewport.Y-bottomReserve-panelTop,120,330"),"Test commands cover phone actions")
  run(fixture.replace("compact and -29 or -84","-84"),"Phone test list clips every command")
  run(code.replace('{"AddLevels","+10 levels"},',''),'Missing +10 test-level control')
  run(code.replace('math.ceil(index/2)*47','47'),'Test control outside scroll canvas')
  run(code.replace('data.devAccess==true','data.devAccess~=nil'),'Test-tools visibility trusts nonboolean access')
  run(code.replace('if not Config.ResonanceLayout then','if true then'),'Hall advertised the absent Beach destination')
