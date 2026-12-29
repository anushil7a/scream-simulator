-- The cabinet is cover, not an NPC. Only resolved combat ticks can light it.
-- Progress belongs to this visit, with no currency or quest side effects.
local SoundCheck={}
local v,rgb=Vector3.new,Color3.fromRGB
local ink,brass,jade=rgb(21,32,47),rgb(230,164,71),rgb(25,107,112)

function SoundCheck.Cabinet(parent,base)
 local model=Instance.new("Model")
 model.Name="SoundCheck"
 model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 local function part(name,size,pos,color,material,turn,solid)
  local p=Instance.new("Part")
  p.Name=name;p.Size=size;p.Color=color;p.Material=material or Enum.Material.Metal
  p.CFrame=base*CFrame.new(pos)*(turn or CFrame.identity)
  p.Anchored=true;p.CanCollide=solid==true;p.CanQuery=p.CanCollide;p.CanTouch=false
  p.CastShadow=p.CanCollide;p.Parent=model
  return p
 end
 local body=part("Cabinet",v(4.4,5.9,2.4),v(0,2.95,0),jade,nil,nil,true)
 part("Stone plinth",v(5.64,.31,3.46),v(0,.115,0),rgb(203,185,152),Enum.Material.Limestone)
 part("Brass lip",v(5.34,.11,3.22),v(0,.32,0),brass)
 part("Foot",v(4.83,.23,2.85),v(0,.49,0),ink,Enum.Material.Slate)
 part("Top",v(4.54,.24,2.52),v(0,5.82,0),ink)
 part("Baffle",v(4,5,.12),v(0,3.03,-1.22),ink)
 for _,side in {-1,1} do
  part("Corner",v(.13,5.28,.12),v(2.07*side,3.04,-1.21),brass)
  for _,h in {1.28,4.67} do
   part("Bumper",v(.12,.65,2.04),v(2.2*side,h,0),ink)
  end
 end
 for i,layer in {{3.64,brass},{3.42,rgb(51,76,86)},{2.91,ink},{1.5,jade},{1.16,brass},{.72,ink}} do
  local diameter=layer[1]
  local ring=part("Cone"..i,v(.12,diameter,diameter),v(0,3.43,-1.26-.075*i),layer[2],nil,CFrame.Angles(0,math.pi/2,0))
  ring.Shape=Enum.PartType.Cylinder
 end
 for i=1,5 do
  part("Meter"..i,v(.51,.42,.08),v((i-3)*.67,1.03,-1.32),rgb(58,80,90),Enum.Material.SmoothPlastic)
 end
 model.PrimaryPart=body;model.Parent=parent
 return body
end

function SoundCheck.Classify(body,beam,combat)
 if not body.Parent then return end
 local offset=body.Position-beam.origin
 if offset.Magnitude>45 then return end
 if beam.obstruction and beam.obstruction.Instance==body then return "hit" end
 -- A beam core can graze the grille even if the centre ray just misses it.
 if combat.InBeam(beam.origin,beam.direction,body.Position,beam.length,beam.width,1.95,.84) then return "hit" end
 if offset:Dot(beam.direction)<.94*offset.Magnitude then return end
 if beam.length+1.2<offset.Magnitude then
  return beam.obstruction and "cover" or "closer"
 end
 return "aim"
end

function SoundCheck.Bind(body,combat)
 local function resolve(beam)
  return SoundCheck.Classify(body,beam,combat) or false
 end
 local function contact(player,session,now,beam)
  local intent=session.sustained and session.sustained.intent
  if not intent then return false end
  local result=beam.soundCheck
  if result==nil then result=resolve(beam) end
  if session.soundCheckHint~=result then
   session.soundCheckHint=result
   player:SetAttribute("SoundCheckHint",result)
  end
  if result~="hit" then return false end
  -- Five ordinary 200 ms server samples. Never credit a stall or re-entry
  -- with additional time, or award a second completion in the same visit.
  if (session.soundCheckTicks or 0)<5 and now>=(session.checkAfter or 0) then
   session.checkAfter=now+.2-1e-6
   session.soundCheckTicks=(session.soundCheckTicks or 0)+1
   player:SetAttribute("SoundCheckTicks",session.soundCheckTicks)
   if session.journey and session.soundCheckTicks==1 then session.journey("Contact",intent.holdPvE) end
  end
  return true
 end
 return {Contact=contact,Resolve=resolve}
end

function SoundCheck.new(parent,spawn,combat)
 -- Offset left of the fountain axis, away from the Hall portal and Rookie turn.
 local point=spawn+v(-7.8,0,-16.8)
 local floor=parent:Raycast(point,v(0,-9,0))
 local foot=v(point.X,floor and floor.Position.Y or spawn.Y-3.8,point.Z)
 local base=CFrame.lookAt(foot,v(spawn.X,foot.Y,spawn.Z))
 return SoundCheck.Bind(SoundCheck.Cabinet(parent,base),combat)
end
return SoundCheck
