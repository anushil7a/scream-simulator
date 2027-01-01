-- Bounded local accents over actual server warning markers, never damage geometry.
local Effects={MaxParts=24,Distance=140,Lifetime=.45}
local colors={aurelia=Color3.fromRGB(255,188,62),typhon=Color3.fromRGB(199,117,250),metronome=Color3.fromRGB(70,230,225),golem=Color3.fromRGB(194,153,98),ignis=Color3.fromRGB(70,175,255),leviathan=Color3.fromRGB(100,225,235),seagull=Color3.fromRGB(100,225,235),conductor=Color3.fromRGB(190,130,255)}
-- Violet warning fields can disappear against the Stage and Eclipse floors.
-- Keep the original colored band and true outer edge. The inner face shares
-- the server's depth-tested canvas, so it never draws over a player or a gap.
local function insetFace(marker)
 local length=marker.size.Z
 local width=marker.disk and length or marker.size.X
 -- Top-face canvas Y spans the lane width. Leave room for the server rim.
 local inset=math.min(.78,width*.18)
 local face=Instance.new("Frame")
 face.Name="WarningInset";face.Active=false;face.ZIndex=2;face.BorderSizePixel=0
 face.BackgroundColor3=Color3.fromRGB(21,14,35);face.BackgroundTransparency=.06
 face.AnchorPoint=Vector2.new(.5,.5);face.Position=UDim2.fromScale(.5,.5)
 face.Size=UDim2.fromScale(1-2*inset/length,1-2*inset/width)
 -- A continuous pale edge stays legible on both violet floors, including
 -- between beat accents. The inset leaves the original outer boundary clear.
 local keyline=Instance.new("UIStroke")
 keyline.Color=Color3.fromRGB(214,241,255)
 keyline.Thickness=marker.disk and 2 or 4
 keyline.Parent=face
 if marker.disk then
  local corner=Instance.new("UICorner")
  corner.CornerRadius=UDim.new(.5,0);corner.Parent=face
 end
 face.Parent=marker.surface
 return face
end
function Effects.Build(parent,id,markers,impact,sweepOrigin,style)
 local folder=Instance.new("Folder");folder.Name="BossAttackAccents";folder.Parent=parent
 local pieces={}
 local faces={}
 local onInset=false
 local enamel=id=="typhon" and Color3.fromRGB(255,227,185) or Color3.fromRGB(206,247,255)
 local ink=Color3.fromRGB(30,24,44)
 local marked=style and not impact
 local group=1
 local typhonWindup=id=="typhon" and not impact
 local function stroke(frame,size,color,flat)
  if #pieces>=Effects.MaxParts then return end
  local p=Instance.new("Part");p.Name="Accent";p.Size=impact and size*1.25 or size;p.CFrame=frame;p.Color=color
  -- Dark marks stay visible against the Stage's bright warning fill.
  p.Material=(id=="golem" or typhonWindup) and Enum.Material.Slate or Enum.Material.Neon
  if typhonWindup then p.Color=Color3.fromRGB(80,36,121) end
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Transparency=impact and .25 or .35
  if typhonWindup then p.Transparency=.08 end
  if flat then p.Material=Enum.Material.SmoothPlastic;p.Transparency=.1 end
  if marked then
   p.Material=Enum.Material.SmoothPlastic
   p.Color=onInset and enamel or ink
   p.Transparency=.16
  end
  p.Parent=folder;table.insert(pieces,{part=p,frame=frame,group=group})
 end
 -- At most six representative markers. Server warning retains the ENTIRE footprint.
 for i=1,math.min(6,#markers) do
  local marker=markers[i];local anchor=CFrame.new(marker.position+Vector3.new(0,.35,0));local color=colors[id] or colors.seagull
  if not marker.disk and marker.frame then anchor=anchor*marker.frame.Rotation end
  local width=marker.size and marker.size.X or 1
  local length=marker.size and marker.size.Z or 4
  group=i
  onInset=marked and (id=="typhon" or id=="conductor") and marker.surface
  if onInset then table.insert(faces,insetFace(marker)) end
  if sweepOrigin and not impact and id=="metronome" and marker.frame and width>=5 and length>=10 then
   -- Bracket the viewer once along the committed lane. Both tips point out
   -- across the short axis, including on the alternate sideways sweep.
   local limit=length/2-4.5
   local center=math.clamp(marker.frame:PointToObjectSpace(sweepOrigin).Z,-limit,limit)
   local sweepInk=Color3.fromRGB(22,61,79)
   for _,z in ipairs({center-3.2,center+3.2}) do
    for side=-1,1,2 do
     group=side==-1 and 1 or 2
     for arm=-1,1,2 do
      local pose=marker.frame*CFrame.new(side*1.32,.13,z+arm*.49)*CFrame.Angles(0,-arm*side*.69,0)
      stroke(pose,Vector3.new(.32,.06,1.4),sweepInk,true)
     end
    end
   end
   continue
  end
  -- All glyphs use the committed marker's local axes. Leave safe gaps empty.
  -- Keep a complete silhouette even when the windup arrives mid-countdown.
  if marked then
   local function line(x,z,w,d,yaw)
    stroke(anchor*CFrame.new(x,.02,z)*CFrame.Angles(0,yaw or 0,0),Vector3.new(w,.07,d),ink,true)
   end
   -- Each new pattern lights one complete glyph per beat. Keep every
   -- stroke inside its own marker, even on the shortest arena chords.
   if style=="Syncopation" then
    for j=1,4 do
     local z=(j-2.5)*length*.22
     line(0,z,2.45,.36)
     line(0,z+length*.04,1.45,.22)
    end
    continue
   elseif style=="GoldenFan" then
    for _,side in {-1,1} do
     local z=side*length*.23
     line(0,z,.30,length*.23)
     for _,tip in {-1,1} do
      line(tip*.47,z+length*.05,.32,1.8,-tip*.52)
     end
    end
    continue
   elseif style=="QuarryBreak" then
    -- Split stone, connected by a jagged seam.
    for j=1,6 do
     local run=length*.13
     local across=width*.33
     line(0,(j-3.5)*run,.43,math.sqrt(run*run+across*across),math.atan2(j%2==1 and across or -across,run))
    end
    continue
   elseif style=="DrumRoll" then
    for j=1,6 do
     local a=j*math.pi/3
     line(math.sin(a)*1.93,math.cos(a)*1.93,2.24,.62,a)
    end
    continue
   elseif style=="CinderTrail" then
    line(0,.4,.6,3.8)
    for _,side in {-1,1} do line(side*1.12,-.2,.45,2.9,side*.42) end
    line(0,-2.35,1.1,.72)
    continue
   elseif style=="Riptide" then
    -- Opposing currents. All four crests follow the committed local axis.
    for j=1,4 do
     local z=(j-2.5)*length*.22
     for _,side in {-1,1} do line(side*.67,z,1.7,.39,side*(i==1 and .6 or -.6)) end
    end
    continue
   elseif style=="EclipseChord" then
    for _,endSign in {-1,1} do
     for j=1,4 do
      local a=j*math.pi*.5+math.pi*.25
      line(math.sin(a)*.68,endSign*length*.3+math.cos(a)*.68,1.36,.36,a)
     end
    end
    continue
   elseif marker.disk then
    local count=style=="WooferSlam" and 16 or style=="Backdraft" and 8 or 4
    -- A four-sided bell mark needs diagonal clearance inside the disk.
    local r=length*(style=="BellCascade" and .26 or .38)
    for j=1,count do
     local a=(j-1)*2*math.pi/count
     group=style=="BellCascade" and math.ceil(i/2) or j
     local x,z=math.sin(a)*r,math.cos(a)*r
     if style=="WooferSlam" then
      line(x,z,2*r*math.tan(math.pi/count),.5,a)
     elseif style=="BellCascade" then
      line(x,z,2*r,.55,a)
     elseif style=="Backdraft" then
      line(x,z,.52,length*.17,a+.46)
     else
      -- Point out of the slam instead of implying a safe center.
      for _,side in {-1,1} do
       line(x+side*math.cos(a)*1.12,z-side*math.sin(a)*1.12,2.92,.62,a+side*.62)
      end
     end
    end
    continue
   elseif style=="FaultLine" then
    -- Two independently timed fractures follow the offset axes of the quake.
    local dz=length*.15
    local dx=width*.25
    for j=1,6 do
     line(0,(j-3.5)*dz,.47,math.sqrt(dz*dz+dx*dx),math.atan2(j%2==1 and dx or -dx,dz))
    end
    continue
   elseif style=="ResonanceKick" then
    for j=1,2 do
     group=j
     for side=-1,1,2 do line(side*1.1,(j-1.5)*2,2.6,.46,side*.48) end
    end
    continue
   elseif style=="OrganFlames" then
    -- Two four-stroke flames on each of three lanes fit the 24-part cap.
    for j=1,2 do
     local z=(j-1.5)*length*.42
     line(0,z,.38,4.8)
     line(0,z+2.7,1.94,.25)
     for side=-1,1,2 do line(side*.77,z+.62,.26,2.55,side*.27) end
    end
    continue
   elseif style=="BatonSweep" or style=="CutlassBroadside" then
    local baton=style=="BatonSweep"
    for j=1,6 do
     group=j<=3 and 1 or 2
     local t=(j-3.5)/3
     line(t*width*.41,baton and t*1.5 or 1.9*t*t-.9,width*.13,.44,baton and -.24 or -t*.36)
     if baton and j==6 then line(t*width*.41,t*1.5,.55,2.4,-.24) end
    end
    continue
   end
  end
  if id=="aurelia" then
   -- A three-pronged charge marker. Keep the narrow lanes and their gaps readable.
   local lanes=#markers>1
   for index=1,lanes and 2 or 1 do
    local depth=lanes and (index*2-3)*length*.21 or 0
    for prong=-1,1 do
     local center=prong==0
     local size=Vector3.new(.17,.14,length*(center and .10 or .066))
     stroke(anchor*CFrame.new(prong*width*.20,.12,depth-(center and length*.013 or 0)),size,color)
    end
   end
   continue
  elseif id=="typhon" then
   -- Hammered beats follow the cross; the slam places them around its inner ring.
   for j=1,4 do
    if marked then group=j end
    if marker.disk then
     local angle=(j-1)*math.pi/2
     local radius=length*.31
     stroke(anchor*CFrame.new(math.cos(angle)*radius,.12,math.sin(angle)*radius)
      *CFrame.Angles(0,-angle,0),Vector3.new(.38,.20,1.6),color)
    else
     stroke(anchor*CFrame.new(0,.12,(j-2.5)*length*.145),
      Vector3.new(width*.48,.20,.46),color)
    end
   end
   continue
  end
  for j=1,4 do
   local spread=not marker.disk and (j-2.5)*math.min(math.max(width,length)*.2,5) or 0
   local base=anchor*CFrame.new(width>length and spread or 0,0,width>length and 0 or spread)
   if marker.disk and id=="golem" then
    local a=j*math.pi/2;local radius=length*.3
    base=anchor*CFrame.new(math.sin(a)*radius,0,math.cos(a)*radius)
   end
   if id=="metronome" then
    local angle=j*math.pi/2
    stroke(base*CFrame.Angles(0,angle,0)*CFrame.new(0,.15,-.85),Vector3.new(.18,.18,1.1),color)
   elseif id=="golem" then
    stroke(base*CFrame.Angles(.2*j,j*1.57,.3)*CFrame.new(.5,0,.5),Vector3.new(.85,.65,1.1),color)
   elseif id=="ignis" then
    stroke(base*CFrame.new((j-2.5)*.3,.35+(j%2)*.2,0)*CFrame.Angles(0,0,(j-2.5)*.12),Vector3.new(.22,1.4+(j%2)*.8,.22),color)
   elseif id=="conductor" then
    local angle=j*math.pi/2
    stroke(base*CFrame.Angles(0,angle,0)*CFrame.new(0,.5,-.55)*CFrame.Angles(.35,0,0),Vector3.new(.20,1.4,.20),color)
   elseif (id=="leviathan" or id=="seagull") and width<length then
    -- Narrow twin-siren lanes carry repeated cyan arches, not blade slashes.
    -- Three strokes per arch; two lanes x four arches stays within24 parts.
    local arch=base*CFrame.new(0,.85,0)
    stroke(arch*CFrame.new(-.48,0,0)*CFrame.Angles(0,0,-.5),Vector3.new(.14,1.1,.14),color)
    stroke(arch*CFrame.new(.48,0,0)*CFrame.Angles(0,0,.5),Vector3.new(.14,1.1,.14),color)
    stroke(arch*CFrame.new(0,.5,0),Vector3.new(.5,.14,.14),color)
   else
    -- Cutlass arc: four angular silver/cyan blade streaks, no ocean serpent motif.
    stroke(base*CFrame.new((j-2.5)*.38,.4+math.sin(j*math.pi/5)*.4,0)*CFrame.Angles(0,0,(2.5-j)*.35),Vector3.new(1.5,.16,.16),j%2==0 and Color3.fromRGB(235,245,250) or color)
   end
  end
 end
 local effect={folder=folder,pieces=pieces,faces=faces}
 -- One-way contrast steps, never a flashing light or a moving hit boundary.
 -- Reduced motion simply retains the original, fully drawn glyph.
 function effect:Warn(beat,remaining,rhythm)
  local count=#rhythm
  local ring=style=="WooferSlam"
  local stage=ring and math.clamp(math.floor(16*(1-remaining/rhythm[1]))+1,0,16) or beat
  if self.stage==stage then return end
  self.stage=stage
  for _,entry in ipairs(self.pieces) do
   local threshold=ring and entry.group or (entry.group-1)%count+1
   local alpha=stage>=threshold and (not ring and beat<count and .19 or .04) or .42
   if entry.part.Transparency~=alpha then entry.part.Transparency=alpha end
  end
 end
 function effect:Step(age)
  if not impact then return end
  local transparency=math.clamp(.1+age/Effects.Lifetime*.9,0,1)
  local rise=Vector3.new(0,math.min(age,Effects.Lifetime)*2,0)
  for _,entry in ipairs(self.pieces) do
   entry.part.Transparency=transparency
   entry.part.CFrame=entry.frame+rise
  end
 end
 function effect:Destroy()
  self.folder:Destroy();table.clear(self.pieces)
  for _,face in self.faces do face:Destroy() end
  table.clear(self.faces)
 end
 return effect
end
return Effects
