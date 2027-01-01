local Mix=require("../src/StarterPlayer/StarterPlayerScripts/BeamAudioMix")
local settings=require("../src/ReplicatedStorage/Shared/AttackAudioConfig")
local created,destroyed,checks=0,0,0
local handles={}
local function check(ok,message) assert(ok,message);checks+=1 end
local function new()
 return Mix.new(settings,function()
  created+=1;local h={};table.insert(handles,h);return h
 end,function(h,position,volume,pitch) h.position=position;h.volume=volume;h.pitch=pitch end,
 function(h) check(not h.destroyed,"Double destruction");h.destroyed=true;destroyed+=1 end)
end
local mix=new()
check(mix:Pulse(1,0,10,true),"Local attack did not allocate")
mix:Step(.1,.1,false);local first=handles[1]
check(first.volume>0 and first.volume<=settings.TotalVolume*settings.LocalMultiplier,"Local gain cap")
check(first.pitch==1,"Supplied recording pitch changed")
mix:Pulse(1,.2,20,true);mix:Step(.2,.1,false)
check(created==1 and first.position==20,"Pulse restarted sound or lost position")
for i=2,settings.Limit do check(mix:Pulse(i,.2,i,false),"Concurrent sound rejected early") end
check(not mix:Pulse(99,.2,99,false) and created==settings.Limit,"Unbounded simultaneous sound count")
mix:Step(.35,.15,false)
local total=0;for _,h in ipairs(handles) do total+=h.volume end
check(total<=settings.TotalVolume,"Overlaps multiplied mix volume")
mix:Step(.36,.01,false,true)
check(first.volume==0,"Calibration heard attack SFX")
mix:Step(.37,.01,false,false)
local before=first.volume;mix:Step(.4,.05,true)
check(first.volume<before,"Local speaking did not duck effects")
mix:Stop(1,.4);mix:Stop(1,.45);mix:Step(.48,.08,true)
check(first.pitch==1 and first.volume<before,"Release did not soften or altered pitch")
check(not mix:Pulse(1,.49,30,true),"Late pulse revived stopped sound")
mix:Step(.57,.09,true)
check(first.destroyed and mix.count==settings.Limit-1,"Release failed cleanup")
mix:Step(2,.1,false)
check(mix.count==0 and destroyed==created,"Missing end packet leaked sound")
check(mix:Pulse(2,3,0,false),"New attack after cleanup rejected")
mix:SetEnabled(false)
check(mix.count==0 and not mix:Pulse(3,3,0,false),"SFX mute retained/recreated sound")
mix:SetEnabled(true);check(mix:Pulse(3,4,0,false),"Reenable failed")
for i=1,24 do mix:Pulse(3,4+i*.2,0,false);mix:Step(4+i*.2,.2,false) end
check(mix.count==0,"Maximum lifetime did not bound continuous updates")
mix:Pulse(4,10,0,false);mix:Remove(4);mix:Remove(4)
check(mix.count==0,"Departure cleanup underflow")
mix:Pulse(5,11,0,false);mix:Clear();check(mix.count==0,"Respawn retained audio")
mix:Destroy();mix:Destroy();mix:SetEnabled(true)
check(not mix:Pulse(6,12,0,false),"Queued event recreated destroyed mixer")
local unavailable=Mix.new(settings,function()return nil end,function()error("Unexpected update")end,function()error("Unexpected destruction")end)
check(not unavailable:Pulse(1,0,0,true) and unavailable.count==0,"Unconfigured asset allocated an entry")
unavailable:Step(1,.1,true);unavailable:Destroy()
-- Early interruption must not complete a fade-in during release. The old
-- ramp nearly tripled a short attack after a confirmed stop.
local early=new()
early:Pulse(1,0,1,true,10,0,1);early:Step(.02,.02,false)
local entry=early.entries[1];local quiet=entry.sound.volume
early:Stop(1,.02,1);early:Step(.06,.04,false)
check(entry.sound.volume<quiet,"Canceled attack got louder during release")
early:Destroy()
local crowd=new()
for i,d in {0,8,36,68} do crowd:Pulse(i,0,d,i==1,10,d,1) end
crowd:Step(.18,.18,false)
local localBeam=crowd.entries[1].sound
local remote=crowd.entries[2].sound
local medium=crowd.entries[3].sound
local far=crowd.entries[4].sound
check(localBeam.volume>remote.volume and remote.volume>medium.volume and medium.volume>far.volume,
 "Distant beams masked the player's own cast")
check(localBeam.volume+remote.volume+medium.volume+far.volume<=settings.TotalVolume,"Weighted cast mix exceeded cap")
local previous=localBeam.volume
for i=2,4 do crowd:Remove(i) end
crowd:Step(.19,.01,false)
check(localBeam.volume>previous and localBeam.volume<previous*1.25,"Remaining voice surged after crowd exit")
crowd:Step(.21,.02,true)
check(localBeam.volume<=settings.LowVolume*settings.LocalMultiplier*crowd.duck+.000001,"Crowd recovery masked voice")
crowd:Step(.23,.02,true,true)
check(localBeam.volume==0,"Crowd smoothing leaked during calibration")
crowd:Destroy()
print("PASS "..checks.." attack audio mix checks; synthetic handles, no listening evidence")
