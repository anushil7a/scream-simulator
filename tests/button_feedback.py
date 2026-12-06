"""Exercise the shared HUD button factory with fake UI, tween and audio handles."""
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
local gameplayAudio={enabled=true}
local mic={ready=false,power=0}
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
local created={}
local Instance={new=function(class)
 counts[class]=(counts[class] or 0)+1
 local instance={Active=true,Interactable=true,Visible=true,IsLoaded=true,AbsolutePosition=Vector2.new(100,136),AbsoluteSize=Vector2.new(60,30)}
 function instance:Play()
  if self.failPlayback then error("unavailable sound") end
  counts.play+=1
 end
 function instance:Stop() end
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
assert(counts.play==1 and counts.Sound==1,"enabled mouse activation did not start exactly one shared cue")
assert(created.Sound.SoundId=="rbxasset://sounds/volume_slider.ogg" and created.Sound.Parent==gui,"cue lost its bundled asset or client lifetime")
assert(created.Sound.Volume>0 and created.Sound.Volume<=.06,"cue gain outside quiet cap")
local ring=created.Frame
assert(counts.UIStroke==1 and created.UIStroke.Parent==ring and ring.Parent==gui and created.UIStroke.Transparency<1,"activation did not show an accent")
assert(ring.Position.X==130 and ring.Position.Y==115,"ring did not use the target center in ScreenGui coordinates")
assert(not ring.Active and not ring.Selectable and not ring.Interactable,"ring captured input or focus")
assert(first.Size==size and first.Position==position,"activation altered button geometry")
activate(first,"Touch")
assert(counts.play==2 and counts.Sound==1 and counts.UIStroke==1 and counts.cancel==1,"rapid tap did not reuse the cue and replace the accent tween")
local other=button(gui,"Other","Other",size,position,callback)
activate(other,"Gamepad1")
assert(counts.play==3 and counts.Sound==1 and counts.UIStroke==1,"gamepad did not use the same feedback")
gameplayAudio.enabled=false
activate(other,"Touch")
assert(counts.play==3,"feedback played despite Gameplay SFX off")
gameplayAudio.enabled=true
mic.phase="calibrating"
activate(other,"Touch")
assert(counts.play==3,"feedback played during mic calibration")
mic.phase=nil
mic.ready=true
mic.power=.8
local full=created.Sound.Volume
activate(other,"Touch")
assert(created.Sound.Volume>0 and created.Sound.Volume<full,"cue did not duck during live voice")
platformReducedMotion=true
local comfort=button(gui,"Comfort","Comfort",size,position,callback)
local beforeCancel=counts.cancel
activate(comfort,"Gamepad1")
assert(counts.cancel==beforeCancel and counts.play==5,"platform reduced motion animated a new accent or suppressed its sound")
platformReducedMotion=false
data.settings.reducedShake=true
activate(comfort,"Touch")
assert(counts.cancel==beforeCancel and counts.play==6,"in-game reduced effects animated a new accent or suppressed its sound")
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
assert(counts.play==7,"muting sound setting itself played a click")
failTween=true
created.Sound.failPlayback=true
activate(other,"MouseButton1")
assert(counts.play==7,"failing playback should not report a successful cue")
local before=calls
first.Interactable=false
first.Activated.fire({},1)
first.Interactable=true
first.Active=false
first.Activated.fire({},1)
clientDestroyed=true
other.Activated.fire({},1)
assert(calls==before and counts.play==7,"disabled or retired button processed an activation")
print("PASS shared HUD activation, bounded cue and accent, comfort settings and teardown guard")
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
        ("gameplayAudio.enabled and not mic.phase", "not mic.phase", "despite Gameplay SFX off"),
        ("platformReducedMotion or data.settings.reducedShake", "false", "platform reduced motion"),
        ("-gui.AbsolutePosition", "", "ring did not use the target center"),
        ("pcall(buttonFeedback.show,b)", "buttonFeedback.show(b)", "no tween"),
        ("callback(...)", "callback(...);callback(...)", "exactly once"),
    ):
        assert original in factory
        run(factory.replace(original, mutant, 1), failure)
