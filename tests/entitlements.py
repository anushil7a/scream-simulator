"""Exercise actual entitlement source with mocked Roblox services, never purchases."""
from pathlib import Path
import subprocess
import tempfile
source = Path('src/ServerScriptService/Entitlements.luau').read_text()
setup = '''
local studio=false
local Enum={CreatorType={User="User"}}
local workspace={GetAttribute=function(self,key)return key=="LocalSustainedPrototype" and self.localTest end}
local handlers={}
local function event(name) return {Connect=function(_,fn) handlers[name]=fn end} end
local config={MovementPassId=0,InArena=function(position) return position=="arena" end}
local services={RunService={IsStudio=function() return studio end},Players={PlayerRemoving=event("removed")},MarketplaceService={PromptGamePassPurchaseFinished=event("purchase"),UserOwnsGamePassAsync=function() error("No purchase/ownership calls permitted") end}}
local game={ReplicatedStorage={Shared={Config={}}},GetService=function(_,name) return services[name] end}
local function require(_) return config end
config.Get=function()return {id=0}end
config.OfferId=function()return nil end
config.Pass=function()return nil end
local Entitlements=(function()
'''
checks = '''
end)()
local checks=0
local function check(ok) assert(ok);checks+=1 end
local player={UserId=123,Parent=true,
 SetAttribute=function(self,k,v)self[k]=v end,
 GetAttribute=function(self,k)return self[k]end}
check(not Entitlements.SetStudioMovement(player,true))
check(not Entitlements.HasMovement(player))
studio=true
check(Entitlements.SetStudioMovement(player,true))
check(Entitlements.HasMovement(player))
check(Entitlements.CanUseMovement(player,"safe"))
check(Entitlements.CanUseMovement(player,"arena"))
studio=false
check(not Entitlements.HasMovement(player))
check(not Entitlements.SetStudioMovement(player,true))
studio=true
Entitlements.Refresh(player)
for _,key in ipairs({"PremiumBeam","DoubleXP","Loadouts","Finishers","AuraCollection","DoubleSpeed","EchoBoard","VoiceMastery"}) do
 check(player[key.."Pass"]==false and not Entitlements["Has"..key](player))
end
handlers.removed(player)
check(not Entitlements.HasMovement(player))
local simulated={"Spectrum","Encore","Afterimage","PremiumBeam","Movement","DoubleXP","DoubleSpeed","EchoBoard","Loadouts","Finishers","AuraCollection","VoiceMastery"}
local owner={UserId=218290636,Parent=services.Players,GetAttribute=player.GetAttribute,SetAttribute=player.SetAttribute}
local visitor={UserId=3,Parent=services.Players,GetAttribute=player.GetAttribute,SetAttribute=player.SetAttribute}
local s={testBaseline={}}
studio=false;game.CreatorId=owner.UserId;game.CreatorType="User";game.GameId=10787608691
for _,place in {113152333117169,140676738075387} do
 game.PlaceId=place
 check(not Entitlements.SetTestPasses(visitor,s,true))
 check(not Entitlements.SetTestPasses(owner,{},true))
 check(not Entitlements.SetTestPasses(owner,s,"true"))
 game.CreatorType="Group";check(not Entitlements.SetTestPasses(owner,s,true));game.CreatorType="User"
 game.CreatorId=123;check(not Entitlements.SetTestPasses(owner,s,true));game.CreatorId=owner.UserId
 check(Entitlements.SetTestPasses(owner,s,true))
 Entitlements.Refresh(owner)
 for _,key in simulated do
  check(Entitlements["Has"..key](owner) and not Entitlements["Has"..key](visitor))
  check(owner[key.."Pass"]~=true)
 end
 check(owner.TestingPasses==true and not Entitlements.HasCityGlow(owner) and not Entitlements.CanSpendTimedXP(owner))
 owner.EncorePass=true
 check(Entitlements.SetTestPasses(owner,s,false) and owner.TestingPasses==false)
 for _,key in simulated do check(Entitlements["Has"..key](owner)==(key=="Encore")) end
 owner.EncorePass=false
end
game.PlaceId=1;check(not Entitlements.SetTestPasses(owner,s,true))
game.GameId=10776634121;game.PlaceId=113152333117169;check(not Entitlements.SetTestPasses(owner,s,true))
studio=true;game.GameId=0;game.PlaceId=0
check(not Entitlements.SetTestPasses(owner,s,true))
workspace.localTest=true;check(Entitlements.SetTestPasses(owner,s,true))
check(Entitlements.HasVoiceMastery(owner) and not Entitlements.CanBuyVoiceMastery(owner))
handlers.removed(owner);check(not Entitlements.HasDoubleXP(owner) and not Entitlements.HasVoiceMastery(owner) and not Entitlements.SetTestPasses(owner,s,true))
print("PASS "..checks.." actual entitlement checks with mocked services")
'''
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / 'entitlement_checks.luau'
    path.write_text(setup + source + checks)
    subprocess.run(['luau', str(path)], check=True)
