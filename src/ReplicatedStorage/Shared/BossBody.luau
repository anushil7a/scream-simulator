-- Build one local bounding box per authored component. No replicated hit parts,
-- client geometry or physics queries are needed to follow an animated limb.
local Body={}
local VoiceCombat=require(script.Parent.VoiceCombat)
local cache={}
local held={"Trident","Mace","Baton","Cutlass","Sickle","Shield","RoundShield","Mic","Fork","TuningFork","OrbitBell","Bell","Siren"}
local excluded={CrescentBlade=true,Clapper=true,AzureFlame=true,HelmFlameCore=true,FlameCore=true}
local function attached(name)
 if excluded[name] then return false end
 for _,prefix in ipairs(held) do
  if string.sub(name,1,#prefix)==prefix then return false end
 end
 return true
end
local function geometry(id,entries,motion,scale)
 local saved=cache[entries]
 if saved and saved.scale==scale then return saved end
 local groups={}

 for _,entry in ipairs(entries) do
  if not attached(entry.name) then continue end
  local cf,half
  if entry.kind=="Surface" then
   local lo,hi=Vector3.new(math.huge,math.huge,math.huge),Vector3.new(-math.huge,-math.huge,-math.huge)
   for _,vertex in ipairs(entry.vertices) do
    local v=Vector3.new(table.unpack(vertex))*scale
    lo=lo:Min(v)
    hi=hi:Max(v)
   end
   cf=CFrame.new((lo+hi)*.5)
   half=(hi-lo)*.5
  else
   cf=CFrame.new(Vector3.new(table.unpack(entry.position))*scale)*CFrame.new(0,0,0,table.unpack(entry.rotation))
   half=Vector3.new(table.unpack(entry.size))*(scale*.5)
  end
  -- Include the thickness of the rendered triangular wedges.
  half=half:Max(Vector3.new(.015,.015,.015))
  local p=cf.Position/scale
  local group=motion.Group(id,entry.name,p.X,p.Y)
  groups[group]=groups[group] or {}
  table.insert(groups[group],{frame=cf,half=half,radius=half.Magnitude})
 end
 local result={groups=groups,scale=scale}
 cache[entries]=result
 return result
end

local function axis(o,d,h,a,b)
 if math.abs(d)<1e-7 then
  if math.abs(o)>h then return 1,0 end
  return a,b
 end
 local x,y=(-h-o)/d,(h-o)/d
 return math.max(a,math.min(x,y)),math.min(b,math.max(x,y))
end
local function intersect(o,d,h,length)
 local a,b=axis(o.X,d.X,h.X,0,length)
 if a<=b then a,b=axis(o.Y,d.Y,h.Y,a,b) end
 if a<=b then a,b=axis(o.Z,d.Z,h.Z,a,b) end
 if a<=b and b>0 then return a,b end
end

local function cap(o,d,h,limit,radius)
 -- The nearest point to the tip can lie past an oblique end plane.
 -- Sliding the tip backward along its normal and clamping to the box
 -- gives monotonically decreasing depth. At the cut this is the nearest
 -- point on the clipped face, including cuts that contain no box corners.
 local point=(o+d*limit):Max(-h):Min(h)
 local depth=(point-o):Dot(d)
 if depth>limit then
  if -o:Dot(d)-h:Dot(d:Abs())>limit then return nil end
  local hi,step=limit,math.max(1,radius)
  local lo=limit-step
  for _=1,16 do
   point=(o+d*lo):Max(-h):Min(h)
   depth=(point-o):Dot(d)
   if depth<=limit then break end
   hi=lo
   step*=2
   lo=limit-step
  end
  if depth>limit then return nil end
  for _=1,18 do
   local mid=(lo+hi)*.5
   local candidate=(o+d*mid):Max(-h):Min(h)
   local along=(candidate-o):Dot(d)
   if along<=limit then
    lo,point,depth=mid,candidate,along
   else hi=mid end
  end
 end
 if (point-o-d*depth).Magnitude<=radius then return depth,point end
end

-- Check a real point on the box for a grazing shot. An expanded box alone
-- would admit hits in the empty corners or beyond a clipped beam's endpoint.
local function graze(o,d,h,length,radius)
 local pad=Vector3.new(radius,radius,radius)
 local a,b=intersect(o,d,h+pad,length)
 if not a then return nil end
 -- Keep rounding of the float32 sample on the inside of a clipped endpoint.
 local innerEnd=math.max(a,b-math.min(.0001,(b-a)*.5))
 local t=math.clamp(-o:Dot(d),a,innerEnd)
 for _=1,5 do
  local point=(o+d*t):Max(-h):Min(h)
  local offset=point-o
  local depth=offset:Dot(d)
  if depth>0 and depth<=length and (offset-d*depth).Magnitude<=radius then return depth,point end
  t=math.clamp(depth,a,innerEnd)
 end
 if b==length then
  local depth,point=cap(o,d,h,length,radius)
  if depth and depth>0 and depth<=length then return depth,point end
 end
 if a==0 then
  -- Reverse the normal for the open muzzle plane. Sample just inside it
  -- so a box entirely beside or behind the shooter cannot register.
  local back,point=cap(o,-d,h,-math.min(.0001,length*.5),radius)
  if back and -back>0 and -back<=length then return -back,point end
 end
end
-- The tip is a cone from the last full-width disk to the range limit.
-- The centerline already covers its apex and graze covers the base disk.
-- Any remaining partial overlap cuts a box edge. Along each edge, squared
-- separation from the axis minus squared radius is a quadratic, so check
-- both ends of the clipped interval and its minimum when convex.
local function coneEdge(o,d,start,length,slope,a,edge)
 local delta=a-o
 local t=delta:Dot(d)
 local dt=edge:Dot(d)
 local lo,hi=0,1
 if math.abs(dt)<1e-8 then
  if t<start or t>length then return end
 else
  local u,v=(start-t)/dt,(length-t)/dt
  lo,hi=math.max(lo,math.min(u,v)),math.min(hi,math.max(u,v))
  if lo>hi then return end
 end
 local lateral=delta-d*t
 local step=edge-d*dt
 local r=(length-t)*slope
 local rate=dt*slope
 local aa=step:Dot(step)-rate*rate
 local ab=lateral:Dot(step)+r*rate
 local u
 if aa>0 then u=math.clamp(-ab/aa,lo,hi)
 else u=if aa*(lo+hi)+2*ab>0 then lo else hi end
 local depth=t+u*dt
 if depth>=start and depth<=length and (lateral+step*u).Magnitude<=(length-depth)*slope then
  return depth,a+edge*u
 end
end
local function cone(o,d,h,start,length,radius)
 local center=-o:Dot(d)
 local bound=h:Dot(d:Abs())
 if center+bound<start or center-bound>length then return end
 local slope=radius/(length-start)
 local x=Vector3.new(2*h.X,0,0)
 local y=Vector3.new(0,2*h.Y,0)
 local z=Vector3.new(0,0,2*h.Z)
 for i=-1,1,2 do
  for j=-1,1,2 do
   local depth,point=coneEdge(o,d,start,length,slope,Vector3.new(-h.X,i*h.Y,j*h.Z),x)
   if depth then return depth,point end
   depth,point=coneEdge(o,d,start,length,slope,Vector3.new(i*h.X,-h.Y,j*h.Z),y)
   if depth then return depth,point end
   depth,point=coneEdge(o,d,start,length,slope,Vector3.new(i*h.X,j*h.Y,-h.Z),z)
   if depth then return depth,point end
  end
 end
end
function Body.Hit(spec,entries,motion,core,state,now,age,attack,origin,direction,length,width)
 if not entries or state=="Defeated" or not (length>0 and length<math.huge and width>=0 and width<math.huge)
  or not (math.abs(direction.Magnitude-1)<.001) then return nil end
 local scale=spec.scale
 local radius=width*.5
 local shaft=length*VoiceCombat.CoreEnd
 local delta=core.Position-origin
 -- Reject distant camera candidates before evaluating their animation.
 if not ((delta-direction*math.clamp(delta:Dot(direction),0,length)).Magnitude<=scale*14+radius) then return nil end
 local geometryData=geometry(spec.id,entries,motion,scale)
 local root=core-Vector3.new(0,spec.aimHeight,0)
 local first,hitPoint,exit
 local function test(frame,boxes)
  local localOrigin=frame:PointToObjectSpace(origin)
  local localDir=frame:VectorToObjectSpace(direction)
  for _,box in ipairs(boxes) do
   local offset=box.frame.Position-localOrigin
   local t=math.clamp(offset:Dot(localDir),0,first or length)
   if (offset-localDir*t).Magnitude>box.radius+radius then continue end
   local o=box.frame:PointToObjectSpace(localOrigin)
   local d=box.frame:VectorToObjectSpace(localDir)
   local a,b=intersect(o,d,box.half,length)
   if a and (not first or a<first) then
    first,exit=a,b
    hitPoint=origin+direction*a
   elseif not a and radius>0 then
    local depth,point=graze(o,d,box.half,shaft,radius)
    if not depth and (not first or first>shaft) then
     depth,point=cone(o,d,box.half,shaft,length,radius)
    end
    if depth and (not first or depth<first) then
     first,exit=depth,depth
     hitPoint=frame:PointToWorldSpace(box.frame:PointToWorldSpace(point))
    end
   end
  end
 end
 for group,boxes in pairs(geometryData.groups) do
  local pose=motion.Pose(spec.id,group,now,state,age,scale,false,attack)
  test(root*pose,boxes)
  -- Reduced motion renders the same anatomy at rest during attacks.
  if pose~=CFrame.identity then test(root,boxes) end
 end
 return first,hitPoint,exit
end
return Body
