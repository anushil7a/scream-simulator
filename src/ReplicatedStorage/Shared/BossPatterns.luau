-- Fixed ground shapes: identical math for warning geometry and authoritative damage.
-- No tracking, asynchronous damage, body collisions or client-reported targets.
local Patterns={}
local function disk(x,z,r) return {kind="disk",x=x,z=z,radius=r} end
local function bar(x,z,w,l,a) return {kind="bar",x=x,z=z,width=w,length=l,angle=a} end
function Patterns.Build(id,turn,x,z,radius,leash)
 local a=math.atan2(x,z);local shapes={};local name,style,push
 local melee=turn%2==0
 local function forward(distance,width,length)
  return bar(math.sin(a)*distance,math.cos(a)*distance,width,length,a)
 end
 -- All corners, even at worst orientation, fit outside a reserved patrol
 -- margin. Isolated review places may override radius independently of live.
 local room=math.max(1,(radius or 22)-(leash or 4)-.5)
 local function lane(offset,width,angle)
  local edge=math.abs(offset)+width/2
  local length=2*math.sqrt(math.max(0,room*room-edge*edge))
  return bar(math.cos(angle)*offset,-math.sin(angle)*offset,width,length,angle)
 end
 -- Every third ranged commitment adds a new counter. Server-side melee
 -- fallbacks advance this same sequence. No extra damage ticks or tracking.
 -- The smallest surveyed floor leaves 17.5 studs after the patrol margin.
 -- Smaller custom previews keep the base cast instead of clipping new slabs.
 if turn%6==5 and room>=17.5 then
  local distance=math.sqrt(x*x+z*z)
  local sx,sz=math.sin(a),math.cos(a)
  if id=="metronome" then
   name="Syncopation · step between beats";style="Syncopation"
   -- Two transverse beats, with five clear studs between their borders.
   local first=math.min(distance,room-2.25)
   shapes={lane(-first,4,a+math.pi/2),lane(9-first,4,a+math.pi/2)}
  elseif id=="aurelia" then
   name="Golden fan · move between rays";style="GoldenFan"
   -- Throw the prongs forward only. The gaps widen away from the hand.
   local reach=math.sqrt(room*room-1.75^2)
   for i=-1,1 do
    local heading=a+i*.55
    table.insert(shapes,bar(math.sin(heading)*reach*.5,math.cos(heading)*reach*.5,3.5,reach,heading))
   end
  elseif id=="golem" then
   name="Quarry break · leave the slabs";style="QuarryBreak"
   -- Stagger two fracture plates around the main block. Shorten the
   -- approach at the arena rim, never push a corner off the floor.
   for i=-1,1 do
    local offset=i*11
    local width=i==0 and 8 or 6
    local far=math.sqrt(room^2-(math.abs(offset)+width*.5)^2)
    local depth=math.min(distance+i*5,far-4)
    table.insert(shapes,bar(depth*sx+offset*sz,depth*sz-offset*sx,width,8,a))
   end
  elseif id=="typhon" then
   name="Drum roll · sidestep the drums";style="DrumRoll"
   -- Four skins in a single marching file. Only the accents count down.
   local start=math.min(distance,room-3.5)
   local spacing=math.min(8,(start+room-3.5)/3)
   for i=0,3 do
    local depth=start-spacing*i
    table.insert(shapes,disk(depth*sx,depth*sz,3.5))
   end
  elseif id=="ignis" then
   name="Cinder trail · leave the embers";style="CinderTrail"
   -- A serpentine trail of coals behind the ignition point.
   local start=math.min(distance,room-3.75)
   local spacing=math.min(6,(start+math.sqrt((room-3.75)^2-4^2))/4)
   for i=0,4 do
    local depth=start-spacing*i
    local offset=i==0 and 0 or i%2==1 and 4 or -4
    table.insert(shapes,disk(depth*sx+offset*sz,depth*sz-offset*sx,3.75))
   end
  elseif id=="leviathan" then
   name="Riptide · clear the X";style="Riptide"
   -- Crossing currents meet at the locked target, not the Captain.
   local depth=math.min(distance,room-2)
   for _,angle in {-math.pi/4,math.pi/4} do
    table.insert(shapes,lane(-depth*math.sin(angle),4,a+angle))
   end
  elseif id=="conductor" then
   name="Eclipse chord · slip between spokes";style="EclipseChord"
   for i=0,2 do table.insert(shapes,lane(0,3.5,a+i*math.pi/3)) end
  end
 elseif id=="metronome" then
  if melee then
   name="Resonance kick · step back or aside";style="ResonanceKick";push=4
   shapes={forward(5.5,8,8)}
  else
   name="Pendulum sweep · step sideways";style="PendulumSweep"
   local across=(turn-1)/2%2==1
   -- The sideways variant crosses the target's committed position. Keep a
   -- margin inside the reserved circle so its ends stay on the arena floor.
   local offset=across and -math.min(math.sqrt(x*x+z*z),math.max(0,room-3)) or 0
   shapes={lane(offset,5,a+(across and math.pi/2 or 0))}
  end
 elseif id=="golem" then
  if melee then
   name="Woofer slam · leave the circle";style="WooferSlam";push=6.5
   shapes={disk(0,0,12)}
  else
   name="Fault-line quake · find a corner";style="FaultLine"
   -- Keep the quarry grid, but commit the nearer axis through the challenger.
   local maxOffset=math.max(0,room-3)
   if math.abs(x)<=math.abs(z) then
    shapes={lane(math.clamp(x,-maxOffset,maxOffset),6,0),lane(0,6,math.pi/2)}
   else
    shapes={lane(0,6,0),lane(math.clamp(-z,-maxOffset,maxOffset),6,math.pi/2)}
   end
  end
 elseif id=="ignis" then
  if melee then
   name="Backdraft stomp · leave the circle";style="Backdraft";push=5
   shapes={disk(0,0,10)}
  else
   name="Organ flames · slip between lanes";style="OrganFlames"
   -- Train the center flame lane on the selected participant from the current
   -- patrol position. The flanking lanes leave fixed gaps for a sidestep.
   for i=-1,1 do table.insert(shapes,lane(i*8,3.5,a)) end
  end
 elseif id=="leviathan" then
  -- Stable encounter key; the visible captain replaces the former sea creature.
  if melee then
   name="Cutlass broadside · step back or aside";style="CutlassBroadside";push=5.5
   shapes={forward(8,24,5)}
  else
   name="Twin sirens · find the center gap";style="TwinSirens"
   -- Lead the fixed shoulder lane onto the chosen player, not the safe gap.
   -- At point-blank range the gap remains a legitimate escape route.
   local distance=math.sqrt(x*x+z*z)
   if distance>=8 then a-=math.asin(6/distance) end
   for _,side in ipairs({-1,1}) do table.insert(shapes,lane(side*6,4,a)) end
  end
 elseif id=="aurelia" then
  if melee then
   name="Trident thrust · step back or aside";style="TridentThrust";push=4.5
   shapes={forward(8,11,15)}
  else
   name="Anthem trident · slip between lanes";style="AnthemLanes"
   for i=-1,1 do table.insert(shapes,lane(i*8,3.5,a)) end
  end
 elseif id=="typhon" then
  if melee then
   name="Mace slam · leave the circle";style="TremorSlam";push=6
   shapes={disk(0,0,13)}
  else
   name="Tremor drums · find a corner";style="TremorCross"
   shapes={lane(0,7,a),lane(0,7,a+math.pi/2)}
  end
 elseif id=="conductor" then
  if melee then
   name="Baton sweep · step back or aside";style="BatonSweep";push=6
   shapes={forward(7,15,7)}
  else
   name="Step off the circles";style="BellCascade"
   for i=1,6 do local t=i*math.pi/3+((turn-1)/2%2)*math.pi/6;table.insert(shapes,disk(math.sin(t)*(room-4.5),math.cos(t)*(room-4.5),4.5)) end
  end
 end
 return {shapes=shapes,name=name,style=style,kind=melee and "Melee" or "Ranged",push=push,aimX=math.sin(a),aimZ=math.cos(a)}
end
function Patterns.Contains(shape,x,z)
 x-=shape.x;z-=shape.z
 if shape.kind=="disk" then return x*x+z*z<=shape.radius*shape.radius end
 local c,s=math.cos(shape.angle),math.sin(shape.angle)
 return math.abs(c*x-s*z)<=shape.width/2 and math.abs(s*x+c*z)<=shape.length/2
end
function Patterns.Hits(pattern,x,z)
 for _,shape in ipairs(pattern.shapes) do if Patterns.Contains(shape,x,z) then return true end end
 return false
end
return Patterns
