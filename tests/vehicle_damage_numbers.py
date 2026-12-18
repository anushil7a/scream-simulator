from pathlib import Path
import subprocess
import tempfile

root=Path(__file__).resolve().parents[1]
server=(root/'src/ServerScriptService/Bootstrap.server.luau').read_text(encoding='utf8')
helper=server[server.index('local function publishDamageNumber('):server.index('local damageSummary=remote(')]
sweep=server[server.index('World.OnVehicleSweep='):server.index('local function interactQuest(')]
setup=r'''
local VoiceCombat=require('../src/ReplicatedStorage/Shared/VoiceCombat')
local V,mt=nil,{}
V=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end
mt.__sub=function(a,b)return V(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
mt.__add=function(a,b)return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
mt.__mul=function(a,b)return V(a.X*b,a.Y*b,a.Z*b)end
mt.__index=function(self,key)if key=="Unit" then return self end end
local function typeof(value)return getmetatable(value)==mt and "Vector3" or type(value)end
local Vector3={new=V}
local frameMT={__mul=function(a,b)return a end}
local CFrame={new=function(...)return setmetatable({Position=V(...)},frameMT)end}
local World={};local Config={HealQuietSeconds=12};local sessions={};local now=10
local os={clock=function()return now end}
local workspace={GetServerTimeNow=function()return now end}
local Rules={VehicleSweep=function(_,_,position)return position.X<20 end}
local task={delay=function()end}
local function parts(p)if p.h.Health>0 then return p.Character,p.root,p.h end end
local function cancelSustained()end
VoiceCombat.Cancel=function()end
local function state()end
local function eject(p,h)h.Health=100;p.root.Position=V(999,1,0)end
local numbers={};local effect={FireClient=function(_,viewer,kind,model,actual,position,life)
 assert(kind=="DamageNumber" and viewer.Character==life and model==life)
 table.insert(numbers,{viewer,actual,position})
end}
local function player(hp,x)
 local p={Parent=true,Character={},h={Health=hp},root={Position=V(x,1,0),SetNetworkOwner=function()end},SetAttribute=function()end}
 sessions[p]={protectedUntil=0,dodgingUntil=0}
 return p
end
'''
checks=r'''
local normal=player(100,1);local knockout=player(4,2)
local protected=player(100,3);sessions[protected].protectedUntil=20
local flight=player(100,4);sessions[flight].flight=true
local out=player(100,100);local dead=player(0,5)
local car={speed=20,lane=30,direction=1}
local old,updated=CFrame.new(0,0,0),CFrame.new(1,0,0)
local position=knockout.root.Position
World.OnVehicleSweep(car,old,updated)
assert(#numbers==2,"Traffic sent damage for blocked/dead player or missed hit")
assert(normal.h.Health==78 and knockout.h.Health==100 and protected.h.Health==100 and flight.h.Health==100 and out.h.Health==100,"Traffic health/isolation changed")
for _,packet in ipairs(numbers)do
 if packet[1]==normal then assert(packet[2]==22 and packet[3]==normal.root.Position,"Traffic normal amount/position")
 elseif packet[1]==knockout then assert(packet[2]==4 and packet[3]==position,"Traffic lethal overkill or post-ejection position")
 else error("Unexpected traffic damage recipient") end
end
World.OnVehicleSweep(car,old,updated)
assert(#numbers==2,"Traffic cooldown repeated numbers")
print("PASS actual vehicle sweep damage privacy, KO clamp, pre-eject position, eligibility and cooldown")
'''
with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=root/'tests',delete=False) as f:
    path=Path(f.name);f.write(setup+helper+sweep+checks)
try:
    subprocess.run(['luau',str(path)],cwd=root,check=True)
finally:
    path.unlink()
