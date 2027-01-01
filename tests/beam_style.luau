local Style=require("../src/ReplicatedStorage/Shared/BeamStyle")
for level=0,10 do
 local expected=level>=1 and level<=3
 local name=level==0 and "Automatic" or "QualityLevel"..level
 assert(Style.IsLowQuality(level)==expected,"Wrong numeric profile: "..name)
 assert(Style.IsLowQuality({Name=name,Value=level})==expected,"Wrong enum profile: "..name)
end
assert(not Style.IsLowQuality(nil),"Missing quality must use normal detail")
for _,value in {0/0,math.huge,-1,1.5,"2",false,{}, {Name="Automatic",Value=2},{Name="QualityLevel1",Value="1"}} do
 assert(not Style.IsLowQuality(value),"Invalid quality selected low detail")
end
local low=true
local connection=Style.WatchQuality(function(value) low=value end)
assert(not connection and low==false,"Headless settings must default to normal detail")
assert(Style.LaunchScale(-1,false)==.55,"Early launch scale")
assert(Style.LaunchScale(0,false)==.55,"Launch start")
assert(Style.LaunchScale(.06,false)>.55 and Style.LaunchScale(.06,false)<1,"Launch expansion")
assert(Style.LaunchScale(.12,false)==1 and Style.LaunchScale(100,false)==1,"Launch cap")
assert(Style.LaunchScale(0,true)==1,"Reduced launch")
assert(Style.Tier(1)==0 and Style.Tier(9)==0 and Style.Tier(10)==1 and Style.Tier(100)==10,"Tier boundaries")
assert(Style.Tier(0/0)==0 and Style.Tier(999)==10,"Tier clamping")
local previous=0
for level=1,100 do
 local s=Style.Detail(level,false,10)
 local parts=5+s.rings*(s.waveSegments or 10)+2*(s.forkSegments or 0)+s.strands*12+s.sparks
 assert(parts>=previous and parts<=77,"Detail budget");previous=parts
 local reduced=Style.Detail(level,true,10)
 assert(reduced.rings==0 and reduced.strands==0 and reduced.sparks==0,"Reduced detail")
 local distant=Style.Detail(level,false,111)
 assert(distant.rings==0 and distant.strands==0 and distant.sparks==0,"Far detail")
end
assert(Style.StyleForLevel(1).id=="starter" and Style.StyleForLevel(39).id=="starter","Starter tiers")
assert(Style.StyleForLevel(40).id=="firebeam" and Style.StyleForLevel(79).id=="firebeam","Fire tiers")
assert(Style.StyleForLevel(80).id=="hollow_purple" and Style.StyleForLevel(100).id=="hollow_purple","High tiers")
assert(Style.Detail(1,false,15).style=="starter","Starter style")
assert(Style.Detail(50,false,15).style=="firebeam" and Style.Detail(50,true,15).style=="firebeam","Fire style")
assert(Style.Detail(90,false,15).style=="hollow_purple" and Style.Detail(90,false,150).style=="hollow_purple","High style")
assert(Style.SpecialBeams.ChargingBeam.id=="charging_beam" and Style.SpecialBeams.ChargingBeam.status=="reserved","Reserved charging")
-- Fifty-four frames would span about two seconds on the client renderer.
-- Retain references to count descriptor creation independently of GC timing.
local seen={}
local unique=0
for frame=1,54 do
 for rig=1,24 do
  local tier=(rig+frame)%11
  local level=tier==0 and 1 or tier*10
  local detail=Style.Detail(level,frame%3==0,frame%3==1 and 10 or Style.FarDistance+1)
  if not seen[detail] then seen[detail]=true;unique+=1 end
 end
end
assert(unique==22,string.format("Beam detail allocated %d tables for 22 distinct profiles",unique))
for level=1,100 do
 local near=Style.Detail(level,false,Style.FarDistance)
 local reduced=Style.Detail(level,true,0)
 assert(rawequal(near,Style.Detail(level,false,0)) and not rawequal(near,reduced),"Stable near profile")
 assert(rawequal(reduced,Style.Detail(level,false,Style.FarDistance+.01)),"Shared quiet profile")
 assert(table.isfrozen(near) and table.isfrozen(near.motif) and table.isfrozen(reduced),"Immutable profiles")
end
print("PASS beam tier boundaries, bounded detail, reduced and distant effects, 22 immutable profiles for 1296 calls")
