-- Upload-free exact Blender surfaces. No external assets or editable-mesh permissions.
local Data=require(game:GetService("ReplicatedStorage").Shared.BossVisualData)
local Appearance={MaxParts=450}
-- Bounded presentation values; old callers retain the original scale/anchor.
function Appearance.Scale(value)
 if type(value)~="number" or value~=value or math.abs(value)==math.huge then return 1 end
 return math.clamp(value,1,2.8)
end
function Appearance.FromCore(position,spec)
 local height=spec and spec.aimHeight
 if type(height)~="number" or height~=height or math.abs(height)==math.huge then height=5 end
 return position-Vector3.new(0,math.clamp(height,0,20),0),Appearance.Scale(spec and spec.scale)
end
local function configure(p,parent,color,glow,style)
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=not glow
 p.Material=glow and Enum.Material.Neon or Enum.Material[style.material];p.Color=color
 p.Reflectance=glow and 0 or style.reflectance
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent
end
local function triangle(parent,name,a,b,c,color,glow,style,center,scale)
 local ab,ac,bc=b-a,c-a,c-b
 if ab:Dot(ab)>ac:Dot(ac) and ab:Dot(ab)>bc:Dot(bc) then c,a=a,c elseif ac:Dot(ac)>bc:Dot(bc) then a,b=b,a end
 ab,ac,bc=b-a,c-a,c-b
 local normal=ac:Cross(ab)
 if normal.Magnitude<1e-6 or bc.Magnitude<1e-6 then return 0 end
 -- On a right triangle, a is the square corner after the longest-side
 -- permutation. One wedge has exactly the same footprint as the two halves.
 if math.abs(ab.Unit:Dot(ac.Unit))<1e-6 then
  local up,back=ab.Unit,-ac.Unit
  local p=Instance.new("WedgePart");p.Name=name
  p.Size=Vector3.new(.015*math.max(1,scale/1.4),ab.Magnitude*scale,ac.Magnitude*scale)
  p.CFrame=CFrame.fromMatrix(center+(b+c)*(.5*scale),up:Cross(back).Unit,up,back)
  configure(p,parent,color,glow,style)
  return 1
 end
 local right=normal.Unit;local back=bc.Unit;local up=bc:Cross(right).Unit
 local height=math.abs(ab:Dot(up));local count=0
 for _,v in ipairs({{(a+b)/2,right,back,math.abs(ab:Dot(back))},{(a+c)/2,-right,-back,math.abs(ac:Dot(back))}}) do
  if v[4]>1e-5 and height>1e-5 then
   local p=Instance.new("WedgePart");p.Name=name;p.Size=Vector3.new(.015*math.max(1,scale/1.4),height*scale,v[4]*scale)
   p.CFrame=CFrame.fromMatrix(center+v[1]*scale,v[2],up,v[3]);configure(p,parent,color,glow,style);count+=1
  end
 end
 return count
end
-- Stage ornaments live only on the rendered rig. The server samples the
-- original anatomy. All pieces share two hinges, independent of the weapons.
-- Author in the Blender rig's Y-up units. Positive Z goes behind the back.
local metal={material="Metal",reflectance=.045}
local matte={material="SmoothPlastic",reflectance=0}
local gold,brass,ink={255,200,98},{168,95,38},{26,28,52}
local frost,azure,pulse={235,244,253},{32,104,179},{94,241,250}
local function regalia(parent,id,center,scale)
 local count=0
 for _,s in {-1,1} do
  local name=if s<0 then "StageLeft" else "StageRight"
  local function piece(label,pos,dims,orientation,color,shape,light)
   local p=Instance.new("Part")
   p.Name=label;p.Shape=shape;p.Size=dims*scale
   p.CFrame=CFrame.new(center+pos*scale)*orientation
   configure(p,parent,Color3.fromRGB(table.unpack(color)),light,
    if color==gold or color==brass then metal else matte)
   count+=1
  end
  -- A rear axle pins the fittings to the back. A wide socket
  -- conceals the seam when a section turns through the held warning.
  local function socket(x,y,depth,r,color,label)
   piece(label or name,Vector3.new(s*x,y,depth),Vector3.new(.16,2*r,2*r),
    CFrame.new(0,0,0,0,0,-1,0,1,0,1,0,0),color,Enum.PartType.Cylinder)
  end
  -- The broad end of each tapered panel is at A. The tip points toward B.
  local function blade(x,y,u,v,z,width,depth,color,taper,light)
   local a,b=Vector3.new(s*x,y,z),Vector3.new(s*u,v,z)
   local d=b-a
   local up=Vector3.new(-s*d.Y,s*d.X,0).Unit
   local back=-d.Unit
   local right=up:Cross(back)
   piece(name,(a+b)/2,Vector3.new(depth,width,d.Magnitude),
    CFrame.new(0,0,0,right.X,up.X,back.X,right.Y,up.Y,back.Y,right.Z,up.Z,back.Z),
    color,if taper then Enum.PartType.Wedge else Enum.PartType.Block,light)
  end
  piece("StageMount",Vector3.new(.82*s,5.7,.93),Vector3.new(.27,.34,1.4),CFrame.new(),brass,Enum.PartType.Block)
  socket(.82,5.7,1.6,.27,gold)
  if id=="metronome" then
   -- Half of a folding brass escapement. Counterweights interrupt the
   -- outline instead of adding more tiny markings to the clock face.
   blade(.82,5.7,1.47,7.53,1.57,.38,.16,brass)
   blade(1.39,7.43,2.48,7.92,1.55,.34,.17,gold)
   blade(2.34,7.91,3.49,7.12,1.55,.42,.17,gold)
   blade(3.38,7.22,3.69,6.10,1.55,.33,.17,brass)
   socket(3.65,6.11,1.54,.43,gold)
   socket(3.65,6.11,1.42,.32,ink)
   socket(3.65,6.11,1.30,.17,pulse)
   blade(2.27,7.84,2.45,8.24,1.55,.22,.19,brass)
  elseif id=="aurelia" then
   -- The winged lyre opens above the shield, with three overlapping
   -- ivory feathers and a gilt leading edge on each side.
   blade(.82,5.70,3.41,7.92,1.57,.64,.15,frost,true)
   blade(.94,5.58,3.68,7.24,1.72,.73,.15,{162,201,229},true)
   blade(.87,5.52,3.47,6.34,1.88,.67,.20,frost,true)
   blade(.94,5.51,3.60,7.70,1.46,.13,.09,gold)
  elseif id=="golem" then
   -- Reinforced side cabinets with a recessed pair of copper drivers.
   blade(.82,5.7,3.38,6.06,1.61,.53,.32,brass)
   blade(3.23,5.21,3.66,7.75,1.56,1.03,.55,{57,64,80})
   blade(3.63,5.10,4.09,7.71,1.53,.19,.62,{157,173,175})
   blade(3.07,5.96,3.31,7.40,1.25,.10,.12,gold)
   for i=0,1 do
    local x,y=3.37+.19*i,5.91+1.12*i
    socket(x,y,1.24,.45,brass)
    socket(x,y,1.13,.34,ink)
    socket(x,y,1.03,.19,{255,151,57})
   end
   blade(3.27,7.64,4.23,7.46,1.52,.24,.64,gold)
  elseif id=="typhon" then
   -- Ceremonial war standards and a torn double tail behind the maces.
   blade(.82,5.70,3.16,7.44,1.62,.24,.25,brass)
   blade(2.51,6.96,3.89,7.52,1.63,.19,.27,gold)
   blade(3.04,7.11,3.49,3.75,1.61,1.01,.13,{139,30,68},true)
   blade(3.52,7.29,4.31,4.79,1.72,.68,.16,{226,52,74},true)
   blade(3.54,7.20,4.33,4.70,1.65,.105,.09,gold)
   blade(3.02,6.83,3.16,5.85,1.51,.19,.10,gold,true)
   socket(3.17,7.36,1.42,.22,gold)
  elseif id=="ignis" then
   -- A flared furnace exhaust. A hot enamel edge under a cool flame
   -- separates the layered blades from the warm stage behind them.
   blade(.82,5.70,2.95,6.37,1.56,.54,.25,brass)
   for i=0,2 do
    local x,y=1.61+.53*i,5.94-.23*i
    local u,v=2.69+.69*i,7.85-.64*i
    blade(x,y,u,v,1.65+.21*i,.90,.23,if i==1 then azure else {36,52,93},true)
    blade(x,y-.28,u+.21,v-.36,1.52+.21*i,.31,.11,if i==1 then frost else {41,191,255},true)
    blade(x,y-.42,u+.28,v-.51,1.44+.21*i,.12,.11,gold)
   end
  elseif id=="leviathan" then
   -- Layered, swept gull plumage. Dark trailing tips pick out the wing
   -- against bright water, well behind the blade and paired horns.
   blade(.82,5.70,2.97,5.53,1.58,.55,.23,{28,94,119})
   blade(2.78,5.48,4.96,6.38,1.55,.72,.18,frost,true)
   blade(2.72,5.39,4.64,5.39,1.74,.65,.22,{152,198,220},true)
   blade(2.69,5.28,4.17,4.52,1.93,.68,.18,frost,true)
   blade(4.24,5.72,5.12,6.09,1.43,.34,.13,ink,true)
   blade(3.96,5.15,4.91,5.08,1.63,.27,.13,ink,true)
   blade(3.52,4.65,4.38,4.26,1.81,.28,.13,ink,true)
   blade(1.25,5.54,3.03,5.37,1.42,.16,.14,gold)
  elseif id=="conductor" then
   -- A broken solar arc floats behind the three rows of swinging bells.
   blade(.82,5.70,2.03,7.18,1.58,.25,.19,{106,60,177})
   blade(1.88,7.10,3.00,7.48,1.61,.35,.18,gold)
   blade(2.90,7.5,3.81,6.29,1.61,.29,.18,gold)
   blade(3.74,6.38,3.60,4.97,1.61,.27,.18,gold)
   blade(3.61,5.04,2.04,3.22,1.61,.30,.18,gold,true)
   blade(3.65,6.19,4.75,6.70,1.66,.44,.16,{188,141,253},true)
   blade(3.63,5.91,4.43,5.18,1.66,.35,.16,{188,141,253},true)
  end
 end
 return count
end
function Appearance.Build(parent,id,center,alive,pause,visualScale)
 local scale=Appearance.Scale(visualScale)
 local entries=Data[id];if not entries then return false,"unknown" end
 local count,sinceYield=0,0
 for _,entry in ipairs(entries) do
  if not alive() then return false,"canceled" end
  local color=Color3.fromRGB(table.unpack(entry.color))
  if entry.kind=="Surface" then
   for _,face in ipairs(entry.triangles) do
    if not alive() then return false,"canceled" end
    local a=Vector3.new(table.unpack(entry.vertices[face[1]+1]))
    local b=Vector3.new(table.unpack(entry.vertices[face[2]+1]))
    local c=Vector3.new(table.unpack(entry.vertices[face[3]+1]))
    local added=triangle(parent,entry.name,a,b,c,color,entry.glow,entry,center,scale);count+=added;sinceYield+=added
    assert(count<=Appearance.MaxParts,"Boss visual part budget exceeded")
    if sinceYield>=32 then sinceYield=0;pause() end
   end
  else
   local p=Instance.new("Part");p.Name=entry.name;p.Size=Vector3.new(table.unpack(entry.size))*scale;p.Shape=Enum.PartType[entry.kind]
   p.CFrame=CFrame.new(center+Vector3.new(table.unpack(entry.position))*scale)*CFrame.new(0,0,0,table.unpack(entry.rotation))
   configure(p,parent,color,entry.glow,entry);count+=1;sinceYield+=1
   assert(count<=Appearance.MaxParts,"Boss visual part budget exceeded")
   if sinceYield>=32 then sinceYield=0;pause() end
  end
 end
 if not alive() then return false,"canceled" end
 if sinceYield>6 then pause();if not alive() then return false,"canceled" end end
 count+=regalia(parent,id,center,scale)
 assert(count<=Appearance.MaxParts,"Boss visual part budget exceeded")
 parent:SetAttribute("VisualScale",scale);parent:SetAttribute("GeometryPartCount",count);parent:SetAttribute("GeometryReady",true)
 return true,count
end
return Appearance
