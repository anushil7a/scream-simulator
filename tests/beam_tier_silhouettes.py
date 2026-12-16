"""Authored tier profiles + actual renderer geometry; geometry is simulated, appearance needs Studio."""
from pathlib import Path
import argparse,subprocess,tempfile
import beam_silhouette as support
ROOT=Path(__file__).resolve().parents[1]
STYLE=ROOT/'src/ReplicatedStorage/Shared/BeamStyle.luau'
VISUAL=ROOT/'src/StarterPlayer/StarterPlayerScripts/BeamVisuals.luau'
CHECKS='''
local checks=0;local function check(v,m)assert(v,m);checks+=1 end
local function near(a,b)return math.abs(a-b)<.00001 end
local expected={
 {1,1,0,0,'round','lightning',1.5},{10,1,0,0,'sonic','lightning',1.7},
 {20,2,0,2,'sonic','lightning',1.9},{30,0,0,0,'fork','lightning',2.1},
 {40,1,2,4,'diamond','lightning',2.3},{50,1,2,6,'diamond','lightning',2.5},
 {60,1,2,8,'diamond','lightning',2.7},{70,2,3,8,'diamond','lightning',2.9},
 {80,2,3,10,'star','lightning',3.1},{90,2,3,12,'star','lightning',3.3},
 {100,2,3,16,'star','lightning',3.5}}

local cases={}
for i,e in ipairs(expected)do
 table.insert(cases,e)
 if expected[i+1] and expected[i+1][1]-1>e[1] then local last=table.clone(e);last[1]=expected[i+1][1]-1;table.insert(cases,last)end
end
check(StyleSource.Tier('bad')==0 and StyleSource.Tier(0/0)==0 and StyleSource.Tier(-math.huge)==0 and StyleSource.Tier(math.huge)==10 and StyleSource.Tier(999)==10,'Malformed/clamped tier failed')
local radialByTier={[0]=.72,1.04,1.36,1.13,.83,1.28,1.42,1.23,1.06,1.52,1.68}
local driftByTier={[0]=.2,.35,.8,.32,.2,.44,.6,.3,.38,.5,.55}
local sweepByTier={[0]=0,.75,.48,1.20,.40,.90,1.10,.62,.52,1.25,1.40}
local function strandMaterials(r,first,last,solar,high,tint)
 local material=solar and Enum.Material.SmoothPlastic or Enum.Material.Neon
 for i=first,last do
  local part=r.parts[i]
  check(part.Material==material,solar and 'Solar strand is emissive' or 'Neighboring strand lost Neon')
  check(near(part.Color.R,tint.R*.84) and near(part.Color.G,tint.G*.84) and near(part.Color.B,tint.B*.84)
   and part.Transparency>=.10 and part.Transparency<=.391,'Lightning lost its darker equipped tint')
 end
 local branchMaterial=high and Enum.Material.SmoothPlastic or Enum.Material.Neon
 for i=last+1,#r.parts do
  check(r.parts[i].Material==branchMaterial,'Branch material changed outside the solar strands')
 end
end
do
 local r=Visuals.Create()
 local tint=Color3.fromRGB(55,123,230)
 Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,7,tint,60,false)
 Visuals.Animate(r,r.born+.35,Vector3.zero,false)
 local pooled=r.parts[16]
 check(pooled.Material==Enum.Material.SmoothPlastic,'Solar strand is emissive')
 Visuals.Animate(r,r.born+.48,Vector3.zero,true)
 check(#r.parts==4 and pooled.Parent==nil,'Reduced effects retained a solar strand')
 Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,7,tint,59,false)
 Visuals.Animate(r,r.born+.62,Vector3.zero,false)
 check(r.parts[16]==pooled and pooled.Material==Enum.Material.Neon,'Pooled solar strand retained its material')
 Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,7,tint,69,false)
 Visuals.Animate(r,r.born+.91,Vector3.zero,false)
 check(r.parts[16]==pooled and pooled.Material==Enum.Material.SmoothPlastic,'Reused solar strand retained Neon')
 Visuals.Destroy(r)
end
local previous
for _,e in ipairs(cases)do
 local level=e[1];local s=StyleSource.Detail(level,false,0)
 check(s.rings==e[2] and s.strands==e[3] and s.sparks==e[4],'Tier budget changed')
 check(s.collar==e[5] and s.ribbon==e[6] and near(s.turns,e[7]),'Authored tier identity missing')
 local signature=s.rings..s.strands..s.sparks..s.collar..s.ribbon..s.turns
 if level==1 or level%10==0 then check(signature~=previous,'Adjacent tier has identical authored silhouette');previous=signature end
 if level%10==0 then local before=StyleSource.Detail(level-1,false,0);check(before.tier==s.tier-1,'Threshold early/late')end
 for _,tint in ipairs({color,Color3.fromRGB(90,70,220),Color3.fromRGB(22,150,100)})do
  local r=Visuals.Create();Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,7,tint,level,false)
  local age=.6;local radius=7*(.24+s.tier*.012)*StyleSource.WidthScale(level,false)
  Visuals.Animate(r,r.born+age,Vector3.zero,false)
  check(#r.parts==5+s.rings*(s.waveSegments or 10)+2*(s.forkSegments or 0)+s.strands*12+s.sparks,
   'Actual geometry count mismatches profile')
  if e[5]~='fork' then
   check(r.parts[1].Transparency==(level>=80 and .78 or .55) and r.parts[2].Transparency==(level>=80 and .7 or .18),'Body transparency tier boundary changed')
  end
  if e[5]=='sonic' then
   local previousCenter,previousRadius
   for wave=1,s.rings do
    local first=5+(wave-1)*s.waveSegments+1
    local last=first+s.waveSegments-1
    local depthStart,depthEnd,maxSide=math.huge,-math.huge,0
    local firstPoint,previousPoint,waveRadius
    local middle=r.parts[first+math.floor(s.waveSegments/2)-1]
    for i=first,last do
     local p=r.parts[i];local point=p.CFrame.Target
     local start=p.CFrame.Position*2-point
     local radial=math.sqrt(point.X*point.X+point.Y*point.Y)
     if previousPoint then check((start-previousPoint).Magnitude<.00001,'Sonic wave has disconnected strokes') end
     firstPoint=firstPoint or start
     previousPoint=point;waveRadius=radial
     depthStart=math.min(depthStart,start.Z,point.Z);depthEnd=math.max(depthEnd,start.Z,point.Z)
     maxSide=math.max(maxSide,math.abs(point.Y))
     check(p.Shape==Enum.PartType.Cylinder and radial+p.Size.Y*.5<=7*.375,'Sonic wave exceeded its safe radial budget')
     check(p.Material==Enum.Material.Neon and math.abs(p.Color.R/p.Color.G-tint.R/tint.G)<.00001
      and p.Transparency<.75,'Sonic wave lost the equipped tint or became invisible')
    end
    check((firstPoint-previousPoint).Magnitude>waveRadius*.35,'Sonic wave closed its opening')
    check(depthEnd-depthStart>=7 and maxSide>=1.45 and maxSide<=7*.34,'Sonic wave lacks side-view depth or silhouette height')
    local mid=middle.CFrame.Target
    local midRadius=math.sqrt(mid.X*mid.X+mid.Y*mid.Y)
    check(waveRadius<midRadius*.67 and math.sqrt(firstPoint.X^2+firstPoint.Y^2)<midRadius*.67,
     'Sonic wave ends float above the beam shaft')
    check(r.parts[first].Size.Y<middle.Size.Y*.70 and r.parts[last].Size.Y<middle.Size.Y*.70
     and r.parts[first].Transparency>middle.Transparency+.15 and r.parts[last].Transparency>middle.Transparency+.15
     and middle.Transparency<.42,'Sonic wave ends lost their tapered fade')
    check(depthStart>=0 and depthEnd<=40,'Sonic wave escaped the axial segment')
    local waveCenter=(depthStart+depthEnd)*.5
    if previousCenter then check(previousCenter-waveCenter>4 and previousRadius>waveRadius*1.1,
     'Sonic harmonics lost spacing or taper') end
    previousCenter,previousRadius=waveCenter,waveRadius
   end
  elseif e[5]=='fork' then
   check(s.forkSegments==12 and s.rings==0 and s.sparks==0,'Fork lost its 24-stream recipe')
   check(r.parts[1].Transparency==1 and r.parts[2].Transparency==1
    and r.parts[3].Transparency>=.4 and r.parts[3].Transparency<.6 and r.parts[3].Size.Y<.39 and r.parts[3].Size.Y>.3,'Fork channel contains an opaque central shaft')
   local function radial(point)return vec(point.X,point.Y,0) end
   local function startOf(part)return part.CFrame.Position*2-part.CFrame.Target end
   local tone=tint:Lerp(Color3.fromRGB(245,252,255),.12)
   for i=1,s.forkSegments do
    local left,right=r.parts[5+i],r.parts[5+s.forkSegments+i]
    local a,b=left.CFrame.Target,right.CFrame.Target
    check(a.Z==b.Z and near(a.Z,40*i/s.forkSegments) and radial(a+b).Magnitude<.00001,
     'Fork strands lost symmetric axial alignment')
    check(left.Material==Enum.Material.Neon and left.Shape==Enum.PartType.Cylinder
     and near(left.Color.R,tone.R) and near(left.Color.G,tone.G) and near(left.Color.B,tone.B),
     'Fork lost its equipped tint')
    check(radial(a).Magnitude+left.Size.Y*.5<=7*.36 and a.Z<=40,'Fork escaped the beam footprint')
    if i==1 or i==s.forkSegments-1 then
     check(math.abs(a.X)>1.45 and math.abs(a.Y)<.2*math.abs(a.X),'Fork shoulders disappeared into the firing axis')
    elseif i>=2 and i<=s.forkSegments-2 then
     check(math.abs(a.X)>1.95,'Fork narrowed before the contact approach')
    end
    if i<s.forkSegments then
     check((startOf(r.parts[6+i])-a).Magnitude<.00001,'Fork broke into detached fragments')
    else
     check(radial(a).Magnitude<.00001 and radial(b).Magnitude<.00001,'Fork strands failed to converge at impact')
    end
   end
   local left,right=r.parts[11],r.parts[23]
   check((left.CFrame.Target-right.CFrame.Target).Magnitude-left.Size.Y>3.1,
    'Fork lost the open midsection')
   check((startOf(r.parts[6])).Magnitude<.00001 and (startOf(r.parts[18])).Magnitude<.00001,
    'Fork begins at detached origins')
   check(r.parts[6].Size.Y<left.Size.Y*.65 and r.parts[17].Size.Y<left.Size.Y*.65,
    'Fork lost thickness taper at the endpoints')
  else
  local travel=(age*(.6+s.tier*.025)+1/s.rings)%1;local rr=radius*(.85+.2*math.sin(travel*math.pi))*(s.tier>=1 and 1.25 or 1);local angle=(1-.28)*math.pi/5+age*driftByTier[s.tier]+.6
  local midTier=s.tier>=4 and s.tier<=7
  local radial=midTier and rr*.60 or rr
  local lead,tail=math.min(40*.18,7*.72),math.min(40*.10,7*.46)
  local depth=lead+travel*(40-lead-tail)
  do
   local envelope=if s.tier>=9 then math.min(depth*(s.tier==9 and .18 or .22),7*(s.tier==9 and .28 or .30),(40-depth)*.55)
    else math.min(7*(.22+.008*s.tier),depth*.22,(40-depth)*.35)
   radial=math.min(radial,envelope/radialByTier[s.tier])
  end
  if e[5]=='diamond' then radial/=math.abs(math.cos(angle))+math.abs(math.sin(angle)) elseif s.tier==9 then radial*=.70+.30*math.abs(math.cos(2*angle))
  elseif e[5]=='star' then radial*=.72+.28*(.5+.5*math.cos(angle*5)) end
  local sweep=e[5]=='diamond' and math.cos(angle)*radial*.75 or 0
  radial*=radialByTier[s.tier]
  if s.tier==3 then radial*=.73+.27*math.abs(math.cos(2*angle))
  elseif s.tier==6 then radial*=.75+.25*math.abs(math.sin(3*angle))
  elseif s.tier==8 then radial*=.85+.15*math.cos(2*angle)
  elseif s.tier>=9 then
   sweep=math.sin(2*angle)*math.min(depth*.35,(40-depth)*.5,radial*(s.tier==9 and .28 or .36))/sweepByTier[s.tier]
  end
  local endPoint=r.parts[6].CFrame.Target
  check(near(endPoint.X,math.cos(angle)*radial) and near(endPoint.Y,math.sin(angle)*radial),'Actual collar ignores authored silhouette')
  check(near(endPoint.Z,depth+sweep*sweepByTier[s.tier]),'Side-view collar sweep missing')
  check(near(r.parts[6].Size.Y,midTier and .1 or .16+s.tier*.012),'Readable collar thickness missing')
  if midTier then check(r.parts[6].Material==Enum.Material.SmoothPlastic and r.parts[6].Transparency>=.6,'Mid-tier collar regained glare') end
  if level>=80 then
   for i=16,5+s.rings*10 do check(near(r.parts[i].Size.Y,.1) and near(r.parts[i].Size.Z,.1),'Supporting collar thickness changed')end
  end
  end
  if s.tier==10 then
   for rail=1,2 do
    local previous=Vector3.zero
    local previousRadial
    for i=1,18 do
     local part=r.parts[25+(rail-1)*18+i]
     local point=part.CFrame.Target
     local start=part.CFrame.Position*2-point
     local radial=vec(point.X,point.Y,0)
     check(near(point.Z,40*i/18) and (previous-start).Magnitude<.00001,
      'Galactic finale did not draw two continuous 18-segment rails')
     if previousRadial and i<18 then
      local turn=previousRadial.X*radial.Y-previousRadial.Y*radial.X
      check((rail==1 and turn>0) or (rail==2 and turn<0),'Galactic rails do not counter-wind')
     end
     if i==9 then
      check(part.Size.Y>=.35 and radial.Magnitude>=1.52,'Galactic midshaft lost its visible rail weight')
      local gold=tint:Lerp(Color3.fromRGB(245,252,255),rail==1 and .08 or .24)
      check(near(part.Color.R,gold.R) and near(part.Color.G,gold.G) and near(part.Color.B,gold.B),
       'Galactic rail lost the equipped tint')
     end
     previous,previousRadial=point,radial
    end
    check(previousRadial.Magnitude<.00001,'Galactic helix escaped its contact')
   end
   local before=r.parts[34].CFrame.Target
   Visuals.Animate(r,r.born+age+.2,Vector3.zero,false)
   check((r.parts[34].CFrame.Target-before).Magnitude>.15,'Galactic rails did not revolve')
   Visuals.Animate(r,r.born+age,Vector3.zero,false)
  elseif s.strands>0 then
   local first=5+s.rings*10+1
   local solar=s.tier==6
   local last=first+s.strands*12-1
   strandMaterials(r,first,last,solar,s.tier>=8,tint)
   local snapshots={}
   for strand=1,s.strands do
    local previous=Vector3.zero
    local steps={}
    local crestPoint
    for i=1,12 do
     local part=r.parts[first+(strand-1)*12+i-1]
     local point=part.CFrame.Target
     local start=part.CFrame.Position*2-point
     local radial=vec(point.X,point.Y,0)
     local depth=40*i/12
     check(near(point.Z,depth) and (previous-start).Magnitude<.00001,'Lightning disconnected along the shaft')
     check(radial.Magnitude<=math.min(7*(solar and .35 or .32),depth*.22,(40-depth)*.35)+.00001,
      'Lightning escaped its shaft envelope')
     steps[i]=vec(point.X-previous.X,point.Y-previous.Y,0)
     if i==6 then crestPoint=part end
     previous=point
    end
    local turns=0
    for i=4,10 do
     if steps[i]:Dot(steps[i-1])<0 then turns+=1 end
    end
    check(turns>=3,'Lightning lost its sharp reversing bends')
    check(crestPoint.Size.Y>(solar and .24 or .22) and r.parts[first+strand*12-1].Size.Y<crestPoint.Size.Y*.6,
     'Lightning lost weight or endpoint taper')
    snapshots[strand]=crestPoint.CFrame.Target
   end
   if solar then
    local a,b=snapshots[1],snapshots[2]
    local ar,br=vec(a.X,a.Y,0),vec(b.X,b.Y,0)
    check(ar:Dot(br)<0 and (ar+br).Magnitude>.50 and (ar-br).Magnitude>1.2,
     'Solar flare bands lost their asymmetric separation')
   end
   Visuals.Animate(r,r.born+age+.23,Vector3.zero,false)
   strandMaterials(r,first,last,solar,s.tier>=8,tint)
   for strand=1,s.strands do
    local before=snapshots[strand]
    local point=r.parts[first+(strand-1)*12+5].CFrame.Target
    check(math.abs(vec(point.X,point.Y,0).Magnitude-vec(before.X,before.Y,0).Magnitude)>.015,
     'Lightning merely rotates instead of changing shape')
   end
   if solar then
    -- A complete bend cycle matches the angular corners again. The two slower
    -- flare crests should still shift the radial silhouette independently.
    Visuals.Animate(r,r.born+age,Vector3.zero,false)
    local crestBefore={r.parts[first+3].CFrame.Target,r.parts[first+15].CFrame.Target}
    Visuals.Animate(r,r.born+age+2*math.pi/4.6,Vector3.zero,false)
    local shifts={}
    for strand=1,2 do
     local before=crestBefore[strand]
     local point=r.parts[first+(strand-1)*12+3].CFrame.Target
     shifts[strand]=vec(point.X,point.Y,0).Magnitude-vec(before.X,before.Y,0).Magnitude
    end
    check(math.abs(shifts[1])>.1 and math.abs(shifts[1]-shifts[2])>.12,
     'Solar crests did not travel independently of the angular bends')
    Visuals.Animate(r,r.born+age,Vector3.zero,false,nil,false,true)
    check(#r.parts==5,'Crowded observer retained dedicated solar flare geometry')
   end
   Visuals.Animate(r,r.born+age,Vector3.zero,false)
  end
  if e[5]=='sonic' then
   local previousZ=r.parts[6].CFrame.Target.Z
   Visuals.Animate(r,r.born+age+.2,Vector3.zero,false)
   check(r.parts[6].CFrame.Target.Z>previousZ+1.8,'Sonic wave did not travel')
  elseif e[5]=='fork' then
   local before=r.parts[11].CFrame.Target
   Visuals.Animate(r,r.born+age+.2,Vector3.zero,false)
   local after=r.parts[11].CFrame.Target
   check((after-before).Magnitude>.03 and (after-before).Magnitude<.6,'Fork lost subtle beam motion')
   local narrow,wide=math.huge,0
   for frame=7,42 do
    Visuals.Animate(r,r.born+frame/30,Vector3.zero,false)
    local span=(r.parts[11].CFrame.Target-r.parts[23].CFrame.Target).Magnitude
    narrow=math.min(narrow,span);wide=math.max(wide,span)
   end
   check(wide-narrow>.65 and narrow>3.1,'Fork pulse froze or closed its channel')
   local function splitAt(offset)
    Visuals.Animate(r,r.born+age,vec(offset,0,-10),false)
    return (r.parts[11].CFrame.Target-r.parts[23].CFrame.Target).Unit
   end
   local a,b=splitAt(.099),splitAt(.101)
   check(math.abs(a:Dot(b))>.999,'Fork snapped near firing axis')
   for _,elevation in {0,1,-1} do
    local view=vec(14,14*elevation,0)
    Visuals.Animate(r,r.born+math.pi/2.2,view+vec(0,0,20),false)
    local span=r.parts[11].CFrame.Target-r.parts[23].CFrame.Target
    local across=span-view.Unit*span:Dot(view.Unit)
    check(across.Magnitude>3.1,'Side view merged the two fork rails')
   end
   local shoulders={}
   for _,launchAge in ipairs({0,.04,.12}) do
    Visuals.Animate(r,r.born+launchAge,Vector3.zero,false)
    table.insert(shoulders,math.abs(r.parts[7].CFrame.Target.X))
   end
   check(shoulders[1]<shoulders[2] and shoulders[2]<shoulders[3] and shoulders[1]<shoulders[3]*.6,
    'Fork jumped to full lateral reach on launch')
  end
  for _,p in ipairs(r.parts)do check(not p.CanCollide and not p.CanQuery and not p.CanTouch and not p.CastShadow,'Cosmetic became physical')end
  radius=7*(.24+s.tier*.012)*StyleSource.WidthScale(level,true)
  Visuals.Animate(r,r.born+age,Vector3.zero,true)
  local collarLength=if s.tier==8 then .45 elseif s.tier==9 then .7 elseif s.tier==10 then 1.15 else 40
  check(#r.parts==4 and near(r.parts[1].Size.X,collarLength),'Quiet tiers share a launch profile')
  local square=s.tier==9
  local shape=square and Enum.PartType.Block or Enum.PartType.Cylinder
  check(r.parts[1].Shape==shape and near(r.parts[1].Size.Y,radius*.72/(square and math.sqrt(2) or 1))
   and r.parts[1].Transparency==(level>=80 and .42 or .83),'Quiet crest escaped its existing radius or lost its tier shape')
  for i,p in ipairs(r.parts)do check(p.Material==(i==3 and Enum.Material.Neon or Enum.Material.SmoothPlastic),'Reduced material changed')end
  Visuals.Animate(r,r.born+age,vec(0,0,111),false)
  check(#r.parts==4 and near(r.parts[1].Size.Y,radius*1.65) and r.parts[1].Transparency==.68,'Far geometry changed')
  Visuals.Destroy(r)
 end
end
-- Compare each shooter's three strokes along the aim axis, independent of
-- width, color and distance. The same open shape must survive reduced mode.
do
 local r=Visuals.Create()
 local prior={}
 for tier=1,10 do
  local profiles={}
  for _,quiet in ipairs({false,true}) do
   local width=4+3*(tier*10-1)/99
   local length=30+.25*(tier*10-1)
   Visuals.Update(r,Vector3.zero,Vector3.zAxis,length,width,color,tier*10,quiet)
   local depthMin,depthMax={},{}
   local function sample(age)
    Visuals.Animate(r,r.born+age,Vector3.zero,quiet,true,false,false,false,nil,true)
    local silhouette={}
    local extent=0
    for _,slot in ipairs({1,2,quiet and 4 or 5}) do
     local p=r.parts[slot]
     check(p.Material==(quiet and Enum.Material.SmoothPlastic or Enum.Material.Neon) and p.Color==color
      and p.Transparency>=.38 and p.Transparency<.7 and p.Size.Y<=width*.035,
      'Caster filament lost its tint, translucency or slender profile')
     local tip=p.CFrame.Target
     if tier==10 then
      local root=p.CFrame.Position*2-tip
      check(vec(root.X,root.Y,0).Magnitude<width*.05,'Finale filament detached from shaft')
     end
     for _,v in ipairs({p.CFrame.Position*2-tip,tip}) do
      check(v.Z>length*.16 and v.Z<length*.75,'Caster stroke covers the muzzle or endpoint')
      local k=#silhouette+1
      depthMin[k]=math.min(depthMin[k] or v.Z,v.Z)
      depthMax[k]=math.max(depthMax[k] or v.Z,v.Z)
      local xy=vec(v.X,v.Y,0)
      extent=math.max(extent,xy.Magnitude)
      table.insert(silhouette,xy)
     end
    end
    check(extent>width*.21 and extent<=width*.32,'Caster marks collapse into the spine or overfill its shoulders')
    for i,xy in ipairs(silhouette) do silhouette[i]=xy/extent end
    return silhouette
   end
   profiles[quiet]=sample(0)
   local firstAlpha=r.parts[1].Transparency
   local later=sample(.9)
   local alphaChange=math.abs(firstAlpha-r.parts[1].Transparency)
   check(if quiet then alphaChange<.00001 else alphaChange>.0001,'Caster pulse ignored motion preference')
   for frame=1,24 do sample(frame/30) end
   for k,lo in ipairs(depthMin) do
    local travel=(depthMax[k]-lo)/length
    check(if quiet then travel<.00001 else travel>.06 and travel<.08,'Caster wave travel ignored fixed aim or reduced motion')
   end
   if quiet then check(#r.parts==4,'Quiet caster exceeded its existing part budget') end
   for i,v in ipairs(later) do
    local change=(profiles[quiet][i]-v).Magnitude
    if quiet then check(change<.00001,'Reduced caster contour moves') end
   end
  end
  for i,v in ipairs(profiles[true]) do
   check((v-profiles[false][i]).Magnitude<.00001,'Reduced caster loses the regular profile')
  end
  local function viewStroke(viewer)
   Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,5,color,tier*10,false)
   Visuals.Animate(r,r.born+.4,viewer,false,true,false,false,false,nil,true)
   return r.parts[1].Size.Y,r.parts[1].Transparency
  end
  local alignedWidth,alignedAlpha=viewStroke(vec(0,0,-10))
  local sideWidth,sideAlpha=viewStroke(vec(20,0,20))
  check(alignedWidth<sideWidth*.75 and alignedAlpha>sideAlpha+.15,'Foreshortened caster filament stayed heavy')
  if tier==10 then
   local rail=r.parts[34]
   check(rail.Size.Y<.28 and rail.Transparency>=.4,'Caster finale rail still washes out the endpoint')
  end
  for _,other in ipairs(prior) do
   local separation=0
   for i,v in ipairs(profiles[true]) do separation=math.max(separation,(other[i]-v).Magnitude) end
   check(separation>.53,'Two caster contours share the same firing-view silhouette')
  end
  table.insert(prior,profiles[true])
 end
 Visuals.Destroy(r)
end
-- Sample full-detail muzzle wraps and 30 distinct ages on both short and long casts.
for _,level in ipairs({90,100}) do
 for _,length in ipairs({4,22,40,72}) do
  local r=Visuals.Create()
  Visuals.Update(r,Vector3.zero,Vector3.zAxis,length,7,color,level,false)
  for step=1,30 do
   Visuals.Animate(r,r.born+step*.125,Vector3.zero,false)
   local spec=StyleSource.Detail(level,false,0)
   local function radial(p)return math.sqrt(p.X*p.X+p.Y*p.Y) end
   for i=6,25 do
    local part=r.parts[i];local b=part.CFrame.Target;local a=part.CFrame.Position*2-b
    check(a.Z>0 and b.Z>0 and a.Z<length and b.Z<length,'High-tier collar swept behind the origin or across contact')
    check(radial(a)<=math.min(a.Z*.27,7*.50)+.001 and radial(b)<=math.min(b.Z*.27,7*.50)+.001,
     'High-tier collar aperture clips the launch')
   end
   local strands,segments=spec.tier==10 and 2 or spec.strands,spec.tier==10 and 18 or 12
   for strand=1,strands do
    local previous=Vector3.zero
    local biggest=0
    for segment=1,segments do
     local part=r.parts[25+(strand-1)*segments+segment];local b=part.CFrame.Target;local a=part.CFrame.Position*2-b
     check((a-previous).Magnitude<.00001 and b.Z>a.Z,'High-tier lightning detached or reversed')
     check(radial(b)<=b.Z*.22+.001,'High-tier lightning opens too wide at the muzzle')
     biggest=math.max(biggest,radial(b))
     previous=b
    end
    check(biggest>=math.min(length*.052,1.55) and radial(previous)<.00001,'High-tier lightning lost forward expansion or contact convergence')
   end
  end
  Visuals.Destroy(r)
 end
end
-- Sweep all rendered detail endpoints, including the gaps between the usual
-- snapshot ages. The light shaft, not the imported texture's transparent
-- padding, is the reference axis. Test both long-range and wall-clipped casts.
for tier=0,10 do
 local rig=Visuals.Create()
 local width=4+3*math.max(0,tier*10-1)/99
 for _,length in {2,12,54} do
  Visuals.Update(rig,Vector3.zero,Vector3.zAxis,length,width,color,math.max(1,tier*10),false)
  for _,own in {true,false} do
  for step=0,16 do
   Visuals.Animate(rig,rig.born+step*.217,Vector3.zero,false,true,false,false,false,nil,own)
   for i,part in rig.parts do
    if i==3 or i==4 then continue end
    local tip=part.CFrame.Target
    for _,point in {tip,part.CFrame.Position*2-tip} do
     local radial=math.sqrt(point.X^2+point.Y^2)
     check(radial<=math.min(width*.34,length*.225)+.001,'Decorative filament escaped the close envelope '..tier..' '..i..' '..radial/width)
     check(point.Z>=-.001 and point.Z<=length+.001,'Decoration crossed the contact plane')
    end
   end
  end
  end
 end
 Visuals.Destroy(rig)
end
-- Fixed aim and camera isolate sustained motion from a moving target or launch.
for _,e in expected do
 local r=Visuals.Create()
 Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,7,color,e[1],false)
 for _,quiet in {false,true} do
  Visuals.Animate(r,r.born+.35,Vector3.zero,quiet)
  local forkWidth=e[1]==30 and not quiet and r.parts[11].Size.Y
  local first={}
  for i,p in r.parts do first[i]=p.CFrame.Position end
  Visuals.Animate(r,r.born+.59,Vector3.zero,quiet)
  local shift=0
  for i=quiet and 1 or 6,#r.parts do shift=math.max(shift,(r.parts[i].CFrame.Position-first[i]).Magnitude) end
  if forkWidth then check(math.abs(r.parts[11].Size.Y-forkWidth)>.05,'Fork has no traveling crest') end
  check(if quiet then shift<.00001 else shift>.05,'Sustained motion preference failed at level '..e[1])
 end
 Visuals.Destroy(r)
end
Visuals.Clear();check(Visuals.Budget()==0,'Tier cleanup leaked')
print('PASS '..checks..' authored tier/actual geometry assertions; mocked orientation')
'''
def run(style,visual):
 previous=support.CHECKS;support.CHECKS=CHECKS
 try:script=support.fixture(visual)
 finally:support.CHECKS=previous
 anchor="local StyleSource=require('../src/ReplicatedStorage/Shared/BeamStyle')";assert script.count(anchor)==1
 script=script.replace(anchor,'local StyleSource=(function()\n'+style+'\nend)()')
 with tempfile.NamedTemporaryFile(mode='w',encoding='utf-8',suffix='.luau',prefix='tmp_tiers_',dir=ROOT/'tests',delete=False)as f:p=Path(f.name);f.write(script)
 try:return subprocess.run(['luau',str(p)],cwd=ROOT,text=True,capture_output=True)
 finally:p.unlink()
def main():
 parser=argparse.ArgumentParser();parser.add_argument('--negative-controls',action='store_true');args=parser.parse_args();style=STYLE.read_text();visual=VISUAL.read_text()
 r=run(style,visual);assert r.returncode==0,r.stdout+r.stderr;print(r.stdout.strip())
 # Optional local contributor fade is not our dependency or feature. Verify the same
 # authored geometry with its prior alpha expression when that local hunk is present.
 fade='local fade=math.abs(2*travel-1)^3'
 if fade in visual:
  plain=visual.replace(fade,'').replace('color,.26+.74*fade)','color,.26+travel*.32)')
  r=run(style,plain);assert r.returncode==0,r.stdout+r.stderr;print('PASS same tier assertions without pre-existing local collar fade')
 if args.negative_controls:
  cases=[(style,visual.replace('age*8-p[3]*15','-p[3]*15'),'Caster pulse ignored motion preference'),(style.replace('tier>=1 and "diamond"','tier>=1 and "round"'),visual,'Authored tier identity missing'),(style,visual.replace('center+collarOffset','center+offset'),'Actual collar ignores')]
  cases.append((style,visual.replace('math.clamp((x*x+y*y-.01)/2,0,1)','if x*x+y*y>.01 then 1 else 0'),'Fork snapped near firing axis'))
  cases.append((style,visual.replace('t*10-age*9','t*10-5.4'),'Fork has no traveling crest'))
  cases.append((style,visual.replace('local age=now-rig.born;local tier=spec.tier','local age=rig.level==1 and .6 or now-rig.born;local tier=spec.tier'),'Sustained motion preference failed at level 1'))
  cases += [(style,visual.replace('local points=casterContours[tier]','local points=casterContours[1]'),'Two caster contours share the same firing-view silhouette'),
            (style,visual.replace('.18*pinch','0*pinch'),'Fork pulse froze or closed its channel'),
            (style,visual.replace('-.12,-.06,.30','-.82,-.40,.30'),'Finale filament detached from shaft'),
            (style,visual.replace('math.atan2(-x,y)','0'),'Side view merged the two fork rails'),
            (style,visual.replace('p[3]+.07*wave','p[3]'),'Caster wave travel ignored fixed aim or reduced motion'),
            (style,visual.replace('projectedLength/(width*3)','1'),'Foreshortened caster filament stayed heavy'),
            (style,visual.replace('local roll=quiet and 0 or .19','local roll=.13'),'Reduced caster contour moves')]
  cases += [(style,visual.replace('if tier==8 then .45 elseif tier==9 then .7 else 1.15','1.15'),'Quiet tiers share a launch profile'),
            (style,visual.replace('Enum.PartType.Block,Vector3.new(span,side,side)','Enum.PartType.Cylinder,Vector3.new(span,side,side)'),'Quiet crest escaped its existing radius'),
            (style,visual.replace('collarRadius/math.sqrt(2)','collarRadius'),'Quiet crest escaped its existing radius')]
  cases += [(style,visual.replace('r*=motif.radial',''),'Actual collar ignores'),(style,visual.replace('*(tier>=1 and 1.25 or 1)','*.5'),'Actual collar ignores'),(style,visual.replace('math.cos(angle)*r*.75','0'),'Side-view collar sweep missing'),(style,visual.replace('local ringWidth=support and .1 or .16+tier*.012','local ringWidth=support and .1 or .055+tier*.008'),'Readable collar thickness missing')]
  cases += [(style,visual.replace('local depth=math.min(length*.20,r*2.3)','local depth=0'),'Sonic wave lacks side-view depth'),
            (style,visual.replace('local taper=1-(wave-1)*.13','local taper=1'),'Sonic harmonics lost spacing or taper'),
            (style,visual.replace('local waveColor=color:Lerp(black,.12)','local waveColor=color:Lerp(white,.65)'),'Sonic wave lost the equipped tint'),
            (style,visual.replace('local travel=(age*.70)%1','local travel=.42'),'Sonic wave did not travel'),
            (style,visual.replace('fraction*math.pi*1.81','fraction*math.pi*2'),'Sonic wave closed its opening'),
            (style,visual.replace('local radiusTaper=1-.4*(2*fraction-1)^2','local radiusTaper=1'),'Sonic wave ends float above the beam shaft'),
            (style,visual.replace('(.42+.58*stroke)','1'),'Sonic wave ends lost their tapered fade'),
            (style,visual.replace('(.48+.52*stroke)','1'),'Sonic wave ends lost their tapered fade')]
  cases += [(style,visual.replace('radius*.12,color,1,Enum.Material.SmoothPlastic','radius*.12,color,.3,Enum.Material.SmoothPlastic'),'Fork channel contains an opaque central shaft'),
            (style,visual.replace('length*.19)*launchScale','length*.19)'),'Fork jumped to full lateral reach on launch'),
            (style,visual.replace('local envelope=shoulder*(2-shoulder)','local envelope=shoulder*(2-shoulder)*(1-.55*math.sin(t*math.pi)^8)'),'Fork narrowed before the contact approach'),
            (style,visual.replace('local envelope=shoulder*(2-shoulder)','local envelope=math.sin(t*math.pi)'),'Fork shoulders disappeared into the firing axis'),
            (style,visual.replace('math.min(1,t*6,(1-t)*6)','math.min(1,t*6)'),'Fork strands failed to converge at impact'),
            (style,visual.replace('math.sin(age*2.2)','math.sin(.6*2.2)').replace('age*5.4','.6*5.4'),'Fork lost subtle beam motion')]
  cases += [(style,visual.replace('depth*(tier==9 and .18 or .22)', 'width*4'),'Actual collar ignores'),
            (style,visual.replace('lead+travel*(length-lead-tail)','travel*length'),'Side-view collar sweep missing')]
  cases += [(style,visual.replace('if tier==10 then\n    -- Use the same filament allocation','if false then\n    -- Use the same filament allocation'),
             'Galactic finale did not draw two continuous 18-segment rails'),
            (style,visual.replace('local hand=rail==1 and 1 or -1','local hand=1'),
             'Galactic rails do not counter-wind'),
            (style,visual.replace('math.min(.42,width*.060,length*.068)','math.min(.18,width*.060,length*.068)'),
             'Galactic midshaft lost its visible rail weight')]
  cases += [(style,visual.replace('if midTier then r*=.60 end','if midTier then r*=.1 end'),'Actual collar ignores'),
            (style,visual.replace('local support=midTier or high and ring>1','local support=high and ring>1'),'Readable collar thickness missing'),
            (style,visual.replace('local strandMaterial=solar and Enum.Material.SmoothPlastic or Enum.Material.Neon',
                                  'local strandMaterial=Enum.Material.Neon'),'Solar strand is emissive'),
            (style,visual.replace('local strandMaterial=solar and Enum.Material.SmoothPlastic or Enum.Material.Neon',
                                  'local strandMaterial=(solar or tier==7) and Enum.Material.SmoothPlastic or Enum.Material.Neon'),
             'Neighboring strand lost Neon'),
            (style,visual.replace('part.Material=material or Enum.Material.Neon',
                                  'if part.Material~=Enum.Material.SmoothPlastic or material~=Enum.Material.Neon then part.Material=material or Enum.Material.Neon end'),
             'Pooled solar strand retained its material'),
            (style,visual.replace('local material=high and Enum.Material.SmoothPlastic or nil',
                                  'local material=(high or tier==6) and Enum.Material.SmoothPlastic or nil'),
             'Branch material changed outside the solar strands'),
            (style,visual.replace('local bend=(i%2==0 and 1 or -1)*math.sin(t*9-age*4.6+phaseOffset)','local bend=0'),
             'Lightning lost its sharp reversing bends'),
            (style,visual.replace('t*9-age*4.6+phaseOffset','t*9-2.76+phaseOffset'),
             'Lightning merely rotates instead of changing shape'),
            (style,visual.replace('t*math.pi*2-age*2.5+phaseOffset','t*math.pi*2-1.5+phaseOffset'),
             'Solar crests did not travel independently of the angular bends'),
            (style,visual.replace('(.35+.65*edge)','1'),'Lightning lost weight or endpoint taper'),
            (style,visual.replace('color:Lerp(black,.16)','color:Lerp(white,.35)'),'Lightning lost its darker equipped tint')]
  cases += [(style,visual.replace('width*(.17+.055*math.sin(drift+.8))','width*(.60+.075*math.sin(drift+.8))'),
             'Decorative filament escaped the close envelope'),
            (style,visual.replace('.24+tier*.003','.54+tier*.048'),'Caster marks collapse'),
            (style,visual.replace('width*.34,length*.21','width*.34,length*.7'),
             'Decorative filament escaped the close envelope')]
  for index,(st,vs,message) in enumerate(cases):
   assert st!=style or vs!=visual;r=run(st,vs);assert r.returncode and message in r.stderr,(index,message,r.stdout+r.stderr)
  print('PASS',len(cases),'targeted silhouette controls')
if __name__=='__main__':main()
