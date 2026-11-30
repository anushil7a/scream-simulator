"""Actual knockout reset function with mocked character/session state; no physics evidence."""
from pathlib import Path
import subprocess
import tempfile
root=Path(__file__).resolve().parents[1]
source=(root/'src/ServerScriptService/Bootstrap.server.luau').read_text()
start=source.index('local function resetMovement(')
end=source.index('local function audible(',start)
setup='''
local Vector3={zero='zero'};local os={clock=function()return 50 end}
local Config={HealthForLevel=function(level)return level==100 and 135 or 100 end,HealQuietSeconds=10}
local World={SafeSpawn='hub'};local messages,protected=0,0
local Queue=require('../src/StarterPlayer/StarterPlayerScripts/NotificationQueue')
local notices=Queue.new()
local lastMessage,lastKey
local state=function(_,message,_,urgent,key)messages+=1;lastMessage=message;lastKey=key;notices:Push(message,urgent,key) end
local protect=function(p,s)protected+=1;s.protectedUntil=55 end
local sessions={}
'''
callback_start=source.index('    local recoveryEnds=s.knockedUntil')
callback_end=source.index('    end)',callback_start)+len('    end)')
callback=source[callback_start:callback_end]
checks='''
local checks=0
local function check(v,msg)assert(v,msg);checks+=1 end
local root={Anchored=false,AssemblyLinearVelocity='moving',AssemblyAngularVelocity='spinning'}
function root:SetNetworkOwnershipAuto()self.auto=true end
local character={FindFirstChild=function()return root end,PivotTo=function(self,cf)self.position=cf end}
local p={Character=character,attributes={}}
function p:SetAttribute(k,v)self.attributes[k]=v end
local s={data={level=100},dodgingUntil=60,knockedUntil=61,premiumRoll=true,sprintRequested=true,nextDodge=64,sprintCharge=3}
sessions[p]=s
local h={Health=1,PlatformStand=true,AutoRotate=false}
eject(p,h)
check(h.Health==135 and character.position=='hub','KO did not restore health/eject')
check(root.AssemblyLinearVelocity=='zero' and root.AssemblyAngularVelocity=='zero','KO carried attack/car momentum into hub')
check(not h.PlatformStand and h.AutoRotate and root.auto,'KO retained ragdoll/server ownership')
check(s.dodgingUntil==0 and s.knockedUntil==0 and not s.premiumRoll and not s.sprintRequested,'KO retained movement state')
check(p.attributes.DodgeEnds==0 and p.attributes.DodgeStarted==0 and p.attributes.KnockdownEnds==0 and p.attributes.Sprinting==false,'KO retained animation attributes')
check(s.nextDodge==64 and s.sprintCharge==3,'KO reset movement budgets')
check(protected==1 and s.protectedUntil==55 and s.nextHeal==60 and messages==1,'KO protection/heal/status changed')
check(lastMessage=='Knocked out · back at the safe hub' and lastKey=='knockout','City knockout lost its destination or notice key')
World.SafeSpawnLabel='Academy Plaza'
notices=Queue.new()
local cityGuide='Follow the route to the Rookie court.'
notices:Push(cityGuide)
notices:Step(1/60,true)
eject(p,h,'Rookie')
check(lastMessage=='Rookie knocked you out · back at Academy Plaza' and character.position=='hub',
 'Trainer knockout omitted the source or destination')
check(notices:Step(1/60,true)==lastMessage and notices.pending[1].text==cityGuide,
 'City trainer knockout waited behind unread route guidance')
notices=Queue.new()
local citySave='Saving is unavailable. Rejoin before continuing progression.'
notices:Push(citySave,true,'save')
eject(p,h,'Aurelia, Dame of the Deadly Anthem')
check(lastMessage=='Aurelia, Dame of the Deadly Anthem knocked you out · back at Academy Plaza',
 'Boss knockout omitted the source or destination')
check(notices:Step(1/60,true)==citySave,'City boss knockout outranked a save warning')
World.SafeSpawn='hallApron';World.SafeSpawnLabel='the Training City portal'
Config.ResonanceLayout={}
notices=Queue.new()
local arrival='Arrival rehearsal. Safe arrival. The blue line marks the arena. The portal behind you leads to City training.'
notices:Push(arrival)
notices:Step(1/60,true)
eject(p,h)
check(character.position=='hallApron' and lastMessage=='Knocked out · back at the Training City portal',
 'Hall knockout does not name the Training City portal')
check(notices:Step(1/60,true)==lastMessage and notices.pending[1].text==arrival,
 'Hall knockout waited behind unread arrival guidance')
local saveWarning='Saving is unavailable. Rejoin before continuing progression.'
notices:Push(saveWarning,true,'save')
check(notices:Step(1/60,true)==saveWarning,'Hall knockout outranked a save warning')
World.SafeSpawn='hub';World.SafeSpawnLabel=nil;Config.ResonanceLayout=nil
h.Health=42;s.dodgingUntil=70;s.knockedUntil=71;s.sprintRequested=true;s.premiumRoll=true
root.AssemblyLinearVelocity='falling';root.AssemblyAngularVelocity='spinning';h.PlatformStand=true;h.AutoRotate=false
resetMovement(p,s,h,root)
check(h.Health==42 and s.nextDodge==64 and s.sprintCharge==3,'Rescue reset healed or reset movement budgets')
check(s.dodgingUntil==0 and s.knockedUntil==0 and not s.sprintRequested and not s.premiumRoll,'Rescue retained active movement state')
check(root.AssemblyLinearVelocity=='zero' and root.AssemblyAngularVelocity=='zero' and h.AutoRotate and not h.PlatformStand,'Rescue retained falling/ragdoll motion')
local function weld(name,owned)
 local w={Name=name,Part1={IsDescendantOf=function(_,model)return owned and model==character end},destroyed=false}
 function w:IsA(kind)return kind=='Weld' end
 function w:Destroy()self.destroyed=true end
 return w
end
local own=weld('SeatWeld',true);local other=weld('SeatWeld',false);local furniture=weld('BenchJoint',true)
h.SeatPart={GetChildren=function()return {own,other,furniture} end};h.Sit=true
resetMovement(p,s,h,root)
check(own.destroyed and not h.Sit,'Rescue retained seat attachment')
check(not other.destroyed and not furniture.destroyed,'Rescue removed another occupant/furniture joint')
h.SeatPart=nil
root.Anchored=true;root.auto=false;eject(p,h)
check(not root.auto,'Anchored fixture attempted ownership mutation')
local player=p;local humanoid={Parent=true,Health=20,PlatformStand=true}
local pending
local task={delay=function(_,fn)pending=fn end}
s.knockedUntil=80
''' + callback + '''
s.knockedUntil=0;pending()
check(humanoid.PlatformStand,'Old car recovery ran after knockout cancellation')
s.knockedUntil=80;sessions[player]={};pending()
check(humanoid.PlatformStand,'Old car recovery ran after session replacement')
sessions[player]=s;player.Character={};pending()
check(humanoid.PlatformStand,'Old car recovery ran after character replacement')
print('PASS '..checks..' actual knockout recovery checks with mocked character/session')
'''
with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',prefix='.ko_',dir=root/'tests',delete=False) as file:
    path=Path(file.name);file.write(setup+source[start:end]+checks)
try:
    subprocess.run(['luau',str(path)],cwd=root,check=True)
finally:
    path.unlink()
