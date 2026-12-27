"""Exercise the shared HUD button factory with fake UI, tween and mixer calls."""
from pathlib import Path
import argparse
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
CLIENT = ROOT / "src/StarterPlayer/StarterPlayerScripts/Client.client.luau"
source = CLIENT.read_text(encoding="utf-8")
factory = source[source.index("local buttonFeedback={}"):source.index("-- Presentation only: no subscriptions,")]

start = source.index("function buttonFeedback.menuCue(")
factory += source[start:source.index("\nend", start)+4] + "\n"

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
local expectedCue="MenuClick"
local failPlayback
local function playGameplayCue(kind)
 assert(kind==expectedCue,"wrong navigation cue")
 if failPlayback then error("unavailable sound") end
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
assert(counts.play==1 and counts.Sound==0,"mouse activation did not request exactly one cue from the shared mixer")
local ring=created.Frame
assert(counts.UIStroke==1 and created.UIStroke.Parent==ring and ring.Parent==gui and created.UIStroke.Transparency<1,"activation did not show an accent")
assert(ring.Position.X==130 and ring.Position.Y==115,"ring did not use the target center in ScreenGui coordinates")
assert(not ring.Active and not ring.Selectable and not ring.Interactable,"ring captured input or focus")
assert(first.Size==size and first.Position==position,"activation altered button geometry")
activate(first,"Touch")
assert(counts.play==2 and counts.Sound==0 and counts.UIStroke==1 and counts.cancel==1,"rapid tap did not replace the accent tween")
local other=button(gui,"Other","Other",size,position,callback)
activate(other,"Gamepad1")
assert(counts.play==3 and counts.Sound==0 and counts.UIStroke==1,"gamepad did not use the same feedback")
platformReducedMotion=true
local comfort=button(gui,"Comfort","Comfort",size,position,callback)
local beforeCancel=counts.cancel
activate(comfort,"Gamepad1")
assert(counts.cancel==beforeCancel and counts.play==4,"platform reduced motion animated a new accent or suppressed its sound")
platformReducedMotion=false
data.settings.reducedShake=true
activate(comfort,"Touch")
assert(counts.cancel==beforeCancel and counts.play==5,"in-game reduced effects animated a new accent or suppressed its sound")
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
assert(counts.play==6,"muting sound setting itself played a click")
failTween=true
failPlayback=true
activate(other,"MouseButton1")
buttonFeedback.play()
assert(counts.play==6,"failing playback should not report a successful cue")
local before=calls
first.Interactable=false
first.Activated.fire({},1)
first.Interactable=true
first.Active=false
first.Activated.fire({},1)
clientDestroyed=true
other.Activated.fire({},1)
assert(calls==before and counts.play==6,"disabled or retired button processed an activation")
failPlayback=false
local function navigation(name,expected)
 expectedCue=expected
 local previous=counts.play
 buttonFeedback.play(name)
 assert(counts.play==previous+1,"navigation cue missing or incorrect")
end
navigation("ShopToggle","MenuOpen")
navigation("DailyGift","DailyOpen")
local total=counts.play
buttonFeedback.play("Dodge");buttonFeedback.play("Sprint")
assert(counts.play==total,"Movement buttons played a false menu click")
navigation("TestToggle","MenuOpen")
devPanel.Visible=true
navigation("TestToggle","MenuClose")
modal.Visible=true
navigation(nil,"MenuClose")
navigation("Style","MenuClose")
navigation("Settings","MenuTab")
navigation("MiniMap","MenuTab")
navigation("Close","MenuClose")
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
        ('name~="GameplayAudio"', "true", "sound setting itself played a click"),
        ('pcall(playGameplayCue,buttonFeedback.menuCue and buttonFeedback.menuCue(name) or "MenuClick")', 'playGameplayCue("MenuClick")', "unavailable sound"),
        ('selected==name and "MenuClose" or "MenuTab"', '"MenuClose"', "navigation cue missing or incorrect"),
        ("platformReducedMotion or data.settings.reducedShake", "false", "platform reduced motion"),
        ("-gui.AbsolutePosition", "", "ring did not use the target center"),
        ("pcall(buttonFeedback.show,b)", "buttonFeedback.show(b)", "no tween"),
        ("callback(...)", "callback(...);callback(...)", "exactly once"),
    ):
        assert original in factory
        run(factory.replace(original, mutant, 1), failure)
