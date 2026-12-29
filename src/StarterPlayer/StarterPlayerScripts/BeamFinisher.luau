-- Private defeat feedback only. The caller supplies one confirmed elimination,
-- its attack level and equipped tint. No hit inference, sound or screen effects.
local Style=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BeamStyle"))
local Finisher={}
Finisher.__index=Finisher
local lifetime=.56
local white,black=Color3.fromRGB(255,249,226),Color3.fromRGB(0,0,0)
local alpha=NumberSequence.new(.13)
local matte=NumberSequence.new(.27)
local calm=NumberSequence.new(.42)
local subdued=NumberSequence.new(.68)
local function newSlot()
 local root=Instance.new("Part")
 root.Name="BeamVictory"
 root.Anchored=true;root.CanCollide=false;root.CanTouch=false;root.CanQuery=false
 root.CastShadow=false;root.Transparency=1;root.Size=Vector3.new(.1,.1,.1)
 return {root=root,edges={}}
end
local function newEdge(root)
 local a,b=Instance.new("Attachment"),Instance.new("Attachment")
 a.Parent=root;b.Parent=root
 local edge=Instance.new("Beam")
 edge.Name="VictoryShard";edge.Attachment0=a;edge.Attachment1=b
 edge.FaceCamera=true;edge.Segments=1;edge.Width1=0
 edge.LightEmission=.06;edge.LightInfluence=0;edge.Texture=""
 edge.Parent=root
 return edge
end
local function point(x,y) return Vector3.new(x,y,0) end
local function polar(angle,r) return point(math.cos(angle)*r,math.sin(angle)*r) end

-- Each blade has a dark folded edge and a light cutting edge. Width eases
-- down as the pieces separate. The center stays open for follow-up targets.
local function pose(slot,t)
 local tier=slot.tier
 local open=1-(1-math.min(t*4,1))^3
 -- Snap open, settle into the tier insignia, then throw the folds apart.
 -- Quiet mode still gets the complete original glyph without the accent.
 local hit=slot.quiet and 0 or math.sin(math.pi*math.min(t*2,1))^2
 local split=slot.quiet and 0 or math.max(0,(t-.36)/.64)
 local drift=t*t
 local reach=slot.scale*(.48+.52*open+.09*hit+.18*drift)
 local weight=slot.scale*(.72+.28*open+.43*hit)*(1-drift)^2
 local used=0
 local function edge(a,b,width,shade)
  used+=1
  local e=slot.edges[used]
  if not e then e=newEdge(slot.root);slot.edges[used]=e end
  e.Attachment0.Position=a*reach;e.Attachment1.Position=b*reach
  e.Width0=weight*width
  if slot.refresh then
   e.Enabled=true
   e.Color=shade and slot.shade or used%4==0 and slot.light or slot.gold
   e.Transparency=slot.subdued and subdued or slot.quiet and calm or shade and matte or alpha
  end
 end
 local function blade(heel,corner,tip,width)
  if not slot.quiet then
   local side=used%4==0 and 1 or -1
   local crease=Vector3.new(-.11*side*hit,.08*hit,.25*side*hit)
   local scatter=Vector3.new(corner.X*.32+side*.12,corner.Y*.23+.10,side*.44)*split
   corner+=crease+scatter
   heel+=scatter-crease*.38
   tip+=scatter+crease*.44
  end
  edge(corner,heel,width,true)
  edge(corner,tip,width*.78,false)
 end
 if tier==0 then
  blade(point(-.13,-.25),point(.05,.38),point(.12,.97),.18)
 elseif tier==1 or tier==2 then
  -- A raised wave, followed by its echo.
  for i=1,tier do
   local y=.45-(i-1)*.72+.22*t
   blade(point(-.78,y-.42),point(-.13,y),point(.82,y-.22),.16)
  end
 elseif tier==3 then
  -- The two halves of the fork snap outward independently of the stem.
  for s=-1,1,2 do
   local gap=s*(.13+.36*open+.21*drift)
   blade(point(gap,-.58),point(gap,.26),point(gap+s*.36,.98-drift),.19)
   blade(point(gap,.10),point(gap+s*.23,.22),point(gap+s*.47,.52),.11)
  end
 elseif tier==4 then
  local skew=.21*math.sin(t*5)
  blade(point(-.66,.95),point(.32+skew,.19),point(-.43,.07),.19)
  blade(point(.28,-.06),point(-.35+skew,-.19),point(.63,-1),.19)
 elseif tier==5 then
  -- Five arms fold into crooked points as the nova turns.
  for i=1,5 do
   local a=i*math.pi*.4+math.pi*.5+.50*t
   blade(polar(a-.48,.27),polar(a,.54),polar(a+.66*drift,1.06-.43*drift),.20)
  end
 elseif tier==6 then
  for i=1,3 do
   local a=i*2.094+1.24*t
   blade(polar(a-.47,.27),polar(a,.72),polar(a+1.04,.93),.23)
  end
 elseif tier==7 then
  -- Three facets shear apart along their own tangents.
  for i=1,3 do
   local a=i*2.094+math.pi*.5
   local shift=polar(a+.98,.55*t)
   local corner=polar(a,.78)+shift
   blade(polar(a-.74,.42)+shift,corner,polar(a+1.97,.68)+shift,.16)
   blade(corner,polar(a+.44,.56)+shift,polar(a+1.47,.44)+shift,.11)
  end
 elseif tier==8 then
  for s=-1,1,2 do
   for h=-1,1,2 do
    local gap=.97-.72*t
    blade(point(s*gap,h*.06),point(s*.58,h*.58),point(s*.11,h*gap),.19)
   end
  end
 elseif tier==9 then
  for i=-2,2 do
   local x=i*(.11+.26*t)
   blade(point(x*.4,-.73),point(x,.04),point(x*1.42,1.22-.27*math.abs(i)),i==0 and .24 or .15)
  end
 else
  -- Six pieces uncoil into two opposed helices. Depth separates the crossings.
  local function coil(s,u)
   local a=u*(6.8-3.7*t)+2.8*t
   return Vector3.new(s*math.cos(a)*(.44+.39*t),u*2-1,s*.31*math.sin(a))
  end
  for s=-1,1,2 do
   for i=0,2 do
    blade(coil(s,i/3),coil(s,(i+.45)/3),coil(s,(i+1)/3),.20)
   end
  end
 end
 if slot.refresh then
  for i=used+1,#slot.edges do slot.edges[i].Enabled=false end
  slot.refresh=false
 end
end
function Finisher.new()
 return setmetatable({slots={}},Finisher)
end
local function visible(position)
 local camera=workspace.CurrentCamera
 if not camera then return false end
 local distance=(position-camera.CFrame.Position).Magnitude
 return distance>=5 and distance<=Style.DrawDistance
end
function Finisher:Play(position,level,color,now,reduced,priority)
 if self.dead or typeof(position)~="Vector3" or typeof(color)~="Color3" or not visible(position) then return false end
 local slot=self.slots[1]
 if slot and slot.born then
  local other=self.slots[2]
  if not other or not other.born or other.born<slot.born then slot=other end
 end
 if not slot then slot=newSlot();table.insert(self.slots,slot) end
 slot.born=now;slot.nextFrame=now+Style.Step
 slot.tier=Style.Tier(level);slot.position=position
 slot.gold=ColorSequence.new(color)
 slot.light=ColorSequence.new(color:Lerp(white,.34))
 slot.shade=ColorSequence.new(color:Lerp(black,.35))
 -- Freeze the plane at birth, including for reduced motion.
 slot.root.CFrame=CFrame.lookAt(position,workspace.CurrentCamera.CFrame.Position,workspace.CurrentCamera.CFrame.UpVector)
 slot.subdued=not not priority
 slot.quiet=reduced or slot.subdued;slot.refresh=true
 slot.scale=math.min(2.2+slot.tier*.16,(position-workspace.CurrentCamera.CFrame.Position).Magnitude*.16)
 if slot.subdued then slot.scale*=.62 end
 pose(slot,slot.quiet and .34 or 0)
 slot.root.Parent=workspace
 return true
end
function Finisher:Step(now,reduced,priority)
 for _,slot in ipairs(self.slots) do
  if slot.born then
   if now>=slot.born+lifetime or not visible(slot.position) then
    slot.root.Parent=nil;slot.born=nil
   elseif priority and not slot.subdued then
    -- Do not reopen an expanding burst after the warning clears.
    slot.subdued=true;slot.quiet=true;slot.refresh=true;slot.scale*=.62
    pose(slot,.34)
   elseif reduced and not slot.quiet then
    slot.quiet=true;slot.refresh=true
    pose(slot,.34)
   elseif not slot.quiet and now>=slot.nextFrame then
    pose(slot,math.clamp((now-slot.born)/lifetime,0,1))
    slot.nextFrame=now+Style.Step
   end
  end
 end
end
function Finisher:Clear()
 for _,slot in ipairs(self.slots) do slot.root.Parent=nil;slot.born=nil end
end
function Finisher:Destroy()
 self.dead=true
 for _,slot in ipairs(self.slots) do slot.root:Destroy() end
 table.clear(self.slots)
end
return Finisher
