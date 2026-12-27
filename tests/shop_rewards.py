"""Actual server reward/color helpers with synthetic time and entitlement decisions."""
from pathlib import Path
import subprocess,tempfile,sys
root=Path(__file__).resolve().parents[1]
s=(root/'src/ServerScriptService/Bootstrap.server.luau').read_text()
coins=s[s.index('local function rewardAmount('):s.index('local function syncHealth(')]
xp=s[s.index('local function xp('):s.index('local function questProgress(')]
color=s[s.index('local function beamColor('):s.index('local function state(')]
dispatch=s[s.index(' elseif verb=="ShopPurchase"'):s.index(' elseif verb=="ShopRefresh"')]
source='''
local Ledger=require('../src/ReplicatedStorage/Shared/BoostLedger')
local Catalog=require('../src/ReplicatedStorage/Shared/ShopCatalog')
local now=100;local entitlement=false
local p={};local sessions={[p]={data={level=1,xp=0,coins=0,aura='Gold',customColor='FA4FFF',useCustomColor=true}}}
local saved={ends={xp=200,coins=150}}
local Commerce={Multiplier=function(_,kind)return Ledger.Multiplier(saved,kind,now)end}
local Config={MaxLevel=100,XPToNext=function()return 1000 end,Sounds={}}
local vip=false
local permanent=false
local Entitlements={HasEncore=function(player)return player==p and vip end,HasSpectrum=function()return entitlement end}
function Entitlements.HasDoubleXP(player)return player==p and permanent end
local Color3={fromHex=function(hex)return 'color:'..hex end}
local function syncHealth()end;local function state()end
'''+coins+xp+color+'''
local prompts,uses,warnings=0,0,0
Commerce.Prompt=function()prompts+=1 end
Commerce.Activate=function()uses+=1 end
local function request(verb,arg)
 local s=sessions[p]
 local function state()warnings+=1 end
 if false then
'''+dispatch+'''
 end
end
sessions[p].data.level=100
request("ShopPurchase","XP");request("ActivateBoost","xp")
assert(prompts==0 and uses==0 and warnings==2,'Server spent XP at cap')
request("ShopPurchase","DoubleXP")
assert(prompts==0 and warnings==3,'Permanent XP sold at cap')
request("ShopPurchase","Coins");request("ActivateBoost","coins")
assert(prompts==1 and uses==1,'Server blocked capped coins')
sessions[p].data.level=99
request("ShopPurchase","XP");request("ActivateBoost","xp")
assert(prompts==2 and uses==2,'Server denied useful XP')
sessions[p].data.level=1
xp(p,20);coins(p,5)
assert(sessions[p].data.xp==40 and sessions[p].data.coins==10,'Server did not apply 2x')
now=150;xp(p,20);coins(p,5)
assert(sessions[p].data.xp==80 and sessions[p].data.coins==15,'Types did not expire independently')
now=200;xp(p,20);coins(p,5)
assert(sessions[p].data.xp==100 and sessions[p].data.coins==20,'Expired boost still paid')
vip=true
assert(xp(p,20)==22 and coins(p,20)==22,'VIP base bonus missing')
for i=1,9 do assert(coins(p,1)==1,'Premature rounding') end
assert(xp(p,1)==1 and coins(p,1)==2,'Small VIP credits lost or mixed')
now=100
assert(xp(p,100)==210 and coins(p,100)==210,'Timed boost multiplied VIP')
local other={};sessions[other]={data={level=1,xp=0,coins=0}}
assert(xp(other,100)==200 and coins(other,100)==200,'VIP leaked between players')
vip=false
assert(xp(p,100)==200 and coins(p,100)==200,'Revoked VIP still pays')
permanent=true
assert(xp(p,20)==40,'Permanent and timed XP stacked')
now=201
assert(xp(p,20)==40 and coins(p,20)==20,'Permanent XP affected coins or expired with the timer')
assert(xp(other,20)==20,'Permanent XP leaked between sessions')
vip=true
assert(xp(p,20)==42,'VIP must add 10 percent of base XP only')
assert(xp(p,20,true)==20,'Fixed bonus unexpectedly multiplied')
permanent=false;vip=false
assert(xp(p,20)==20,'Revoked permanent XP still pays')
vip=true;sessions[p].data.coins=999999997;sessions[p].data.level=100
assert(coins(p,100)==3 and xp(p,100)==0,'VIP bypassed caps')
assert(beamColor(p,sessions[p])=='Gold','Saved paid color bypassed ownership')
entitlement=true;assert(beamColor(p,sessions[p])=='color:FA4FFF','Owned custom color missing')
sessions[p].data.useCustomColor=false;assert(beamColor(p,sessions[p])=='Gold','Free color could not be re-equipped')
assert(Catalog.Hex('#ab12fe')=='AB12FE' and not Catalog.Hex('xyz') and not Catalog.Hex({}),'Hex validation failed')
print('PASS actual boosted reward helpers, expiry boundaries and color entitlement fallback')
'''
client=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
assert client.index('beamFrame+=dt')<client.index('elapsed+=dt;if elapsed<.15'), 'Beam animation was placed behind slow HUD throttle'
def run(code,expected=None):
    with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False) as f:
        path=Path(f.name);f.write(code)
    try:
        r=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True)
        if expected:
            assert r.returncode and expected in r.stderr,r.stderr
            print('PASS negative control:',expected)
        else:
            assert not r.returncode,r.stderr
            print(r.stdout.strip())
    finally: path.unlink()
run(source)
if '--negative-controls' in sys.argv:
    run(source.replace('(arg=="XP" or arg=="DoubleXP")','arg=="DoubleXP"'),'Server spent XP at cap')
    run(source.replace('(arg=="XP" or arg=="DoubleXP")','arg=="XP"'),'Permanent XP sold at cap')
    run(source.replace('arg=="xp" and s.data.level>=Config.MaxLevel','false'),'Server spent XP at cap')
    run(source.replace('not Entitlements.HasEncore(p)','false'),'Server did not apply 2x')
    run(source.replace('carry[kind]=points%10','carry[kind]=0'),'Small VIP credits lost or mixed')
    run(source.replace('return reward+math.floor(points/10)','return reward+math.floor(points/10)*Commerce.Multiplier(p,kind)'),'Timed boost multiplied VIP')
    run(source.replace('permanent and 2 or Commerce.Multiplier(p,kind)','(permanent and 2 or 1)*Commerce.Multiplier(p,kind)'),'Permanent and timed XP stacked')
    run(source.replace('kind=="xp" and Entitlements.HasDoubleXP','Entitlements.HasDoubleXP'),'Permanent XP affected coins or expired with the timer')
