local Beams=require("../src/StarterPlayer/StarterPlayerScripts/SustainedBeams")
local created,destroyed=0,0
local beams=Beams.new(function()
 created+=1;return {}
end,function(visual,aim)
 visual.aim=aim
end,function(visual)
 assert(not visual.destroyed,"Double destruction")
 visual.destroyed=true;destroyed+=1
end)
assert(beams:Update(1,0,"first"))
local first=beams.entries[1].visual
for i=1,20 do assert(beams:Update(1,i*.2,i)) end
assert(created==1 and beams.count==1 and first.aim==20,"Repeated ticks allocated new effects")
beams:Expire(4.49)
assert(not first.destroyed,"Beam expired before its refreshed deadline")
beams:Expire(4.5)
assert(first.destroyed and beams.count==0,"Missing updates left a stale beam")
for i=1,Beams.Limit do assert(beams:Update(i,5,i)) end
assert(not beams:Update(99,5,"overflow") and beams.count==Beams.Limit,"Visual cap exceeded")
beams:Remove(1);beams:Remove(1)
assert(beams:Update(99,5.1,"replacement") and beams.count==Beams.Limit,"Explicit end did not free a slot")
assert(beams:Update(100,5.6,"after expiry") and beams.count==1,"Expired entries blocked new attackers")
beams:Clear()
assert(beams.count==0 and next(beams.entries)==nil and created==destroyed,"Cleanup leaked effects")
assert(beams:Update(101,6,"after clear"),"Clear unexpectedly disabled reusable manager")
beams:Destroy()
local countAtDestroy=created
beams:Destroy();beams:Clear();beams:Remove(101);beams:Expire(7)
assert(not beams:Update(102,7,"late callback"),"Late callback recreated destroyed manager")
assert(created==countAtDestroy and destroyed==created and beams.count==0,"Teardown leaked or recreated beam visuals")
local removed={}
local owner=1001
local crowded=Beams.new(function()return {} end,function(visual,key)visual.key=key end,function(visual)
 assert(not removed[visual.key],"Priority admission destroyed a rig twice")
 removed[visual.key]=true
end,owner)
for id=1,Beams.Limit do assert(crowded:Update(id,id*.005,id)) end
assert(not crowded:Update(99,.14,99),"A new remote beam displaced an existing visual")
assert(crowded:Update(owner,.14,owner),"Local beam was dropped at full visual capacity")
assert(removed[1] and crowded.count==Beams.Limit,"Local beam did not replace the least recently refreshed remote")
assert(crowded:Update(2,.17,2),"An existing remote beam could not refresh at capacity")
local testKey="test:"..owner
assert(crowded:Update(testKey,.18,testKey),"Local test beam was dropped at full visual capacity")
assert(crowded.entries[owner] and crowded.entries[testKey] and removed[3] and not removed[2],
 "Test beam displaced the local beam or a more recently updated remote")
assert(not crowded:Update("test:2001",.19,"test:2001"),"Another player's test beam gained local priority")
assert(crowded.count==Beams.Limit,"Priority admission exceeded the global beam limit")
crowded:Destroy()
assert(crowded.count==0 and removed[owner] and removed[testKey],"Priority entries survived manager cleanup")
print("PASS sustained beam reuse, capacity, stop, timeout and terminal teardown checks (mock visuals)")
local guard=Beams.new(function()return {}end,function()end,function()end,7)
for _,invalid in {0,-1,0/0,math.huge,1.2,"1",true,{},2^31+1} do
 assert(not guard:Admit(7,invalid,false,0) and not guard.casts[7],"Invalid sequence consumed")
end
assert(guard:Admit(7,1,false,1) and guard:Update(7,1))
guard:Expire(1.5)
assert(not guard.entries[7] and guard:Admit(7,1,false,5.4) and guard:Update(7,5.4))
assert(guard.entries[7].expires==5.5 and not guard:Admit(7,1,false,5.5),"Stalled pulse extended original deadline")
guard:Expire(5.5)
assert(not guard.entries[7] and guard:Admit(7,2,false,10) and guard:Admit("test:7",1,false,10))
assert(guard:Admit(8,1,false,10))
guard:Clear()
assert(not guard:Admit(7,2,false,10.1) and not guard:Admit("test:7",1,false,10.1),"Previous life replayed")
assert(guard:Admit(8,1,false,10.1) and guard:Admit(7,3,false,10.1),"Valid observer or fresh cast suppressed")
guard:Destroy()
assert(not next(guard.casts) and not guard:Admit(7,4,false,10.2),"Terminal cleanup retained history")
print("PASS sequence and respawn guards, original deadline and terminal teardown")
