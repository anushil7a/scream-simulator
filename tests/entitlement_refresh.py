"""Actual entitlement module with coroutine ownership mocks; no Roblox calls."""
from pathlib import Path
import argparse,subprocess,tempfile
R=Path(__file__).resolve().parents[1];p=argparse.ArgumentParser();p.add_argument('--baseline',action='store_true');p.add_argument('--negative-controls',action='store_true');args=p.parse_args()
path='src/ServerScriptService/Entitlements.luau'
s=subprocess.check_output(['git','show','670948d:'+path],cwd=R,text=True,encoding='utf-8') if args.baseline else (R/path).read_text(encoding='utf-8')
setup=r'''
local n=0;local function check(v,m)assert(v,m);n+=1 end
local function fixture(spectrumId,movementId,encoreId,afterimageId,cityGlowId,themeIds)
 local handlers={};local function event(name)return {Connect=function(_,fn)handlers[name]=fn end}end
 local f={calls={},studio=false};local ids={Spectrum=spectrumId,Encore=encoreId,Afterimage=afterimageId,CityGlow=cityGlowId}
 for key,id in pairs(themeIds or {})do ids[key]=id end
 local config={MovementPassId=movementId,InArena=function(pos)return pos=='arena'end}
 local catalog=require('../src/ReplicatedStorage/Shared/ShopCatalog')
 for _,item in ipairs(catalog.Items) do item.id=ids[item.key] or 0 end
 local services={Players={PlayerRemoving=event('remove')},RunService={IsStudio=function()return f.studio end}}
 services.MarketplaceService={PromptGamePassPurchaseFinished=event('purchase'),UserOwnsGamePassAsync=function(_,id,pass)
  table.insert(f.calls,{id,pass});local result=coroutine.yield();if result=='error'then error('mock ownership unavailable')end;return result
 end}
 local game={ReplicatedStorage={Shared={Config=config,ShopCatalog=catalog}},GetService=function(_,name)return services[name]end}
 local require=function(module)return module end;local task={spawn=function(fn,player)local co=coroutine.create(fn);f.spawned=co;assert(coroutine.resume(co,player));return co end}
 f.queue={}
 function task.delay(seconds,fn)
  assert(seconds>0 and seconds<=30)
  table.insert(f.queue,fn)
 end
 function f.runRetry()
  local co=coroutine.create(table.remove(f.queue,1))
  local ok,err=coroutine.resume(co);assert(ok,err);return co
 end
 local E=(function()
'''
checks=r'''
 end)();f.E=E;f.remove=handlers.remove;f.purchase=handlers.purchase
 function f.start(player)
  player.SetAttribute=player.SetAttribute or function(self,key,value) self[key]=value end
  player.GetAttribute=player.GetAttribute or function(self,key) return self[key] end
  local co=coroutine.create(E.Refresh);local ok,err=coroutine.resume(co,player);assert(ok,err);return co
 end
 function f.resume(co,value)local ok,err=coroutine.resume(co,value);assert(ok,err)end
 return f
end
-- First yielded pass: stale false and stale true cannot overwrite latest decision.
for _,latest in ipairs({true,false})do
 local f=fixture(11,22);local p={UserId=7,Parent={}}
 local old=f.start(p);local new=f.start(p);f.resume(new,latest);f.resume(new,latest)
 check(f.E.HasSpectrum(p)==latest and f.E.HasMovement(p)==latest,'Latest result missing')
 local calls=#f.calls;f.resume(old,not latest)
 check(f.E.HasSpectrum(p)==latest,'Stale first response overwrote spectrum')
 check(#f.calls==calls and coroutine.status(old)=='dead','Stale first response continued second API')
 check(f.E.HasMovement(p)==latest,'Stale first response changed movement')
end
-- Second yielded pass: same player, later refresh wins in both directions.
for _,latest in ipairs({true,false})do
 local f=fixture(11,22);local p={UserId=7,Parent={}}
 local old=f.start(p);f.resume(old,true)
 local new=f.start(p);f.resume(new,latest);f.resume(new,latest);f.resume(old,not latest)
 check(f.E.HasMovement(p)==latest,'Stale second response overwrote movement')
end
for _,stage in ipairs({1,2})do
 local f=fixture(11,22);local p={UserId=7,Parent={}};f.studio=true;f.E.SetStudioMovement(p,true)
 local old=f.start(p);if stage==2 then f.resume(old,true)end
 -- PlayerRemoving can fire while Parent is still present: identity must fence it.
 f.remove(p);local beforeQueued=#f.calls;local queued=f.start(p)
 check(#f.calls==beforeQueued and coroutine.status(queued)=='dead','Queued departure refresh began work')
 local replacement={UserId=7,Parent={}}
 local new=f.start(replacement);f.resume(new,true);f.resume(new,true);local calls=#f.calls
 f.resume(old,true)
 check(not f.E.HasSpectrum(p) and not f.E.HasMovement(p),'Departed cache repopulated')
 check(not f.E.HasStudioMovement(p),'Departure retained Studio override')
 check(f.E.HasSpectrum(replacement) and f.E.HasMovement(replacement),'Same-ID replacement affected')
 check(#f.calls==calls,'Departed first response continued API')
end
for _,pass in ipairs({11,22})do
 local f=fixture(11,22);local p={UserId=7,Parent={}}
 local join=f.start(p);local calls=#f.calls
 f.purchase(p,pass,false);f.purchase(p,999,true)
 check(#f.calls==calls and f.spawned==nil,'Cancelled/unrelated event queried ownership')
 check(not f.E.HasSpectrum(p) and not f.E.HasMovement(p),'Ignored event granted ownership')
 f.purchase(p,pass,true)
 check(f.spawned~=nil and #f.calls==calls+1,'Purchase callback did not refresh')
 f.resume(f.spawned,true);f.resume(f.spawned,true)
 check(f.E.HasSpectrum(p) and f.E.HasMovement(p),'Purchase refresh did not grant confirmed ownership')
 calls=#f.calls;f.resume(join,false)
 check(#f.calls==calls and f.E.HasSpectrum(p) and f.E.HasMovement(p),'Purchase callback failed to supersede join refresh')
 f.purchase(p,pass,false);f.purchase(p,999,true)
 check(#f.calls==calls and f.E.HasSpectrum(p) and f.E.HasMovement(p),'Ignored event changed confirmed ownership')
end
-- Clear previously confirmed paid caches even before Parent becomes nil.
do
 local f=fixture(11,22);local p={UserId=7,Parent={}}
 local co=f.start(p);f.resume(co,true);f.resume(co,true)
 check(f.E.HasMovement(p) and f.E.HasSpectrum(p),'Confirmed departure precondition missing')
 f.remove(p)
 check(p.Parent~=nil and not f.E.HasMovement(p),'Departure retained confirmed movement')
 check(not f.E.HasSpectrum(p),'Departure retained confirmed spectrum')
end
-- Successful prompt is only a refresh hint: no access pending, false or error.
for _,pass in ipairs({11,22})do
 for _,response in ipairs({false,'error'})do
  local f=fixture(11,22);local p={UserId=7,Parent={}}
  p.SetAttribute=function(self,key,value) self[key]=value end
  f.purchase(p,pass,true)
  check(f.spawned~=nil and not f.E.HasSpectrum(p) and not f.E.HasMovement(p),'Purchase event granted before ownership response')
  f.resume(f.spawned,response)
  check(not f.E.HasSpectrum(p) and not f.E.HasMovement(p),'Unconfirmed first response granted ownership')
  f.resume(f.spawned,response)
  check(not f.E.HasSpectrum(p) and not f.E.HasMovement(p),'False/error ownership granted fresh player')
 end
end
local f=fixture(11,22);local p={UserId=7,Parent={}}
local co=f.start(p);f.resume(co,true);f.resume(co,true)
co=f.start(p);f.resume(co,'error');f.resume(co,'error')
check(f.E.HasSpectrum(p) and f.E.HasMovement(p),'API errors cleared last-good values')
co=f.start(p);f.resume(co,false);f.resume(co,false)
check(not f.E.HasSpectrum(p) and not f.E.HasMovement(p),'Later legitimate revocation ignored')
local calls=#f.calls;p.Parent=nil;co=f.start(p)
check(#f.calls==calls and coroutine.status(co)=='dead','Detached player began ownership work')
f=fixture(0,0);p={UserId=7,Parent={}};co=f.start(p)
check(#f.calls==0 and coroutine.status(co)=='dead','Disabled IDs called API')
check(not f.E.HasSpectrum(p) and not f.E.HasMovement(p),'Disabled IDs granted access')
f.studio=true;check(f.E.SetStudioMovement(p,true) and f.E.HasMovement(p),'Studio override broken')
check(f.E.CanUseMovement(p,'arena') and f.E.CanUseMovement(p,'safe'),'Freerunner blocked an owned zone')
f.studio=false;check(not f.E.HasMovement(p),'Studio override leaked live')
check(p.EncorePass==false and p.AfterimagePass==false and p.CityGlowPass==false and p.SignalDeckPass==false and p.CityCrestPass==false and p.PulseFramePass==false and p.RouteLightsPass==false and p.HarborBadgePass==false and p.SprintRibbonPass==false,'Disabled cosmetic attributes must be false')
f.purchase(p,0,true);check(f.spawned==nil,'Disabled pass event queried ownership')
for _,pass in ipairs({33,44})do
 f=fixture(0,0,33,44);p={UserId=7,Parent={}}
 local join=f.start(p)
 check(f.calls[1][2]==33,'Disabled movement blocked Encore ownership')
 f.purchase(p,pass,true)
 check(not f.E.HasEncore(p) and not f.E.HasAfterimage(p),'Cosmetic purchase callback granted ownership')
 f.resume(f.spawned,true)
 check(p.EncorePass==true and f.calls[#f.calls][2]==44,'Confirmed Encore missing or Afterimage unchecked')
 f.resume(f.spawned,true)
 check(p.AfterimagePass==true and f.E.HasEncore(p) and f.E.HasAfterimage(p),'Confirmed cosmetics missing')
 local calls=#f.calls;f.resume(join,false)
 check(#f.calls==calls and p.EncorePass==true,'Stale Encore refresh changed cosmetics')
 local old=f.start(p);f.resume(old,true)
 co=f.start(p);f.resume(co,'error');f.resume(co,'error')
 check(f.E.HasEncore(p) and f.E.HasAfterimage(p),'Cosmetic API errors cleared last-good values')
 f.resume(old,false)
 check(p.AfterimagePass==true,'Stale Afterimage refresh changed cosmetics')
 co=f.start(p);f.resume(co,false);f.resume(co,false)
 check(p.EncorePass==false and p.AfterimagePass==false,'Cosmetic revocation failed to clear attributes')
 co=f.start(p);f.remove(p);f.resume(co,true)
 check(p.EncorePass==false and not f.E.HasEncore(p) and not f.E.HasAfterimage(p),'Departure let a pending cosmetic confirm')
end
f=fixture(0,0,0,0,55);p={UserId=7,Parent={}}
local old=f.start(p)
f.purchase(p,55,true)
check(f.spawned and f.calls[#f.calls][2]==55 and not f.E.HasCityGlow(p),'Glow checkout must recheck ownership without granting it')
f.resume(f.spawned,true);f.resume(old,false)
check(f.E.HasCityGlow(p),'Stale refresh cleared confirmed glow')
check(f.E.HasAuraCollection(p),'Existing City Glow owner lost aura access')
co=f.start(p);f.resume(co,false)
check(not f.E.HasCityGlow(p) and not f.E.HasAuraCollection(p),'Glow did not revoke after confirmed ownership loss')
for i,key in ipairs({'SignalDeck','CityCrest','PulseFrame','RouteLights','HarborBadge','SprintRibbon','PremiumBeam','DoubleXP','Loadouts','Finishers','AuraCollection','DoubleSpeed','EchoBoard','VoiceMastery'})do
 local id=55+i
 local f=fixture(0,0,0,0,0,{[key]=id})
 local p={UserId=7,Parent={}}
 local has=f.E['Has'..key]
 local travel=key=='DoubleSpeed' or key=='EchoBoard'
 if travel then check(not f.E.CanBuyTravelPass(p,key),'Travel checkout before ownership check') end
 local join=f.start(p)
 f.purchase(p,id,false)
 check(f.spawned==nil and not has(p),'Cancelled theme purchase queried ownership')
 f.purchase(p,id,true)
 check(f.spawned and f.calls[#f.calls][2]==id and not has(p),'Theme checkout must recheck ownership without granting it')
 f.resume(f.spawned,true);f.resume(join,false)
 check(has(p) and p[key..'Pass']==true,'Theme ownership missing after confirmed response')
 if travel then check(not f.E.CanBuyTravelPass(p,key),'Travel checkout for owner') end
 if key=='AuraCollection' then check(not f.E.HasCityGlow(p),'New aura ownership granted a retired pass') end
 local failed=f.start(p);f.resume(failed,'error')
 check(has(p),'Theme API error cleared confirmed ownership')
 local revoke=f.start(p);f.resume(revoke,false)
 check(not has(p) and p[key..'Pass']==false,'Theme did not revoke after confirmed ownership loss')
 if key=='VoiceMastery' then
  p.VoiceMasteryReady=true
  check(not has(p) and not f.E.CanBuyVoiceMastery(p),'Free unlock granted a paid cosmetic or enabled disabled checkout')
 end
 if travel then
  check(f.E.CanBuyTravelPass(p,key),'Travel checkout refused for confirmed non-owner')
  local retry=f.start(p)
  check(not f.E.CanBuyTravelPass(p,key),'Stale negative allowed travel checkout')
  f.resume(retry,'error')
  check(not f.E.CanBuyTravelPass(p,key),'Failed lookup allowed travel checkout')
 end
 local pending=f.start(p);f.remove(p);f.resume(pending,true)
 check(not has(p) and p[key..'Pass']==false,'Departure let a pending theme confirm')
end
do
 local f=fixture(0,0,0,0,0,{DoubleXP=81})
 local p={UserId=91,Parent={}}
 local join=f.start(p)
 check(not f.E.CanSpendTimedXP(p),'Allowed spend before permanent XP confirmation')
 f.resume(join,'error')
 check(not f.E.CanSpendTimedXP(p),'Ownership failure permitted a redundant purchase')
 check(#f.queue==1,'Transient purchase check had no bounded recovery')
 f.resume(f.runRetry(),false)
 check(f.E.CanSpendTimedXP(p),'Non-owner cannot use timed XP')
 local pending=f.start(p)
 check(not f.E.CanSpendTimedXP(p),'Pending refresh used an obsolete non-owner response')
 f.resume(pending,true)
 check(not f.E.CanSpendTimedXP(p) and f.E.HasDoubleXP(p),'Permanent XP owner can waste a boost')
 f.resume(f.start(p),false)
 local closed=0
 f.E.OnDoubleXPPromptClosed=function(player,id)
  assert(player==p and id==81)
  closed+=1
  check(f.E.CanSpendTimedXP(p)==(closed==1),'Prompt released before superseding old XP negative')
 end
 f.purchase(p,82,false);f.purchase(p,81,false);f.purchase(p,81,true)
 check(closed==2 and not f.E.CanSpendTimedXP(p),'Prompt callback mismatch or premature XP spending')
 f.resume(f.spawned,'error')
 check(not f.E.CanSpendTimedXP(p),'Purchase refresh failure reopened XP checkout')
 f.resume(f.runRetry(),true)
 check(f.E.HasDoubleXP(p) and not f.E.CanSpendTimedXP(p),'Confirmed pass reopened timed checkout')
end
do
 local f=fixture(0,0,0,0,0)
 local p={UserId=91,Parent={},GetAttribute=function()return nil end}
 check(f.E.CanSpendTimedXP(p),'Dormant permanent pass blocked a timed-only receipt before join refresh')
 f=fixture(0,0,0,0,0,{DoubleXP=81})
 check(not f.E.CanSpendTimedXP(p),'Configured permanent pass allowed an unchecked receipt')
 f.resume(f.start(p),nil)
 check(not f.E.CanSpendTimedXP(p),'Malformed ownership response authorized XP spending')
 f.resume(f.runRetry(),'error')
 check(not f.E.CanSpendTimedXP(p),'Exhausted retry authorized XP spending')
end
do
 local f=fixture(0,0,0,0,55,{AuraCollection=77})
 local p={UserId=91,Parent={}}
 local function buy()return f.E.CanBuyAuraCollection(p) end
 local join=f.start(p)
 check(not buy(),'Unchecked auras allowed checkout')
 f.resume(join,false)
 check(not buy(),'Unchecked replacement allowed checkout')
 f.resume(join,false)
 check(buy(),'Two confirmed negatives blocked aura checkout')
 local refresh=f.start(p)
 check(not buy(),'Old aura negatives reused during refresh')
 f.resume(refresh,'error');f.resume(refresh,false)
 check(not buy(),'Unchecked legacy glow allowed checkout')
 f.resume(f.runRetry(),true)
 check(not buy() and f.E.HasAuraCollection(p),'Recovered legacy ownership permitted duplicate sale')
 refresh=f.start(p);f.resume(refresh,false);f.resume(refresh,'error')
 check(not buy(),'Failed replacement lookup authorized checkout')
 f.resume(f.runRetry(),false)
 check(buy(),'Resolved replacement lookup did not recover')
 f.remove(p)
 check(not buy(),'Departed player retained checkout eligibility')
 f=fixture(0,0,0,0,0,{AuraCollection=77})
 f.resume(f.start(p),false)
 check(buy(),'Disabled legacy pass blocked replacement')
 f=fixture(55,0,0,0,55,{AuraCollection=77})
 f.resume(f.start(p),false)
 check(not buy(),'Ambiguous legacy ID allowed replacement checkout')
end
do
 -- The real catalog stays off sale. Toggle only this local catalog instance
 -- to check that a future offer still needs a current server-side negative.
 local f=fixture(0,0,0,0,0,{VoiceMastery=87})
 local p={UserId=99,Parent={}}
 local offer=require('../src/ReplicatedStorage/Shared/ShopCatalog').Get('VoiceMastery')
 local function buy()return f.E.CanBuyVoiceMastery(p) end
 f.resume(f.start(p),false)
 check(not buy(),'Ownership mapping overrode Voice Mastery sale pause')
 offer.saleDisabled=false
 check(buy() and not f.E.CanBuyTravelPass(p,'VoiceMastery'),'Voice Mastery offer routed as travel')
 offer.id=88
 check(not buy(),'Stale Voice Mastery ID enabled checkout')
 local retry=f.start(p)
 check(not buy(),'Unconfirmed Voice Mastery enabled checkout')
 f.resume(retry,'error')
 check(not buy(),'Failed Voice Mastery check enabled checkout')
 f.resume(f.runRetry(),true)
 check(not buy() and f.E.HasVoiceMastery(p),'Confirmed owner could purchase twice')
 offer.saleDisabled=true
end
-- Two kinds of pass-ID collision; an unrelated valid offer still refreshes.
do
 local f=fixture(11,11,22,22,55);local player={UserId=84,Parent={}}
 local co=f.start(player)
 check(#f.calls==1 and f.calls[1][2]==55,'Duplicate pass ID reached ownership API')
 f.resume(co,true)
 check(coroutine.status(co)=='dead' and f.E.HasCityGlow(player),'Unique pass failed alongside disabled conflicts')
 check(not f.E.HasSpectrum(player) and not f.E.HasMovement(player),'Duplicate Spectrum/Movement granted benefits')
 check(not f.E.HasEncore(player) and not f.E.HasAfterimage(player),'Duplicate cosmetics granted benefits')
 f.purchase(player,11,true);f.purchase(player,22,true)
 check(f.spawned==nil and #f.calls==1,'Ambiguous checkout result started ownership refresh')
end
-- A failed ownership request must recover without another purchase or rejoin.
do
 local f=fixture(11,22,33);local p={UserId=70,Parent={}}
 local first=f.start(p)
 f.resume(first,false);f.resume(first,true);f.resume(first,false)
 check(#f.queue==0,'Definitive ownership queued a retry')
 f.purchase(p,11,true)
 f.resume(f.spawned,'error');f.resume(f.spawned,true);f.resume(f.spawned,'error')
 check(not f.E.HasSpectrum(p) and f.E.HasMovement(p) and not f.E.HasEncore(p),'Purchase hint changed unconfirmed passes')
 check(#f.queue==1,'Transient purchase check had no bounded recovery')
 local retry=f.runRetry()
 check(#f.calls==7 and f.calls[7][2]==11,'Recovery retried a successful pass')
 f.resume(retry,true)
 check(f.E.HasSpectrum(p) and #f.calls==8 and f.calls[8][2]==33,'Recovery did not restore the failed pass only')
 f.resume(retry,true)
 check(f.E.HasEncore(p) and #f.queue==0 and coroutine.status(retry)=='dead','Cosmetic recovery failed')
end
do
 local f=fixture(0,0,33,44);local p={UserId=82,Parent={}}
 local first=f.start(p);f.resume(first,'error');f.resume(first,'error')
 local retry=f.runRetry();f.resume(retry,true);f.resume(retry,false)
 check(p.EncorePass==true and p.AfterimagePass==false,'Two failed cosmetics shared a callback')
 local nextCheck=f.start(p);f.resume(nextCheck,'error');f.resume(nextCheck,'error')
 local pending=f.runRetry();local count=#f.calls
 f.remove(p);f.resume(pending,false)
 check(p.EncorePass==true and #f.calls==count and coroutine.status(pending)=='dead','Departure did not fence a yielding retry')
end
for _,mode in {'depart','supersede','pending','exhaust','revoke'} do
 local f=fixture(0,22);local p={UserId=81,Parent={}}
 if mode=='revoke' then f.resume(f.start(p),true) end
 f.resume(f.start(p),'error')
 check(#f.queue==1,'Failed join missed retry')
 local before=#f.calls
 if mode=='depart' then f.remove(p) end
 if mode=='supersede' then f.resume(f.start(p),false) end
 local retry=f.runRetry()
 if mode=='pending' then f.resume(f.start(p),false);f.resume(retry,true)
 elseif mode=='exhaust' then f.resume(retry,'error')
 elseif mode=='revoke' then check(f.E.HasMovement(p),'Failure erased last good');f.resume(retry,false)
 else check(#f.calls==before+(mode=='supersede' and 1 or 0),'Obsolete retry queried ownership') end
 check(not f.E.HasMovement(p),'Retry overrode newer decision or granted on failure')
 check(#f.queue==0 and coroutine.status(retry)=='dead','Recovery looped')
end
print('PASS',n,'actual entitlement coroutine assertions; no live API, purchase or native replication')
'''
def run(source,error=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=R/'tests',encoding='utf-8',delete=False)as t:t.write(setup+source+checks);q=Path(t.name)
 try:r=subprocess.run(['luau',str(q)],capture_output=True,text=True)
 finally:q.unlink()
 out=r.stdout+r.stderr
 if error:assert r.returncode and error in out,out;print('PASS expected failure:',error)
 else:print(out,end='');assert r.returncode==0
if args.baseline:run(s,'Stale first response overwrote spectrum')
else:
 run(s)
 if args.negative_controls:
  guard='if not current() then return false end'
  assert s.count(guard)==1
  run(s.replace(guard,'-- omitted response fence'),'Stale first response overwrote spectrum')
  retry_guard='if not current() then return end'
  assert s.count(retry_guard)==2
  run(s.replace(retry_guard,'',1),'Obsolete retry queried ownership')
  at=s.rindex(retry_guard)
  run(s[:at]+s[at:].replace(retry_guard,'',1),'Departure did not fence a yielding retry')
  run(s.replace('if #failed>0 then','if false then'),'Transient purchase check had no bounded recovery')
  run(s.replace('if ok and type(result)=="boolean" then request.apply(result) end','request.apply(not ok or result==true)'),'Retry overrode newer decision or granted on failure')
  run(s.replace('identity.noCityGlow==true and ',''),'Unchecked legacy glow allowed checkout')
  run(s.replace(' and identity.noAuraCollection==true',''),'Unchecked replacement allowed checkout')
  lookup='Catalog.Pass(id,Config.MovementPassId)'
  assert s.count(lookup)==1
  run(s.replace('if purchased and pass then','if purchased and pass and pass.key~="CityGlow" then'),'Glow checkout must recheck ownership without granting it')
  run(s.replace('if purchased and pass then', 'if purchased and id>0 then'), 'Cancelled/unrelated event queried ownership')
  run(s.replace('local spectrumId=Catalog.OfferId(Catalog.Get("Spectrum"),Config.MovementPassId)',
                'local spectrumId=Catalog.Get("Spectrum").id>0 and Catalog.Get("Spectrum").id or nil'),'Duplicate pass ID reached ownership API')
  old='refreshIdentity[player]=nil;';assert s.count(old)==1;run(s.replace(old,''),'Departed cache repopulated')
  old='if not player.Parent or departed[player] then return false end';assert s.count(old)==1;run(s.replace(old,'if departed[player] then return false end'),'Detached player began ownership work')
  old='owned[player]=value';assert s.count(old)==1;run(s.replace(old,'if value then owned[player]=true end'),'Later legitimate revocation ignored')

  old='departed[player]=true;';assert s.count(old)==1;run(s.replace(old,''),'Queued departure refresh began work')

  old='if purchased and pass then';assert s.count(old)==1;run(s.replace(old,'if pass then'),'Cancelled/unrelated event queried ownership')
  old='owned[player]=nil;';assert s.count(old)==1;run(s.replace(old,''),'Departure retained confirmed movement')
  old='then task.spawn(Entitlements.Refresh,player)';assert s.count(old)==1
  run(s.replace(old,'then owned[player]=true;spectrum[player]=true;task.spawn(Entitlements.Refresh,player)'),'Purchase event granted before ownership response')
