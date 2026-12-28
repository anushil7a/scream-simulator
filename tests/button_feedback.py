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
local game={GetService=function(_,name)assert(name=="SoundService");return {}end}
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
  function obj:Stop()self.running=false end
  function obj:Play()
   for _,s in voices do assert(not s.running,'Overlapping menu voices') end
   assert(not self.Looped and not self.PlayOnRemove and self.SoundGroup==group,'Bad click routing')
   self.running=true
   table.insert(shots,{self.Name,self.Volume,self.PlaybackSpeed})
  end
 end
 return obj
end
local Menu=(function()
'''
audio_checks=r'''
local gameplay,mic,core={enabled=true},{power=0,ready=true},{}
buttonFeedback.menu=Menu.new(gameplay,mic,core)
local adapter=buttonFeedback.menu
local toggle
local function setting(name,caption,hint,read,change)
 assert(name=='MenuClicks' and read()=='ON' and hint:find('This visit'))
 toggle=change
end
__SETTING__
local function play(name,delay)
 now+=delay or .5
 buttonFeedback.play(name)
end
assert(#voices==3 and #shots==0,"Click played on initialization")
for _,sound in voices do
 if injected then
  assert(sound.SoundId:find("studio%-fixture") and not sound.PlaybackRegionsEnabled,'Preview routed as fallback')
 else
  local clip=sound.PlaybackRegion
  assert(sound.PlaybackRegionsEnabled and clip.Min>0 and clip.Max-clip.Min<=.137,'Fallback not cropped')
 end
end
local calls=0
local tab=button(gui,'Style','Gear',{},{},function()calls+=1 end)
tab.Activated.fire({},1)
assert(calls==1 and #shots==1 and shots[1][1]=='MenuNavigate','Tab click missing')
tab.Activated.fire({},2);play("Close",.08)
assert(calls==2 and #shots==1,'Burst limiter missed')
play('Style',.13)
assert(#shots==1,'Same control repeated')
play('EquipGear')
assert(#shots==2 and shots[2][1]=='MenuAction' and shots[2][3]>shots[1][3],'Action not distinct')
play('Close')
assert(#shots==3 and shots[3][1]=='MenuBack','Close classified as action')
modal.Visible=true;play()
assert(shots[4][1]=='MenuBack','Closing shortcut wrong')
modal.Visible=false;play()
assert(shots[5][1]=='MenuNavigate','Opening shortcut wrong')
mic.power=.3;play('DailyGift')
assert(shots[6][2]>0 and shots[6][2]<shots[1][2]*.4,'Speech duck missing')
mic.phase="quiet";play('Style');mic.phase=nil
gameplay.enabled=false;play('Style');gameplay.enabled=true
core.MenuIsOpen=true;play('Close');core.MenuIsOpen=false
for _,name in {'AttackAudio','MenuClicks','GameplayAudio','WorldMusic','Volume','ClaimDailySignal','QuickSlot1','Dodge','Sprint','Cast','TestBeam','FlightUp','FlightDown'} do play(name) end
assert(#shots==6,'Ignored game mute, calibration, combat or receipt exclusion')
toggle()
assert(not adapter.enabled and not adapter.current,'Click mute did not stop playback')
play("Style")
toggle();adapter.voices.Navigate.IsLoaded=false;play('Style');adapter.voices.Navigate.IsLoaded=true
assert(#shots==6,'Muted or loading cue was queued')
tab.Interactable=false;tab.Activated.fire({},1)
assert(#shots==6 and calls==2,'Disabled tab made sound')
adapter:Destroy();adapter:Destroy();play('Style')
for _,s in voices do assert(s.destroyed and not s.running,'Leaked Sound') end
assert(group.destroyed and #shots==6 and #voices==3,'Click teardown failed')
print("PASS local menu actions, routing, cooldowns, speech duck, mute, and teardown",injected and "preview" or "fallback")
'''
def exercise(module,reason=None,injected=False):
    body=setup+audio_clock+factory+closing+audio_setup+module+'\nend)()\nlocal injected='+str(injected).lower()+'\n'+audio_checks.replace('__SETTING__',setting)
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
exercise(adapter)
exercise(adapter.replace('Navigate="",Action="",Back=""','Navigate="studio-fixture-choose",Action="studio-fixture-choose",Back="studio-fixture-back"'),injected=True)
if args.negative_controls:
    for old,new,reason in [
        ('now-self.lastAt<.135','false','Burst limiter missed'),
        ('now-self.lastAt<.32','false','Same control repeated'),
        ('not self.gameplay.enabled','false','Ignored game mute'),
        ('not sound.IsLoaded','false','Muted or loading cue was queued'),
        ('self:Clear()\n local clip','local clip','Action not distinct'),
        ('speech and .32','speech and 1','Speech duck missing')]:
        assert old in adapter
        exercise(adapter.replace(old,new),reason)
