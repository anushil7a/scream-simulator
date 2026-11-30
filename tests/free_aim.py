"""Guard free aim and keep the aim readout backed by the camera ray."""
import re
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

client = Path(__file__).resolve().parents[1] / 'src/StarterPlayer/StarterPlayerScripts/Client.client.luau'
source = client.read_text(encoding='utf-8')
assert not re.search(r'\b(?:LockOn|LockTarget|LockedTarget|lockContext|lockController|toggleLock|resolveLock|ButtonR3|KeyCode\.R)\b', source), 'Target lock returned'
reticle_visibility = next(line.strip().split('reticle.Visible=',1)[1] for line in source.splitlines() if 'reticle.Visible=usesCenterAim()' in line)
target_visibility = next(line.strip().split('=',1)[1] for line in source.splitlines() if line.strip().startswith('aimInfo.Visible='))
aim_gate = next(line.strip() for line in source.splitlines() if line.strip().startswith('local aimVisible='))
shown_gate = next(line.strip() for line in source.splitlines() if line.strip().startswith('local aimShown='))
assert 'local ray,hit,trainer,aimPoint=aimRay();local object=trainer or hit and hit.Instance' in source
assert re.search(r'local function releaseCapture\(source\).*?local _,_,_,point=aimRay\(\).*?aim=point', source, re.S)
assert 'local _,_,_,point=aimRay()\n   return point' in source, 'Voice cast no longer uses the same aim point as the HUD'
head_start = 'function academy.trainingHeadAt('
head_end = 'local function usesCenterAim()'
assert head_start in source, 'Training heads are invisible to the aim HUD'
head_helper = source[source.index(head_start):source.index(head_end,source.index(head_start))]
aim = source[source.index("local function usesCenterAim()"):source.index('if remotes:GetAttribute("AutomaticVoice")')]
setup = """
local cast, projected, hit, ray
local traceModel,traceDistance,checkedLimit
local academy={trainingHeadAt=function(_,limit)checkedLimit=limit;return traceModel,traceDistance end}
local p={Character={}}
local mouse={X=125,Y=61}
local UIS={PreferredInput='mouse',GetMouseLocation=function()return mouse end}
local half={X=320,Y=180}
local viewport=setmetatable({X=640,Y=360},{__div=function(_,divisor)
 assert(divisor==2)
 return half
end})
local camera={ViewportSize=viewport,ViewportPointToRay=function(_,x,y)
 projected={x,y}
 ray={Origin=setmetatable({},{__add=function(_,distance)return distance+1000 end}),Direction=setmetatable({},{__mul=function(_,distance)return distance end})}
 return ray
end}
local workspace={Raycast=function(_,origin,distance,params)
 cast={origin=origin,distance=distance,params=params}
 return hit
end}
local RaycastParams={new=function()return {}end}
local Enum={RaycastFilterType={Exclude='exclude'},PreferredInput={Touch='touch',Gamepad='gamepad',KeyboardAndMouse='mouse'}}
"""
checks = """
assert(aimRay()==nil and cast==nil,'Missing camera cast a ray')
workspace.CurrentCamera=camera
camera.ViewportSize={X=1,Y=360}
assert(aimRay()==nil and cast==nil,'Unusable viewport cast a ray')
camera.ViewportSize=viewport
hit={Instance={Name='Wall'},Position={}}
local sampled, result=aimRay()
assert(sampled==ray and result==hit,'Free aim did not preserve first hit')
assert(projected[1]==125 and projected[2]==61,'Mouse aim moved off the cursor')
assert(cast.origin==ray.Origin and cast.distance==1000,'Camera ray range changed')
assert(cast.params.FilterType=='exclude' and cast.params.FilterDescendantsInstances[1]==p.Character
 and cast.params.RespectCanCollide==true,'Free aim stopped respecting avatar exclusion or cover')
traceModel={};traceDistance=7
hit.Distance=9
local aimedRay,solid,headModel,point=aimRay()
assert(aimedRay==ray and solid==hit and headModel==traceModel and point==1007 and checkedLimit==9,
 'Visible training head did not use the exact camera ray entry')
traceModel=nil
local first=sampled
mouse.X=430
hit=nil
sampled, result=aimRay()
assert(projected[1]==430 and sampled==ray and sampled~=first and result==nil,'Off-target sample kept old aim')
UIS.PreferredInput=Enum.PreferredInput.Gamepad
aimRay()
assert(usesCenterAim() and projected[1]==320 and projected[2]==180,'Gamepad aim reused a parked mouse')
UIS.PreferredInput=Enum.PreferredInput.Touch
aimRay()
assert(usesCenterAim() and projected[1]==320 and projected[2]==180,'Touch aim moved off the crosshair')
UIS.PreferredInput=Enum.PreferredInput.KeyboardAndMouse
aimRay()
assert(not usesCenterAim() and projected[1]==430 and projected[2]==61,'Hybrid device did not return to mouse aim')
print('PASS free aim across mouse, touch and gamepad with camera guards, cover, hit and miss')
"""
def run(implementation, expected=None, preamble=setup, verify=checks):
    with TemporaryDirectory() as folder:
        fixture = Path(folder) / 'FreeAim.luau'
        fixture.write_text(preamble + implementation + verify, encoding='utf-8')
        result = subprocess.run(['luau', str(fixture)], capture_output=True, text=True)
    if expected:
        assert result.returncode and expected in result.stderr, result.stdout + result.stderr
        print('PASS control: ' + expected)
    else:
        assert result.returncode == 0, result.stderr
        print(result.stdout, end='')


run(aim)
visibility = """
local function visibility(gameplayVisible,windowFocused,alive,root,text)
 local aimInfo={Text=text or 'Target'}
 AIM_GATE
 SHOWN_GATE
 return RETICLE,TARGET
end
UIS.PreferredInput=Enum.PreferredInput.Gamepad
local shown,target=visibility(true,true,true,{})
assert(shown and target,'Gamepad lost its aim UI in gameplay')
for _,state in ipairs({{true,true,false,{}},{true,true,true,nil},{true,false,true,{}},{false,true,true,{}}}) do
 shown,target=visibility(table.unpack(state,1,4))
 assert(not shown and not target,'Aim UI survived an unavailable avatar or gameplay view')
end
UIS.PreferredInput=Enum.PreferredInput.KeyboardAndMouse
shown,target=visibility(true,true,true,{})
assert(not shown and target,'Mouse lost its target card or gained a reticle')
UIS.PreferredInput=Enum.PreferredInput.Gamepad
shown,target=visibility(true,true,true,{},'')
assert(shown and not target,'Empty target card resurfaced without a new aim sample')
print('PASS aim UI visibility across menu, focus, respawn and input modes')
""".replace('AIM_GATE',aim_gate).replace('SHOWN_GATE',shown_gate).replace('RETICLE',reticle_visibility).replace('TARGET',target_visibility)
run(aim,verify=visibility)
assert 'if not aimVisible then aimInfo.Visible=false' in source.split('elapsed+=dt;if elapsed<.15',1)[0], 'Aim card hide waited for the raycast throttle'
run(aim,'Aim UI survived an unavailable avatar or gameplay view',verify=visibility.replace(aim_gate,'local aimVisible=gameplayVisible'))
run(aim,'Empty target card resurfaced without a new aim sample',verify=visibility.replace(shown_gate,'local aimShown=aimVisible'))
head_setup = '''
local academy={}
local tagged={}
local game={GetService=function(_,name)
 assert(name=='CollectionService')
 return {GetTagged=function(_,tag)assert(tag=='TrainingAimHead');return tagged end}
end}
local size=setmetatable({},{__div=function(_,d)return {X=2/d,Y=1/d,Z=1/d} end})
local function head(name,x,y,z,rotated,active)
 local parent={name=name,GetAttribute=function(_,key) assert(key=='ResidentActive');return active end}
 local function rotate(a,b,c)if rotated then return {X=c,Y=b,Z=-a} end;return {X=a,Y=b,Z=c} end
 local cf={PointToObjectSpace=function(_,v)return rotate(v.X-x,v.Y-y,v.Z-z) end,VectorToObjectSpace=function(_,v)return rotate(v.X,v.Y,v.Z) end}
 return {Parent=parent,CFrame=cf,Size=size}
end
'''
head_checks = '''
local ray={Origin={X=0,Y=0,Z=0},Direction={X=0,Y=0,Z=-1}}
local near=head('near',0,0,-8,true,true)
local far=head('far',0,0,-20,false,true)
local inactive=head('inactive',0,0,-4,false,false)
local offAxis=head('off axis',2,0,-5,false,true)
local behind=head('behind camera',0,0,5,false,true)
tagged={far,inactive,offAxis,behind,near,{Parent=nil}}
assert(academy.trainingHeadAt(ray,1000)==near.Parent,'Nearest active intersected head was not selected')
assert(academy.trainingHeadAt(ray,6)==nil,'Solid cover was ignored')
assert(academy.trainingHeadAt(ray,7)==nil,'Head tied with solid geometry won')
local model,distance=academy.trainingHeadAt(ray,7.25)
assert(model==near.Parent and distance==7,'Turned head used the wrong local axis')
local cameraOverlap=head('camera overlap',0,0,0,false,true)
tagged={cameraOverlap,near}
assert(academy.trainingHeadAt(ray,1000)==near.Parent,'Camera inside a head produced a zero-distance aim point')
tagged={inactive,offAxis,behind}
assert(academy.trainingHeadAt(ray,1000)==nil,'Inactive or missed head selected')
tagged={}
assert(academy.trainingHeadAt(ray,1000)==nil,'Unstreamed head selected')
print('PASS fighter head selection, nearest geometry, cover and inactive targets (vector doubles)')
'''
run(head_helper, preamble=head_setup, verify=head_checks)
if '--negative-controls' in sys.argv:
    run(head_helper, 'Turned head used the wrong local axis', head_setup.replace('if rotated then','if false then'), head_checks)
    run(head_helper.replace(' local picked',' distance=1000\n local picked',1),
        'Solid cover was ignored', head_setup, head_checks)
    run(head_helper.replace('enter>.01 and ', ''),
        'Camera inside a head produced a zero-distance aim point', head_setup, head_checks)
    run(head_helper.replace('if not model or model:GetAttribute("ResidentActive")==false then','if not model then'),
        'Nearest active intersected head was not selected', head_setup, head_checks)
    run(aim.replace('local point=trainer and (ray.Origin+ray.Direction*distance) or','local point='),
        'Visible training head did not use the exact camera ray entry')
    run(aim.replace(' or input==Enum.PreferredInput.Gamepad', ''), 'Gamepad aim reused a parked mouse')
    run(aim.replace('usesCenterAim() and camera.ViewportSize/2 or UIS:GetMouseLocation()', 'camera.ViewportSize/2'),
        'Mouse aim moved off the cursor')
