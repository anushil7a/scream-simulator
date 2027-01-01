"""Actual receipt handler; deterministic fake atomic store/time, never live purchases."""
from pathlib import Path
import argparse
import subprocess
import tempfile
root=Path(__file__).resolve().parents[1]
source=(root/'src/ServerScriptService/Commerce.luau').read_text(encoding='utf-8')
setup=r"""
local Catalog=require('../src/ReplicatedStorage/Shared/ShopCatalog')
local Ledger=require('../src/ReplicatedStorage/Shared/BoostLedger')
Catalog.Get('XP').id=101;Catalog.Get('Coins').id=102
-- MUTATION_INSERT
local function fixture(seed)
 local f={raw=seed,now=100,clock=100,fail=false,lost=0,studio=false,eligible=true,notices=0,prompts=0,calls=0,guid=0}
 f.player={UserId=7,Parent=true};f.live=f.player
 local player=f.player
 local market={PromptProductPurchaseFinished={Connect=function(_,fn)f.closedProduct=fn end},
 PromptProductPurchase=function()if f.promptError then error('failed') end;f.prompts+=1 end,PromptGamePassPurchase=function(_,p,id)
  assert(p==player,'Wrong pass recipient');f.prompts+=1;f.passId=id
 end}
 local db={UpdateAsync=function(_,key,transform)
  f.calls+=1;assert(key=='Player_7','Wrong player ledger')
  if f.fail then error('precommit unavailable') end
  -- Roblox may re-evaluate an UpdateAsync transform after another writer commits.
  local first=table.pack(transform(f.raw))
  assert(first.n==1,'UpdateAsync callback returned status as userIds')
  if f.conflict then local fn=f.conflict;f.conflict=nil;f.raw=fn(f.raw) end
  local result=transform(f.raw)
  if result then f.raw=result end
  if f.leave then f.leave=false;f.removing(player);player.Parent=false;f.live=nil end
  if f.lost>0 then f.lost-=1;error('committed response lost') end
  if f.reply then return f.reply(result) end
  return result
 end}
 local services={MarketplaceService=market,Players={GetPlayerByUserId=function()return f.live end,PlayerRemoving={Connect=function(_,fn)f.removing=fn end}},RunService={IsStudio=function()return f.studio end},HttpService={GenerateGUID=function()f.guid+=1;return 'operation-'..f.guid end},DataStoreService={GetDataStore=function()return db end}}
 local Config={MovementPassId=0};f.config=Config;local Entitlements={HasSpectrum=function()return f.Spectrum==true end,HasMovement=function()return f.Movement==true end,
  HasEncore=function()return f.Encore==true end,HasAfterimage=function()return f.Afterimage==true end,HasCityGlow=function()return f.cityglow==true end,
  HasSignalDeck=function()return f.signalDeck==true end,HasCityCrest=function()return f.cityCrest==true end,
  HasPulseFrame=function()return f.pulseFrame==true end,HasRouteLights=function()return f.routeLights==true end,
  HasHarborBadge=function()return f.harborBadge==true end,HasSprintRibbon=function()return f.sprintRibbon==true end}
 function Entitlements.HasDoubleXP()return f.DoubleXP==true end
 function Entitlements.CanSpendTimedXP()return not f.DoubleXP and not f.xpPending end
 function Entitlements.HasAuraCollection()return f.AuraCollection or f.cityglow end
 function Entitlements.CanBuyAuraCollection()
  return Catalog.Get('AuraCollection').id>0 and not Entitlements.HasAuraCollection() and not f.auraPending
 end
 function Entitlements.HasPremiumBeam()return f.PremiumBeam end
 function Entitlements.HasLoadouts()return f.Loadouts end
 function Entitlements.HasFinishers()return f.Finishers end
 function Entitlements.CanBuyTravelPass(_,key)return not f[key] and not f.pendingTravel end
 function Entitlements.HasVoiceMastery()return f.VoiceMastery==true end
 function Entitlements.CanBuyVoiceMastery()return f.confirmed and not f.VoiceMastery end
 services.ReplicatedStorage={Shared={ShopCatalog=Catalog,BoostLedger=Ledger,Config=Config}}
 local game={GetService=function(_,name)return services[name]end}
 local script={Parent={Entitlements=Entitlements}}
 local require=function(module)return module end
 local os={time=function()return f.now end,clock=function()return f.clock end}
 local Enum={ProductPurchaseDecision={NotProcessedYet='pending',PurchaseGranted='granted'}}
 local task={wait=function(seconds)f.now+=seconds;f.clock+=seconds end,spawn=function(fn,...)fn(...)end}
 local Commerce=(function()
"""
tests=r"""
 end)()
 Commerce.Start(function()return f.eligible end,function(_,message,_,urgent)f.notices+=1;f.lastMessage=message;f.urgent=urgent end)
 f.commerce=Commerce
 f.closedPass=function(id)Entitlements.OnDoubleXPPromptClosed(player,id)end
 f.deliver=function(id,product)return market.ProcessReceipt({PlayerId=7,ProductId=product or 101,PurchaseId=id})end
 f.load=function()f.clock+=20;Commerce.Load(player)end
 return f
end
local n=0;local function check(ok,msg)assert(ok,msg);n+=1 end
local f=fixture()
f.studio=true;check(f.deliver('r')=='pending' and f.raw==nil and f.calls==0,'Studio wrote purchase ledger')
f.studio=false;f.live=nil;check(f.deliver('r')=='pending' and f.calls==0,'Offline receipt consumed')
f.live=f.player;f.eligible=false;check(f.deliver('r')=='pending' and f.calls==0,'Ineligible receipt consumed')
f.eligible=true;f.fail=true
check(f.deliver('r')=='pending' and f.raw==nil,'Precommit failure acknowledged')
check(f.calls==3 and f.notices==0 and not f.commerce.Status(f.player).ready,'Precommit retries exposed success')
f=fixture();f.lost=1
check(f.deliver('r1')=='granted' and f.raw.ends.xp==1900 and f.raw.inventory.xp==0,'Single lost response extended activation')
check(f.commerce.Multiplier(f.player,'xp')==2 and f.commerce.Status(f.player).ready,'Confirmed receipt did not activate immediately')
check(f.calls==2 and f.raw.receipts.r1,'Lost response did not retry same receipt')
f.now=150;check(f.deliver('r1')=='granted' and f.raw.ends.xp==1900,'Duplicate receipt extended timer')
check(f.deliver('r2')=='granted' and f.raw.ends.xp==3700 and f.raw.inventory.xp==0,'Distinct receipt did not stack time once')
check(f.deliver('c1',102)=='granted' and f.raw.ends.coins==1950 and f.raw.ends.xp==3700,'Types changed each other')
f.now=1950;check(f.commerce.Multiplier(f.player,'coins')==1 and f.commerce.Multiplier(f.player,'xp')==2,'Independent expiry boundary failed')
f.now=3700;check(f.commerce.Multiplier(f.player,'xp')==1,'Expired boost still pays')
check(f.deliver('r1')=='granted' and f.raw.ends.xp==3700,'Expired replay restarted timer')
local oldExpiry=f.raw.ends.xp
f=fixture(f.raw);f.now=9000;f.load()
check(f.commerce.Multiplier(f.player,'xp')==1 and f.raw.ends.xp==oldExpiry,'Rejoin paused offline expiry')
check(f.deliver('r2')=='granted' and f.raw.ends.xp==oldExpiry,'Rejoin replay restarted timer')
check(f.deliver('r3')=='granted' and f.raw.ends.xp==10800,'New receipt after expiry did not start now')
-- Persistent ambiguity: durable effect exists but no local entitlement is inferred.
f=fixture(Ledger.GrantActive(nil,'old','xp',100));f.load();f.lost=3
check(f.deliver('ambiguous')=='pending' and f.raw.ends.xp==3700,'All-lost outcome was acknowledged or duplicated')
check(not f.commerce.Status(f.player).ready and f.commerce.Multiplier(f.player,'xp')==1,'Ambiguous failure retained an unconfirmed cache')
f.now=200;check(f.deliver('ambiguous')=='granted' and f.raw.ends.xp==3700,'Later confirmation extended committed time')
check(f.commerce.Multiplier(f.player,'xp')==2,'Later confirmation failed to restore durable entitlement')
f=fixture();f.lost=3;check(f.deliver('expired')=='pending','All-lost first receipt acknowledged')
f.now=2500;check(f.deliver('expired')=='granted' and f.raw.ends.xp==1900 and f.commerce.Multiplier(f.player,'xp')==1,'Delayed confirmation gifted fresh time')
-- Offline delivery defers until eligible; starts at first durable processing, not purchase UI.
f=fixture();f.live=nil;check(f.deliver('late')=='pending' and f.raw==nil,'Offline purchase started timer')
f.now=10000;f.live=f.player;check(f.deliver('late')=='granted' and f.raw.ends.xp==11800,'Delayed first delivery used stale purchase time')
-- Simulate a conflicting writer between callback evaluations.
f=fixture();f.conflict=function(raw)return Ledger.GrantActive(raw,'other','xp',100)end
check(f.deliver('self')=='granted' and f.raw.ends.xp==3700 and f.raw.receipts.other and f.raw.receipts.self,'Conflict lost a distinct receipt')
f=fixture();f.conflict=function(raw)return Ledger.GrantActive(raw,'same','xp',100)end
check(f.deliver('same')=='granted' and f.raw.ends.xp==1900,'Concurrent duplicate extended timer')
-- Leaving after durable commit must not repopulate the departed player's cache.
f=fixture();f.leave=true
check(f.deliver('leave')=='granted' and f.raw.ends.xp==1900,'Committed departure receipt was discarded')
check(not f.commerce.Status(f.player).ready and f.notices==0,'Departed player cache or notice recreated')
-- Existing unspent tokens and old receipts are preserved, not automatically consumed.
local legacy=Ledger.Grant(nil,'legacy','xp');legacy=Ledger.Grant(legacy,'legacy2','xp')
f=fixture(legacy);f.load()
check(f.deliver('legacy')=='granted' and f.raw.inventory.xp==2 and f.raw.ends.xp==0,'Historical receipt gifted automatic time')
check(f.deliver('new')=='granted' and f.raw.inventory.xp==2 and f.raw.ends.xp==1900,'New purchase consumed legacy inventory')
f.commerce.Activate(f.player,'xp')
check(f.raw.inventory.xp==1 and f.raw.ends.xp==3700,'Legacy manual activation missing')
check(not string.find(f.lastMessage,'offline',1,true),'Activation notice still mentions offline timer')
f.commerce.Activate(f.player,'xp');check(f.raw.inventory.xp==1 and f.raw.ends.xp==3700,'Activation throttle failed')
f.commerce.Activate(f.player,'invalid');check(f.raw.ends.xp==3700,'Invalid manual type changed timer')
do
 local edge=fixture({inventory={coins=1},receipts={prior=true}})
 edge.load()
 edge.conflict=function(raw)
  local other=Ledger.Normalize(raw);other.ends.coins=Ledger.MaxExpiry
  return other
 end
 edge.commerce.Activate(edge.player,'coins')
 check(edge.urgent and edge.raw.inventory.coins==1 and edge.raw.ends.coins==Ledger.MaxExpiry,
  'Conflicting activation spent a token at capacity')
 check(edge.raw.receipts.prior and next(edge.raw.operations)==nil,'Failed activation altered receipt or operation history')
end
check(f.deliver('legacy2')=='granted' and f.raw.inventory.xp==1 and f.raw.ends.xp==3700,'Old receipt restored consumed inventory')
-- Unreadable or unfamiliar data is left in place. Neither receipt path nor
-- Load may rebuild it, even if a previously healthy cache is available.
do
 local valid=Ledger.GrantActive(nil,'prior','xp',100)
 local denied=fixture(valid);denied.load();denied.commerce.Activate(denied.player,'coins')
 check(denied.urgent and denied.commerce.Multiplier(denied.player,'xp')==2 and denied.raw.ends.xp==1900,
  'Clean refusal interrupted an existing paid timer')
 for _,bad in ipairs({false,'unknown',{}, {receipts={prior=1}}, {version=2,receipts={prior=true}},
                      {ends={xp=2000},operations={old='unsupported'}}}) do
  local q=fixture(valid);q.load();q.raw=bad;q.load()
  check(q.raw==bad and q.calls==2 and q.urgent and not q.commerce.Status(q.player).ready,
   'Incompatible refresh replaced data or left checkout ready')
  check(q.commerce.Multiplier(q.player,'xp')==1 and not q.commerce.Busy(q.player),'Invalid read retained a grant or lock')
  check(q.deliver('prior')=='pending' and q.deliver('fresh',102)=='pending' and q.raw==bad,'Quarantined receipt acknowledged')
  q.xpPending=true
  check(q.deliver('saved')=='pending' and q.raw==bad,'Quarantined token granted')
  q.commerce.Prompt(q.player,'Coins');check(q.prompts==0,'Quarantine opened a checkout')
  q.raw=valid;q.xpPending=false
  check(q.deliver('prior')=='granted' and q.raw.ends.xp==1900,'Repair replayed prior receipt')
  check(q.deliver('fresh',102)=='granted' and q.deliver('fresh',102)=='granted' and q.raw.ends.coins==1900,
   'Repair lost or duplicated deferred receipt')
 end
 local q=fixture(valid);q.load();q.fail=true;q.load()
 check(q.raw.ends.xp==1900 and not q.commerce.Status(q.player).ready and q.commerce.Multiplier(q.player,'xp')==1,
  'Failed refresh kept granting from stale cache')
 local future={inventory={xp=1},receipts={prior=true},version=2}
 q=fixture(valid);q.load();q.conflict=function()return future end
 check(q.deliver('new')=='pending' and q.raw==future and not future.receipts.new and not q.commerce.Status(q.player).ready,
  'Later incompatible transform lost a race')
 for _,pending in ipairs({false,true}) do
  q=fixture(Ledger.Grant(nil,'prior','xp'));q.load()
  q.conflict=function()q.xpPending=pending;return future end
  q.commerce.Activate(q.player,'xp')
  check(q.calls==2 and q.raw==future and future.inventory.xp==1 and not future.operations and q.urgent
   and not q.commerce.Status(q.player).ready,'Activation spent or retried against incompatible history')
 end
 for _,reply in ipairs({function()return nil end,function()return false end,function()return 'invalid' end,
                        function()return valid end,function()return {receipts={fresh=true}} end}) do
  q=fixture(valid);q.load();q.reply=reply
  check(q.deliver('fresh')=='pending' and q.raw.ends.xp==3700 and not q.commerce.Status(q.player).ready,
   'Unconfirmed returned ledger acknowledged')
  q.reply=nil
  check(q.deliver('fresh')=='granted' and q.raw.ends.xp==3700,'Ambiguous response replay extended timer')
 end
end
-- Fail-closed malformed/unknown receipt and configured-product ambiguity.
f=fixture();check(f.deliver(nil)=='pending' and f.raw==nil,'Missing purchase ID acknowledged')
check(f.deliver('')=='pending' and f.raw==nil,'Empty purchase ID acknowledged')
check(f.deliver('unknown',999)=='pending' and f.raw==nil,'Unknown product acknowledged')
Catalog.Get('Coins').id=101;check(f.deliver('ambiguousProduct')=='pending' and f.raw==nil,'Duplicate product IDs acknowledged');Catalog.Get('Coins').id=102
local full=Ledger.Normalize(nil);for i=1,Ledger.ReceiptLimit do full.receipts[tostring(i)]=true end
f=fixture(full);check(f.deliver('new')=='pending' and not f.raw.receipts.new,'Receipt capacity exceeded')
check(f.deliver('1')=='granted' and f.raw.ends.xp==0,'Old receipt forgotten at capacity')
f=fixture({ends={xp=Ledger.MaxExpiry}});check(f.deliver('overflow')=='pending' and not (f.raw.receipts and f.raw.receipts.overflow),'Expiry cap overflow acknowledged')
f.load();f.commerce.Prompt(f.player,'XP');check(f.prompts==0 and f.urgent==true,'Unfulfillable duration prompted purchase')
f=fixture({inventory={xp=1000000}});f.load();f.commerce.Prompt(f.player,'XP')
check(f.prompts==1,'Legacy inventory capacity blocked automatic purchase')
f.commerce.Prompt(f.player,'Spectrum');check(f.prompts==1 and f.urgent==true,'Unconfigured pass prompted')
for _,entry in ipairs({{'CityGlow','cityglow',105,59},{'SignalDeck','signalDeck',106,69},{'CityCrest','cityCrest',107,49},{'PulseFrame','pulseFrame',108,49},{'RouteLights','routeLights',109,39},{'HarborBadge','harborBadge',110,49},{'SprintRibbon','sprintRibbon',111,69}})do
 local key,field,id,price=table.unpack(entry)
 local item=Catalog.Get(key)
 f=fixture()
 check(item.kind=='pass' and item.id==0 and item.suggestedPrice==price,'Cosmetic catalog metadata changed')
 f.commerce.Prompt(f.player,key)
 check(f.prompts==0 and f.urgent==true,'Unconfigured cosmetic prompted')
 item.id=id
 f.commerce.Prompt(f.player,key)
 check(f.prompts==0 and f.calls==0,'Retired pass reached checkout')
 f.clock+=4;f[field]=true
 f.commerce.Prompt(f.player,key)
 check(f.prompts==0,'Confirmed cosmetic ownership prompted duplicate purchase')
 check(f.deliver('cosmetic',id)=='pending' and f.calls==0,'Cosmetic passed through boost receipt ledger')
 item.id=0
end

for key,id in pairs({Spectrum=921,Movement=922,Encore=923,Afterimage=924,PremiumBeam=925,Loadouts=926,Finishers=927,AuraCollection=928,DoubleSpeed=929,EchoBoard=930}) do
 local f=fixture()
 local item=Catalog.Get(key)
 if key=='Movement' then f.config.MovementPassId=id else item.id=id end
 if key=='DoubleSpeed' or key=='EchoBoard' then
  f.pendingTravel=true;f.commerce.Prompt(f.player,key)
  check(f.prompts==0 and not f.commerce.Status(f.player)['canBuy'..key],'Pending travel pass prompted')
  f.pendingTravel=false;f.clock+=4
  check(f.commerce.Status(f.player)['canBuy'..key],'Travel pass blocked after check')
 end
 f.commerce.Prompt(f.player,key)
 check(f.prompts==1 and f.passId==id,'Active pass prompt failed')
 f.clock+=4;f[key]=true
 f.commerce.Prompt(f.player,key)
 check(f.prompts==1,'Owned active pass prompted twice')
 item.id=0
end

for _,key in ipairs({'DoubleXP','PremiumBeam','AuraCollection','Loadouts','Finishers','DoubleSpeed','EchoBoard','VoiceMastery'})do
 local f=fixture();f.load()
 f.commerce.Prompt(f.player,key)
 check(f.prompts==0 and f.urgent,'Unconfigured pass reached checkout')
 local item=Catalog.Get(key)
 f.studio=true;item.id=932;f.commerce.Prompt(f.player,key)
 check(f.prompts==0,'Studio opened a pass checkout')
 item.id=0
end
do
 local aura=Catalog.Get('AuraCollection')
 aura.id=932
 local f=fixture()
 f.cityglow=true;f.commerce.Prompt(f.player,'AuraCollection')
 check(f.prompts==0,'City Glow owner prompted again')
 f.cityglow=false;f.auraPending=true;f.clock+=4;f.commerce.Prompt(f.player,'AuraCollection')
 check(f.prompts==0 and not f.commerce.Status(f.player).canBuyAuraCollection,'Unconfirmed aura ownership allowed checkout')
 f.auraPending=false;f.clock+=4;f.commerce.Prompt(f.player,'AuraCollection')
 check(f.prompts==1 and f.commerce.Status(f.player).canBuyAuraCollection,'Confirmed aura non-owner blocked')
 aura.id=0
end
do
 local pass=Catalog.Get('DoubleXP')
 pass.id=931
 local f=fixture(Ledger.Grant(nil,'saved','xp'))
 f.commerce.Prompt(f.player,'DoubleXP')
 check(f.prompts==0,'Pass prompted before ledger loaded')
 f.load()
 local function prompt(key)f.clock+=4;f.commerce.Prompt(f.player,key)end
 prompt('DoubleXP')
 check(f.prompts==0 and not f.commerce.Status(f.player).canBuyDoubleXP,'Existing inventory stranded')
 f.xpPending=true
 prompt('XP');f.commerce.Activate(f.player,'xp')
 check(f.prompts==0 and f.raw.inventory.xp==1,'Unconfirmed ownership permitted XP spending')
 f.xpPending=false
 f.commerce.Activate(f.player,'xp')
 check(f.raw.inventory.xp==0 and f.raw.ends.xp==1900,'XP token not usable by non-owner')
 prompt('DoubleXP')
 check(f.prompts==0 and not f.commerce.Status(f.player).canBuyDoubleXP,'Active XP time stranded')
 f.now=1900
 check(f.commerce.Status(f.player).canBuyDoubleXP,'Expired timer still blocks XP')
 prompt('DoubleXP')
 check(f.prompts==1 and f.passId==931,'Expired timer blocked XP checkout')
 f.DoubleXP=true
 f.closedPass(931)
 prompt('XP');prompt('DoubleXP')
 check(f.prompts==1,'Permanent XP owner prompted again')
 local status=f.commerce.Status(f.player)
 check(status.xpMultiplier==2 and status.permanentXP and not status.canSpendTimedXP and not status.canBuyDoubleXP,
  'Incorrect permanent XP status')
 check(f.deliver('overlap')=='granted' and f.raw.inventory.xp==1 and f.raw.ends.xp==1900,
  'Permanent XP consumed an arriving receipt')
 check(f.deliver('overlap')=='granted' and f.raw.inventory.xp==1,'Crossover receipt duplicated')
 f.clock+=4;f.commerce.Activate(f.player,'xp')
 check(f.raw.inventory.xp==1 and f.raw.ends.xp==1900,'Permanent owner consumed a saved boost')
 prompt('Coins')
 check(f.prompts==2,'XP ownership blocked unrelated coins')
 f=fixture();f.xpPending=true
 check(f.deliver('early')=='granted' and f.raw.inventory.xp==1 and f.raw.ends.xp==0,'Unknown ownership started an XP timer')
 check(f.deliver('coin',102)=='granted' and f.raw.ends.coins==1900,'Unknown XP ownership blocked coins')
 f.xpPending=false
 check(f.deliver('early')=='granted' and f.raw.inventory.xp==1 and f.raw.ends.xp==0,'Replayed saved token started a timer')
 f.commerce.Activate(f.player,'xp')
 check(f.raw.inventory.xp==0 and f.raw.ends.xp==1900,'Saved XP unavailable after a negative lookup')
 f.xpPending=true
 check(f.deliver('early')=='granted' and f.raw.inventory.xp==0 and f.raw.ends.xp==1900,'Replay restored used token during lookup')
 f=fixture()
 f.conflict=function(raw)f.DoubleXP=true;return raw end
 check(f.deliver('mid-write')=='granted' and f.raw.inventory.xp==1 and f.raw.ends.xp==0,'Ownership not sampled on transform retry')
 f=fixture();f.xpPending=true
 f.conflict=function(raw)f.xpPending=false;return raw end
 check(f.deliver('confirmed')=='granted' and f.raw.inventory.xp==0 and f.raw.ends.xp==1900,'Resolved ownership not sampled on transform retry')
 f.xpPending=true
 check(f.deliver('confirmed')=='granted' and f.raw.inventory.xp==0 and f.raw.ends.xp==1900,'Active receipt reissued as a token')
 pass.id=0
end
do
 local pass=Catalog.Get('DoubleXP')
 pass.id=931
 local f=fixture({receipts={old=true}});f.load()
 local function prompt(key)f.clock+=5;f.commerce.Prompt(f.player,key)end
 prompt('XP');prompt('DoubleXP');prompt('XP')
 check(f.prompts==1 and not f.commerce.Status(f.player).canBuyDoubleXP,'Pending timed prompt allowed a conflicting purchase')
 f.closedProduct(7,102,false);f.closedProduct(7,101,true)
 check(f.deliver('old')=='granted' and f.raw.ends.xp==0,'Positive prompt granted XP without receipt')
 prompt('DoubleXP')
 check(f.prompts==1,'Unrelated closure, positive hint or replay released checkout')
 f.lost=1
 check(f.deliver('new')=='granted' and f.raw.ends.xp==1900,'Pending timed checkout failed to activate once')
 f.now=1900;prompt('XP')
 check(f.prompts==2,'New durable receipt did not release checkout')
 f.closedProduct(7,101,false);prompt('DoubleXP')
 check(f.prompts==3,'Timed cancellation did not release checkout')
 f.closedPass(932);prompt('XP')
 check(f.prompts==3,'Pending permanent prompt allowed a conflicting purchase')
 f.closedPass(931);prompt('XP')
 check(f.prompts==4,'Pass cancellation did not release checkout')
 f.closedProduct(7,101,false);f.promptError=true;prompt('XP');prompt('DoubleXP')
 check(f.prompts==5,'Failed product prompt stranded checkout')
 check(f.deliver('delayed')=='granted' and f.raw.ends.xp==1900 and f.raw.inventory.xp==1,'Delayed receipt wasted during pass checkout')
 f.xpPending=true;f.closedPass(931);prompt('XP')
 check(f.prompts==5,'Unverified permanent prompt allowed a timed checkout')
 f.xpPending=false
 f.conflict=function(raw)f.DoubleXP=true;return raw end
 f.commerce.Activate(f.player,'xp')
 check(f.raw.inventory.xp==1 and f.raw.ends.xp==1900,'Activation transform ignored a newly confirmed pass')
 pass.id=0
end
do
 local f=fixture();f.load()
 Catalog.SalesEnabled=false
 f.commerce.Prompt(f.player,'XP')
 check(f.prompts==0 and f.urgent,'Global sales pause allowed checkout')
 check(f.deliver('paused')=='granted' and f.raw.ends.xp==1900,'Global pause discarded a paid receipt')
 Catalog.SalesEnabled=true;Catalog.Get('XP').saleDisabled=true;f.clock+=4
 f.commerce.Prompt(f.player,'XP')
 check(f.prompts==0 and f.deliver('paused2')=='granted' and f.raw.ends.xp==3700,'Disabled row checked out or discarded paid value')
 f.clock+=4;f.commerce.Prompt(f.player,'Coins')
 check(f.prompts==1,'Disabled row halted unrelated sales')
 Catalog.Get('XP').saleDisabled=nil
end
do
 local f=fixture()
 local item=Catalog.Get('VoiceMastery')
 item.id=932
 f.confirmed=true
 f.commerce.Prompt(f.player,item.key)
 check(f.prompts==0 and not f.commerce.Status(f.player).voiceMasteryPass,'ID alone enabled Voice Mastery checkout')
 item.saleDisabled=false -- synthetic future-sale test only
 f.confirmed=false
 f.clock+=4;f.commerce.Prompt(f.player,item.key)
 check(f.prompts==0,'Unresolved Voice Mastery prompted')
 f.confirmed=true;f.VoiceMastery=true;f.clock+=4;f.commerce.Prompt(f.player,item.key)
 check(f.prompts==0 and f.commerce.Status(f.player).voiceMasteryPass,'Owner prompted for Voice Mastery')
 f.VoiceMastery=false;f.clock+=4;f.commerce.Prompt(f.player,item.key)
 check(f.prompts==1 and f.passId==item.id,'Synthetic non-owner pass mapping failed')
 item.id=0;item.saleDisabled=true
end

-- Fail closed on duplicate pass IDs without mixing the product namespace.
do
 local f=fixture()
 local spectrum,encore,afterimage=Catalog.Get('Spectrum'),Catalog.Get('Encore'),Catalog.Get('Afterimage')
 spectrum.id=901;f.config.MovementPassId=901;encore.id=902;afterimage.id=902
 for _,key in ipairs({'Spectrum','Movement','Encore','Afterimage'})do
  f.clock+=4;f.commerce.Prompt(f.player,key)
 end
 check(f.prompts==0,'Ambiguous game pass reached Roblox checkout')
 check(f.calls==0,'Checking ambiguous game passes contacted persistence')
 f.config.MovementPassId=0
 spectrum.id=101 -- Numeric ID has meaning within the pass or product namespace.
 f.clock+=4;f.commerce.Prompt(f.player,'Spectrum')
 check(f.prompts==1 and f.passId==101,'Product ID incorrectly blocked independent game pass')
 check(f.deliver('separate-kind',101)=='granted' and f.raw.ends.xp==1900,'Pass ID incorrectly blocked product receipt')
 spectrum.id=0;encore.id=0;afterimage.id=0
end
print('PASS '..n..' actual commerce assertions with simulated atomic retries/time; no native or live services')
"""
def run(code, expected=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',encoding='utf-8',delete=False) as f:
  path=Path(f.name);f.write(code)
 try:
  r=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True,encoding='utf-8');out=r.stdout+r.stderr
  if expected:
   assert r.returncode and expected in out,out
   print('PASS negative control:',expected)
  else:
   print(out,end='');assert r.returncode==0,out
 finally:path.unlink()
if __name__=='__main__':
 parser=argparse.ArgumentParser();parser.add_argument('--negative-controls',action='store_true');args=parser.parse_args()
 code=setup+source+tests;run(code)
 if args.negative_controls:
  run(code.replace('Ledger.GrantActive(raw,receipt.PurchaseId,item.boost,os.time())','Ledger.Grant(raw,receipt.PurchaseId,item.boost)'),'Single lost response extended activation')
  mutation="local original=Ledger.GrantActive;Ledger.GrantActive=function(raw,id,kind,now)local d=Ledger.Normalize(raw);if id then d.receipts[id]=nil end;return original(d,id,kind,now)end"
  run(code.replace('-- MUTATION_INSERT',mutation),'Single lost response extended activation')
  run(code.replace('if not ok then return Enum.ProductPurchaseDecision.NotProcessedYet end','if false then return Enum.ProductPurchaseDecision.NotProcessedYet end'),'Precommit failure acknowledged')
  run(code.replace('cache[player]=nil -- never grant','-- never grant'),'Ambiguous failure retained an unconfirmed cache')
  run(code.replace('success and confirmed(expected,result)','success and expected~=nil and result~=nil'),'Unconfirmed returned ledger acknowledged')
  run(code.replace('transact(player,Ledger.Normalize)','transact(player,function(raw)return Ledger.Normalize(raw) or Ledger.Normalize(nil) end)'),'Incompatible refresh replaced data or left checkout ready')
  run(code.replace('-- MUTATION_INSERT',"Ledger.Multiplier=function(d,kind,now)return d and d.ends and (d.ends[kind] or 0)>0 and 2 or 1 end"),'Independent expiry boundary failed')
  run(code.replace('local id=Catalog.SaleId(item,Config.MovementPassId)',
                   'local id=item.key=="Movement" and Config.MovementPassId or Catalog.SaleId(item,Config.MovementPassId); if id and id<=0 then id=nil end'),
      'Ambiguous game pass reached Roblox checkout')
  run(code.replace('Catalog.SaleId(item,Config.MovementPassId)','Catalog.OfferId(item,Config.MovementPassId)'),'Global sales pause allowed checkout')
  for key in ('Movement','Spectrum','Encore','Afterimage','PremiumBeam','Loadouts','Finishers'):
   run(code.replace('Entitlements.Has'+key+'(player)','false'),'Owned active pass prompted twice')
  run(code.replace('if key=="DoubleXP" and hasXPTime(cache[player]) then','if false then'),'Existing inventory stranded')
  route='item.boost=="xp" and not canSpendTimedXP(player)'
  run(code.replace(route,'false'),'Permanent XP consumed an arriving receipt')
  run(code.replace(route,'item.boost=="xp" and permanentXP(player)'),'Unknown ownership started an XP timer')
  run(code.replace(route,'snapshot').replace('local saved\n','local snapshot='+route+'\n  local saved\n'),'Ownership not sampled on transform retry')
  run(code.replace('not Entitlements.CanBuyAuraCollection(player)','Entitlements.HasAuraCollection(player)'),'Unconfirmed aura ownership allowed checkout')
  run(code.replace('not Entitlements.CanBuyVoiceMastery(player)','Entitlements.HasVoiceMastery(player)'),'Unresolved Voice Mastery prompted')
  run(code.replace('if kind=="xp" and not canSpendTimedXP(player) then','if false then'),'Unconfirmed ownership permitted XP spending')
  run(code.replace('if permanentXP(player) then changed(player','if false then changed(player').replace('if pendingXP[player] or locks[player.UserId] or not canSpendTimedXP(player) then','if f.xpPending then'),'Permanent XP owner prompted again')
  run(code.replace('if pendingXP[player] or locks[player.UserId]','if locks[player.UserId]'),'Pending timed prompt allowed a conflicting purchase')
  run(code.replace(' and not pending.receipts[receipt.PurchaseId]',''),'Unrelated closure, positive hint or replay released checkout')
  run(code.replace('  if kind=="xp" and not canSpendTimedXP(player) then','  if false then'),'Activation transform ignored a newly confirmed pass')
