-- One animated rig per attacker. Parts are pooled across attacks, never per pulse.
local Style=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BeamStyle"))
local Visuals={}
local pool,live={},{}
local spareVfx={}
local allocated=0
-- Reserve five core Parts per admitted beam and one local confirmed-hit burst.
local coreLimit,contactLimit=24*5,16
local limits={core=coreLimit,contact=contactLimit,detail=Style.MaxParts-coreLimit-contactLimit}
local inUse={core=0,contact=0,detail=0}
local partKind={}
local white=Color3.fromRGB(245,252,255)
local black=Color3.fromRGB(0,0,0)
local importedWidthFraction=.6
local isRoblox=typeof(game)=="Instance"
local cachedTemplatesFolder=nil
local function getVfxTemplates()
 if not isRoblox then return nil end
 if cachedTemplatesFolder and cachedTemplatesFolder.Parent then return cachedTemplatesFolder end
 local rs=game:GetService("ReplicatedStorage")
 cachedTemplatesFolder=rs and rs:FindFirstChild("VfxTemplates") or nil
 return cachedTemplatesFolder
end
local function styleColor(rgb,fallback)
 if not rgb then return fallback end
 return Color3.fromRGB(rgb[1],rgb[2],rgb[3])
end
local function makeAnchorPart(name)
 local p=Instance.new("Part")
 p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 p.Transparency=1;p.Size=Vector3.new(.2,.2,.2)
 return p
end
local function disablePhysics(inst)
 if inst:IsA("BasePart") then
  inst.Anchored=true;inst.CanCollide=false;inst.CanTouch=false;inst.CanQuery=false;inst.CastShadow=false
 end
end
local function scaleNumberSequence(seq,factor)
 local kps=seq.Keypoints
 local out=table.create(#kps)
 for i,kp in ipairs(kps) do
  out[i]=NumberSequenceKeypoint.new(kp.Time,kp.Value*factor,kp.Envelope*factor)
 end
 return NumberSequence.new(out)
end
local function scaleNumberRange(rng,factor)
 return NumberRange.new(rng.Min*factor,rng.Max*factor)
end
local function destroyVfx(rig)
 local vfx=rig.vfx
 if not vfx then return end
 rig.vfx=nil
 if vfx.root then vfx.root:Destroy() end
end
local function trackBeam(vfx,beam,isCore,minLightEmission)
 beam.LightEmission=math.max(beam.LightEmission,minLightEmission or 0)
 table.insert(vfx.beams,{
  inst=beam,
  baseW0=beam.Width0,
  baseW1=beam.Width1,
  baseCurve0=beam.CurveSize0,
  baseCurve1=beam.CurveSize1,
  baseTextureSpeed=beam.TextureSpeed,
  baseLightEmission=beam.LightEmission,
  isCore=isCore,
 })
end
local function trackEmitter(vfx,emitter,isCore,minLightEmission,maxRate)
 if minLightEmission then emitter.LightEmission=math.max(emitter.LightEmission,minLightEmission) end
 local rate=maxRate and math.min(emitter.Rate,maxRate) or emitter.Rate
 emitter.Rate=rate
 emitter.LockedToPart=true
 -- Imported camera-depth offsets pull smoke away from the shaft at oblique angles.
 emitter.ZOffset=0
 local maxSize=.001
 for _,kp in ipairs(emitter.Size.Keypoints) do
  maxSize=math.max(maxSize,kp.Value+kp.Envelope)
 end
 -- Locking follows the anchor but does not cancel the source's own motion.
 -- At the maximum column speed scale (1.5) allow 0.6 studs of drift.
 emitter.Acceleration=Vector3.zero
 emitter.VelocityInheritance=0
 local drift=math.max(math.abs(emitter.Speed.Min),math.abs(emitter.Speed.Max))*emitter.Lifetime.Max
 if drift>.4 then emitter.Speed=scaleNumberRange(emitter.Speed,.4/drift) end
 table.insert(vfx.emitters,{
  inst=emitter,
  baseSize=emitter.Size,maxSize=maxSize,
  baseSpeed=emitter.Speed,
  baseRate=rate,
  isCore=isCore,
 })
end
local function buildStarterVfx(template)
 local clone=template:Clone()
 local root=Instance.new("Model");root.Name="BeamVfx_starter"
 local startAnchor=makeAnchorPart("StartAnchor");startAnchor.Parent=root
 local endAnchor=makeAnchorPart("EndAnchor");endAnchor.Parent=root
 local startAtt=Instance.new("Attachment");startAtt.Name="StartAtt";startAtt.Parent=startAnchor
 local endAtt=Instance.new("Attachment");endAtt.Name="EndAtt";endAtt.Parent=endAnchor
 local vfx={styleId="starter",root=root,startAnchor=startAnchor,endAnchor=endAnchor,beams={},emitters={},meshes={},attOffsets={}}
 local srcPart=clone:FindFirstChild("Part")
 local srcEnd=clone:FindFirstChild("Part1")
 if srcPart then
  local att=srcPart:FindFirstChildOfClass("Attachment")
  if att then
   att.CFrame=CFrame.identity;att.Parent=startAnchor
   for _,em in ipairs(att:GetChildren()) do
    if em:IsA("ParticleEmitter") then trackEmitter(vfx,em,false) end
   end
  end
  local beamIdx=0
  for _,ch in ipairs(srcPart:GetChildren()) do
   if ch:IsA("Beam") then
    beamIdx+=1
    ch.Attachment0=startAtt;ch.Attachment1=endAtt;ch.Parent=startAnchor
    -- Fade the cut edges of the seven overlapping starter ribbons.
    ch.Transparency=NumberSequence.new({
     NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(.09,.25),
     NumberSequenceKeypoint.new(.68,.36), NumberSequenceKeypoint.new(1,1),
    })
    trackBeam(vfx,ch,beamIdx<=2,.7)
   end
  end
 end
 if srcEnd then
  local att=srcEnd:FindFirstChildOfClass("Attachment")
  if att then
   att.CFrame=CFrame.identity;att.Parent=endAnchor
   for _,em in ipairs(att:GetChildren()) do
    if em:IsA("ParticleEmitter") then trackEmitter(vfx,em,false) end
   end
  end
 end
 clone:Destroy()
 return vfx
end
local function fadeRibbons(vfx,secondary,core)
 for _,entry in ipairs(vfx.beams) do
  local opacity=secondary
  if entry.isCore then opacity=core end
  if opacity then
   local points=entry.inst.Transparency.Keypoints
   local faded=table.create(#points)
   for i,kp in ipairs(points) do
    faded[i]=NumberSequenceKeypoint.new(kp.Time,1-(1-kp.Value)*opacity,kp.Envelope*opacity)
   end
   entry.inst.Transparency=NumberSequence.new(faded)
  end
 end
end
local function buildFireBeamVfx(template)
 local clone=template:Clone()
 local root=Instance.new("Model");root.Name="BeamVfx_firebeam"
 local startAnchor=makeAnchorPart("StartAnchor");startAnchor.Parent=root
 local endAnchor=makeAnchorPart("EndAnchor");endAnchor.Parent=root
 local midAnchor=makeAnchorPart("MidAnchor");midAnchor.Parent=root
 local startAtt=Instance.new("Attachment");startAtt.Name="StartAtt";startAtt.Parent=startAnchor
 local endAtt=Instance.new("Attachment");endAtt.Name="EndAtt";endAtt.Parent=endAnchor
 local vfx={styleId="firebeam",root=root,startAnchor=startAnchor,endAnchor=endAnchor,midAnchor=midAnchor,beams={},emitters={},meshes={},attOffsets={},slashes={}}
 local outerMesh=clone:FindFirstChild("Beam")
 local innerMesh=outerMesh and outerMesh:FindFirstChild("Beam")
 local rotXtoNegZ=CFrame.Angles(0,math.pi/2,0)
 if outerMesh then
  local beamIdx=0
  for _,ch in ipairs(outerMesh:GetChildren()) do
   if ch:IsA("Beam") then
    beamIdx+=1
    ch.Attachment0=startAtt;ch.Attachment1=endAtt;ch.Parent=startAnchor
    trackBeam(vfx,ch,beamIdx<=2,.45)
   elseif ch:IsA("ParticleEmitter") then
    ch.Parent=midAnchor
    trackEmitter(vfx,ch,false,.15,18)
   elseif ch:IsA("Attachment") and ch.Name=="Start" then
    for _,sub in ipairs(ch:GetChildren()) do
     if sub:IsA("Attachment") then
      sub.CFrame=rotXtoNegZ;sub.Parent=startAnchor
      for _,em in ipairs(sub:GetChildren()) do
       if em:IsA("ParticleEmitter") then trackEmitter(vfx,em,false,.1,18) end
      end
     elseif sub:IsA("ParticleEmitter") then
      local muzzleAtt=Instance.new("Attachment");muzzleAtt.CFrame=rotXtoNegZ;muzzleAtt.Parent=startAnchor
      sub.Parent=muzzleAtt
      trackEmitter(vfx,sub,false,.1,14)
     end
    end
   end
  end
 end
 if innerMesh then
  local windHolder=innerMesh:FindFirstChild("WindBeamHolder")
  if windHolder then
   local a1,a2=windHolder:FindFirstChild("a1"),windHolder:FindFirstChild("a2")
   local a3,a4=windHolder:FindFirstChild("a3"),windHolder:FindFirstChild("a4")
   if a1 and a3 then
    a1.Parent=startAnchor;a3.Parent=endAnchor
    table.insert(vfx.attOffsets,{att=a1,side=-.55})
    table.insert(vfx.attOffsets,{att=a3,side=-.28})
    for _,b in ipairs(a1:GetChildren()) do
     if b:IsA("Beam") then b.Attachment0=a1;b.Attachment1=a3;b.Parent=startAnchor;trackBeam(vfx,b,false,.25) end
    end
   end
   if a2 and a4 then
    a2.Parent=startAnchor;a4.Parent=endAnchor
    table.insert(vfx.attOffsets,{att=a2,side=.55})
    table.insert(vfx.attOffsets,{att=a4,side=.28})
    for _,b in ipairs(a2:GetChildren()) do
     if b:IsA("Beam") then b.Attachment0=a2;b.Attachment1=a4;b.Parent=startAnchor;trackBeam(vfx,b,false,.25) end
    end
   end
  end
  local slashIdx=0
  for _,ch in ipairs(innerMesh:GetChildren()) do
   if ch:IsA("Attachment") and ch.Name=="Left" then
    for _,b in ipairs(ch:GetChildren()) do
     if b:IsA("Beam") and b.Attachment1 and b.Attachment1:IsA("Attachment") then
      slashIdx+=1
      -- This unavailable texture draws opaque quads under the retained mesh.
      -- Keep the loaded sibling at its existing slot.
      if b.Texture=="rbxassetid://129799098294780" then
       b:Destroy()
       continue
      end
      local aL=Instance.new("Attachment");local aR=Instance.new("Attachment")
      local frac=math.clamp(.22+(slashIdx%3)*.26,.15,.85)
      local sign=slashIdx%2==0 and 1 or -1
      aL.Parent=midAnchor;aR.Parent=midAnchor
      table.insert(vfx.attOffsets,{att=aL,midFrac=frac-.08,phase=slashIdx*2.4,side=-.48*sign,ySide=.32*sign})
      table.insert(vfx.attOffsets,{att=aR,midFrac=frac+.08,phase=slashIdx*2.4,side=.48*sign,ySide=-.32*sign})
      b.Attachment0=aL;b.Attachment1=aR;b.Parent=midAnchor
      trackBeam(vfx,b,false,.35)
      table.insert(vfx.slashes,vfx.beams[#vfx.beams])
     end
    end
   end
  end
  for _,ch in ipairs(innerMesh:GetChildren()) do
   if ch:IsA("Attachment") or ch:IsA("ParticleEmitter") or ch:IsA("Model") or ch:IsA("BasePart") then
    if not ch:IsA("Attachment") then ch:Destroy() end
   end
  end
  disablePhysics(innerMesh)
  innerMesh.Transparency=.42;innerMesh.Material=Enum.Material.Neon
  innerMesh.Color=styleColor(Style.Styles.firebeam.primary,white)
  innerMesh.Parent=root
  table.insert(vfx.meshes,{inst=innerMesh,role="sheath",baseTrans=.42})
 end
 -- Keep the texture in the core. Stacked secondary ribbons otherwise wash out the gold arcs.
 fadeRibbons(vfx,.12)
 local strat=clone:FindFirstChild("strat")
 if strat then
  local st=strat:FindFirstChild("Start")
  if st then
   for _,sub in ipairs(st:GetChildren()) do
    if sub:IsA("Attachment") then
     sub.CFrame=rotXtoNegZ;sub.Parent=startAnchor
     for _,em in ipairs(sub:GetChildren()) do
      if em:IsA("ParticleEmitter") then trackEmitter(vfx,em,false,.15,14) end
     end
    end
   end
  end
 end
 clone:Destroy()
 return vfx
end
-- The reference contains three separate demonstrations, not three layers of one beam.
-- Preserve only the central violet Hollow Purple recipe; Amplified and Reversal
-- are blue/red alternatives. Combining them made the previous result a rainbow.
local function buildHollowPurpleVfx(template)
 local holder=template:FindFirstChild("Hollow Purple")
 if not holder then return nil end
 local root=Instance.new("Model");root.Name="BeamVfx_hollow_purple"
 local startAnchor=makeAnchorPart("StartAnchor");startAnchor.Parent=root
 local endAnchor=makeAnchorPart("EndAnchor");endAnchor.Parent=root
 local midAnchor=makeAnchorPart("MidAnchor");midAnchor.Parent=root
 local startAtt=Instance.new("Attachment");startAtt.Parent=startAnchor
 local endAtt=Instance.new("Attachment");endAtt.Parent=endAnchor
 local vfx={styleId="hollow_purple",root=root,startAnchor=startAnchor,endAnchor=endAnchor,
  midAnchor=midAnchor,beams={},emitters={},meshes={},attOffsets={}}
 for _,source in ipairs(holder:GetDescendants()) do
  -- Clone only reviewed visual primitives. No scripts or unknown descendants run.
  if source:IsA("Beam") and #vfx.beams<5 then
   local beam=source:Clone();beam:ClearAllChildren()
   beam.Attachment0=startAtt;beam.Attachment1=endAtt;beam.Parent=startAnchor
   -- The imported 10x brightness clips the overlapping textures to white.
   beam.Brightness=if source.Name=="CoreSpine" then 1.35 else .65
   trackBeam(vfx,beam,source.Name=="CoreSpine" or source.Name=="CoreFlow",.18)
  elseif source:IsA("ParticleEmitter") and #vfx.emitters<4 then
   local emitter=source:Clone();emitter:ClearAllChildren();emitter.Parent=midAnchor
   -- The imported -5 emission turns tinted sparks black against the sky.
   emitter.LightEmission=.35
   emitter.Brightness=.75
   trackEmitter(vfx,emitter,false,nil,12)
  end
 end
 -- Keep the moving silhouette readable behind the transparent outer ribbons.
 fadeRibbons(vfx,.28,.45)
 return vfx
end
local function buildVfxForStyle(styleId)
 local templates=getVfxTemplates()
 if not templates then return nil end
 if styleId=="hollow_purple" then
  local t=templates:FindFirstChild("HollowPurpleBeam")
  return t and buildHollowPurpleVfx(t) or nil
 elseif styleId=="firebeam" then
  local t=templates:FindFirstChild("FireBeam")
  return t and buildFireBeamVfx(t) or nil
 end
 local t=templates:FindFirstChild("StarterBeam")
 return t and buildStarterVfx(t) or nil
end
local function applyTemplateTint(vfx,tint)
 if vfx.tint==tint then return end
 vfx.tint=tint
 local core=ColorSequence.new(tint)
 local accent=ColorSequence.new(tint:Lerp(white,.32))
 for _,entry in ipairs(vfx.beams) do
  entry.inst.Color=entry.isCore and core or accent
 end
 for _,entry in ipairs(vfx.emitters) do
  entry.inst.Color=accent
 end
end
local function syncVfxGeometry(vfx,origin,finish,dir,length,width,far,age)
 local offsetWidth=math.min(width,length*.5)*.48
 -- Zero-speed fire slashes slide in pairs even while the aim is held still.
 if vfx.slashes and vfx.showSecondary then
  local travel=math.min(length*.065,width*.85)
  for _,off in ipairs(vfx.attOffsets) do
   if off.midFrac then
    local x=(off.midFrac-.5)*length+travel*math.sin(age*5-off.phase)
    off.att.Position=Vector3.new(x,offsetWidth*off.ySide,offsetWidth*off.side)
   end
  end
 end
 if vfx.origin==origin and vfx.direction==dir and vfx.length==length and vfx.width==width and vfx.far==far then
  return
 end
 if vfx.slashes and (vfx.length~=length or vfx.width~=width) then
  local reach=math.min(width*.22,length*.08)
  for _,slash in ipairs(vfx.slashes) do
   local scale=math.min(1,reach/math.max(.001,math.abs(slash.baseCurve0),math.abs(slash.baseCurve1)))
   slash.inst.CurveSize0=slash.baseCurve0*scale
   slash.inst.CurveSize1=slash.baseCurve1*scale
  end
 end
 vfx.origin=origin;vfx.direction=dir;vfx.length=length;vfx.width=width
 local styleId=vfx.styleId
 local up=math.abs(dir.Y)>.98 and Vector3.zAxis or Vector3.yAxis
 local mid=(origin+finish)*.5
 vfx.startAnchor.CFrame=CFrame.lookAt(origin,finish,up)
 vfx.endAnchor.CFrame=CFrame.lookAt(finish,finish+dir,up)
 if vfx.midAnchor then
  if styleId=="firebeam" then
   vfx.midAnchor.Size=Vector3.new(math.max(1,length*.9),math.max(.4,width*.28),math.max(.4,width*.28))
   vfx.midAnchor.CFrame=CFrame.lookAt(mid,finish,up)*CFrame.Angles(0,math.pi/2,0)
  else
   vfx.midAnchor.Size=Vector3.new(math.max(.4,width*.28),math.max(.4,width*.28),math.max(1,length*.9))
   vfx.midAnchor.CFrame=CFrame.lookAt(mid,finish,up)
  end
 end
 for _,off in ipairs(vfx.attOffsets) do
  if not off.midFrac then
   off.att.Position=Vector3.new(offsetWidth*(off.side or 0),0,0)
  end
 end
 for _,m in ipairs(vfx.meshes) do
  local mesh=m.inst
  mesh.Transparency=1 -- No imported mesh bulbs on the firing path.
  if not far then
   local d=math.max(.8,width*.68)
   mesh.Size=Vector3.new(length,d,d)
   mesh.CFrame=CFrame.lookAt(mid,finish,up)*CFrame.Angles(0,math.pi/2,0)
  end
 end
end
-- The split uses the starter's tapered streaks and crooked filament without the broad haze.
local quakeRibbons={Beam11=true,Beam91=true,Beam112=true}
local function syncVfx(rig,origin,finish,dir,length,width,distance,spec,suppressSecondary,age,coreOnly)
 local styleId=spec.id
 local vfx=rig.vfx
 if vfx and vfx.styleId~=styleId then destroyVfx(rig);vfx=nil end
 if not vfx then
  vfx=spareVfx[styleId]
  spareVfx[styleId]=nil
  vfx=vfx or buildVfxForStyle(styleId)
  if not vfx then return end
  rig.vfx=vfx
 end
 applyTemplateTint(vfx,rig.color)
 local wScale,pScale,sScale
 if styleId=="hollow_purple" then
  pScale=math.clamp(width/13.61538,.08,.52)
  sScale=math.clamp(length/44,.05,1.5)
 elseif styleId=="firebeam" then
  wScale=math.clamp((width*.48)/15,.08,.30)
  pScale=wScale*1.3
  sScale=wScale*1.3
 else
  wScale=math.clamp((width*.42)/1.5,.45,2.2)
  pScale=math.clamp(wScale*.85,.45,1.6)
  sScale=pScale
 end
 local far=distance>Style.FarDistance
 local showSecondary=not far and not suppressSecondary and not coreOnly
 local crowded=not far and suppressSecondary
 -- Only visible ribbons set the diameter. The shooter's finale hides its outer layers.
 local quake=showSecondary and styleId=="starter" and Style.Tier(rig.level)==3
 local visibilityChanged=vfx.showSecondary~=showSecondary or vfx.quake~=quake
 local widest=.001
 for _,entry in ipairs(vfx.beams) do
  if visibilityChanged then entry.inst.Enabled=if quake then quakeRibbons[entry.inst.Name]==true else showSecondary or entry.isCore end
  if entry.inst.Enabled then widest=math.max(widest,entry.baseW0,entry.baseW1) end
 end
 wScale=Style.VisualWidth(rig.level)*importedWidthFraction/widest
 -- Keep the imported shafts distinct without flooding a shared target with glow.
 if crowded then wScale*=.55 end
 -- Keep the particle body behind the filament silhouette on large tiers.
 pScale*=if styleId=="starter" then (Style.Tier(rig.level)==0 and 1 or 1.12) elseif styleId=="firebeam" then 1.04 else .82
 local bucket=wScale
 local rescale=vfx.lastBucket~=bucket or vfx.width~=width
 if rescale then vfx.lastBucket=bucket end
 -- A point-blank wall hit shortens the secondary textures along with their anchors.
 local secondaryFit=styleId=="firebeam" and math.min(1,length/(2*width)) or 1
 local fitChanged=vfx.secondaryFit~=secondaryFit
 vfx.secondaryFit=secondaryFit
 vfx.quake=quake
 local motionChanged=vfx.far~=far
 local starterGlow=styleId=="starter" and showSecondary
 local glowChanged=styleId=="starter" and vfx.starterGlow~=starterGlow
 if glowChanged then vfx.starterGlow=starterGlow end
 if visibilityChanged or motionChanged or rescale or glowChanged or fitChanged then
  for _,entry in ipairs(vfx.beams) do
   local b=entry.inst
   if motionChanged then b.TextureSpeed=far and 0 or entry.baseTextureSpeed end
   if glowChanged then b.LightEmission=starterGlow and .2 or entry.baseLightEmission end
   if rescale or fitChanged then
    local factor=entry.isCore and wScale or (styleId=="hollow_purple" and entry.baseCurve0~=0 and wScale*.58 or wScale)
    if not entry.isCore then factor*=secondaryFit end
    b.Width0=entry.baseW0*factor
    local taper=if styleId=="starter" then .22 elseif styleId=="firebeam" and entry.isCore then .23 else .32
    b.Width1=entry.baseW1*factor*taper
   end
  end
 end
 local speedChanged=vfx.lastSpeedScale~=sScale
 if speedChanged then vfx.lastSpeedScale=sScale end
 -- Locked particles retain their old local positions when the column shrinks.
 -- Compare with the longest column since the last clear. A sweep past
 -- cover can shorten every frame by less than the jitter tolerance.
 local peak=vfx.particleReach or length
 -- Below one sprite diameter keep only the beam and its clipped ribbons.
 local particles=showSecondary and length>=math.max(1,width*.5)
 local particlesChanged=vfx.particles~=particles
 vfx.particles=particles
 local clipped=particles and peak-length>math.max(1,width*.5)
 vfx.particleReach=if not particles then nil elseif clipped then length else math.max(peak,length)
 if particlesChanged or rescale or speedChanged or clipped then
  for _,entry in ipairs(vfx.emitters) do
   local em=entry.inst
   if clipped and em.Enabled then em:Clear() end
   if particlesChanged then
    if not particles and em.Enabled then em:Clear() end
    -- Only reviewed column emitters remain; lightning uses pooled geometry.
    em.Enabled=particles and vfx.midAnchor~=nil and em.Parent==vfx.midAnchor
    if vfx.showSecondary==nil then em.Rate=math.min(entry.baseRate,60/#vfx.emitters) end
   end
   if rescale then
    em.Size=scaleNumberSequence(entry.baseSize,math.min(pScale,width*.48/entry.maxSize))
   end
   if speedChanged then em.Speed=scaleNumberRange(entry.baseSpeed,sScale) end
  end
 end
 vfx.showSecondary=showSecondary
 syncVfxGeometry(vfx,origin,finish,dir,length,width,far,age)
 vfx.far=far
 -- A reused root becomes visible only after its new pose and style are ready.
 if vfx.root.Parent~=workspace then vfx.root.Parent=workspace end
end
-- A blade is two tapered, untextured ribbons sharing a shoulder. Coordinates
-- are (fraction along the cast, radius in beam widths, angle in degrees).
-- The tips meet the shaft at different depths. The starter spends its ten
-- existing pulse strokes on a split wake instead of adding any blade ribbons.
local function blade(a,b,c,reach,angle,sweep,weight)
 return {start=a,peak=b,tip=c,reach=reach,angle=math.rad(angle),sweep=math.rad(sweep),weight=weight}
end
local plumes={
 -- Phase speed, axial travel, roll, then the blades in firing order.
 [0]={speed=5,travel=0,roll=0},
 -- Echo: one lifted, trailing barb. Harmonics: two offset rising beats.
 {speed=4,travel=.15,roll=.54,blade(.13,.43,.64,.28,94,-47,.104)},
 {speed=6,travel=.09,roll=.27,blade(.10,.27,.42,.31,65,-32,.082),blade(.41,.62,.79,.29,116,42,.106)},
 -- Quake opens into two outstretched prongs with swept-back points.
 {speed=4.6,travel=.048,roll=.14,blade(.19,.65,.46,.38,45,-23,.135),blade(.19,.65,.46,.38,225,23,.135)},
 -- Storm: an asymmetric zig-zag. The second spear comes back against the first.
 {speed=8,travel=.065,roll=.19,blade(.14,.41,.34,.36,70,35,.098),blade(.36,.58,.85,.34,-100,-32,.135)},
 -- Nova: the three edges of a star open from one neck toward the impact.
 {speed=3.7,travel=.084,roll=.38,blade(.23,.75,.54,.40,90,37,.146),blade(.29,.70,.52,.38,210,29,.128),blade(.26,.80,.63,.40,330,44,.136)},
 -- Solar: a scythe and its shorter, counterweighted return.
 {speed=4.5,travel=.055,roll=.31,blade(.10,.42,.86,.38,120,-85,.16),blade(.23,.58,.82,.33,-54,70,.08)},
 -- Prism: three skew facets wind round a hollow triangular cross section.
 {speed=3.9,travel=.045,roll=.26,spin=1.22,blade(.14,.38,.80,.39,0,82,.105),blade(.14,.38,.80,.39,120,82,.105),blade(.14,.38,.80,.39,240,82,.105)},
 -- Two separate pulses pinch in the middle, shedding mirror-image fins.
 {speed=5.3,travel=.035,roll=.15,blade(.11,.26,.43,.39,78,26,.117),blade(.11,.26,.43,.39,258,26,.117),
  blade(.52,.72,.89,.39,110,-26,.117),blade(.52,.72,.89,.39,290,-26,.117)},
 -- Crown: ridged launch, tall central tine, and one long lower lance.
 {speed=4.2,travel=.035,roll=.20,blade(.13,.30,.51,.38,22,12,.123),blade(.10,.41,.69,.42,90,0,.153),
  blade(.13,.30,.51,.38,158,-12,.123),blade(.30,.51,.91,.34,270,8,.087)},
 -- Counter-rotating sickles flank the helix and fold into a single point.
 {speed=5,travel=.04,roll=.24,spin=1.65,blade(.12,.36,.72,.415,38,105,.135),blade(.12,.36,.72,.415,218,105,.135),
  blade(.30,.60,.93,.4,122,-97,.105),blade(.30,.60,.93,.4,302,-97,.105)},
}
-- Confirmed damage only. Change the shape of the eight existing paired marks,
-- never their lifetime, contact plane or the open space inside the reticle.
local strikes={
 -- A short paired split, swept echo, then a pair of crossing beats.
 [0]={points=2,axis=1.57,turn=.12,split=true},
 {points=1,axis=1.57,turn=.33}, {points=2,axis=.9,turn=-.27,split=true},
 {points=2,axis=0,turn=.42}, {points=2,axis=-.75,turn=-.46,split=true},
 {points=3,axis=1.57,turn=.29}, {points=1,axis=2.5,turn=-.53},
 {points=3,axis=.3,turn=.58}, {points=4,axis=.4,turn=-.41,split=true},
 {points=3,axis=1.57,turn=-.25}, {points=4,axis=0,turn=.65,split=true},
}
local function newEdge(anchor)
 local a,b=Instance.new("Attachment"),Instance.new("Attachment")
 a.Name="StrokeRoot";b.Name="StrokePoint";a.Parent=anchor;b.Parent=anchor
 local edge=Instance.new("Beam")
 edge.Name="EnergyCut";edge.Attachment0=a;edge.Attachment1=b
 edge.Enabled=false;edge.FaceCamera=true;edge.Segments=1
 edge.Texture="";edge.LightEmission=.08;edge.LightInfluence=0
 edge.Brightness=1;edge.Width1=0
 edge.Parent=anchor
 return edge
end
-- Grow the moving shoulders separately from the damage volume and the tip.
-- Short or foreshortened casts keep the original envelope around the target.
local shoulderGain={[0]=1,1,1,1.04,1.11,1.18,1.28,1.38,1.50,1.65,1.80}
local function syncPlume(vfx,tier,length,width,age,tint,visible,spread,sideView)
 local spec=plumes[tier]
 local active=visible and length>=width*1.5
 local count=active and 1+#spec*2 or 0
 if not vfx.edges then
  if not active then return end
  vfx.edges={}
 end
 local edges=vfx.edges
 if vfx.edgeCount~=count then
  for i=#edges+1,count do edges[i]=newEdge(vfx.startAnchor) end
  for i,edge in ipairs(edges) do edge.Enabled=i<=count end
  vfx.edgeCount=count
 end
 if not active then return end
 -- A restrained amber shadow under each leading edge separates nearby folds
 -- even on a pale background. Both colors come solely from the equipped tint.
 if vfx.edgeTint~=tint or vfx.edgeTier~=tier then
  local shade=ColorSequence.new(tint:Lerp(black,.38))
  local gold=ColorSequence.new(tint)
  local light=ColorSequence.new(tint:Lerp(white,.43))
  for i=1,count do
   local edge=edges[i]
   edge.Color=i==1 and light or i%2==0 and shade or gold
   -- Use the width, rather than light emission, to carry the moving profile.
   edge.Transparency=NumberSequence.new(i==1 and .12 or i%2==0 and .28 or .17)
  end
  vfx.edgeTint=tint;vfx.edgeTier=tier
 end
 local open=Style.LaunchScale(age,false)
 local room=math.clamp((length/width-1.7)/2.3,0,1)
 local extra=(shoulderGain[tier]-1)*room*sideView
 local reach=width*open*(1+extra)
 local thickness=width*open*(1+.4*extra)
 local time=age*spec.speed
 local wave=math.sin(time)
 local core=edges[1]
 core.Attachment0.Position=Vector3.zero
 core.Attachment1.Position=Vector3.new(0,0,-length)
 core.Width0=math.min(width*.155,Style.VisualWidth(tier*10)*.19)*open*(.91+.09*wave)*(1+.4*extra)
 -- Coordinate in the start anchor. Negative Z follows the accepted ray.
 for i,cut in ipairs(spec) do
  local phase=time-cut.peak*9
  -- Flash down one flank, then fan out. Keep a stable hinge and slide
  -- the tapered return along the ray instead of scaling a rigid outline.
  local stroke=.5+.5*math.sin(phase)
  local flex=.84+.16*stroke
  local shift=spec.travel*math.sin(phase)
  local direction=(spec.spin or 0)*age*(i>2 and -1 or 1)+cut.angle+spec.roll*wave
  if tier==5 then
   -- Nova: three staggered petals close, then snap open together.
   local bloom=(.5+.5*math.sin(time-.23*i))^3
   flex=.54+.46*bloom
   direction+=.64*(1-bloom)
   shift=spec.travel*(2*bloom-1)
  elseif tier==9 then
   -- The central tine stays tall while the outer two sweep apart.
   if i==2 then flex=.93+.07*stroke
   elseif i==1 or i==3 then direction+=(i==1 and 1 or -1)*.39*stroke end
  elseif tier==10 then
   -- Keep the opposed winding directions, pass weight between them.
   flex=.90+.1*math.cos(phase+(i>2 and math.pi or 0))
  end
  local radius=reach*cut.reach*flex
  local corner=Vector3.new(math.cos(direction)*radius,math.sin(direction)*radius,-length*(cut.peak+shift))
  local heel=direction-cut.sweep*(.74+.26*math.cos(phase))
  local foot=Vector3.new(math.cos(heel),math.sin(heel),0)*(radius*math.abs(cut.sweep)*.27)
   +Vector3.new(0,0,-length*(cut.start+shift*.5))
  local pinch=.052*math.sin(phase-1.4)*(cut.tip>cut.peak and 1 or -1)
  local tip=Vector3.new(0,0,-length*math.clamp(cut.tip+shift*.6+pinch,.06,.975))
  local back,front=edges[i*2],edges[i*2+1]
  local weight=thickness*cut.weight*(.57+.43*spread)*flex
  back.Attachment0.Position=corner;back.Attachment1.Position=foot;back.Width0=weight
  front.Attachment0.Position=corner;front.Attachment1.Position=tip;front.Width0=weight*.66
 end
end

local function take(kind)
 if inUse[kind]>=limits[kind] then return end
 local part=table.remove(pool)
 if not part then
  if allocated>=Style.MaxParts then return end
  part=Instance.new("Part");allocated+=1
  part.Name="VoiceEnergy";part.Anchored=true;part.CanCollide=false
  part.CanTouch=false;part.CanQuery=false;part.CastShadow=false
  part.Material=Enum.Material.Neon;part.TopSurface=Enum.SurfaceType.Smooth;part.BottomSurface=Enum.SurfaceType.Smooth
 end
 partKind[part]=kind;inUse[kind]+=1
 return part
end
local function release(part)
 local kind=partKind[part]
 partKind[part]=nil;inUse[kind]-=1
 part.Parent=nil;table.insert(pool,part)
end
function Visuals.Create()
 local rig={parts={},contact={parts={},used=0},born=os.clock(),used=0};live[rig]=true;return rig
end
function Visuals.Update(rig,origin,direction,length,width,color,level,reduced)
 if not live[rig] or direction.Magnitude<.01 or length<.01 then return end
 rig.origin=origin;rig.direction=direction.Unit;rig.length=math.clamp(length,.01,110)
 -- The wire diameter is the striking core. Keep the authored lightning
 -- paths on their own scale so a starter's thin ray still has a readable crest.
 rig.width=math.clamp(width,.01,7);rig.color=color;rig.level=level;rig.reduced=reduced
 rig.artWidth=math.max(rig.width,4+3*(math.clamp(level,1,100)-1)/99)
end
-- Accepted damage supplies a target anchor; a beam endpoint alone is not a hit.
function Visuals.Contact(rig,position,now,sequence)
 if not live[rig] or not rig.origin or typeof(position)~="Vector3" or type(now)~="number" or now~=now or math.abs(now)==math.huge then return false end
 for _,n in ipairs({position.X,position.Y,position.Z})do if n~=n or math.abs(n)==math.huge then return false end end
 if (position-rig.origin).Magnitude>Style.DrawDistance or now<(rig.nextContact or -math.huge) then return false end
 rig.contactPosition=position;rig.contactBorn=now;rig.nextContact=now+.4;rig.contactSequence=sequence
 rig.contactDirection=rig.direction
 rig.contactBasis=CFrame.lookAt(position,position+rig.direction,math.abs(rig.direction.Y)>.98 and Vector3.zAxis or Vector3.yAxis)
 return true
end
local function draw(rig,shape,size,cf,color,alpha,material,kind)
 local nextIndex=rig.used+1
 local part=rig.parts[nextIndex]
 if not part then part=take(kind or (nextIndex>5 and "detail" or "core"));if not part then return end;rig.parts[nextIndex]=part end
 -- Count successful allocations only. Native tint/contact loops must never visit holes.
 rig.used=nextIndex
 -- A pooled slot may previously have been a non-emissive shell or a Neon detail.
 part.Material=material or Enum.Material.Neon
 -- Apply native visibility once, after the beam and contact geometry are drawn.
 part.Shape=shape;part.Size=size;part.CFrame=cf;part.Color=color;part.Transparency=alpha
 if part.Parent~=workspace then part.Parent=workspace end
end
local function line(rig,a,b,thickness,color,alpha,material,kind,shape)
 local delta=b-a;local length=delta.Magnitude;if length<.001 then return end
 local direction=delta/length
 draw(rig,shape or Enum.PartType.Cylinder,Vector3.new(length,thickness,thickness),
  CFrame.lookAt((a+b)*.5,b,math.abs(direction.Y)>.98 and Vector3.zAxis or Vector3.yAxis)*CFrame.Angles(0,math.pi/2,0),color,alpha,material,kind)
end
-- A dart peeling backwards into two swept ink strokes. The forward point
-- travels down the shaft. Its broken tails turn through the firing view.
local function starterWake(rig,origin,dir,right,up,length,width,age,color)
 local travel=(age*.96)%1
 local open=math.sin(travel*math.pi)
 local depth=math.min(length*.26,width*1.35)
 local reach=math.min(width*.197,length*.072)
 local nose=origin+dir*(depth+travel*(length-depth)*.96)
 local roll=.87+.56*math.sin(age*3.15)
 local lift=right*math.cos(roll)+up*math.sin(roll)
 local drift=up*math.cos(roll)-right*math.sin(roll)
 for sign=-1,1,2 do
  local side=lift*(reach*sign*(sign==1 and 1 or .69))
  local previous=nose
  for i=1,5 do
   local u=i*.2
   local point=nose-dir*(depth*u*(sign==1 and 1 or .77))
    +side*(if i<=2 then u*2.5 else 1.42-u*1.05)
    +drift*(reach*.35*math.sin(age*5+u*4)*u)
   local taper=1-math.abs(i-2)*.25
   local thickness=math.min(.136,reach*.21)*taper
   line(rig,previous,point,thickness,color,1-open*(.32+.46*taper),Enum.Material.Neon,nil,Enum.PartType.Block)
   previous=point
  end
 end
end
local function sonicCollar(rig,origin,dir,right,up,length,width,age,color,spec)
 -- Single and paired open waves use the early tiers' collar and filament slots.
 local r=math.min(width*.34,length*.21)
 local depth=math.min(length*.20,r*2.3)
 local spacing=math.min(length*.18,r*2.5)
 local spread=(spec.rings-1)*spacing*.5
 local travel=(age*.70)%1
 local margin=depth+spread
 local center=margin+(length-margin*2)*travel
 local edge=1-math.sin(travel*math.pi)^.55
 local thickness=math.min(.12+width*.042,r*.24)
 local waveColor=color:Lerp(black,.12)
 for wave=1,spec.rings do
  local waveCenter=center+spread-(wave-1)*spacing
  local taper=1-(wave-1)*.13
  local alpha=.12+(wave-1)*.08
  local previous
  for i=0,spec.waveSegments do
   local fraction=i/spec.waveSegments
   local angle=.58+age*.38+(wave-1)*.22+fraction*math.pi*1.81
   local cosine,sine=math.cos(angle),math.sin(angle)
   local radiusTaper=1-.4*(2*fraction-1)^2
   local along=waveCenter+depth*taper*(.83*sine+.55*cosine)
   local point=origin+dir*along+(right*cosine+up*sine)*(r*taper*radiusTaper)
   if previous then
    local stroke=1-((2*i-1)/spec.waveSegments-1)^2
    local opacity=(1-alpha)*(1-edge)*(.48+.52*stroke)
    line(rig,previous,point,thickness*taper*(.42+.58*stroke),waveColor,1-opacity)
   end
   previous=point
  end
 end
end
local function sonicFork(rig,origin,dir,right,up,length,width,launchScale,age,color,spec)
 -- A fast, broken twist wraps the core. Stagger the two peaks so they
 -- sweep past each other instead of tracing the edges of a hollow tube.
 local reach=math.min(width*.295,length*.17)*launchScale
 local thickness=math.min(width*.078,length*.048)
 for stream=1,2 do
  local lead=stream==1
  local tint=lead and color:Lerp(white,.15) or color
  local previous=origin
  for i=1,spec.forkSegments do
   local t=i/spec.forkSegments
   local crest=.5+.5*math.cos(t*10-age*9+(lead and 0 or 2.1))
   local bend=(i%2==0 and 1 or -1)*math.sin(t*8-age*5+stream)
   local phase=t*11.2-age*3.6+(lead and 0 or 2.7)+bend*.46
   local envelope=math.sin(t*math.pi)^.6
   local radial=reach*envelope*(.35+.48*crest+.17*bend)
   local point=origin+dir*(length*t)+(right*math.cos(phase)+up*math.sin(phase))*radial
   local taper=.24+.76*math.sin((i-.5)*math.pi/spec.forkSegments)
   local weight=thickness*(lead and 1 or .62)*taper*(.52+.48*crest)
   line(rig,previous,point,weight,tint,.14+.32*(1-crest))
   previous=point
  end
 end
end
function Visuals.IsCrowded(entries,viewer)
 local nearby=0
 for _,entry in pairs(entries) do
  local rig=entry.visual
  if rig.origin then
   local offset=viewer-rig.origin
   local distance=offset.Magnitude
   local near=distance<=Style.FarDistance
   if not near and distance<=Style.DrawDistance then
    local along=math.clamp(offset:Dot(rig.direction),0,rig.length)
    near=(offset-rig.direction*along).Magnitude<=Style.FarDistance
   end
   if near then
    nearby+=1
    if nearby==3 then return true end
   end
  end
 end
 return false
end
-- Three strokes across the shaft, seen from behind the caster. Each pair of
-- points describes one stroke in beam-local (right, up, fraction of length).
-- The starter keeps its single straight pulse.
local casterContours={
 -- Echo: open upper arch. Harmonics: three staggered diagonal wavefronts.
 {{-.95,-.12,.23},{-.60,.70,.30}, {-.60,.70,.30},{.60,.70,.42}, {.60,.70,.42},{.95,-.12,.49}},
 {{-.85,-.55,.20},{-.28,.53,.29}, {-.28,-.55,.35},{.28,.53,.44}, {.28,-.55,.50},{.85,.53,.59}},
 -- Quake fork and an asymmetric storm bolt.
 {{-.92,.60,.53},{-.50,.08,.33}, {-.50,.08,.33},{.50,.08,.33}, {.50,.08,.33},{.92,.60,.53}},
 {{-.90,.62,.22},{.42,.22,.34}, {.42,.22,.34},{-.48,-.24,.46}, {-.48,-.24,.46},{.90,-.65,.62}},
 -- Three nova rays split at the shoulder. Sunburst cuts a wide crescent.
 {{0,0,.30},{0,.95,.58}, {0,0,.30},{-.85,-.50,.58}, {0,0,.30},{.85,-.50,.58}},
 {{.55,.85,.22},{-.62,.50,.34}, {-.62,.50,.34},{-.88,-.40,.48}, {-.88,-.40,.48},{.55,-.76,.63}},
 -- A triangular prism, an open lower halo, a sharp crown and a three-arm spiral.
 {{0,.92,.27},{-.86,-.55,.43}, {-.86,-.55,.43},{.86,-.55,.56}, {.86,-.55,.56},{0,.92,.66}},
 {{-.85,.52,.23},{-.62,-.67,.34}, {-.62,-.67,.34},{.62,-.67,.47}, {.62,-.67,.47},{.85,.52,.60}},
 {{-.97,-.36,.23},{-.43,.84,.37}, {-.43,.84,.37},{.16,-.22,.49}, {.16,-.22,.49},{.88,.70,.63}},
 {{-.12,-.06,.30},{-.18,.94,.49}, {0,.13,.37},{.90,-.34,.56}, {.12,-.07,.44},{-.70,-.62,.63}},
}
local function casterContour(rig,tier,origin,dir,right,up,length,width,radius,color,age,quiet,spread)
 local points=casterContours[tier]
 local reach=math.min(length*.10,width*(quiet and .24 or .24+tier*.003))
 local roll=quiet and 0 or .19*math.sin(age*(.75+tier*.10))
 local c,s=math.cos(roll),math.sin(roll)
 local across=(right*c+up*s)*reach
 local vertical=(up*c-right*s)*reach
 local stroke=math.min(length*.015,width*(quiet and .027 or (.021+.014*spread)*(1-tier*.018)))
 local alpha=quiet and .44 or .38+.19*(1-spread)+.006*tier
 local material=quiet and Enum.Material.SmoothPlastic or Enum.Material.Neon
 local function point(p)
  -- A ripple runs along the filament; shared junctions still meet under motion.
  local ripple=quiet and 0 or .14*(math.sin(18*p[3]-age*6)-math.sin(18*p[3]))
  -- Move each bend with the glint, leaving the muzzle and contact plane fixed.
  local wave=quiet and 0 or .5-.5*math.cos(age*8-p[3]*15)
  return origin+dir*(length*(p[3]+.07*wave))+across*(p[1]+ripple*p[2])+vertical*(p[2]-ripple*p[1]),wave
 end
 local function segment(i)
  local start,charge=point(points[i])
  line(rig,start,point(points[i+1]),stroke*(1-.22*charge),color,alpha+.065*charge,material)
 end
 segment(1);segment(3)
 line(rig,origin,origin+dir*length,radius*(quiet and .13 or .35),color,.36)
 if not quiet then
  local diameter=math.min(radius*.32,width*.17,length*.06)
  local depth=math.min(length*.12,diameter*3)
  line(rig,origin+dir*(length-depth),origin+dir*length,diameter,color,rig.contactPosition and .86 or .58,Enum.Material.SmoothPlastic)
 end
 segment(5)
end
-- Keep the same five pooled slots when other players overlap. The two
-- folds use the observer's viewing plane and collapse smoothly end-on.
local function crowdedBeam(rig,tier,origin,dir,right,up,length,width,color,age,viewer)
 local sight=viewer-origin
 local axis=up*sight:Dot(right)-right*sight:Dot(up)
 local phase=age*4.6
 local wave=math.sin(phase)
 local reach=math.min(width*(.30+(tier-8)*.006),length*.10)
 local lift=axis*(reach/math.max(axis.Magnitude,1))
 local stroke=math.min(width*(.040+(tier-8)*.013),length*.026)
 local along=dir*length
 for side=1,-1,-2 do
  local start,corner,tip
  local edge=lift*(side*(.94+.06*math.sin(phase+side)))
  if tier==8 then
   -- Opposing crests pass in sequence.
   local center=.5-side*.13+.045*wave
   start=origin+along*(center-.19)
   corner=origin+along*center+edge
   tip=origin+along*(center+.19)
  elseif tier==9 then
   -- A single broad shoulder sweeps to a long point.
   start=origin+along*(.14+.055*wave)
   corner=origin+along*(.415+.085*wave)+edge
   tip=origin+along*(.946+.044*wave)
  else
   -- Two crossed strokes with hooked tails.
   start=origin+along*(.11+.04*wave)
   corner=origin+along*(.39+.066*wave)+edge
   tip=origin+along*(.85+.066*wave)-edge*.85
  end
  line(rig,start,corner,stroke,color,.17,Enum.Material.SmoothPlastic,nil,Enum.PartType.Block)
  line(rig,corner,tip,stroke*.62,color,.22,Enum.Material.SmoothPlastic,nil,Enum.PartType.Block)
  -- Leave the silhouette to the folds. A narrow filament connects the
  -- accepted endpoints without filling in the forks or obscuring the taper.
  if side==1 then line(rig,origin,origin+along,Style.VisualWidth(rig.level)*.021,color,.36) end
 end
end
-- Three strokes and the spine already cost four slots at distance. Reuse those
-- slots for a side-readable glyph instead of adding detail to a crowded scene.
-- Each stroke is (along, across, along, across) in fractions of length/reach.
local silhouettes={
 {{.18,0,.36,1},{.36,1,.51,0},{.36,1,.26,.33}}, -- single barb
 {{.11,0,.25,1},{.25,1,.37,0},{.45,0,.60,1}}, -- rising echoes
 {{.28,0,.62,1},{.28,0,.62,-1},{.12,0,.28,0}}, -- fork
 {{.13,0,.48,1},{.48,1,.36,-1},{.36,-1,.75,0}}, -- bolt
 {{.42,0,.28,1},{.42,0,.28,-1},{.42,0,.81,.58}}, -- nova
 {{.15,0,.35,1},{.35,1,.78,.22},{.35,1,.54,.21}}, -- sickle
 {{.22,-.53,.47,1},{.47,1,.77,-.53},{.77,-.53,.22,-.53}}, -- prism
 {{.14,0,.30,1},{.30,1,.66,-1},{.66,-1,.84,0}}, -- opposing fins
 {{.17,0,.32,1},{.32,1,.84,0},{.28,-1,.84,0}}, -- lance
 {{.17,-.83,.36,1},{.36,1,.61,-1},{.61,-1,.81,.83}}, -- helix
}
local function compactBeam(rig,tier,axis,crowd)
 local origin,along,color=rig.origin,rig.direction*rig.length,rig.color
 local lift=axis.Unit*math.min(rig.width*.30,rig.length*.13)
 local stroke=math.min(rig.width*.053,rig.length*.026)
 local function mark(a,b,c,d)
  line(rig,origin+along*a+lift*b,origin+along*c+lift*d,stroke,color,.24,Enum.Material.SmoothPlastic,nil,Enum.PartType.Block)
 end
 local profile=silhouettes[tier]
 mark(table.unpack(profile[1]))
 mark(table.unpack(profile[2]))
 line(rig,origin,origin+along,math.min(stroke*1.4,Style.VisualWidth(rig.level)*.095),color,.21)
 mark(table.unpack(profile[3]))
 if crowd then
  -- A short, attached heel keeps the same five slots on entry and exit.
  local leg=profile[1]
  mark(leg[3],leg[4],leg[3]+.045,leg[4]*.52)
 end
end
local function nearRenderedSegment(rig,point,radius)
 local offset=point-rig.origin
 local along=math.clamp(offset:Dot(rig.direction),0,rig.length)
 local separation=offset-rig.direction*along
 return separation:Dot(separation)<=radius*radius
end
-- Two camera-facing sections describe the actual diameter, including the
-- terminal taper. The brighter, narrower current moves INSIDE that boundary.
-- Mount on an existing pooled Part and release before its owner is recycled.
local function newShaft(anchor)
 local shaft={instances={}}
 local function make(class,name)
  local item=Instance.new(class)
  item.Name=name
  item.Parent=anchor
  table.insert(shaft.instances,item)
  return item
 end
 local function ribbon(name,a,b)
  local beam=make("Beam",name)
  beam.Attachment0=a;beam.Attachment1=b
  beam.FaceCamera=true;beam.LightInfluence=0;beam.LightEmission=.04
  beam.Brightness=1;beam.Segments=1;beam.Texture=""
  return beam
 end
 local a,m,b=make("Attachment","Mouth"),make("Attachment","Taper"),make("Attachment","Tip")
 local hot=make("Attachment","Current")
 shaft.body=ribbon("VoiceCore",a,m)
 shaft.tip=ribbon("VoiceTip",m,b)
 shaft.flare=ribbon("ChargeFront",hot,b)
 shaft.tail=ribbon("ChargeTail",a,make("Attachment","CurrentEnd"))
 shaft.flare.Segments=4
 shaft.tail.Segments=4
 shaft.tip.Width1=0
 shaft.flare.Width1=0
 shaft.body.Segments=14
 return shaft
end
-- Each unlock has its own moving current, independent of imported textures.
-- Profile columns: speed, spacing, focus, trailing echo, internal taper sweep.
-- Contrasts include a single dart, a syncopated double, serrated fork,
-- close triplet, rolling wave, and a late counter-current for the finale.
local tides={
 [0]={1.42,1.06,5,0,.22}, {1.12,1.35,4,.48,.18}, {1.62,2.12,3,.30,.23},
 {1.83,2.65,5,.40,.14}, {2.23,3.22,5,.16,.21}, {1.38,1.68,2,.54,.24},
 {1.13,1.21,2,0,.19}, {1.95,2.8,3,.28,.18}, {1.18,2.04,2,.45,.21},
 {1.78,3.08,4,.12,.23}, {1.58,1.86,3,.62,.25},
}
local currents={}
local function flow(phase,tier)
 local frame=math.floor(phase*24)
 local key=frame+24*tier
 if not currents[key] then
  local tide=tides[tier]
  local keys={}
  for i=0,14 do
   local f=i/14
   local theta=(f*tide[2]-frame/24)*math.pi*2
   local main=(.5+.5*math.cos(theta))^tide[3]
   local echo=if tier==10 then f*14+frame/24*math.pi*2 else theta+2.5
   local crest=math.max(main,tide[4]*(.5+.5*math.cos(echo))^4)
   local opacity=(.035+.59*crest)*math.min(1,f*6.1,(1-f)*4.1)
   keys[i+1]=NumberSequenceKeypoint.new(f,1-opacity)
  end
  currents[key]=NumberSequence.new(keys)
 end
 return currents[key]
end
local function syncShaft(rig,origin,dir,length,age,quiet,thin,viewer)
 local shaft=rig.shaft
 if rig.used==0 then return end
 if not shaft then shaft=newShaft(rig.parts[1]);rig.shaft=shaft end
 local diameter=rig.width
 local color=rig.color
 if shaft.tint~=color then
  local shade=color:Lerp(black,.07)
  shaft.body.Color=ColorSequence.new(shade,color)
  shaft.tip.Color=ColorSequence.new(color,color:Lerp(white,.36))
  local current=ColorSequence.new(color:Lerp(white,.25))
  shaft.flare.Color=current;shaft.tail.Color=current
  shaft.tint=color
 end
 local offset=viewer-origin
 local headOn=offset:Dot(offset)-offset:Dot(dir)^2<(diameter*1.35)^2
 local moving=not (quiet or thin or headOn) and length>diameter*1.5
 local tier=Style.Tier(rig.level)
 local tide=tides[tier]
 local phase=age*tide[1]%1
 -- Focus fires a tightly spaced current towards the tip. Sweep rolls the
 -- charge back towards the player in a slower, broader wave. Same silhouette
 -- budget, same color rights and the exact server diameter in both modes.
 if rig.stance=="Focus" then phase=(age*tide[1]*1.5)%1
 elseif rig.stance=="Sweep" then phase=(-age*tide[1]*.72)%1 end
 local alpha=if headOn then .71 elseif moving then .53 else .46
 if shaft.alpha~=alpha or shaft.tier~=tier then
  shaft.tier=tier
  if not moving then shaft.body.Transparency=flow(.35,tier) end
  shaft.tip.Transparency=NumberSequence.new(.985,.94)
  -- Roblox can sort the two translucent ribbons on opposite sides of
  -- the lightning. Hide both cut edges inside a feathered overlap.
  local peakAlpha=if moving then .07 else alpha
  shaft.flare.Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.25,peakAlpha),
   NumberSequenceKeypoint.new(1,if moving then .29 else .77)})
  shaft.tail.Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,if moving then .21 else .78),
   NumberSequenceKeypoint.new(.75,peakAlpha),NumberSequenceKeypoint.new(1,1)})
  shaft.alpha=alpha
 end
 shaft.body.Enabled=true;shaft.tip.Enabled=true
 shaft.body.Width0=diameter;shaft.body.Width1=diameter
 shaft.tip.Width0=diameter
 shaft.body.Attachment0.WorldPosition=origin
 shaft.body.Attachment1.WorldPosition=origin+dir*(length*.88)
 shaft.tip.Attachment1.WorldPosition=origin+dir*length
 -- The bright body is a pair of intersecting tapers. Its widest point
 -- sweeps along the shot. Only narrow wave crests light up the full edge.
 if moving then shaft.body.Transparency=flow(phase,tier) end
 local rhythm=if moving then -math.cos(phase*math.pi*2) else 0
 local peak=.46+tide[5]*rhythm
 local hot=diameter*(.87+.11*rhythm)
 if moving and rig.stance=="Focus" then
  peak=.59+.18*rhythm;hot=diameter*(.64+.16*rhythm)
 elseif moving and rig.stance=="Sweep" then
  peak=.38+.24*rhythm;hot=diameter*(.94+.06*rhythm)
 end
 local blend=.09
 shaft.flare.Attachment0.WorldPosition=origin+dir*(length*(peak-blend))
 shaft.tail.Attachment1.WorldPosition=origin+dir*(length*(peak+blend))
 shaft.flare.Width0=hot;shaft.tail.Width1=hot
 shaft.tail.Width0=diameter*(.26-.09*rhythm)
 shaft.flare.Enabled=true;shaft.tail.Enabled=true
end
local function releaseShaft(rig)
 if not rig.shaft then return end
 for _,item in ipairs(rig.shaft.instances) do item:Destroy() end
 rig.shaft=nil
end
-- Keep the mouth attached even on frames between the 30 Hz detail pass.
-- The body and charge tail share the same first attachment.
function Visuals.MoveMouth(rig,origin,dir,length)
 if not live[rig] then return end
 rig.origin,rig.direction,rig.length=origin,dir,length
 local shaft=rig.shaft
 if shaft then
  shaft.body.Attachment0.WorldPosition=origin
  shaft.body.Attachment1.WorldPosition=origin+dir*(length*.88)
  shaft.tip.Attachment1.WorldPosition=origin+dir*length
 end
end
function Visuals.Animate(rig,now,viewer,reduced,contactAllowed,contactReduced,suppressSecondary,guardCamera,avatar,ownCast)
 if not live[rig] or not rig.origin then return end
 local distance=(viewer-rig.origin).Magnitude
 -- Protect the camera and the local silhouette when an incoming beam crosses either.
 if guardCamera and distance<=Style.DrawDistance and not (reduced or rig.reduced or contactReduced) then
  local margin=rig.proximityQuiet and .75 or 0
  local avatarRadius=rig.artWidth*.5+1
  if avatar and not suppressSecondary and distance<=Style.FarDistance and Style.Tier(rig.level)>=8 then
   -- Retain the finale's conservative defender clearance even with narrower ribbons.
   local ribbonRadius=rig.artWidth*1.23
   avatarRadius=math.max(avatarRadius,ribbonRadius)
  end
  rig.proximityQuiet=nearRenderedSegment(rig,viewer,rig.artWidth+margin)
   or (avatar~=nil and nearRenderedSegment(rig,avatar,avatarRadius+margin))
  reduced=rig.proximityQuiet
 else
  rig.proximityQuiet=nil
 end
 rig.used=0
 rig.contact.used=0
 if contactAllowed==false or distance>Style.DrawDistance or rig.contactBorn and now>=rig.contactBorn+.28 then rig.contactPosition=nil end
 -- A zoomed-out player still needs the four-part silhouette for nearby combat.
 local zoomedOut=distance>Style.DrawDistance and avatar and (rig.origin-avatar).Magnitude<=Style.FarDistance
 if distance<=Style.DrawDistance or zoomedOut then
  local spec=Style.Detail(rig.level,reduced or rig.reduced or contactReduced,distance)
  local origin,dir,length,width,color=rig.origin,rig.direction,rig.length,rig.artWidth,rig.color
  local basis=CFrame.lookAt(origin,origin+dir,math.abs(dir.Y)>.98 and Vector3.zAxis or Vector3.yAxis)
  local right,up=basis.RightVector,basis.UpVector
  local age=now-rig.born;local tier=spec.tier
  local quiet=reduced or rig.reduced or contactReduced or zoomedOut
  local launchScale=Style.LaunchScale(age,quiet or distance>Style.FarDistance)
  local visualWidth=Style.VisualWidth(rig.level)
  local radius=visualWidth*((quiet or distance>Style.FarDistance) and .25 or .4)*launchScale
  local finish=origin+dir*length
  -- Smooth low-amplitude breathing; no screen flash, camera shake or lights.
  local pulse=(quiet or distance>Style.FarDistance) and 1 or 1+.035*math.sin(age*9)
  local detailed=not quiet and distance<=Style.FarDistance
  local fork=detailed and not suppressSecondary and spec.forkSegments~=nil
  local high=tier>=8
  local quietCollar=quiet and high and distance<=Style.FarDistance
  local crowdedHigh=isRoblox and detailed and high and suppressSecondary and not ownCast
  -- Keep the physical tapered shaft and the five animated identification
  -- strokes. Drop the duplicate imported column where a projected dodge
  -- lane or several crossing casts would otherwise pile up over a player.
  local lane=suppressSecondary and not ownCast and (rig.lanePriority or
   (avatar and nearRenderedSegment(rig,avatar,14+rig.width*.5)))
  local crowdedSignature=crowdedHigh and length>=1
  local launchCollar=quietCollar or (crowdedHigh and length<1)
  local casterProfile=ownCast and tier>0 and distance<=Style.FarDistance and length>=1
  local compactAxis
  if isRoblox and tier>0 and not (zoomedOut or casterProfile or crowdedSignature or rig.proximityQuiet)
   and (quiet or not detailed or suppressSecondary) and length>=width*1.5 then
   local sight=viewer-origin
   local axis=up*sight:Dot(right)-right*sight:Dot(up)
   -- At grazing angles the glyph would mask the incoming attack. Keep the
   -- existing end-on collar instead of normalizing a degenerate axis.
   if axis.Magnitude>math.max(width,distance*.17) then compactAxis=axis end
  end
  local spread,sideView=1,0
  if not quiet and (casterProfile or (tier>=3 and detailed and not suppressSecondary)) then
   local sightline=origin+dir*(length*.5)-viewer
   local alignment=sightline.Magnitude>.001 and dir:Dot(sightline.Unit) or 0
   local transverse=math.sqrt(math.max(0,1-alignment*alignment))
   local projectedLength=length*transverse
   sideView=math.clamp((transverse-.12)/.58,0,1)
   if casterProfile then spread=math.clamp(projectedLength/(width*3),0,1) end
  end
  if launchCollar and not casterProfile and not compactAxis then
   local collarRadius=visualWidth*.25*.72
   local offset=math.min(length*.2,.7)
   local span=math.min(length-offset,if tier==8 then .45 elseif tier==9 then .7 else 1.15)
   -- Keep the compact cue when a nearby wall leaves no room for the folds.
   if crowdedHigh then
    offset+=math.min(length-offset-span,length*.12)*(.5-.5*math.cos(age*5))
   end
   if tier==9 then
    -- Roll the square around the beam; its corners fit the round collar's radius.
    local side=collarRadius/math.sqrt(2)
    local pose=basis*CFrame.new(0,0,-(offset+span*.5))*CFrame.Angles(0,math.pi/2,0)*CFrame.Angles(math.pi/4,0,0)
    draw(rig,Enum.PartType.Block,Vector3.new(span,side,side),pose,color,.42,Enum.Material.SmoothPlastic)
   else
    line(rig,origin+dir*offset,origin+dir*(offset+span),collarRadius,color,.42,Enum.Material.SmoothPlastic)
   end
  end
  if compactAxis then
   compactBeam(rig,tier,compactAxis,detailed)
  elseif casterProfile then
   casterContour(rig,tier,origin,dir,right,up,length,width,radius,color,age,quiet,spread)
  elseif crowdedSignature then
   crowdedBeam(rig,tier,origin,dir,right,up,length,width,color,age,viewer)
  elseif quiet then
   -- A matte shaft and thin lit spine leave floor warnings readable.
   if not quietCollar then
    line(rig,origin,finish,radius*.72,color,.83,Enum.Material.SmoothPlastic)
   end
   line(rig,origin,finish,radius*.42,color,.48,Enum.Material.SmoothPlastic)
   -- The starter has no outer folds. Keep its still spine visible at phone size.
   line(rig,origin,finish,radius*.13,color:Lerp(white,.35),tier==0 and .12 or .45)
   line(rig,finish-dir*math.min(length,.12),finish,radius*.34,color,.78,Enum.Material.SmoothPlastic)
  else
   if not launchCollar then
    line(rig,origin,finish,radius*(detailed and 1.35 or 1.65)*pulse,detailed and color:Lerp(black,.35) or color,detailed and (high and .78 or .55) or .68,detailed and Enum.Material.SmoothPlastic or nil)
   end
   line(rig,origin,finish,radius*.85,color,detailed and (high and .7 or .18) or .12,detailed and Enum.Material.SmoothPlastic or nil)
   line(rig,origin,finish,radius*(detailed and (ownCast and .35 or .25) or .28),detailed and color:Lerp(white,.72) or white,.08)
   if detailed then
    -- A short axial glint replaces the end-on disk. It stops at the hit plane.
    local diameter=math.min(radius*.32,width*.17,length*.06)
    local depth=math.min(length*.12,diameter*3)
    local endAlpha=suppressSecondary and .95 or rig.contactPosition and .86 or .58
    line(rig,finish-dir*depth,finish,diameter,color,endAlpha,Enum.Material.SmoothPlastic)
   else
    line(rig,finish-dir*math.min(length,.12),finish,radius*.8,color,.55)
   end
  end
  if not casterProfile and detailed and not crowdedSignature and not compactAxis then
   -- Thin axial ignition streak, never a launch sphere.
   line(rig,origin,origin+dir*math.min(length,1.5),radius*.12,color,.18,Enum.Material.SmoothPlastic)
  end
  local semanticCollarEnd=5
  local helixFirst,helixLast
  if detailed and not suppressSecondary then
   local function offset(angle,r) return (right*math.cos(angle)+up*math.sin(angle))*r end
   local crown=tier>=9
   local midTier=tier>=4 and tier<=7
   local function crownRadius(depth)
    -- High-tier detail emerges from the shaft as it gains distance from the camera.
    -- Limit the widest span near the caster and reconverge near the target.
    return math.min(depth*(tier==9 and .18 or .22),width*(tier==9 and .28 or .30),(length-depth)*.55)
   end
   local function collarOffset(angle,r,depth)
    -- Converge before the endpoint and keep short casts inside their footprint.
    local cap=if crown then crownRadius(depth) else math.min(width*(.22+.008*tier),depth*.22,(length-depth)*.35)
    r=math.min(r,cap/spec.motif.radial)
    if spec.collar=="diamond" then r/=math.abs(math.cos(angle))+math.abs(math.sin(angle))
    elseif tier==9 then r*=.70+.30*math.abs(math.cos(2*angle))
    elseif spec.collar=="star" then r*=.72+.28*(.5+.5*math.cos(angle*5)) end
    local sweep=spec.collar=="diamond" and math.cos(angle)*r*.75 or 0
    local motif=spec.motif
    r*=motif.radial
    if tier==3 then r*=.73+.27*math.abs(math.cos(2*angle))
    elseif tier==6 then r*=.75+.25*math.abs(math.sin(3*angle))
    elseif tier==8 then r*=.85+.15*math.cos(2*angle)
    elseif crown then
     local reach=math.min(depth*.35,(length-depth)*.5,r*(tier==9 and .28 or .36))
     return offset(angle,r)+dir*(math.sin(2*angle)*reach)
    end
    return offset(angle,r)+dir*(sweep*motif.sweep)
   end
   local supportColor=(midTier or high and spec.rings>1) and color:Lerp(black,.2) or color
   if spec.collar=="sonic" then
    sonicCollar(rig,origin,dir,right,up,length,width,age,color,spec)
    semanticCollarEnd=rig.used
   elseif fork then
    sonicFork(rig,origin,dir,right,up,length,width,launchScale,age,color,spec)
    semanticCollarEnd=rig.used
   end
   local dart=tier==0 and ownCast and length>=width*1.5
   if dart then
    starterWake(rig,origin,dir,right,up,length,width,age,color)
    semanticCollarEnd=rig.used
   end
   for ring=1,(spec.waveSegments or dart) and 0 or spec.rings do
    local travel=(age*(.6+tier*.025)+ring/spec.rings)%1
    local lead=math.min(length*.18,width*.72)
    local tail=math.min(length*.10,width*.46)
    local depth=lead+travel*(length-lead-tail)
    local center=origin+dir*depth
    local r=radius*(.85+.2*math.sin(travel*math.pi))*(tier>=1 and 1.25 or 1)
    if midTier then r*=.60 end
    local phase=age*spec.motif.drift+ring*.6
    local support=midTier or high and ring>1
    local ringColor=support and supportColor or color
    local ringWidth=support and .1 or .16+tier*.012
    local fade=1-math.sin(travel*math.pi)^.5
    local alpha=support and .6+travel*.25 or .26+travel*.32
    local ringAlpha=alpha+(1-alpha)*fade
    local ringMaterial=support and Enum.Material.SmoothPlastic or nil
    for i=1,10 do
     -- Broken collars leave clear channels instead of stacking opaque hoops.
     -- One bright collar carries high tiers; supporting contours stay readable
     -- without stacking luminous hoops over the target and contact burst.
     line(rig,center+collarOffset((i-1)*math.pi/5+phase,r,depth),center+collarOffset((i-.28)*math.pi/5+phase,r,depth),ringWidth,ringColor,ringAlpha,ringMaterial)
    end
   end
   if midTier then semanticCollarEnd=rig.used end
   if tier==10 then
    -- Use the same filament allocation for two fuller, oppositely wound rails.
    helixFirst=rig.used+1
    local segments=spec.strands*12/2
    local thickness=math.min(.42,width*.060,length*.068)
    local railAlpha=.22
    if casterProfile then
     thickness=math.min(.275,thickness*(.56+.17*spread))
     railAlpha=.40+.16*(1-spread)
    end
    if rig.helixTint~=color then
     rig.helixTint=color
     rig.helixTintWarm=color:Lerp(white,.08)
     rig.helixTintBright=color:Lerp(white,.24)
    end
    for rail=1,2 do
     local hand=rail==1 and 1 or -1
     local tint=rail==1 and rig.helixTintWarm or rig.helixTintBright
     local previous=origin
     for i=1,segments do
      local t=i/segments
      local depth=length*t
      local phase=(rail-1)*math.pi+hand*(t*math.pi*2.8-age*1.55)
      local surge=.5+.5*math.cos(12*t-age*6+rail*math.pi)
      local reach=math.min(radius*.85,crownRadius(depth))*math.sin(t*math.pi)^.48*(.74+.22*surge)
      local point=origin+dir*depth+offset(phase,reach)
      local taper=.48+.52*math.sin((i-.5)*math.pi/segments)
      line(rig,previous,point,thickness*taper,tint,railAlpha+.18*(1-surge),Enum.Material.Neon)
      previous=point
     end
    end
    helixLast=rig.used
   elseif spec.strands>0 then
    -- Alternating corners bend with a traveling phase. The arcs change shape
    -- along their length, instead of revolving as a rigid ribbon.
    local solar=tier==6
    local strandColor=color:Lerp(black,.16)
    local strandMaterial=solar and Enum.Material.SmoothPlastic or Enum.Material.Neon
    local thickness=math.min(solar and .37 or tier==9 and .36 or .27,width*(solar and .063 or tier==9 and .058 or .048),length*.068)
    -- A crossing braid, a double crest, then a wider launch that winds to a point.
    local turns=solar and 3.95 or spec.turns
    local rotation=age*1.4
    if solar then rotation=1.35-age*1.1
    elseif tier==7 then turns+=3.8;rotation=-age*1.2
    elseif tier==8 then rotation=age*1.65
    elseif tier==9 then turns+=4.5;rotation=age*1.6 end
    local waist=tier==8 and .5+.09*math.sin(age*3.4) or 0
    for strand=1,spec.strands do
     local previous=origin
     local phaseOffset=solar and (strand-1)*2.42 or strand*math.pi*2/spec.strands
     local span=solar and strand==2 and .72 or 1
     for i=1,12 do
      local t=i/12
      local depth=length*t
      local bend=(i%2==0 and 1 or -1)*math.sin(t*9-age*4.6+phaseOffset)
      local phase=phaseOffset+rotation+t*turns+bend*(solar and .36 or .55)
      local crest=solar and (.5+.5*math.cos(t*math.pi*2-age*2.5+phaseOffset)) or 1
      local edge=math.sin(t*math.pi)
      local taper=if tier==5 then t^.7*edge^.32 elseif tier==9 then (1-t)^.62 else edge^.56
      local reach=math.min(depth*.22,(length-depth)*.35,width*(solar and .35 or .32),radius*.90*taper)
      if tier==5 then reach*=.28+.72*t
      elseif tier==8 then reach*=.14+.86*math.min(1,math.abs(t-waist)*6)
      elseif tier==9 then reach*=math.max(.08,1-math.max(0,t-.36)*1.78) end
      reach*=span*(.68+.24*bend)*(solar and (.58+.42*crest) or 1)
      local point=origin+dir*depth+offset(phase,reach)
      -- Carry a tapered pulse through the corners without spawning extra parts.
      local charge=.5+.5*math.cos(t*13-age*8+phaseOffset)
      local weight=thickness*span*(.35+.65*edge)*(.91+.09*charge)
      line(rig,previous,point,weight,strandColor,.10+.29*(1-charge),strandMaterial)
      previous=point
     end
    end
    -- Keep the gold/equipped hue on the arcs against the pale imported core.
    semanticCollarEnd=rig.used
   end
   if tier>=4 then
    -- Reuse each pair of tip spokes for a short discharge that rejoins the shaft.
    -- The bend moves continuously; adjacent segments share one elbow.
    local bolts=spec.sparks/2
    for bolt=1,bolts do
     local drift,head,angle
     local span=math.min(length*.13,width*.92)
     if tier==5 then
      -- Three rays share one shoulder and open together before the target.
      drift=age*4
      head=length*(.84+.025*math.sin(drift))
      span=math.min(length*.18,width*1.15)
      angle=bolt*2*math.pi/bolts+.16*math.sin(drift)
     elseif tier==7 then
      -- Two opposed pairs pass down the beam as a wave; each stays inside its lane.
      local pair=math.floor((bolt-1)/2)
      drift=age*3.6+pair*math.pi
      head=length*(.40+pair*.35+.075*math.sin(drift))
      angle=(bolt-1)*math.pi+pair*math.pi*.5+.3*math.sin(drift)
     else
      drift=age*5.2+bolt*2.4
      head=length*(.38+.57*bolt/bolts+.018*math.sin(drift))
      angle=bolt*2.4+.38*math.sin(drift)
     end
     local base=math.min(width*.052,length*.02)
     local bend=math.min(width*(.17+.055*math.sin(drift+.8)),length*.06)
     local foot=origin+dir*(head-span)+offset(angle,base)
     local elbow=origin+dir*(head-span*(.54+.16*math.cos(drift)))+offset(angle+.35*math.sin(drift*1.3),bend)
     local tip=origin+dir*head+offset(angle+.18,base*.65)
     local weight=(.08+tier*.006)*(.85+.15*math.sin(drift+.8))
     local alpha=high and .55 or .3
     local material=high and Enum.Material.SmoothPlastic or nil
     line(rig,foot,elbow,weight,color,alpha,material)
     line(rig,elbow,tip,weight*.66,color,alpha+.1,material)
    end
   else
    for i=1,spec.sparks do
     local phase=i*math.pi*2/spec.sparks+age*(i%2==0 and .6 or -.6)
     local back=math.min(length*.15,radius*.8)
     line(rig,finish+offset(phase,math.min(radius*.25,width*.26,length*.12)),finish-dir*back+offset(phase,math.min(width*.26,length*.12)),.08+tier*.006,color,.3)
    end
   end
  end
  local contactShadow
  if rig.contactPosition then
   contactShadow=color:Lerp(black,.8)
   local quietContact=quiet or distance>Style.FarDistance
   local progress=math.clamp((now-rig.contactBorn)/.28,0,1)
   local ease=1-(1-progress)^3
   local heat=(1-progress)^2
   local fade=progress*progress
   local extent=math.min(width*.48,quietContact and 1.8 or 1.65+ease*.75)
   local inner=extent*(quietContact and .72 or .52+ease*.24)
   local count=quietContact and 4 or 8
   local contactDir=rig.contactDirection
   local contactRight,contactUp=rig.contactBasis.RightVector,rig.contactBasis.UpVector
   local center=rig.contactPosition-contactDir*.7
   local backThickness=quietContact and .18 or .2-.08*progress
   local coreThickness=quietContact and .1 or .12-.07*progress
   local coreColor=color:Lerp(white,quietContact and .3 or .2+.55*heat)
   local strike=ownCast and not quietContact and strikes[tier]
   -- Short outward strokes differ from traveling collars. Offset them from the
   -- root's body depth; quiet strokes stay still without screen/camera effects.
   for i=1,count do
    local angle=(i-.5)*math.pi*2/count
    local radial=contactRight*math.cos(angle)+contactUp*math.sin(angle)
    local from=center+radial*inner;local to=center+radial*extent
    if strike then
     local curl=strike.turn*(1-.6*ease)
     if strike.split and i%2==0 then curl=-curl end
     local ray=math.cos((angle-strike.axis)*strike.points)
     local reach=.64+.36*ray
     -- A three-ray breakout at 50, a high central plume at 90, and
     -- opposing hooks at 100. Keep the damage centre open throughout.
     if tier==5 then
      reach=if i==2 or i==5 or i==8 then 1 else .32
      curl*=reach
     elseif tier==9 then
      reach=if i==2 or i==3 then 1 elseif i==1 or i==4 then .62 else .3
      curl*=if i<=2 or i>=7 then 1 else -1
     elseif tier==10 then
      reach=if i%2==0 then .55+.35*ease else 1
     end
     local tip=angle+curl
     to=center+(contactRight*math.cos(tip)+contactUp*math.sin(tip))*(inner+(extent-inner)*reach)
    end
    line(rig.contact,from,to,backThickness,contactShadow,quietContact and .15 or .1+fade*.82,Enum.Material.SmoothPlastic,"contact")
    line(rig.contact,from-contactDir*.12,to-contactDir*.12,coreThickness,coreColor,quietContact and .3 or .05+fade*.9,Enum.Material.Neon,"contact")
   end
  end
  if isRoblox then
   syncShaft(rig,origin,dir,length,age,quiet,suppressSecondary or not detailed,viewer)
   local styleSpec=Style.StyleForLevel(rig.level)
   local accent=color:Lerp(white,.32)
   if quiet or lane then
    if rig.vfx and rig.vfx.particles then
     -- Detaching the template alone retains the previous column during a
     -- brief camera crossing. Resume on fresh particles at the new aim.
     for _,entry in ipairs(rig.vfx.emitters) do
      local emitter=entry.inst
      if emitter.Enabled then emitter.Enabled=false;emitter:Clear() end
     end
     rig.vfx.particles=false
     rig.vfx.particleReach=nil
    end
    if rig.vfx and rig.vfx.root.Parent then rig.vfx.root.Parent=nil end
   else
    -- Keep the moving core beneath the finale without washing out its rails.
    syncVfx(rig,origin,finish,dir,length,width,distance,styleSpec,suppressSecondary,age,casterProfile and tier==10)
    if rig.vfx then
     syncPlume(rig.vfx,tier,length,width,age,color,detailed and not suppressSecondary,spread,sideView)
    end
   end
   local hasVfx=not quiet and not lane and rig.vfx~=nil
   -- Keep a glint for the fallback, but let the pointed ribbon finish the
   -- shot. The old fire-beam spine left a rounded end behind the tip.
   local tapered=hasVfx and (rig.vfx.edgeCount or 0)>0
   local fineTip=tapered and casterProfile
   local detailTint=rig.used>5 and color:Lerp(accent,.35)
   for i=1,rig.used do
    local p=rig.parts[i]
    if crowdedSignature or casterProfile and (i==1 or i==2 or i==(quiet and 4 or 5)) or compactAxis then
     p.LocalTransparencyModifier=0
    elseif i==1 and zoomedOut then
     -- At this scale the inner filament alone can be narrower than one pixel.
     p.LocalTransparencyModifier=0
     p.Transparency=.22
    elseif i==1 then
     p.LocalTransparencyModifier=launchCollar and 0 or 1
    elseif i==2 and hasVfx then
     p.LocalTransparencyModifier=1
    elseif partKind[p]=="detail" then
     -- Native templates must not erase the ten-level lightning progression.
     if i>semanticCollarEnd and (not helixFirst or i<helixFirst or i>helixLast) then p.Color=detailTint end
     p.LocalTransparencyModifier=0
    elseif i==2 then
    p.Color=color;p.LocalTransparencyModifier=quiet and tier==0 and 0 or .35
    elseif i==3 then
     p.Color=color:Lerp(white,.15)
     -- Hand the full-detail core to the tip-tapered ribbon. Preserve a faint
     -- spine for angles where a camera-facing ribbon is nearly edge-on.
     p.LocalTransparencyModifier=if not hasVfx then .1 elseif fineTip then .94 elseif tapered and not high then .78
      elseif high and detailed and not casterProfile and not launchCollar then .58 else .25
    elseif i==4 then
     p.Color=accent;p.LocalTransparencyModifier=if fineTip then .94 else .2
    elseif i==5 then
     p.Color=color;p.LocalTransparencyModifier=.2
    end
    if lane then
     -- Fade peripheral strokes, never the continuous centre filament.
     if i~=3 then p.LocalTransparencyModifier=math.max(p.LocalTransparencyModifier,rig.lanePriority and .68 or .44) end
    end
   end
   local contactTint=rig.contact.used>0 and color:Lerp(white,.45)
   for i=1,rig.contact.used do
    local cp=rig.contact.parts[i]
    cp.LocalTransparencyModifier=0
    cp.Color=i%2==1 and contactShadow or contactTint
   end
  end
 elseif isRoblox then
  releaseShaft(rig)
  destroyVfx(rig)
 end
 for i=#rig.parts,rig.used+1,-1 do release(rig.parts[i]);rig.parts[i]=nil end
 for i=#rig.contact.parts,rig.contact.used+1,-1 do release(rig.contact.parts[i]);rig.contact.parts[i]=nil end
end
function Visuals.Destroy(rig)
 if not live[rig] then return end
 live[rig]=nil
 releaseShaft(rig)
 local vfx=rig.vfx
 if vfx and not spareVfx[vfx.styleId] then
  for _,entry in ipairs(vfx.emitters) do entry.inst:Clear() end
  vfx.root.Parent=nil
  -- A new cast refreshes its detached geometry before it becomes visible.
  vfx.origin=nil
  vfx.particleReach=nil
  vfx.lastBucket=nil
  spareVfx[vfx.styleId]=vfx
  rig.vfx=nil
 else
  destroyVfx(rig)
 end
 for _,part in ipairs(rig.parts) do release(part) end
 for _,part in ipairs(rig.contact.parts) do release(part) end
 table.clear(rig.parts)
 table.clear(rig.contact.parts);rig.contactPosition=nil
end
function Visuals.Clear()
 for rig in pairs(live) do Visuals.Destroy(rig) end
 for _,vfx in pairs(spareVfx) do vfx.root:Destroy() end
 table.clear(spareVfx)
 for _,part in ipairs(pool) do part:Destroy() end
 table.clear(pool);allocated=0
end
function Visuals.Budget() return allocated,#pool end
return Visuals
