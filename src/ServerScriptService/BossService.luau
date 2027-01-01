local Catalog=require(game:GetService("ReplicatedStorage").Shared.BossCatalog)
local Rules=require(game:GetService("ReplicatedStorage").Shared.BossRules)
local Patterns=require(game:GetService("ReplicatedStorage").Shared.BossPatterns)
local Motion=require(game:GetService("ReplicatedStorage").Shared.BossMotion)
local Service={}
-- Ground-relative heights in unscaled rig units, with clearance for both attack poses.
local nameplateHeight={
 metronome=10.6,aurelia=11.25,golem=10.25,typhon=11.5,ignis=10.5,leviathan=10.75,conductor=10.25,
}
local function phase(b,name,at)
 if b.phase~=name then
  b.phase=name;at=at or workspace:GetServerTimeNow()
  b.model:SetAttribute("BossState",name);b.model:SetAttribute("BossStateAt",at)
  b.model:SetAttribute("BossWindupUntil",name=="Windup" and at+b.spec.windup or 0)
 end
end
-- Combat may land between AI ticks. Expire the old fight before damage
-- can refresh lastHit, including any telegraph already committed to it.
local function resetIdle(b,now)
 if b.health<=0 or b.health>=b.spec.health or now-b.lastHit<=Catalog.ResetAfter then return end
 if b.warning then b.warning:Destroy();b.warning=nil end
 Rules.Reset(b,b.spec,now)
 table.clear(b.targets)
 b.recoverUntil=nil
 b.model:SetAttribute("BossHealth",b.health)
 phase(b,"Moving")
end
local function pose(b)
 local m=b.motion
 b.root.CFrame=CFrame.new(b.center+Vector3.new(m.x,b.spec.aimHeight,m.z))*CFrame.Angles(0,m.yaw,0)
end
local function part(parent,name,size,position,color)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Position=position;p.Color=color
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=parent;return p
end
local aureliaLaneEdge=Color3.fromRGB(72,49,33)
local insetWarningStyles={FaultLine=true,AnthemLanes=true,TridentThrust=true,TwinSirens=true,CutlassBroadside=true,BatonSweep=true}
for _,style in {"Syncopation","GoldenFan","QuarryBreak","Riptide","EclipseChord"} do insetWarningStyles[style]=true end
local insetWarningColor=Color3.fromRGB(42,31,34)
-- Preserve the dark physical boundary while lighting the inner quarry seam.
local faultRim=Color3.fromRGB(255,228,145)
local hot=Color3.fromRGB(255,255,255)
local ember=Color3.fromRGB(205,80,32)
local faultBand=ColorSequence.new({
 ColorSequenceKeypoint.new(0,hot),ColorSequenceKeypoint.new(.38,ember),
 ColorSequenceKeypoint.new(.46,ember),ColorSequenceKeypoint.new(.5,hot),
 ColorSequenceKeypoint.new(.54,ember),ColorSequenceKeypoint.new(.62,ember),
 ColorSequenceKeypoint.new(1,hot),
})
local laneEdgeColors={
 PendulumSweep=Color3.fromRGB(28,48,62),
 FaultLine=Color3.fromRGB(44,25,52),
 TwinSirens=Color3.fromRGB(37,44,54),
 OrganFlames=Color3.fromRGB(245,225,177),
 AnthemLanes=aureliaLaneEdge,
 TridentThrust=aureliaLaneEdge,
 TremorCross=Color3.fromRGB(230,194,255),
}
local escapeHints={
 Syncopation="Step between beats",GoldenFan="Move between rays",QuarryBreak="Leave the slabs",
 DrumRoll="Sidestep the drums",CinderTrail="Leave the embers",Riptide="Clear the X",EclipseChord="Slip between spokes",
 PendulumSweep="Leave the sweep lane",
 ResonanceKick="Avoid the kick zone",
 TridentThrust="Step back or aside",
 AnthemLanes="Step between lanes",
 TremorSlam="Leave the circle",
 TremorCross="Clear both lines",
 FaultLine="Clear both lines",
 WooferSlam="Leave the circle",
 OrganFlames="Step between lanes",
 Backdraft="Leave the circle",
 TwinSirens="Find the center gap",
 CutlassBroadside="Step back or aside",
 BellCascade="Step off the circles",
 BatonSweep="Step back or aside",
}
local function markLaneEdges(marker,color)
 local width,length=marker.Size.X,marker.Size.Z
 local thickness=.25
 local function edge(x,z,w,l)
  local p=part(marker,"LaneEdge",Vector3.new(w,.05,l),marker.Position,color)
  p.CFrame=marker.CFrame*CFrame.new(x,marker.Size.Y/2+.035,z)
  p.Material=Enum.Material.SmoothPlastic;p.CastShadow=false
 end
 for _,side in ipairs({-1,1}) do
  edge(side*(width-thickness)/2,0,thickness,length)
  edge(0,side*(length-thickness)/2,width-2*thickness,thickness)
 end
end
local function markWarningRim(marker,name,thickness)
 local rim=Instance.new("CylinderHandleAdornment")
 rim.Name=name
 rim.Adornee=marker
 rim.Color3=Color3.fromRGB(44,25,52)
 rim.Radius=marker.Size.Y/2
 rim.InnerRadius=rim.Radius-thickness
 rim.Angle=360
 rim.Height=.03
 rim.DoubleSided=true
 rim.AlwaysOnTop=false
 -- The warning cylinder's local +X is its top face.
 rim.CFrame=CFrame.new(marker.Size.X/2+.04,0,0)*CFrame.Angles(0,math.pi/2,0)
 rim.Parent=marker
end
function Service.new(parent,callbacks)
 local service={bosses={},callbacks=callbacks,cooldowns={}}
 local folder=Instance.new("Folder");folder.Name="BossEncounters";folder.Parent=parent
 service.folder=folder
 for _,spec in ipairs(Catalog.Entries) do
  local model=Instance.new("Model");model.Name=spec.id;model.Parent=folder
  local center=Vector3.new(spec.x,spec.y or 0,spec.z);local color=Color3.fromRGB(table.unpack(spec.color))
  local root=part(model,"Core",Vector3.new(5,7,4)*spec.scale,center+Vector3.new(0,spec.aimHeight,0),color)
  -- Ground-aligned enlarged anchor; client uses the same catalog scale/aimHeight.
  root.Transparency=1
  local segments=math.ceil(24*spec.radius/22)
  for i=1,segments do
   local a=i*2*math.pi/segments
   part(model,"Boundary",Vector3.new(1,.15,1),center+Vector3.new(math.cos(a)*spec.radius,.3,math.sin(a)*spec.radius),color).Material=Enum.Material.Neon
  end
  local board=Instance.new("BillboardGui");board.Name="BossNameplate";board.Size=UDim2.fromOffset(228,52)
  board.StudsOffsetWorldSpace=Vector3.new(0,nameplateHeight[spec.id]*spec.scale-spec.aimHeight,0)
  board.SizeOffset=Vector2.new(0,.5);board.AlwaysOnTop=false;board.MaxDistance=90;board.Parent=root
  local label=Instance.new("TextLabel");label.Name="NameAndLevel";label.Size=UDim2.new(1,-16,0,44);label.Position=UDim2.fromOffset(8,4);label.BackgroundTransparency=.25;label.BackgroundColor3=Color3.fromRGB(20,20,35);label.TextColor3=color;label.TextSize=14;label.TextWrapped=true;label.Text=spec.name.." · Lv "..spec.level;label.Parent=board
  local corner=Instance.new("UICorner");corner.Parent=label
  local b=Rules.New(spec);b.spec=spec;b.model=model;b.root=root;b.center=center;b.label=label;b.targets={};b.motion=Motion.New();phase(b,"Idle")
  model:SetAttribute("BossMaxHealth",spec.health);model:SetAttribute("BossHealth",b.health)
  if spec.stadium then model:SetAttribute("BossStadium",true) end
  table.insert(service.bosses,b)
 end
 function service:Valid(b,p,now)
  local c=self.callbacks.context(p,now)
  if not c or not Rules.ValidLevel(c.level) or (c.inPvp and not b.spec.stadium) then return nil end
  local d=c.position-b.center
  if d.X~=d.X or d.Y~=d.Y or d.Z~=d.Z or math.abs(d.Y)>b.spec.engageHeight or d.X*d.X+d.Z*d.Z>b.spec.radius*b.spec.radius then return nil end
  return c
 end
 function service:CanHit(b,p,now) return b.health>0 and now>=b.readyAt and self:Valid(b,p,now)~=nil end
 function service:RewardDeadlines(userId)
  local deadlines
  for _,b in ipairs(self.bosses) do
   local cooldown=self.cooldowns[b.spec.id..":"..userId]
   if cooldown then
    deadlines=deadlines or {}
    deadlines[b.spec.id]=cooldown.displayUntil
   end
  end
  return deadlines
 end
 function service:Hit(b,p,damage,now)
  if b.health<=0 or now<b.readyAt then return 0 end
  local c=self:Valid(b,p,now)
  if not c then return 0 end
  resetIdle(b,now)
  local actual=Rules.Hit(b,b.spec,p.UserId,c.identity,damage,now,c.level)
  if actual>0 then
   b.model:SetAttribute("BossHealth",b.health)
   -- One visual reaction per burst. Only a validated hit supplies a direction.
   if b.health>0 and now>=(b.nextFlinch or 0) then
    b.nextFlinch=now+.55
    local offset=c.position-b.root.Position
    local flat=Vector3.new(offset.X,0,offset.Z)
    b.model:SetAttribute("BossHitDirection",if flat.Magnitude>.05 then flat/flat.Magnitude else nil)
    b.model:SetAttribute("BossHitAt",workspace:GetServerTimeNow())
   end
  end
  if b.health<=0 then
   b.readyAt=now+Catalog.Respawn
   -- Publish the clock-relative deadline in the epoch the client can read.
   b.model:SetAttribute("BossRespawnAt",workspace:GetServerTimeNow()+(b.readyAt-os.clock()))
   phase(b,"Defeated")
   if b.warning then b.warning:Destroy();b.warning=nil end;b.strike=nil
   -- A temporary solo kill must not spend a real reward cooldown.
   if c.practice then table.clear(b.credit) end
   for id,entry in pairs(b.credit) do
    local player=self.callbacks.player(id);local identity=player and self.callbacks.rewardIdentity(player)
    local key=b.spec.id..":"..id
    if identity and Rules.Eligible(entry,identity,b.spec,now) then
     local cooldown=self.cooldowns[key]
     local remaining=cooldown and cooldown.expiresAt-now or 0
     if remaining>0 then
      self.callbacks.rewardCoolingDown(player,b.spec,remaining)
     else
      local expiresAt=now+Catalog.RewardCooldown
      self.cooldowns[key]={expiresAt=expiresAt,displayUntil=workspace:GetServerTimeNow()+(expiresAt-os.clock())}
      self.callbacks.reward(player,b.spec,math.min(1,entry.damage/b.spec.health))
     end
    end
   end
   b.credit={};table.clear(b.targets)
  end
  return actual
 end
 function service:Step(now)
  if now<(self.nextStep or 0) then return end;self.nextStep=now+.1
  local dt=math.clamp(now-(self.lastStep or now),0,.25);self.lastStep=now
  if not self.sharedCooldowns then
   for key,cooldown in pairs(self.cooldowns) do if now>=cooldown.expiresAt then self.cooldowns[key]=nil end end
  end
  for _,b in ipairs(self.bosses) do
   if b.health<=0 then
    if now>=b.readyAt then
     Rules.Reset(b,b.spec,now);b.model:SetAttribute("BossHealth",b.health)
     b.model:SetAttribute("BossRespawnAt",nil)
     b.motion=Motion.New();pose(b);phase(b,"Idle")
    end
    continue
   end
   resetIdle(b,now)
   if not b.strike then
    if now<(b.recoverUntil or 0) then phase(b,"Recovery")
    else Motion.Step(b.motion,b.spec,dt);pose(b);phase(b,"Moving") end
   end
   local targets=b.targets;table.clear(targets)
   if next(b.credit)==nil and not b.strike then continue end
   local committed=b.strike and b.strike.participants
   local hasParticipant=false
   for id,entry in pairs(b.credit) do
    local p=self.callbacks.player(id)
    if not p or self.callbacks.rewardIdentity(p)~=entry.identity or now-entry.at>Catalog.CreditExpiry then
     b.credit[id]=nil
    else
     -- Leaving the ring or losing combat eligibility does not erase damage already dealt.
     local c=self:Valid(b,p,now)
     if c then
      table.insert(targets,{player=p,context=c})
      -- Credit survives a character change. A committed hazard only belongs
      -- to the avatar that received its full warning, even in a party.
      if committed and b.strike.characters[id]~=p.Character then committed[id]=nil end
      if committed and committed[id]==c.identity then hasParticipant=true end
     end
    end
   end
   -- Late entrants get their own full tell and cannot keep this one alive.
   if committed and not hasParticipant then
    if b.warning then b.warning:Destroy();b.warning=nil end
    b.strike=nil;b.nextAttack=now+2;b.recoverUntil=now+b.spec.recovery;phase(b,"Recovery")
   end
   if b.strike then
    if now>=b.strike.at then
     local strike=b.strike;b.strike=nil;b.recoverUntil=now+b.spec.recovery;phase(b,"Recovery")
     b.model:SetAttribute("BossAttackImpactAt",workspace:GetServerTimeNow())
     b.model:SetAttribute("BossAttackImpactSerial",strike.serial)
     if b.warning then b.warning:Destroy();b.warning=nil end
     local damage=strike.kind=="Melee" and b.spec.meleeDamage or b.spec.damage
     for _,t in ipairs(targets) do
      local d=t.context.position-b.center
      if strike.participants[t.player.UserId]==t.context.identity then
       local inside=Patterns.Hits(strike,d.X,d.Z)
       if self.counter and strike.marked and strike.marked[t.player.UserId] then
        self.counter(t.player,b,strike,now,d,inside)
       end
       if inside then self.callbacks.damage(t.player,damage,now,b,strike) end
      end
     end
    end
   elseif #targets>0 and now>=b.nextAttack then
    table.sort(targets,function(a,c) return a.player.UserId<c.player.UserId end)
    b.turn=(b.turn or 0)+1
    local first=(b.turn-1)%#targets
    local m=b.motion
    local function groundAim(t)
     local d=t.context.position-b.center
     return d.X-m.x,d.Z-m.z
    end
    local x,z=groundAim(targets[first+1])
    -- Aim rotation follows all turns. Pattern variation follows the ranged
    -- strikes that actually committed, including any skipped melee slots.
    local rangedTurn=2*(b.rangedAttacks or 0)+1
    local patternTurn=b.turn%2==0 and b.turn or rangedTurn
    local strike=Patterns.Build(b.spec.id,patternTurn,x,z,b.spec.radius,b.spec.moveLeash)
    if strike.kind=="Melee" then
     -- Prefer a melee tell only when it has a reachable participant. Keep
     -- target rotation deterministic; nobody follows the tell after commit.
     local found=false
     for i=0,#targets-1 do
      local tx,tz=groundAim(targets[(first+i)%#targets+1])
      local candidate=Patterns.Build(b.spec.id,b.turn,tx,tz,b.spec.radius,b.spec.moveLeash)
      if Patterns.Hits(candidate,tx,tz) then strike=candidate;found=true;break end
     end
     if not found then strike=Patterns.Build(b.spec.id,rangedTurn,x,z,b.spec.radius,b.spec.moveLeash) end
    end
    if strike.kind=="Ranged" then b.rangedAttacks=(b.rangedAttacks or 0)+1 end
    -- Use the pattern's committed aim even when the target overlaps the core.
    m.yaw=math.atan2(-strike.aimX,-strike.aimZ)
    pose(b)
    -- Commit the ground shapes once. Never follow a target during the tell.
    for _,shape in ipairs(strike.shapes) do shape.x+=m.x;shape.z+=m.z end
    strike.x=m.x;strike.z=m.z;strike.participants={};strike.characters={}
    b.attackSerial=(b.attackSerial or 0)+1;strike.serial=b.attackSerial
    local targetAttribute=Rules.WarningTargetAttribute(b.spec.id)
    strike.marked={}
    for _,target in ipairs(targets) do
     local delta=target.context.position-b.center
     if self.counter and Patterns.Hits(strike,delta.X,delta.Z) then strike.marked[target.player.UserId]=true end
     strike.participants[target.player.UserId]=target.context.identity
     -- The current character and serial scope this hint to one committed strike.
     local character=target.player.Character
     strike.characters[target.player.UserId]=character
     if character then character:SetAttribute(targetAttribute,strike.serial) end
    end
    local startAt=workspace:GetServerTimeNow()
    -- Save the outgoing patrol epoch before the windup replaces BossStateAt.
    b.model:SetAttribute("BossApproachAt",b.phase=="Moving" and b.model:GetAttribute("BossStateAt") or nil)
    b.model:SetAttribute("BossAttackKind",strike.kind)
    b.model:SetAttribute("BossAttackStyle",strike.style)
    b.model:SetAttribute("BossAttackStartAt",startAt)
    b.model:SetAttribute("BossAttackAt",startAt+b.spec.windup)
    b.model:SetAttribute("BossAttackSerial",strike.serial)
    phase(b,"Windup",startAt)
    strike.at=now+b.spec.windup;b.strike=strike;b.nextAttack=now+b.spec.interval
    local warning=Instance.new("Folder");warning.Name="DodgeWarning"
    warning:SetAttribute("BossAttackSerial",strike.serial)
    warning:SetAttribute("BossMarkerCount",#strike.shapes)
    local hint=escapeHints[strike.style]
    if hint then
     warning:SetAttribute("BossAttackHint",hint)
     -- The HUD follows the same fixed arena bounds as combat eligibility.
     warning:SetAttribute("BossHintCenter",b.center)
     warning:SetAttribute("BossHintRange",b.spec.radius)
     warning:SetAttribute("BossHintHeight",b.spec.engageHeight)
    end
    local edgeColor=laneEdgeColors[strike.style]
    local fillAlpha=strike.kind=="Melee" and .27 or .45
    for ordinal,shape in ipairs(strike.shapes) do
     -- These two flat stages end at center.Y. Seat their opaque warning
     -- inlays 0.09 studs above the deck so they don't cut through boots.
     local flatDeck=b.spec.id=="typhon" or b.spec.id=="conductor"
     local pos=b.center+Vector3.new(shape.x,flatDeck and .03 or .5,shape.z)
     local size=shape.kind=="disk" and Vector3.new(.12,shape.radius*2,shape.radius*2) or Vector3.new(shape.width,.12,shape.length)
     local marker=part(warning,"Hazard",size,pos,Color3.fromRGB(table.unpack(b.spec.color)))
     marker:SetAttribute("BossMarkerIndex",ordinal)
     if shape.kind=="disk" then marker.Shape=Enum.PartType.Cylinder;marker.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2)
     else marker.CFrame=CFrame.new(pos)*CFrame.Angles(0,shape.angle,0) end
     -- A horizontal surface keeps the fill out of a camera below the warning.
     marker.Transparency=1;marker.CastShadow=false
     local disk=shape.kind=="disk"
     local surface=Instance.new("SurfaceGui")
     surface.Name=strike.style.."Top"
     -- The cylinder's positive X face points up after its quarter turn.
     surface.Face=disk and Enum.NormalId.Right or Enum.NormalId.Top
     surface.AlwaysOnTop=false;surface.Active=false;surface.LightInfluence=0
     if strike.style~="PendulumSweep" then surface.Brightness=2.5 end
     local fill=Instance.new("Frame")
     fill.Name="Fill";fill.Size=UDim2.fromScale(1,1);fill.BorderSizePixel=0
     fill.BackgroundColor3=marker.Color;fill.BackgroundTransparency=fillAlpha
     if disk then
      surface.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
      surface.CanvasSize=Vector2.new(128,128)
      local corner=Instance.new("UICorner")
      corner.CornerRadius=UDim.new(.5,0);corner.Parent=fill
     elseif insetWarningStyles[strike.style] then
      surface.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
      surface.PixelsPerStud=12
      local outline=Instance.new("UIStroke")
      outline.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
      outline.BorderStrokePosition=Enum.BorderStrokePosition.Inner
      outline.LineJoinMode=Enum.LineJoinMode.Miter
      outline.Thickness=5;outline.Color=insetWarningColor
      if strike.style=="FaultLine" then
       outline.Color=faultRim
       -- On the top face, local canvas Y spans the lane width.
       local seam=Instance.new("UIGradient")
       seam.Rotation=90;seam.Color=faultBand;seam.Parent=fill
      end
      outline.Parent=fill
     end
     fill.Parent=surface;surface.Parent=marker
     if edgeColor then markLaneEdges(marker,edgeColor) end
     if strike.style=="BellCascade" then markWarningRim(marker,"BellRim",.28) end
     if strike.style=="DrumRoll" or strike.style=="CinderTrail" then markWarningRim(marker,"PulseRim",.28) end
     if strike.style=="TremorSlam" then markWarningRim(marker,"TremorRim",.4) end
     if strike.style=="WooferSlam" then markWarningRim(marker,"WooferRim",.4) end
     if strike.style=="Backdraft" then markWarningRim(marker,"BackdraftRim",.4) end
    end
    warning.Parent=b.model;b.warning=warning
   end
  end
 end
 return service
end
return Service
