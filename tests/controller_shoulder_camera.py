"""Run the actual controller shoulder controller with camera and humanoid doubles."""
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "src/StarterPlayer/StarterPlayerScripts/Client.client.luau"
ANCHOR = "-- Shoulder aim owns only its Humanoid.CameraOffset writes."
SETUP = r"""
local vector={}
vector.__index=function(self,key)
 if key=="Magnitude" then return math.sqrt(self.X^2+self.Y^2+self.Z^2) end
 if key=="Unit" then local length=self.Magnitude;return setmetatable({X=self.X/length,Y=self.Y/length,Z=self.Z/length},vector) end
end
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z},vector) end
vector.__add=function(a,b)return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
vector.__sub=function(a,b)return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
vector.__mul=function(a,b)return v(a.X*b,a.Y*b,a.Z*b)end
vector.__eq=function(a,b)return a.X==b.X and a.Y==b.Y and a.Z==b.Z end
local Vector3={zero=v(0,0,0)}
local function frame(yaw)
 local c,s=math.cos(yaw),math.sin(yaw)
 return {
  VectorToObjectSpace=function(_,p)return v(c*p.X-s*p.Z,p.Y,s*p.X+c*p.Z)end,
  VectorToWorldSpace=function(_,p)return v(c*p.X+s*p.Z,p.Y,-s*p.X+c*p.Z)end,
 }
end
local Enum={CameraType={Custom="Custom",Scriptable="Scriptable"},RaycastFilterType={Exclude="Exclude"}}
local RaycastParams={new=function()return {}end}
local obstruction,casts,expectedCharacter=nil,0,nil
local workspace={}
Enum.RenderPriority={Camera={Value=200}}
local game={GetService=function()return {GenerateGUID=function()return "qa" end}end}
local Run={}
local beforeCamera,binding
function Run:BindToRenderStep(key,priority,callback)
 assert(not binding and priority==199,"Shoulder correction must precede the camera exactly once")
 binding,beforeCamera=key,callback
end
function Run:UnbindFromRenderStep(key)
 assert(binding==key,"Wrong camera binding released")
 binding,beforeCamera=nil,nil
end
function workspace:Spherecast(origin,radius,direction,filter)
 casts+=1
 assert(filter.FilterType=="Exclude" and filter.FilterDescendantsInstances[1]==expectedCharacter,
  "Shoulder clearance ray did not exclude its character")
 assert(filter.RespectCanCollide and filter.IgnoreWater,"Clearance ray includes cosmetic props or water")
 if not obstruction or origin.Z<obstruction.minZ or origin.Z>obstruction.maxZ or direction.X<=0 then return nil end
 local fraction=(obstruction.x-origin.X-radius)/direction.X
 if fraction>=0 and fraction<=1 then return {Distance=direction.Magnitude*fraction} end
 return nil
end
local academy={}
local p={CharacterRemoving={}}
local callbacks={}
local function ownClient(fn)callbacks.cleanup=fn end
local function connectClient(signal,fn)callbacks[signal]=fn end
local writes=0
local function humanoid(initial)
 local offset=initial or Vector3.zero
 local character={FindFirstChild=function(_,name)if name=="Head" then return {Position=v(0,2,0)} end end}
 expectedCharacter=character
 return setmetatable({Parent=character,RootPart={CFrame=frame(0),Position=Vector3.zero}},{
  __index=function(_,k)if k=="CameraOffset" then return offset end end,
  __newindex=function(self,k,value)
   if k=="CameraOffset" then offset=value;writes+=1 else rawset(self,k,value) end
  end,
 })
end
"""
CHECKS = r"""
local step=academy.stepControllerShoulder or function() end
local h=humanoid()
local camera={CameraType="Custom",CameraSubject=h,CFrame={RightVector=v(1,0,0),UpVector=v(0,1,0),Position=v(0,3,7)}}
workspace.CurrentCamera=camera
local function frames(enabled)
 for _=1,100 do step(1/60,h,camera,enabled) end
end
frames(false)
assert(writes==0 and casts==0,"Idle shoulder aim writes or queries geometry")
step(1/60,h,camera,true)
assert(h.CameraOffset.X>0 and h.CameraOffset.X<2.3,"Ready aim does not enter smoothly")
frames(true)
assert(h.CameraOffset==v(2.3,.2,0),"Ready aim fails to settle at the authored offset")
local settled=writes
frames(true)
assert(writes==settled,"Steady shoulder aim writes CameraOffset")
for _,yaw in {math.pi/2,math.pi,-math.pi/2} do
 h.RootPart.CFrame=frame(yaw)
 if beforeCamera then beforeCamera() end
 assert((h.RootPart.CFrame:VectorToWorldSpace(h.CameraOffset)-v(2.3,.2,0)).Magnitude<.0001,
  "Camera sampled stale torso offset before render")
 step(1/60,h,camera,true)
 assert((h.RootPart.CFrame:VectorToWorldSpace(h.CameraOffset)-v(2.3,.2,0)).Magnitude<.0001,
  "Shoulder aim follows torso instead of screen-right")
end
camera.CFrame={RightVector=v(0,0,1),UpVector=v(0,1,0),Position=v(0,3,7)}
step(1/60,h,camera,true)
assert((h.RootPart.CFrame:VectorToWorldSpace(h.CameraOffset)-v(0,.2,2.3)).Magnitude<.0001,
 "Shoulder aim did not follow the camera basis")
h.RootPart.CFrame=frame(0)
camera.CFrame={RightVector=v(1,0,0),UpVector=v(0,1,0),Position=v(2.3,3.2,7)}
frames(true)
obstruction={x=1.30,minZ=-1,maxZ=1}
step(1/60,h,camera,true)
assert(h.CameraOffset.X<=1 and h.CameraOffset.X>.8,"Shoulder camera pushed through a new head-side wall")
obstruction=nil
local constrained=h.CameraOffset.X
step(1/60,h,camera,true)
assert(h.CameraOffset.X>constrained and h.CameraOffset.X<2.3,"Shoulder aim did not smoothly recover from cover")
frames(true)
obstruction={x=.9,minZ=6,maxZ=8}
step(1/60,h,camera,true)
assert(h.CameraOffset.X<=.6 and h.CameraOffset.X>.4,"Shoulder camera pushed through a camera-side wall")
obstruction={x=.12,minZ=-1,maxZ=1}
step(1/60,h,camera,true)
assert(h.CameraOffset==Vector3.zero,"Shoulder probe missed a wall starting inside its clearance radius")
obstruction=nil
frames(true)
step(1/60,h,camera,false)
assert(h.CameraOffset.Magnitude>0 and h.CameraOffset.Magnitude<2.3,"Disarming does not exit smoothly")
frames(false)
assert(not binding and h.CameraOffset==Vector3.zero,"Disarming left an offset or callback")
local off,idleCasts=writes,casts
frames(false)
assert(writes==off and casts==idleCasts,"Idle shoulder aim writes or queries geometry")
frames(true)
camera.CameraType="Scriptable"
step(1/60,h,camera,true)
assert(h.CameraOffset==Vector3.zero,"Scripted camera retained the gameplay offset")
camera.CameraType="Custom";camera.CameraSubject={}
off=writes
frames(true)
assert(writes==off,"Foreign camera subject was changed")
camera.CameraSubject=h
frames(true)
h.CameraOffset=v(.7,.9,0)
camera.CFrame={RightVector=v(0,0,1),UpVector=v(0,1,0),Position=v(0,3,7)}
off=writes
beforeCamera()
frames(true)
assert(h.CameraOffset==v(.7,.9,0) and writes==off,"Shoulder aim overwrote a foreign offset")
h.CameraOffset=Vector3.zero
off=writes
frames(true)
assert(writes==off,"Shoulder aim reclaimed a foreign-controlled interval")
step(1/60,h,camera,false);frames(true)
callbacks[p.CharacterRemoving]()
assert(h.CameraOffset==Vector3.zero,"Character removal retained the owned offset")
local old=h
h=humanoid(v(.4,0,0));camera.CameraSubject=h
off=writes
frames(true)
assert(writes==off and h.CameraOffset==v(.4,0,0),"Shoulder aim claimed a pre-existing offset")
h=humanoid();camera.CameraSubject=h
frames(true)
assert(h.CameraOffset.Magnitude>2 and old.CameraOffset==Vector3.zero,"Respawn reused the old humanoid")
callbacks.cleanup()
assert(not binding and h.CameraOffset==Vector3.zero,"Client cleanup retained the owned offset")
print("PASS controller shoulder offset, basis, smoothing, zero idle writes, ownership and cleanup")
"""
GATES = r"""
local dt,humanoid,workspace=1/60,{}, {CurrentCamera={}}
local academy={gamepad=true}
local touch=false
local function usesCenterAim()return touch or academy.gamepad end
local data={micReady=true}
local sustainedControl={armed=true}
local alive,windowFocused,beamFloorReady,blocked=true,true,true,false
local result
local function beamBlocked()return blocked end
function academy.stepControllerShoulder(delta,subject,camera,enabled)
 assert(delta==dt and subject==humanoid and camera==workspace.CurrentCamera)
 result=enabled
end
local function step()
 __WIRING__
end
step();assert(result,"Ready silent controller gameplay did not activate shoulder aim")
for _,state in {
 function(value)sustainedControl.armed=value end,
 function(value)alive=value end,
 function(value)windowFocused=value end,
 function(value)beamFloorReady=value end,
 function(value)data.micReady=value end,
 function(value)blocked=not value end,
} do
 state(false);step();assert(not result,"Unavailable controller gameplay activated shoulder aim")
 state(true)
end
academy.gamepad=false
step();assert(result,"Ready mouse aim hidden by avatar")
sustainedControl.armed=false
step();assert(not result,"Mouse social camera moved")
sustainedControl.armed=true
touch=true
step();assert(result,"Touch reticle still obscured by avatar")
sustainedControl.armed=false
step();assert(not result,"Disarmed social camera moved")
blocked=true
data.micReady=false
academy.testAimPoint={}
step();assert(result,"Authorized silent test reticle lost shoulder view")
windowFocused=false
step();assert(not result,"Unfocused test view shifted")
windowFocused=true;alive=false
step();assert(not result,"Dead test view shifted")
alive=true;touch=false
step();assert(result,"Mouse test beam hidden by avatar")
academy.testAimPoint=nil
step();assert(not result,"Mouse camera remained shifted after closing test tools")
touch=true
step();assert(not result,"Closed test view shifted")
print("PASS touch, gamepad, silent test and mouse camera gates")
"""


BOSS = r"""
local academy={bossView=1}
local data={settings={reducedShake=false}}
local platformReducedMotion=false
local camera={CameraType="Custom",FieldOfView=70,Focus={Position=v(0,0,0)},CFrame={Position=v(0,0,12.5)}}
workspace.CurrentCamera=camera
local impulse=false
local function screenFeedbackAllowed()return impulse end
local os={clock=function()return 1 end}
local character={}
local h={Parent=character}
camera.CameraSubject=h
__CAMERA__
end
local function tick(n)
 for i=1,n do academy.stepCombatFeedback(1,true,false,character,1/60,h) end
end
tick(1)
assert(camera.FieldOfView>70 and camera.FieldOfView<71,"Boss view must widen gradually")
tick(120)
assert(camera.FieldOfView==92,"Close boss clipped at normal zoom")
impulse=true;launchFovAt=.89;tick(1)
assert(math.abs(camera.FieldOfView-93.8)<.001,"Launch impulse lost in boss view")
impulse=false;tick(20)
assert(camera.FieldOfView==92,"Launch impulse accumulated")
camera.CFrame.Position=v(0,0,210);tick(120)
assert(camera.FieldOfView==70,"Wide view changed long zoom")
camera.CFrame.Position=v(0,0,6);tick(120)
assert(camera.FieldOfView==92,"Wall pop-in lost boss framing")
platformReducedMotion=true;tick(1)
assert(camera.FieldOfView==70,"Reduced motion kept view change")
platformReducedMotion=false;data.settings.reducedShake=true;tick(60)
assert(camera.FieldOfView==70,"Reduced effects kept view change")
data.settings.reducedShake=false
camera.CameraSubject={};tick(90)
assert(camera.FieldOfView==70,"Spectator camera changed")
camera.CameraSubject=h;tick(90)
camera.CameraType="Scriptable";tick(1)
assert(camera.FieldOfView==70,"Scripted camera kept boss view")
camera.CameraType="Custom";tick(90)
local replacement={CameraType="Custom",FieldOfView=76,CameraSubject=h,Focus=camera.Focus,CFrame=camera.CFrame}
workspace.CurrentCamera=replacement;tick(90)
assert(camera.FieldOfView==70 and replacement.FieldOfView==76,"View leaked to replacement camera")
workspace.CurrentCamera=camera;tick(90)
camera.FieldOfView=65;tick(90)
assert(camera.FieldOfView==65,"External FOV overwritten")
camera.FieldOfView=70;tick(90)
academy.bossView=0;tick(1)
assert(camera.FieldOfView>91 and camera.FieldOfView<92,"Abrupt ring exit")
tick(90);assert(camera.FieldOfView==70,"Boss view leaked beyond encounter")
academy.bossView=1;tick(90);callbacks.cleanup()
assert(camera.FieldOfView==70,"Cleanup left expanded camera")
print("PASS boss approach, zoom, launch, comfort, subject, ownership and restoration")
"""


def run(script_text):
    with tempfile.TemporaryDirectory() as directory:
        script = Path(directory) / "shoulder.luau"
        script.write_text(script_text, encoding="utf-8")
        return subprocess.run(["luau", str(script)], text=True, capture_output=True)


def main():
    source = SOURCE.read_text(encoding="utf-8")
    controller = source.split(ANCHOR, 1)[1].split("function academy.stepDamageReadout(now,dt,available)", 1)[0] if ANCHOR in source else ""
    result = run(SETUP + controller + CHECKS)
    assert result.returncode == 0, result.stderr
    print(result.stdout, end="")
    fov = source[source.index(" local launchFovAt"):source.index(" local strikeAnchor,outerRim")]
    feedback = source[source.index(" function academy.stepCombatFeedback("):]
    boss = SETUP + BOSS.replace("__CAMERA__", fov + feedback[:feedback.index("  local strikeAt=")])
    result = run(boss)
    assert result.returncode == 0, result.stderr
    print(result.stdout, end="")
    start = source.index("academy.stepControllerShoulder(dt,humanoid,workspace.CurrentCamera,")
    wiring = source[start:source.index(" if captureSource", start)]
    gates = GATES.replace("__WIRING__", wiring)
    result = run(gates)
    assert result.returncode == 0, result.stderr
    print(result.stdout, end="")
    if "--negative-controls" in sys.argv:
        for before, after, message in (
            ("32*math.min(dt,.05)", "32", "widen gradually"),
            ("(100-zoom)/75", "1", "long zoom"),
            ("cam.CameraSubject==humanoid", "true", "Spectator"),
            ("viewCamera.FieldOfView==lastFov", "true", "External FOV"),
            ("not (data.settings.reducedShake or platformReducedMotion)", "true", "Reduced motion"),
        ):
            assert boss.count(before) == 1, before
            result = run(boss.replace(before, after))
            assert result.returncode and message in result.stderr, result.stderr
            print("PASS negative control:", message)
        for before, after, message in (
            ("root.CFrame:VectorToObjectSpace(worldOffset)", "worldOffset", "Camera sampled stale torso"),
            ("if root then applyOffset(root) end", "", "Camera sampled stale torso"),
            ("Enum.RenderPriority.Camera.Value-1","Enum.RenderPriority.Camera.Value+1","Shoulder correction must precede"),
            ("or camera.CameraType~=Enum.CameraType.Custom or camera.CameraSubject", "or camera.CameraSubject", "Scripted camera retained"),
            ("if owned and humanoid.CameraOffset~=lastOffset then", "if false then", "overwrote a foreign offset"),
            ("if (offset-lastOffset).Magnitude>.0001 then", "if true then", "Steady shoulder aim writes"),
            ("return hit and math.max(0,hit.Distance-lead-.05) or reach", "return reach", "new head-side wall"),
            ("blend=math.min(blend,clearance)", "", "new head-side wall"),
            ("available=clearShoulderReach(neutral,direction,available)", "", "camera-side wall"),
        ):
            assert controller.count(before) == 1, before
            result = run(SETUP + controller.replace(before, after) + CHECKS)
            assert result.returncode and message in result.stderr, result.stderr
            print("PASS negative control:", message)
        for change, message in (("usesCenterAim() and alive", "Ready mouse aim"),
                                ("true", "Unavailable controller gameplay")):
            result = run(gates.replace("alive and windowFocused", change + " and windowFocused"))
            assert result.returncode and message in result.stderr, result.stderr
            print("PASS negative control:", message)
        result = run(gates.replace(" and not beamBlocked()", ""))
        assert result.returncode and "Unavailable controller gameplay activated shoulder aim" in result.stderr, result.stderr
        print("PASS negative control: ignored blocked gameplay")


if __name__ == "__main__":
    main()
