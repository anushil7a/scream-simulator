"""Exercise the shared HUD button factory with fake UI, tween and mixer calls."""
from pathlib import Path
import argparse
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
CLIENT = ROOT / "src/StarterPlayer/StarterPlayerScripts/Client.client.luau"
source = CLIENT.read_text(encoding="utf-8")
factory = source[source.index("local buttonFeedback={}"):source.index("-- Presentation only: no subscriptions,")]

setup = r'''
local FestivalButtons={Style=function() end}
local clientDestroyed, platformReducedMotion = false, false
local data={settings={reducedShake=false}}
local Vector2={}
local vector={}
function Vector2.new(x,y)return setmetatable({X=x,Y=y},vector)end
function vector.__add(a,b)return Vector2.new(a.X+b.X,a.Y+b.Y)end
function vector.__sub(a,b)return Vector2.new(a.X-b.X,a.Y-b.Y)end
function vector.__div(a,b)return Vector2.new(a.X/b,a.Y/b)end
local gui={AbsolutePosition=Vector2.new(0,36),AbsoluteSize=Vector2.new(500,400)}
local dark,panel,gold,white={},{},{},{}
local UDim={new=function(...)return {...}end}
local UDim2={fromOffset=Vector2.new}
local Enum={Font={GothamBold=1},ApplyStrokeMode={Border=1},EasingStyle={Quad=1},EasingDirection={Out=1}}
local counts={Sound=0,UIStroke=0,play=0,cancel=0}
local modal,devPanel,selected={Visible=false},{Visible=false},"Style"
local tabs={Style=true,Shop=true,Map=true,Settings=true}
local function playGameplayCue(kind)
 counts.play+=1
end
local created={}
local Instance={new=function(class)
 counts[class]=(counts[class] or 0)+1
 local instance={Active=true,Interactable=true,Visible=true,AbsolutePosition=Vector2.new(100,136),AbsoluteSize=Vector2.new(60,30)}
 instance.Activated={Connect=function(self,callback)assert(not self.fire);self.fire=callback end}
 created[class]=instance
 return instance
end}
local TweenInfo={new=function(...)return {...}end}
local tweenInfo, failTween
local Tween={Create=function(_,stroke,info,goals)
 if failTween then error("no tween") end
 assert(goals.Transparency==1)
 tweenInfo=info
 return {
  Play=function() end,
  Cancel=function()counts.cancel+=1 end,
 }
end}
'''

checks = r'''
local calls=0
local input,count
local function callback(source,clickCount)
 calls+=1
 input,count=source,clickCount
end
local function activate(button,kind)
 local event={UserInputType=kind}
 local before=calls
 button.Activated.fire(event,2)
 assert(calls==before+1 and input==event and count==2,"activation callback did not run exactly once with the original input")
end
local size,position={},{}
local first=button(gui,"Primary","Play",size,position,callback)
activate(first,"MouseButton1")
assert(counts.play==0 and counts.Sound==0,"mouse activation played a click")
local ring=created.Frame
assert(counts.UIStroke==1 and created.UIStroke.Parent==ring and ring.Parent==gui and created.UIStroke.Transparency<1,"activation did not show an accent")
assert(ring.Position.X==130 and ring.Position.Y==115,"ring did not use the target center in ScreenGui coordinates")
assert(not ring.Active and not ring.Selectable and not ring.Interactable,"ring captured input or focus")
assert(first.Size==size and first.Position==position,"activation altered button geometry")
activate(first,"Touch")
assert(counts.play==0 and counts.Sound==0 and counts.UIStroke==1 and counts.cancel==1,"rapid tap did not replace the accent tween")
local other=button(gui,"Other","Other",size,position,callback)
activate(other,"Gamepad1")
assert(counts.play==0 and counts.Sound==0 and counts.UIStroke==1,"gamepad did not use the same feedback")
platformReducedMotion=true
local comfort=button(gui,"Comfort","Comfort",size,position,callback)
local beforeCancel=counts.cancel
activate(comfort,"Gamepad1")
assert(counts.cancel==beforeCancel and counts.play==0,"platform reduced motion animated a new accent or played a click")
platformReducedMotion=false
data.settings.reducedShake=true
activate(comfort,"Touch")
assert(counts.cancel==beforeCancel and counts.play==0,"in-game reduced effects animated a new accent or played a click")
data.settings.reducedShake=false
local redraw
redraw=button(gui,"Redraw","Redraw",size,position,function(...)
 redraw.Parent=nil
 callback(...)
end)
redraw.AbsolutePosition=Vector2.new(200,180)
activate(redraw,"Touch")
assert(not redraw.Parent and ring.Parent==gui and ring.Position.X==230 and ring.Position.Y==159,"card redraw removed its activation feedback")
local sfx=button(gui,"GameplayAudio","Gameplay SFX",size,position,callback)
activate(sfx,"MouseButton1")
assert(counts.play==0,"muting sound setting itself played a click")
failTween=true
activate(other,"MouseButton1")
buttonFeedback.play()
assert(counts.play==0,"unbound shortcut requested an audio cue")
local before=calls
first.Interactable=false
first.Activated.fire({},1)
first.Interactable=true
first.Active=false
first.Activated.fire({},1)
clientDestroyed=true
other.Activated.fire({},1)
assert(calls==before and counts.play==0,"disabled or retired button processed an activation")
for _,name in {"ShopToggle","DailyGift","Dodge","Sprint","TestToggle","Style","Settings","MiniMap","Close","ClaimDailySignal"} do
 buttonFeedback.play(name)
 assert(counts.play==0,"navigation played a click")
end
assert(buttonFeedback.awaitDailyUntil>os.clock(),"Daily confirmation no longer armed")
print("PASS shared HUD activation without an audio adapter, bounded accent, comfort settings and teardown guard")
'''


def run(body, expected_failure=None):
    with tempfile.TemporaryDirectory() as directory:
        script = Path(directory) / "button_feedback.luau"
        script.write_text(setup + body + checks, encoding="utf-8")
        result = subprocess.run(["luau", str(script)], text=True, capture_output=True)
    output = result.stdout + result.stderr
    if expected_failure:
        assert result.returncode and expected_failure in output, output
        print(f"PASS negative control: {expected_failure}")
    else:
        assert result.returncode == 0, output
        print(output.strip())


parser = argparse.ArgumentParser()
parser.add_argument("--negative-controls", action="store_true")
args = parser.parse_args()
run(factory)
if args.negative_controls:
    for original, mutant, failure in (
        ('function buttonFeedback.play(name)', 'function buttonFeedback.play(name) if name=="GameplayAudio" then playGameplayCue("MenuClick") end', 'sound setting itself played a click'),
        ('function buttonFeedback.play(name)', 'function buttonFeedback.play(name) if name=="DailyGift" then playGameplayCue("DailyOpen") end', 'navigation played a click'),
        ('function buttonFeedback.play(name)', 'function buttonFeedback.play(name) if name=="Primary" then playGameplayCue("MenuClick") end', 'mouse activation played a click'),
        ("platformReducedMotion or data.settings.reducedShake", "false", "platform reduced motion"),
        ("-gui.AbsolutePosition", "", "ring did not use the target center"),
        ("pcall(buttonFeedback.show,b)", "buttonFeedback.show(b)", "no tween"),
        ("callback(...)", "callback(...);callback(...)", "exactly once"),
    ):
        assert original in factory
        run(factory.replace(original, mutant, 1), failure)

# Verify the client dispatch with its real pooled menu adapter and a simulated
# SoundService clock. Audio asset delivery and perceived volume need Studio.
adapter=(CLIENT.parent/"MenuFeedback.luau").read_text(encoding="utf-8")
closing=source[source.index('function buttonFeedback.closing(name)'):source.index('\nend\n',source.index('function buttonFeedback.closing(name)'))+5]
setting=source[source.index('  setting("MenuClicks"'):source.index('  section("DisplaySettings"')]
audio_clock=r'''
local now=2
local os={clock=function()return now end}
'''
audio_setup=r'''
local shared={WaitForChild=function(_,name)assert(name=="SoundBank");return name end}
local storage={WaitForChild=function(_,name)assert(name=="Shared");return shared end}
local queued,preloads={},{}
local supportsPreload=mode=="ready" or mode=="partial" or mode=="preview"
local task=supportsPreload and {spawn=function(callback)table.insert(queued,callback) end} or nil
local game={GetService=function(_,name)
 if name=="ReplicatedStorage" then return storage end
 if name=="ContentProvider" and (supportsPreload or mode=="denied") then
  return {PreloadAsync=function(_,sounds)table.insert(preloads,sounds) end}
 end
 assert(name=="SoundService");return {}
end}
local function require(name)
 assert(name=="SoundBank")
 return {asset=function(key)
  assert(key=="back" or key=="choose" or key=="gear")
  if mode=="empty" then return nil end
  if key=="gear" then return mode=="preview" and "studio-fixture-gear" or "rbxassetid://103" end
  if mode=="partial" and key=="back" then return "" end
  return key=="choose" and "rbxassetid://101" or "rbxassetid://102"
 end}
end
local NumberRange={new=function(a,b)return {Min=a,Max=b}end}
local original=Instance.new
local shots={}
local group,voices=nil,{}
function Instance.new(class)
 local obj=original(class)
 function obj:Destroy()self.destroyed=true end
 if class=="SoundGroup" then group=obj end
 if class=="Sound" then
  table.insert(voices,obj)
  obj.IsLoaded=true
  obj.TimeLength=.094
  function obj:Stop()self.running=false end
  function obj:Play()
   for _,s in voices do assert(not s.running,'Overlapping menu voices') end
   assert(not self.Looped and not self.PlayOnRemove and self.SoundGroup==group,'Bad click routing')
   self.running=true
   table.insert(shots,{self.Name,self.Volume,self.PlaybackSpeed,self.SoundId,self.TimePosition})
  end
 end
 return obj
end
local Menu=(function()
'''
audio_checks=r'''
local gameplay,mic,core={enabled=true},{power=0,ready=true},{}
local gameplayAudio=gameplay
buttonFeedback.menu=Menu.new(gameplay,mic,core)
local adapter=buttonFeedback.menu
local toggle
local function setting(name,caption,hint,read,change)
 assert(name=='MenuClicks' and read()=='ON' and hint:find('This visit') and hint:find('Follows Game sounds',1,true))
 toggle=change
end
__SETTING__
local function play(name,delay)
 now+=delay or .5
 buttonFeedback.play(name)
end
local stock="rbxasset://sounds/action_footsteps_plastic.mp3"
local configured=mode~="empty"
local poolSize=mode=="empty" and 3 or mode=="partial" and 5 or 6
assert(#voices==poolSize and #shots==0,"Unexpected pool or playback on initialization")
if supportsPreload then
 assert(#queued==1 and #preloads==0,"Expected one deferred menu preload")
 queued[1]()
 assert(#preloads==1 and #preloads[1]==poolSize-3 and #shots==0,"Menu preload changed the pool or played audio")
 local loaded={}
 for _,sound in preloads[1] do
  assert(adapter.sources[sound.SoundId]==sound and not loaded[sound],"Menu preload included a duplicate or fallback")
  loaded[sound]=true
 end
end
if configured then assert(adapter.originals.Action==adapter.originals.Navigate,"Choose sample was not pooled") end
for _,sound in voices do
 if sound.SoundId~=stock then
  assert(not sound.PlaybackRegionsEnabled,"Custom sound cropped like a stock slice")
  if mode=="preview" then assert(sound.SoundId:find("studio%-fixture"),"Studio override ignored") end
  if mode=="cold" or mode=="denied" then sound.IsLoaded=false end
 else
  local clip=sound.PlaybackRegion
  assert(sound.PlaybackRegionsEnabled and clip.Min>0 and clip.Max-clip.Min<=.137,'Fallback not cropped')
 end
end
local calls=0
local tab=button(gui,'Style','Gear',{},{},function()calls+=1 end)
tab.Activated.fire({},1)
local choose=if mode=="preview" then "studio-fixture-choose" elseif mode=="ready" or mode=="partial" then "rbxassetid://101" else stock
assert(calls==1 and #shots==1 and shots[1][4]==choose,'Tab click missing')
if mode=="cold" then
 adapter.originals.Navigate.IsLoaded=true
 assert(#shots==1 and adapter.current==adapter.voices.Navigate,"Late choose replayed")
 choose="rbxassetid://101"
end
tab.Activated.fire({},2);play("Close",.08)
assert(calls==2 and #shots==1,'Burst limiter missed')
play('Style',.13)
assert(#shots==1,'Same control repeated')
play('EquipGear')
assert(#shots==2 and shots[2][4]==choose and shots[2][3]==(choose==stock and 1.68 or 1.07),'Action not distinct')
play('Close')
local backId=if mode=="preview" then "studio-fixture-back" elseif mode=="ready" then "rbxassetid://102" else stock
assert(#shots==3 and shots[3][4]==backId and shots[3][5]==(backId==stock and .129 or 0),'Close classified as action')
modal.Visible=true;play()
assert(shots[4][4]==backId and shots[4][1]==shots[3][1],'Closing shortcut wrong')
modal.Visible=false;play()
assert(shots[5][4]==choose and shots[5][3]==(choose==stock and 1.36 or 1),'Opening shortcut wrong')
mic.power=.3;play('DailyGift')
assert(shots[6][2]>0 and shots[6][2]<shots[5][2]*.4,'Speech duck missing')
mic.phase="quiet";play('Style');mic.phase=nil
gameplay.enabled=false;play('Style');gameplay.enabled=true
core.MenuIsOpen=true;play('Close');core.MenuIsOpen=false
for _,name in {'AttackAudio','MenuClicks','GameplayAudio','WorldMusic','Volume','ClaimDailySignal','QuickSlot1','Dodge','Sprint','Cast','TestBeam','FlightUp','FlightDown'} do play(name) end
assert(#shots==6,'Ignored game mute, calibration, combat or receipt exclusion')
toggle()
assert(not adapter.enabled and not adapter.current,'Click mute did not stop playback')
play("Style")
toggle();adapter.voices.Navigate.IsLoaded=false
if adapter.originals.Navigate then adapter.originals.Navigate.IsLoaded=false end
play('Style');adapter.voices.Navigate.IsLoaded=true
assert(#shots==6,'Muted or loading cue was queued')
tab.Interactable=false;tab.Activated.fire({},1)
assert(#shots==6 and calls==2,'Disabled tab made sound')
mic.power=0
local function focus(name,delay)
 now+=delay or 1
 adapter:Focus(name,now)
end
local function last()return shots[#shots]end
focus('Style')
assert(#shots==6,'Focus borrowed a stock or loading sound')
if choose~=stock then
 adapter.originals.Navigate.IsLoaded=true
 assert(#shots==6,'Deferred focus playback')
 for _,name in {'OpenStyle','OpenShop','OpenMap','OpenScreams','OpenQuests','OpenSettings','Map','Shop','Style','Settings','Screams','Quests'} do
  local before=#shots
  focus(name)
  assert(#shots==before+1 and last()[4]==choose and last()[2]>0 and last()[2]<.015 and last()[3]>1.15,'Focus tone lost')
 end
 local n=#shots
 focus('OpenQuests',.4)
 for i=1,18 do focus(i%2==0 and 'Style' or 'Map',.13) end
 assert(#shots==n,'Repeated selection or pointer sweep spammed focus')
 focus('OpenMap',.5)
 play('OpenMap',.005)
 assert(#shots==n+2 and last()[4]==choose and last()[3]==1 and last()[2]==.029,'Focus stole or retuned the next click')
 play('ShopToggle')
 focus('Settings',.19)
 assert(#shots==n+3,'Focus stepped on menu activation')
 play('BackstageHome')
 assert(last()[4]==backId,'Home failed to use the back cue')
 n=#shots;focus('OpenShop',.22)
 play('ClaimDailySignal');focus('Map',.18)
 assert(#shots==n,'Close or claim overlapped focus')
 for _,name in {'Close','OpenRewards','Rewards','ClaimDailySignal','QuickSlot1','BuyPass','MenuClicks','HudSize','CompactHUDMode'} do focus(name) end
 mic.power=.3;focus('Shop');mic.power=0
 gameplay.voiceActive=true;focus('Map');gameplay.voiceActive=false
 mic.phase='quiet';focus('Style');mic.phase=nil
 gameplay.enabled=false;focus('Settings');gameplay.enabled=true
 gameplay.suppressed=true;focus('OpenStyle');gameplay.suppressed=false
 core.MenuIsOpen=true;focus('OpenMap');core.MenuIsOpen=false
 toggle();focus('Style');toggle()
 gameplay.settings={Cues={DailyClaim={}}};gameplay.entries={{cue=gameplay.settings.Cues.DailyClaim}}
 focus('Quests');gameplay.entries={}
 assert(#shots==n,'Focus escaped its allowlist, speech, reward, or mute gates')
 for _,name in {'HudSize','CompactHUDMode'} do
  play(name)
  assert(last()[4]==choose and last()[2]>.015 and last()[2]<.043 and last()[3]<1,'HUD control is not a soft action')
 end
 assert(#shots==n+2,'Soft action missing')
end
if mode=="ready" then
 local before=#shots
 local function answer(kind,delay)
  now+=delay or 1;adapter:Respond(kind,now)
 end
 answer("Equip");assert(#shots==before+1 and last()[4]=="rbxassetid://103" and last()[3]>1.2 and last()[2]>.045,"Equip acknowledgement missing")
 answer("Equip",.04);answer("Ready",.22);assert(#shots==before+1,"Overlapping UI answers")
 answer("Error");assert(#shots==before+2 and last()[4]==backId and last()[3]<1,"Error response wrong")
 answer("Ready");assert(#shots==before+3 and last()[2]<.025,"Ready too loud")
 gameplay.warningHold=.1;answer("Ready");answer("Equip");focus("Map");play("OpenStyle");gameplay.warningHold=nil
 gameplay.entries={{}};answer("Ready");gameplay.entries={}
 mic.phase="voice";answer("Equip");mic.phase=nil
 mic.power=.7;answer("Error");mic.power=0
 toggle();answer("Error");toggle()
 assert(#shots==before+3,"Status sounds masked a warning, claim or microphone")
end
local final=#shots
adapter:Destroy();adapter:Destroy();play('Style')
focus('OpenStyle')
for _,s in voices do assert(s.destroyed and not s.running,'Leaked Sound') end
assert(group.destroyed and #shots==final and #voices==poolSize,'Click teardown failed')
if supportsPreload then
 local cancelled=Menu.new(gameplay,mic,core)
 assert(#queued==2,"Expected a deferred preload for a new menu pool")
 cancelled:Destroy()
 queued[2]()
 assert(#preloads==1 and #shots==final,"Destroyed menu ran its preload or played a sound")
end
print("PASS local menu actions, focus, cooldowns, speech duck, mute, and teardown",mode)
'''
def exercise(module,reason=None,mode='empty'):
    body=setup+audio_clock+factory+closing+f'\nlocal mode="{mode}"\n'+audio_setup+module+'\nend)()\n'+audio_checks.replace('__SETTING__',setting)
    with tempfile.TemporaryDirectory() as directory:
        script=Path(directory)/'menu.luau'
        script.write_text(body, encoding='utf-8')
        result=subprocess.run(['luau',str(script)],capture_output=True,text=True)
    if reason:
        assert result.returncode and reason in result.stderr,result.stderr
        print('PASS negative control:',reason)
    else:
        assert result.returncode==0,result.stderr
        print(result.stdout.strip())
for mode in ('empty','ready','cold','denied','partial'):
    exercise(adapter,mode=mode)
exercise(adapter.replace('Navigate="",Action="",Back=""','Navigate="studio-fixture-choose",Action="studio-fixture-choose",Back="studio-fixture-back"'),mode='preview')
if args.negative_controls:
    exercise(adapter.replace('    if self.destroyed then return end\n',''),'Destroyed menu ran its preload',mode='ready')
    exercise(adapter.replace('original and original.IsLoaded','original~=nil'),'Tab click missing',mode='denied')
    exercise(adapter.replace('then backAsset else choose','then choose else choose'),'Unexpected pool',mode='ready')
    for old,new,reason in [
        ('gap<.28','false','pointer sweep spammed focus'),
        ('self.focusTarget==target','false','Repeated selection'),
        ('self.focusAt=now','self.focusAt=now;self.lastAt=now','Focus stole or retuned the next click'),
        ('self.lastInput=now','self.lastInput=-math.huge','Focus stepped on menu activation'),
        ('self.gameplay.voiceActive','false','Focus escaped'),
        ('entry.cue==cues.DailyClaim','false','Focus escaped'),
        ('gentle and .64','gentle and 1','HUD control is not a soft action')]:
        assert old in adapter
        exercise(adapter.replace(old,new),reason,mode='ready')
    for old,new,reason in [
        ('now-self.lastAt<.135','false','Burst limiter missed'),
        ('now-self.lastAt<.32','false','Same control repeated'),
        ('not self.gameplay.enabled','false','Ignored game mute'),
        ('not sound.IsLoaded','false','Muted or loading cue was queued'),
        ('self:Clear()\n local clip','local clip','Action not distinct'),
        ('speech and .32','speech and 1','Speech duck missing')]:
        assert old in adapter
        exercise(adapter.replace(old,new),reason)
