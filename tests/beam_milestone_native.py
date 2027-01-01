"""Execute actual template builders + sync/visibility with bounded Instance-tree doubles.
Not a native rendering, asset-permission, voice transport or GPU test.
"""
from pathlib import Path
import subprocess,tempfile
from xml.etree import ElementTree
import beam_silhouette as support
R=Path(__file__).resolve().parents[1]
P=R/'src/StarterPlayer/StarterPlayerScripts/BeamVisuals.luau'
hollow_asset=ElementTree.parse(R/'assets/vfx/HollowPurpleBeam.rbxmx')
central=next(item for item in hollow_asset.iter('Item')
             if item.findtext('Properties/string[@name="Name"]')=='Hollow Purple')
roles={item.findtext('Properties/string[@name="Name"]'): item.findtext('Properties/Content[@name="Texture"]/url')
       for item in central.iter('Item') if item.get('class')=='Beam'}
assert {name: texture for name,texture in roles.items() if name.startswith('Core')} == {
    'CoreSpine':'rbxassetid://107624017803706', 'CoreFlow':'rbxassetid://13135259077',
}, roles
ENV=r'''
function V.__eq(a,b)return a.X==b.X and a.Y==b.Y and a.Z==b.Z end
function Colors.__eq(a,b)return a.R==b.R and a.G==b.G and a.B==b.B end
local tintLerps=0
local helixTintLerps=0
local lerpTint=Colors.Lerp
function Colors:Lerp(color,alpha)
 tintLerps+=1
 if alpha==.08 or alpha==.24 then helixTintLerps+=1 end
 return lerpTint(self,color,alpha)
end
local objects={}
local beamMounts=0
local methods={}
local mt={__index=function(self,k)if k=='Parent' then return rawget(self,'_parent')end;return methods[k]end,
 __newindex=function(self,k,v)
  if k=='Parent' then
   if self.Name=='VoiceEnergy' and v==workspace then beamMounts+=1 end
   rawset(self,'_parent',v)
  else rawset(self,k,v) end
 end}
function methods:IsA(c)return self.ClassName==c or c=='BasePart' and (self.ClassName=='Part' or self.ClassName=='MeshPart')end
function methods:GetChildren()local out={};for _,v in ipairs(objects)do if not v.dead and v.Parent==self then table.insert(out,v)end end;return out end
function methods:GetDescendants()local out={};for _,v in ipairs(self:GetChildren())do table.insert(out,v);for _,sub in ipairs(v:GetDescendants())do table.insert(out,sub)end end;return out end
function methods:FindFirstChild(n)for _,v in ipairs(self:GetChildren())do if v.Name==n then return v end end end
function methods:FindFirstChildOfClass(n)for _,v in ipairs(self:GetChildren())do if v:IsA(n)then return v end end end
function methods:Destroy()for _,v in ipairs(self:GetChildren())do v:Destroy()end;self.dead=true;self.Parent=nil end
function methods:ClearAllChildren()for _,v in ipairs(self:GetChildren())do v:Destroy()end end
function methods:Clear()self.clearCount=(self.clearCount or 0)+1 end
local function make(class,name,parent)
 local v=setmetatable({ClassName=class,Name=name or class},mt);table.insert(objects,v);v.Parent=parent
 return v
end
function methods:Clone()
 local v=make(self.ClassName,self.Name)
 for k,value in pairs(self)do if k~='_parent' and k~='dead' then v[k]=value end end
 for _,child in ipairs(self:GetChildren())do child:Clone().Parent=v end
 return v
end
Instance={new=function(class)return make(class)end}
CFrame.identity=CFrame.new(Vector3.zero)
local NumberSequenceKeypoint={new=function(t,v,e)return {Time=t,Value=v,Envelope=e or 0}end}
local NumberSequence={new=function(k)return {Keypoints=k}end}
local NumberRange={new=function(a,b)return {Min=a,Max=b or a}end}
local ColorSequence={new=function(c)return {Keypoints={{Value=c}}}end}
local authored=ColorSequence.new(Color3.fromRGB(130,54,204))
local templates=make('Folder','VfxTemplates',workspace)
local function beam(parent,width,name)
 local b=make('Beam',name or 'Filament',parent)
 b.Width0=width;b.Width1=width*.6;b.CurveSize0=0;b.CurveSize1=0;b.LightEmission=.2;b.TextureSpeed=2
 b.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.1,.06),NumberSequenceKeypoint.new(1,.7,.1)})
 b.Color=authored
 return b
end
local function emitter(parent)
 local e=make('ParticleEmitter','Sparks',parent);e.LightEmission=.1;e.Rate=30;e.Enabled=true
 e.Color=authored
 e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1,0),NumberSequenceKeypoint.new(1,0,0)})
 e.Acceleration=Vector3.zAxis*15;e.VelocityInheritance=1;e.Lifetime=NumberRange.new(.5,2)
 e.Speed=NumberRange.new(1,3);return e
end
local starter=make('Folder','StarterBeam',templates)
local p=make('Part','Part',starter);beam(p,1.5,'Beam11');beam(p,.7,'Beam6');beam(p,1.5,'Beam112');beam(p,1.5,'Beam91')
local a=make('Attachment','Attachment',p);emitter(a)
local e=make('Part','Part1',starter);emitter(make('Attachment','Attachment',e))
local fire=make('Folder','FireBeam',templates)
local f=make('MeshPart','Beam',fire);beam(f,15);beam(f,8)
local fireInner=make('MeshPart','Beam',f)
local fireLeft=make('Attachment','Left',fireInner);local fireRight=make('Attachment','Right',fireInner)
local unavailableSlash='rbxassetid://129799098294780'
local retainedSlash='rbxassetid://132896267631926'
for index,slashWidth in ipairs({10,3,20,5,5,20}) do
 local slash=beam(fireLeft,slashWidth,'Beam Slash 1')
 slash.Attachment0=fireLeft;slash.Attachment1=fireRight
 slash.CurveSize0=15;slash.CurveSize1=-23
 slash.Texture=(index==2 or index==4 or index==5) and retainedSlash or unavailableSlash
end
for i=1,4 do
 local particle=emitter(f)
 particle.ZOffset=-7.46
 particle.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,19,6),NumberSequenceKeypoint.new(1,0,0)})
 if i==2 then particle.Speed=NumberRange.new(-8,2) end
end
local fireStart=make('Attachment','Start',f)
emitter(fireStart);emitter(make('Attachment','Attachment',fireStart))
local stratStart=make('Attachment','Start',make('Part','strat',fire))
emitter(make('Attachment','Attachment',stratStart))
local hollow=make('Folder','HollowPurpleBeam',templates)
local h=make('Part','Hollow Purple',hollow)
-- A ribbon is first to exercise the engine's unspecified sibling order.
beam(h,13.6153802872);beam(h,2.2692313194,'CoreSpine');beam(h,3.4038450718)
beam(h,6.8076901436,'CoreFlow');beam(h,6.8076901436,'Beam1')
for i=1,4 do emitter(h).LightEmission=-5 end
for _,child in ipairs(h:GetChildren()) do
 if child:IsA('Beam') then child.LightEmission=child.Name=='Beam1' and .4 or 0 end
end
-- A side demo and unknown script must never become live Hollow Purple children.
beam(make('Part','Amplified',hollow),99);make('Script','Untrusted',h)
local game={GetService=function()return {FindFirstChild=function(_,n)if n=='VfxTemplates'then return templates end end}end}
local function typeof(x)if x==game then return 'Instance' elseif getmetatable(x)==V then return 'Vector3' else return type(x)end end
'''
CHECKS=r'''
local checks=0
local function check(v,m)assert(v,m);checks+=1 end
local function near(a,b)return math.abs(a-b)<.00001 end
local manager=B.new(Visuals.Create,Visuals.Update,Visuals.Destroy)
-- Simulate a 120 Hz head pose between 30 Hz geometry updates. The muzzle
-- must follow without waiting for the next remote or rerendering the plume.
do
 local head={Position=Vector3.zero,Size=vec(2,1,1),CFrame={LookVector=Vector3.zAxis,UpVector=Vector3.yAxis},IsA=function()return true end}
 local actor={Character={Parent=workspace,FindFirstChild=function()return head end}}
 local tip=vec(0,0,40)
 for _,id in {11,"test:11",22,"test:22"} do
  for tier=0,10 do
   for _,quiet in {false,true} do
    local level=math.max(1,tier*10)
    manager:Update(id,0,Vector3.zero,Vector3.zAxis,40,4,color,level,quiet)
    manager:Track(id,actor,actor.Character)
    local rig=manager.entries[id].visual
    manager:Expire(.01,Visuals.MoveMouth)
    Visuals.Animate(rig,rig.born+.3,vec(0,0,-6),quiet,false,false,false,false,nil,id==11 or id=="test:11")
    local used=#objects
    for frame=1,3 do
     head.Position=vec(frame*.8,frame*.24,frame*.25)
     manager:Expire(.01+frame/120,Visuals.MoveMouth)
     local mouth=head.Position+vec(0,-.15,.48)
     check((rig.shaft.body.Attachment0.WorldPosition-mouth).Magnitude<.0001,'Shaft mouth waited for the next animation tick')
     check((rig.shaft.tip.Attachment1.WorldPosition-tip).Magnitude<.0001,'Following mouth moved wall endpoint')
    end
    check(#objects==used,'Renderer allocated instances on pose-only frames')
    manager:Remove(id)
    head.Position=Vector3.zero
   end
  end
 end
 Visuals.Clear()
end
-- Sweep the old decorative envelope independently of the core width tests below.
do
 local rig=Visuals.Create()
 for _,own in {true,false} do
  for level=1,100 do
   local width=4+3*(level-1)/99
   local scale=1.3^math.floor(level/10)
   Visuals.Update(rig,Vector3.zero,Vector3.zAxis,40,width,color,level,false)
   Visuals.Animate(rig,rig.born+.6,Vector3.zero,false,true,false,false,false,nil,own)
   local widest=0
   for _,entry in rig.vfx.beams do
    local beam=entry.inst
    if beam.Enabled then widest=math.max(widest,beam.Width0,beam.Width1) end
   end
   check(near(widest,.75*scale),'Visible ribbon missed 30% tier step at '..level)
   check(near(rig.parts[3].Size.Y,(own and .175 or .125)*scale),'Spine missed 30% tier step at '..level)
   check(rig.width==width,'Cosmetic scale changed hit width')
   Visuals.Animate(rig,rig.born+.7,Vector3.zero,true,true,false,false,false,nil,own)
   check(near(rig.parts[3].Size.Y,.040625*scale),'Quiet spine missed 30% tier step at '..level)
  end
 end
 Visuals.Destroy(rig);Visuals.Clear()
end
for _,width in ipairs({1,7})do
 local prior=0
 for _,level in ipairs({1,10,20,30,40,50,60,70,80,90,100})do
  -- Same actual manager update contract used for local and remote SustainedBeam.
  for _,id in ipairs({11,22})do
   manager:Update(id,0,Vector3.zero,Vector3.zAxis,40,width,color,level,false)
   local r=manager.entries[id].visual
   Visuals.Animate(r,r.born+.6,Vector3.zero,false,true,false)
   local v=r.vfx;check(v and v.styleId==StyleSource.StyleForLevel(level).id,'native family missing')
   if level>=40 and level<80 then
    local retained=0
    for _,entry in ipairs(v.beams) do
     local slash=entry.inst
     if slash.Texture==retainedSlash then
      retained+=1
      local index=({2,4,5})[retained]
      local expected=.22+(index%3)*.26-.08
      local matched=false
      for _,offset in ipairs(v.attOffsets) do
       if offset.att==slash.Attachment0 then matched=near(offset.midFrac,expected) end
      end
      check(matched and not entry.isCore,'Healthy FireBeam slash lost its original slot or role')
      local reach=math.min(r.artWidth*.22,40*.08)
      check(near(slash.CurveSize0,reach*15/23) and near(slash.CurveSize1,-reach),'Imported slash escaped the lightning envelope')
     end
    end
    for _,descendant in ipairs(v.root:GetDescendants()) do
     check(not descendant:IsA('Beam') or descendant.Texture~=unavailableSlash,
      'Unavailable FireBeam slash remained in the cloned render tree')
    end
    local initial={}
    for i,e in v.slashes do initial[i]=e.inst.Attachment0.Position end
    Visuals.Animate(r,r.born+.83,Vector3.zero,false,true,false)
    for i,e in v.slashes do
     local a,b=e.inst.Attachment0.Position,e.inst.Attachment1.Position
     check(math.abs(initial[i].X-a.X)>.001,'Fire slash frozen at fixed aim')
     check(near(b.X-a.X,40*.16) and math.max(math.abs(a.X),math.abs(b.X))<20,'Fire slash separated or overshot')
    end
    Visuals.Animate(r,r.born+.6,Vector3.zero,false,true,false)
    local sourceFailed=0
    for _,sourceSlash in ipairs(fireLeft:GetChildren()) do
     if sourceSlash.Texture==unavailableSlash then sourceFailed+=1 end
    end
    check(retained==3 and #fireLeft:GetChildren()==6 and sourceFailed==3,
     'FireBeam slash exclusion altered healthy siblings or the source template')
    for _,entry in ipairs(v.beams) do
     local k=entry.inst.Transparency.Keypoints
     local opacity=entry.isCore and 1 or .12
     check(#k==2 and near(k[1].Value,1-.9*opacity) and near(k[2].Value,1-.3*opacity)
      and near(k[1].Envelope,.06*opacity) and near(k[2].Envelope,.1*opacity),
      'Fire ribbon washed out lightning or lost its authored gradient')
    end
   end
   local widest=0;for _,entry in ipairs(v.beams)do widest=math.max(widest,entry.inst.Width0,entry.inst.Width1)end
   check(near(widest,.75*1.3^math.floor(level/10)),'native milestone width lost')
   if id==11 then check(widest>prior,'native decade did not grow');prior=widest end
   local spec=StyleSource.Detail(level,false,0)
   check(#r.parts==5+spec.rings*(spec.waveSegments or 10)+2*(spec.forkSegments or 0)+spec.strands*12+spec.sparks,'native part recipe mismatch')
   for i,part in ipairs(r.parts)do
    check(part.Shape~=Enum.PartType.Ball,'sphere returned')
    if i>5 then check(part.LocalTransparencyModifier==0,'native hides milestone decoration')end
   end
   if level<40 then
    for _,entry in ipairs(v.beams) do
     local beam=entry.inst
     local k=beam.Transparency.Keypoints
     check(k[1].Value==1 and k[#k].Value==1 and k[2].Value<.5 and beam.Width1<beam.Width0*.3,
      'Starter ribbon retained a square cut')
    end
    for _,entry in ipairs(v.beams) do check(entry.inst.LightEmission==.2,'Early near-template glow washed out the tint') end
   end
   if spec.waveSegments then
    local sonicParts=spec.rings*spec.waveSegments
    for i=6,5+sonicParts do
     local wave=r.parts[i]
     local shade=.88
     check(wave.Shape==Enum.PartType.Cylinder and wave.Material==Enum.Material.Neon and near(wave.Color.R,color.R*shade)
      and near(wave.Color.G,color.G*shade) and near(wave.Color.B,color.B*shade),'Native tint diluted the sonic wave')
    end
    Visuals.Animate(r,r.born+.6,vec(0,width*.66,12),false,true,false,false,true)
    check(#r.parts==4 and r.proximityQuiet,'Close camera retained the first unlock collar')
    Visuals.Animate(r,r.born+.6,Vector3.zero,false,true,false)
   end
   for _,o in ipairs(v.root:GetDescendants())do check(not o:IsA('Script'),'script cloned')end
   if level>=80 then
    check(#v.beams==5 and #v.emitters==4,'wrong hollow demo selected')
    for _,e in ipairs(v.emitters)do
     check(e.inst.LightEmission==.35,'Negative imported emission darkened high-tier sparks')
     check(e.inst.LockedToPart and e.inst.Brightness==.75,'Particle drift or overexposure')
    end
    for _,b in ipairs(v.beams)do
     local opacity=b.isCore and .45 or .28
     local k=b.inst.Transparency.Keypoints
     check(near(k[1].Value,1-.9*opacity) and near(k[2].Envelope,.1*opacity),'High-tier mist washed out the arcs or faded the core')
     check(b.inst.LightEmission==(if b.inst.Name=='Beam1' then .4 else .18),'High-tier ribbon contrast lost')
     check(b.inst.Brightness==(if b.inst.Name=='CoreSpine' then 1.35 else .65),'Lost imported glare limits')
    end
    local cores={}
    for _,entry in ipairs(v.beams)do if entry.isCore then cores[entry.inst.Name]=true end end
    check(cores.CoreSpine and cores.CoreFlow and not cores.Filament and not cores.Beam1,
     'Hollow Purple chose core layers by sibling order')
   end
   for _,entry in ipairs(v.emitters) do
    local em=entry.inst
    check(em.Acceleration.Magnitude==0 and em.VelocityInheritance==0 and math.max(math.abs(entry.baseSpeed.Min),math.abs(entry.baseSpeed.Max))*em.Lifetime.Max<=.40001
     and (not em.Enabled or math.max(math.abs(em.Speed.Min),math.abs(em.Speed.Max))*em.Lifetime.Max<=.60001),'Column particles drift beyond shaft')
   end
   local root=v.root
   local widths,sizes={},{}
   for i,entry in ipairs(v.beams)do widths[i]={entry.inst.Width0,entry.inst.Width1}end
   for i=1,5 do sizes[i]=r.parts[i].Size end
   Visuals.Animate(r,r.born+.6,Vector3.zero,false,true,false,true)
   check(#r.parts==5 and r.vfx.root==root,'Crowded mode lost the core rig or retained decoration')
   local coreMax=0
   for i,entry in ipairs(v.beams) do if entry.isCore then coreMax=math.max(coreMax,unpack(widths[i])) end end
   local crowdedScale=widest*.55/coreMax
   for i,entry in ipairs(v.beams)do
    check(entry.inst.Enabled==entry.isCore,'Crowded mode hid a core or kept a secondary template')
    check(near(entry.inst.Width0,widths[i][1]*crowdedScale) and near(entry.inst.Width1,widths[i][2]*crowdedScale),
     'Crowded native texture retained the broad firing width')
    check(entry.inst.TextureSpeed==entry.baseTextureSpeed,'Crowded mode changed core motion')
   end
   local first=r.parts[1]
   if level>=80 then
    local eye=vec(12,0,0)
    local function inspect(time)
     Visuals.Animate(r,r.born+time,eye,false,true,false,true)
     check(#r.parts==5 and r.parts[3].CFrame.Target.Z==40,'Lost crowded core')
     local tips={}
     for _,i in {1,2,4,5} do
      local p=r.parts[i]
      check(p.LocalTransparencyModifier==0 and p.Material==Enum.Material.SmoothPlastic
       and p.Shape==Enum.PartType.Block and p.Color==color and p.Transparency<.5,
       'Crowd accents hidden, emissive or untinted')
      local tip=p.CFrame.Target
      for _,point in {tip,p.CFrame.Position*2-tip} do
       check(point.Z>=0 and point.Z<=40 and vec(point.X,point.Y,0).Magnitude+p.Size.Y*.5<=r.artWidth*.36,
        'Crowd accent escaped beam')
      end
      tips[i]=tip
     end
     check(math.abs(tips[1].Y)>r.artWidth*.25 and tips[1].Y*tips[4].Y<0,'Crowd accent hidden by shaft')
     if level==80 then
      check(tips[1].Z<17 and tips[4].Z>23,'Twin crests merged')
     elseif level==90 then
      check(near(tips[1].Z,tips[4].Z) and (tips[2]-tips[5]).Magnitude<.001,'Lance failed to converge')
     else
      check(tips[1].Y*tips[2].Y<0 and tips[4].Y*tips[5].Y<0,'Finale lost crossing')
     end
     check(tips[5].Z>30 and r.parts[3].Size.Y<.46 and r.parts[3].Transparency>=.3,'Crowd core buried its folds')
     return tips[1]
    end
    check(near(r.parts[3].Size.Y,.02625*1.3^(level/10)),'Crowd progression lost spine widths')
    local before=inspect(.1)
    check((before-inspect(.4)).Magnitude>.02,'Crowd accents frozen')
   else
    check(first.LocalTransparencyModifier==1,'Crowded starter or mid-tier shell became visible')
    for i=1,5 do
     check(near(r.parts[i].Size.X,sizes[i].X) and near(r.parts[i].Size.Y,sizes[i].Y)
      and near(r.parts[i].Size.Z,sizes[i].Z),'Crowded mode changed pooled beam dimensions')
    end
    check(r.parts[4].Transparency==.95,'Crowded mode retained the opaque endpoint lens')
   end
   for _,entry in ipairs(v.emitters)do check(not entry.inst.Enabled,'Crowded mode kept particles')end
   if level<40 and width==7 then
    for _,entry in ipairs(v.beams) do
     check(entry.inst.LightEmission==entry.baseLightEmission,'Crowded starter retained altered glow')
    end
   end
   Visuals.Animate(r,r.born+.6,Vector3.zero,false,true,false)
   check(#r.parts>5 and r.parts[4].Transparency==.58 and r.parts[1].LocalTransparencyModifier==1,
    'Crowded mode did not restore after overlap')
   for i,entry in ipairs(v.beams)do
    check(near(entry.inst.Width0,widths[i][1]) and near(entry.inst.Width1,widths[i][2]),'Crowded texture width did not restore')
   end
   -- Each observer comfort source, far LOD, and restoration on the SAME rig.
   for _,mode in ipairs({{true,false,0},{false,true,0},{false,false,111}})do
    Visuals.Animate(r,r.born+.7,vec(0,0,mode[3]),mode[1],true,mode[2])
    check(#r.parts==4,'quiet native retained dynamic parts')
    if mode[3]==0 then
     check(root.Parent==nil and r.parts[2].LocalTransparencyModifier<1,'Quiet comfort retained template glare or hid the shaft')
     local first=r.parts[1]
     if level>=80 and first.Shape==Enum.PartType.Cylinder then
      local z=first.CFrame.Position.Z
      Visuals.Animate(r,r.born+.93,Vector3.zero,mode[1],true,mode[2],true)
      check(near(first.CFrame.Position.Z,z),'Reduced motion moved the band')
     end
     if level>=80 then
      check(first.LocalTransparencyModifier==0 and first.Material==Enum.Material.SmoothPlastic
       and near(first.Size.X,if level<90 then .45 elseif level<100 then .7 else 1.15)
       and first.Shape==(level>=90 and level<100 and Enum.PartType.Block or Enum.PartType.Cylinder) and first.Color==color,'Quiet high-tier launch collar missing or emissive')
     else
      check(first.LocalTransparencyModifier==1,'Quiet starter or mid-tier shell became visible')
     end
    else
     check(r.parts[1].LocalTransparencyModifier==1,'Far LOD exposed a local-only collar')
     check(root.Parent==workspace,'Distance LOD lost its template')
     for _,entry in ipairs(v.beams)do check(entry.inst.TextureSpeed==0 and entry.inst.Enabled==entry.isCore,'distance template motion')end
     for _,entry in ipairs(v.emitters)do check(not entry.inst.Enabled,'distance particles')end
     local widestFar=0;for _,entry in ipairs(v.beams)do if entry.inst.Enabled then widestFar=math.max(widestFar,entry.inst.Width0,entry.inst.Width1)end end
     check(near(widestFar,.75*1.3^math.floor(level/10)),'distance milestone width lost')
    end
    local first=r.parts[1].Size.Y
    Visuals.Animate(r,r.born+1.4,vec(0,0,mode[3]),mode[1],true,mode[2])
    check(near(first,r.parts[1].Size.Y),'quiet silhouette pulses')
    Visuals.Animate(r,r.born+1.5,Vector3.zero,false,true,false)
    check(r.vfx.root==root and root.Parent==workspace and #r.parts>4,'restore rebuild/leak')
    check(r.parts[1].LocalTransparencyModifier==1,'Normal rendering retained the quiet collar opacity')
    for _,entry in ipairs(v.beams)do check(entry.inst.TextureSpeed==entry.baseTextureSpeed,'texture did not restore')end
   end
   Visuals.Animate(r,r.born+1.6,vec(0,0,111),true,true,false)
   check(root.Parent==nil and #r.parts==4 and r.parts[1].LocalTransparencyModifier==1,
    'Past the detail distance, a quiet beam must not render the collar')
   for _,entry in ipairs(v.emitters)do
    check(not entry.inst.Enabled or entry.inst.Parent==v.midAnchor,'endpoint particle sphere returned')
   end
  end
 end
 manager:Clear()
end
-- A wall can shorten an already visible shot during a crowded fight.
do
 local r=Visuals.Create()
 for _,level in {80,90,100} do
  for _,len in {40,.5,.01,.99,1} do
   Visuals.Update(r,Vector3.zero,Vector3.zAxis,len,7,color,level,false)
   Visuals.Animate(r,r.born+.2,vec(12,0,0),false,true,false,true)
   local mark=r.parts[1]
   if len<1 then
    check(#r.parts==5 and mark.LocalTransparencyModifier==0 and mark.Color==color and mark.Size.X<=len
     and mark.Shape==(level==90 and Enum.PartType.Block or Enum.PartType.Cylinder)
     and r.parts[3].LocalTransparencyModifier==.25,'Short crowded shot lost its collar')
   else
    check(#r.parts==5 and mark.Shape==Enum.PartType.Block and r.parts[2].LocalTransparencyModifier==0,
     'Crowd accents did not restore as the shot extended')
   end
  end
 end
 Visuals.Destroy(r)
 Visuals.Clear()
end
-- Keep the tapered energy core on the two close arcs through tier and detail changes.
for _,width in ipairs({1,7})do
 local r=Visuals.Create()
 local function update(level) Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,width,color,level,false) end
 local function animate(viewer,quiet,crowded,guard)
  Visuals.Animate(r,r.born+.6,viewer or Vector3.zero,quiet,true,false,crowded,guard)
 end
 update(30);animate()
 check(r.vfx and r.vfx.root.Parent==workspace and #r.parts==29,'Fork lost the moving core')
 local function checkRibbons(quake)
  for _,entry in ipairs(r.vfx.beams) do
   local beam=entry.inst
   check(beam.Enabled==(not quake or beam.Name~='Beam6') and beam.TextureSpeed~=0,'Wrong moving ribbons for fork')
  end
 end
 checkRibbons(true)
 local lead=r.parts[11]
 local t=lead.CFrame.Target;local size=lead.Size;local tint=lead.Color
 update(20);animate();checkRibbons(false)
 local v=r.vfx
 check(v and v.root.Parent==workspace,'Regular lower tier did not restore native column')
 update(30);animate();checkRibbons(true)
 check(v.root.Parent==workspace and r.vfx==v and #r.parts==29,'Fork replaced its cached starter core')
 local actual=r.parts[11]
 check(near(t.X,actual.CFrame.Target.X) and near(t.Y,actual.CFrame.Target.Y)
  and near(size.Y,actual.Size.Y) and near(tint.R,actual.Color.R) and near(tint.G,actual.Color.G)
  and near(tint.B,actual.Color.B) and actual.LocalTransparencyModifier==0,'Fork geometry depends on the native column')
 animate(nil,false,true)
 check(v.root.Parent==workspace and #r.parts==5 and r.parts[4].Transparency==.95,'Crowded fork lost restored starter core')
 animate(vec(0,0,111))
 check(v.root.Parent==workspace and #r.parts==4,'Far fork did not restore starter core')
 animate(nil,true)
 check(v.root.Parent==nil and #r.parts==4,'Quiet fork retained streams')
 animate(vec(0,width*.66,12),false,false,true)
 check(v.root.Parent==nil and #r.parts==4 and r.proximityQuiet,'Close camera retained fork streams')
 animate()
 check(v.root.Parent==workspace and #r.parts==29,'Fork did not restore after quiet mode')
 Visuals.Destroy(r)
end
local writes=0
local function countWrites(object,keys)
 local values,watched={},{}
 for _,key in ipairs(keys) do
  watched[key]=true;values[key]=object[key];rawset(object,key,nil)
 end
 local original=getmetatable(object)
 setmetatable(object,{
  __index=function(self,k)
   if watched[k] then return values[k] end
   return original.__index(self,k)
  end,
  __newindex=function(self,k,v)
   if watched[k] then writes+=1;values[k]=v else original.__newindex(self,k,v) end
  end,
 })
 return function()
  setmetatable(object,original)
  for key in pairs(watched) do rawset(object,key,values[key]) end
 end
end
manager:Update(1,0,Vector3.zero,Vector3.zAxis,40,7,color,100,true)
local r=manager.entries[1].visual
Visuals.Animate(r,r.born+.59,Vector3.zero,false,false,false)
check(r.vfx==nil and #r.parts==4,'A quiet cast allocated an imported template at birth')
manager:Update(1,.6,Vector3.zero,Vector3.zAxis,40,7,color,100,false)
Visuals.Animate(r,r.born+.6,Vector3.zero,false,false,false)
local v=r.vfx
local initialClears=v.emitters[1].inst.clearCount or 0
for _,e in ipairs(v.beams) do countWrites(e.inst,{'Enabled','TextureSpeed'}) end
for _,e in ipairs(v.emitters) do countWrites(e.inst,{'Enabled','Rate'}) end
for _,mode in ipairs({{false,false},{false,true},{true,false},{false,false}}) do
 local reduced,crowded=table.unpack(mode)
 Visuals.Animate(r,r.born+.7,Vector3.zero,reduced,false,false,crowded)
 writes=0
 local clears=v.emitters[1].inst.clearCount
 Visuals.Animate(r,r.born+.8,Vector3.zero,reduced,false,false,crowded)
 check(writes==0,'Steady mode rewrote template properties')
 check(v.emitters[1].inst.clearCount==clears,'Steady mode cleared particles again')
end
check(v.emitters[1].inst.clearCount==initialClears+1 and v.emitters[1].inst.Enabled,'Particle transition failed to clear or restore')
Visuals.Contact(r,Vector3.zAxis*40,r.born+.81,1)
Visuals.Animate(r,r.born+.82,Vector3.zero,false,true,false)
check(#r.contact.parts>0,'Transparency write sample did not create contact parts')
local restore={}
for _,parts in ipairs({r.parts,r.contact.parts}) do
 for _,part in ipairs(parts) do table.insert(restore,countWrites(part,{'LocalTransparencyModifier'})) end
end
writes=0
tintLerps=0
Visuals.Animate(r,r.born+.83,Vector3.zero,false,true,false)
local visibleParts=#r.parts+#r.contact.parts
local warmTintLerps=tintLerps
check(writes==visibleParts,'Procedural transparency was written more than once per part')
check(r.parts[1].LocalTransparencyModifier==1 and r.parts[3].LocalTransparencyModifier==.58
 and r.contact.parts[1].LocalTransparencyModifier==0,'Beam transparency did not settle to its native values')
for _,reset in ipairs(restore) do reset() end
local tint=Color3.fromRGB(32,235,88)
local base=Color3.fromRGB(255,203,99)
local light=tint:Lerp(Color3.fromRGB(245,252,255),.32)
local baseLight=base:Lerp(Color3.fromRGB(245,252,255),.32)
local function sameColor(a,b)return near(a.R,b.R) and near(a.G,b.G) and near(a.B,b.B) end
local pale=Color3.fromRGB(245,252,255)
local railWarm,railBright=tint:Lerp(pale,.08),tint:Lerp(pale,.24)
local priorWarm=r.parts[26].Color
helixTintLerps=0
Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,7,tint,100,false)
Visuals.Animate(r,r.born+.86,Vector3.zero,false,true,false)
check(helixTintLerps==2 and not sameColor(priorWarm,r.parts[26].Color)
 and sameColor(r.parts[26].Color,railWarm) and sameColor(r.parts[44].Color,railBright),
 "Changed equipped color did not rebuild both helix tints")
helixTintLerps=0
Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,7,Color3.fromRGB(32,235,88),100,false)
Visuals.Animate(r,r.born+.87,Vector3.zero,false,true,false)
check(helixTintLerps==0 and sameColor(r.parts[26].Color,railWarm) and sameColor(r.parts[44].Color,railBright),
 "Unchanged equipped color repeated helix tint calculations")
for _,level in ipairs({100,50,10}) do
 manager:Update(1,1,Vector3.zero,Vector3.zAxis,40,7,tint,level,false)
 Visuals.Animate(r,r.born+1,Vector3.zero,false,false,false)
 local tintedVfx=r.vfx
 for _,entry in ipairs(tintedVfx.beams)do
  check(sameColor(entry.inst.Color.Keypoints[1].Value,entry.isCore and tint or light),'Explicit tint did not reach the cloned beam')
  countWrites(entry.inst,{'Color'})
 end
 for _,entry in ipairs(tintedVfx.emitters)do
  check(sameColor(entry.inst.Color.Keypoints[1].Value,light),'Explicit tint did not reach the cloned particles')
  countWrites(entry.inst,{'Color'})
 end
 check(sameColor(r.parts[5].Color,tint),'Explicit tint did not reach pooled geometry')
 writes=0
 manager:Update(1,1.2,Vector3.zero,Vector3.zAxis,40,7,tint,level,false)
 Visuals.Animate(r,r.born+1.2,Vector3.zero,false,false,false)
 check(writes==0 and r.vfx==tintedVfx,'Steady tint rewrote or reallocated template')
 Visuals.Animate(r,r.born+1.3,Vector3.zero,true,false,false)
 check(tintedVfx.root.Parent==nil and sameColor(r.parts[2].Color,tint),'Reduced effects lost the selected color')
 manager:Update(1,1.4,Vector3.zero,Vector3.zAxis,40,7,base,level,false)
 Visuals.Animate(r,r.born+1.4,Vector3.zero,false,false,false)
 check(r.vfx==tintedVfx,'Restoring default rebuilt the template')
 for _,entry in ipairs(tintedVfx.beams)do
  check(sameColor(entry.inst.Color.Keypoints[1].Value,entry.isCore and base or baseLight),'Default yellow did not return across beam tiers')
 end
 for _,entry in ipairs(tintedVfx.emitters)do
  check(sameColor(entry.inst.Color.Keypoints[1].Value,baseLight),'Default yellow did not return to particles')
 end
end
manager:Update(1,1,Vector3.zero,Vector3.zAxis,40,7,color,50,false)
Visuals.Animate(r,r.born+1,Vector3.zero,false,false,false)
for _,descendant in ipairs(r.vfx.root:GetDescendants()) do
 check(not descendant:IsA('ParticleEmitter') or descendant.Parent==r.vfx.midAnchor,
  'FireBeam retained inactive muzzle particles')
end
check(#r.vfx.emitters==4,'FireBeam must track exactly four column emitters')
for _,entry in ipairs(r.vfx.emitters) do
 check(entry.baseRate==18 and entry.inst.Rate==15,'Initial aggregate particle rate cap missing')
end
local column=r.vfx.emitters[1].inst
local before=column.clearCount or 0
for _,length in ipairs({39.9,4,4})do
 Visuals.Update(r,Vector3.zero,Vector3.zAxis,length,7,color,50,false)
 Visuals.Animate(r,r.born+1.1,Vector3.zero,false)
 check((column.clearCount or 0)==before+(if length==4 then 1 else 0),'Column contraction clear mismatch')
end
-- Smooth aim sweeps must retire particles emitted at the longest reach.
local prior=column.clearCount
for frame,length in ipairs({48,46,47,46,44,43,42,40,40})do
 Visuals.Update(r,Vector3.zero,Vector3.zAxis,length,7,color,50,false)
 Visuals.Animate(r,r.born+1.1+frame/30,Vector3.zero,false)
 local clears=if frame<5 then 0 elseif frame<8 then 1 else 2
 check(column.clearCount==prior+clears,'Gradual shortening left stale column particles or cleared on jitter')
end
manager:Destroy();Visuals.Clear();check(Visuals.Budget()==0,'cleanup')
local clipped=Visuals.Create()
local fullWidths={}
for _,len in ipairs({40,.1,3.5,40}) do
 Visuals.Update(clipped,Vector3.zero,Vector3.zAxis,len,5,color,60,false)
 Visuals.Animate(clipped,clipped.born+.5,Vector3.zero,false)
 for i,entry in ipairs(clipped.vfx.beams) do
  if not fullWidths[i] then fullWidths[i]=entry.inst.Width0 end
  local scale=entry.isCore and 1 or math.min(1,len/(2*clipped.artWidth))
  check(near(entry.inst.Width0,fullWidths[i]*scale),'Clipped wall hit retained an oversized decorative ribbon')
 end
 for _,entry in ipairs(clipped.vfx.emitters) do
  local em=entry.inst
  if len==.1 then check(em.clearCount==1,'Point-blank cutoff left live smoke') end
  check(em.Enabled==(len>=clipped.artWidth/2),'Point-blank smoke persisted or failed to recover')
  if em.Enabled then
   check(em.ZOffset==0,'Camera depth separated smoke from the beam')
   for _,kp in ipairs(em.Size.Keypoints) do
    check(kp.Value+kp.Envelope<=clipped.artWidth*.48+.0001,'Particle envelope exceeded shaft budget')
   end
  end
 end
 for _,off in ipairs(clipped.vfx.attOffsets) do
  local pos=off.att.Position
  local sideways=off.midFrac and math.sqrt(pos.Y^2+pos.Z^2) or math.abs(pos.X)
  check(sideways<=math.min(clipped.artWidth,len*.5)*.29,'Imported lightning anchor stayed away from a clipped shaft')
 end
 for _,entry in ipairs(clipped.vfx.slashes) do
  local cap=math.min(clipped.artWidth*.22,len*.08)
  for _,a in {entry.inst.Attachment0,entry.inst.Attachment1} do
   check(math.abs(a.Position.X)<=len*.5,'Fire slash past wall')
  end
  check(near(entry.inst.CurveSize0,cap*15/23) and near(entry.inst.CurveSize1,-cap),
   'Clipping or extending the shaft left a stale ribbon curve')
 end
end
Visuals.Destroy(clipped);Visuals.Clear()
local spareRoots={}
for _,level in ipairs({10,50,100}) do
 local first=Visuals.Create()
 Visuals.Update(first,Vector3.zero,Vector3.zAxis,40,7,tint,level,false)
 Visuals.Animate(first,first.born+.6,Vector3.zero,false,true,false)
 local old=first.vfx
 local emitter
 if level==10 then
  check(#old.emitters==0,'StarterBeam tracked inactive endpoint particles')
  for _,descendant in ipairs(old.root:GetDescendants()) do
   check(not descendant:IsA('ParticleEmitter'),'StarterBeam retained inactive endpoint particles')
  end
 else
  emitter=old.emitters[1].inst
 end
 local cleared=emitter and (emitter.clearCount or 0)
 local second=Visuals.Create()
 Visuals.Update(second,Vector3.zero,Vector3.zAxis,40,7,tint,level,false)
 Visuals.Animate(second,second.born+.6,Vector3.zero,false,true,false)
 local overflow=second.vfx.root
 check(old.root~=overflow,'Two live casts shared an imported root')
 Visuals.Destroy(first)
 check(first.vfx==nil and old.root.Parent==nil and not old.root.dead,
  'Ended cast did not release a reusable detached root')
 if emitter then check(emitter.clearCount==cleared+1,'Ending a cast retained old particles') end
 Visuals.Destroy(second)
 check(overflow.dead,'Idle template cap retained a second spare of one style')
 local nextCast=Visuals.Create()
 Visuals.Update(nextCast,Vector3.zero,Vector3.zAxis,20,5,base,level,false)
 if level==50 then
  Visuals.Animate(nextCast,nextCast.born+.5,Vector3.zero,false,true,false)
  check(nextCast.vfx==old and emitter.clearCount==cleared+1,'Pooled cast inherited stale column reach')
 end
 Visuals.Animate(nextCast,nextCast.born+.6,vec(0,0,125),false,true,false)
 check(nextCast.vfx==old and old.root.Parent==workspace,'New cast rebuilt its matching template')
 local widest=0
 for _,entry in ipairs(old.beams) do
  local b=entry.inst
  check(b.Enabled==entry.isCore and b.TextureSpeed==0,'Reused cast retained normal visibility or motion')
  check(sameColor(b.Color.Keypoints[1].Value,entry.isCore and base or baseLight),'Reused cast retained old tint')
  if b.Enabled then widest=math.max(widest,b.Width0,b.Width1) end
 end
 check(near(widest,.75*1.3^math.floor(level/10)),'Reused cast retained old width')
 if emitter then check(not emitter.Enabled,'Reused cast retained active particles at distance') end
 if level==50 then
  local mesh=old.meshes[1].inst
  Visuals.Update(nextCast,vec(1,0,0),Vector3.zAxis,20,5,base,level,false)
  Visuals.Animate(nextCast,nextCast.born+.7,Vector3.zero,false,true,false)
  check(mesh.Size.X==20,'Near Firebeam did not size the imported mesh')
  Visuals.Update(nextCast,Vector3.zero,Vector3.zAxis,30,5,base,level,false)
  Visuals.Animate(nextCast,nextCast.born+.8,vec(0,0,125),false,true,false)
  check(mesh.Size.X==20,'Far Firebeam rewrote the hidden mesh')
  Visuals.Animate(nextCast,nextCast.born+.9,Vector3.zero,false,true,false)
  check(mesh.Size.X==30,'Near detail did not refresh after far movement')
 end
 Visuals.Destroy(nextCast)
 if level==100 then
  local sameWidth=Visuals.Create()
  Visuals.Update(sameWidth,Vector3.zero,Vector3.zAxis,30,5,base,level,false)
  Visuals.Animate(sameWidth,sameWidth.born+.6,vec(0,0,125),false,true,false)
  check(sameWidth.vfx==old and near(emitter.Speed.Max,old.emitters[1].baseSpeed.Max*30/44),
   'Reused cast retained old particle travel speed')
  Visuals.Update(sameWidth,Vector3.zero,Vector3.zAxis,12,5,base,level,false)
  Visuals.Animate(sameWidth,sameWidth.born+.7,vec(0,0,125),false,true,false)
  check(near(emitter.Speed.Max,old.emitters[1].baseSpeed.Max*12/44),
   'Moving endpoint left particle speed at the old travel distance')
  for _,anchor in ipairs({old.startAnchor,old.endAnchor,old.midAnchor}) do countWrites(anchor,{'CFrame','Size'}) end
  writes=0
  Visuals.Update(sameWidth,vec(0,0,0),vec(0,0,1),12,5,base,level,false)
  Visuals.Animate(sameWidth,sameWidth.born+.8,vec(0,0,125),false,true,false)
  check(writes==0,'Steady geometry rewrote imported transforms')
  Visuals.Update(sameWidth,vec(3,0,0),Vector3.zAxis,12,5,base,level,false)
  Visuals.Animate(sameWidth,sameWidth.born+.9,vec(0,0,125),false,true,false)
  check(writes==4 and old.endAnchor.CFrame.Position.X==3 and old.endAnchor.CFrame.Position.Z==12,
   'A moved emitter did not update its imported transforms')
  Visuals.Destroy(sameWidth)
 end
 table.insert(spareRoots,old.root)
end
Visuals.Clear()
for _,root in ipairs(spareRoots) do check(root.dead,'Clear left an idle imported root') end
check(Visuals.Budget()==0,'Template reuse changed procedural cleanup')
check(warmTintLerps<=10,'Full beam and contact repeat tint calculations: '..warmTintLerps)
print('Warm level-100 beam and contact tint blends: '..warmTintLerps)
for _,level in ipairs({60,100}) do
 local rig=Visuals.Create()
 Visuals.Update(rig,Vector3.zero,Vector3.zAxis,40,7,base,level,false)
 local function tick(age,viewer) Visuals.Animate(rig,rig.born+age,viewer,false,true) end
 tick(.5,Vector3.zero)
 local count=#rig.parts
 local initial=beamMounts
 for i=1,30 do tick(.5+i/30,Vector3.zero) end
 check(beamMounts==initial,'Steady beam animations reparented visible geometry')
 local first=rig.parts[1]
 first.Parent=nil
 tick(1.6,Vector3.zero)
 check(first.Parent==workspace and beamMounts==initial+1,'Detached beam segment did not remount exactly once')
 check(Visuals.Contact(rig,vec(0,0,20),rig.born+1.65,1),'Field contact rejected')
 tick(1.65,Vector3.zero)
 local contactCount=#rig.contact.parts
 check(contactCount==16 and beamMounts==initial+1+contactCount,'Hit strokes did not mount exactly once')
 tick(1.7,Vector3.zero)
 check(beamMounts==initial+1+contactCount,'Steady hit strokes were reparented')
 tick(2,vec(0,0,181))
 check(#rig.parts==0 and #rig.contact.parts==0 and first.Parent==nil,'Distance cull left geometry attached')
 tick(2.1,Vector3.zero)
 check(#rig.parts==count and beamMounts==initial+1+contactCount+count,'Pooled beam did not fully remount')
 for _,own in {true,false} do
  local farEye=vec(0,0,400)
  local avatar=own and Vector3.zero or vec(0,0,35)
  Visuals.Animate(rig,rig.born+2.2,farEye,false,false,false,false,not own,avatar,own)
  check(#rig.parts==4 and not rig.vfx.root.Parent,'Zoom hid nearby attack or left effects active')
  Visuals.Animate(rig,rig.born+2.3,farEye,true,false,false,false,not own,avatar,own)
  check(#rig.parts==4,'Zoom hid reduced attack')
  local shell=rig.parts[1]
  check(shell.LocalTransparencyModifier==0 and shell.Transparency<=.3 and shell.Size.Y<=7,'Zoom left a faint or oversized shell')
  Visuals.Animate(rig,rig.born+2.4,farEye,false,false,false,false,true,vec(0,0,111))
  check(#rig.parts==0,'Zoom restored out-of-range attack')
  tick(2.5,Vector3.zero)
  check(#rig.parts==count and rig.vfx.root.Parent,'Zoom did not restore detail')
 end
 Visuals.Destroy(rig);Visuals.Clear()
end
do
 local rig=Visuals.Create()
 local tint=Color3.fromRGB(40,160,220)
 for tier=1,10 do
  for _,length in ipairs({1,9,40}) do
   Visuals.Update(rig,Vector3.zero,Vector3.zAxis,length,5,tint,tier*10,false)
   for _,quiet in ipairs({false,true}) do
    Visuals.Animate(rig,rig.born+.6,Vector3.zero,quiet,true,false,false,false,nil,true)
    for _,slot in ipairs({1,2,quiet and 4 or 5}) do
     local part=rig.parts[slot]
     check(part.Parent==workspace and part.LocalTransparencyModifier==0 and part.Color==tint
      and part.Material==(quiet and Enum.Material.SmoothPlastic or Enum.Material.Neon)
      and part.Transparency>=.38 and part.Transparency<.7,'Native renderer hides or recolors a caster contour')
    end
    if quiet then check(#rig.parts==4 and (not rig.vfx or rig.vfx.root.Parent==nil),'Native quiet caster kept template or optional geometry') end
    if tier==10 and not quiet then
     for _,entry in ipairs(rig.vfx.beams) do check(entry.inst.Enabled==entry.isCore,'Caster finale kept overlapping native ribbons') end
     for _,entry in ipairs(rig.vfx.emitters) do check(not entry.inst.Enabled,'Caster finale kept native haze') end
    end
   end
  end
 end
 Visuals.Destroy(rig);Visuals.Clear()
end
print('PASS '..checks..' native-builder/manager milestone checks; Instance doubles, NOT native Studio')
'''
def run(source,checks=CHECKS):
 old=support.CHECKS;support.CHECKS=''
 try:body=support.fixture(source)
 finally:support.CHECKS=old
 marker="local StyleSource=require('../src/ReplicatedStorage/Shared/BeamStyle')"
 body=body.replace(marker,ENV+marker)
 manager=(R/'src/StarterPlayer/StarterPlayerScripts/SustainedBeams.luau').read_text()
 body+='\nlocal B=(function()\n'+manager+'\nend)()\n'+checks
 with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=R/'tests',delete=False)as f:f.write(body);path=Path(f.name)
 try:return subprocess.run(['luau',str(path)],capture_output=True,text=True)
 finally:path.unlink()
BODY = r'''
local combat=require('../src/ReplicatedStorage/Shared/VoiceCombat')
local r=Visuals.Create()
local function show(level,width,age,quiet)
 Visuals.Update(r,vec(2,4,8),Vector3.zAxis,30,width,color,level,false)
 Visuals.Animate(r,r.born+age,vec(30,3,10),quiet,false,false,false,false,nil,true)
 return assert(r.shaft,"Missing solid beam core")
end
for i,width in ipairs({.52,.62,.82,1.1,1.4,1.82,2.23,2.75,3.32,4.15,5.1}) do
 local level=math.max(1,(i-1)*10)
 assert(combat.Stats(level,1,false).width==width,"Unexpected server diameter")
 local v=show(level,width,.2,false)
 assert(v.body.Width0==width and v.body.Width1==width,"Shaft diameter diverged from packet")
 assert(v.tip.Width0==width and v.tip.Width1==0,"Missing pointed core")
 assert(v.body.Attachment1==v.tip.Attachment0 and math.abs(v.tip.Attachment0.WorldPosition.Z-8-30*combat.CoreEnd)<.001)
 assert(v.tip.Attachment1.WorldPosition==vec(2,4,38))
 local function joined()
  local first,last=v.flare.Attachment0.WorldPosition.Z,v.tail.Attachment1.WorldPosition.Z
  assert(first>8 and first<last and last<8+30*combat.CoreEnd,"Current overlap outside the full core")
  local a,b=v.flare.Transparency.Keypoints,v.tail.Transparency.Keypoints
  assert(a[1].Value==1 and b[#b].Value==1 and a[2].Value<1 and b[#b-1].Value<1,
   "Hard internal ribbon seam")
  assert(v.flare.Segments>=#a-1 and v.tail.Segments>=#b-1,"Insufficient segments for feathered current")
 end
 joined()
 local first=v.flare.Attachment0.WorldPosition
 show(level,width,.47,false)
 assert(v.flare.Attachment0.WorldPosition~=first and v.flare.Width0<width,"Static or oversized internal current")
 show(level,width,.6,true)
 local atRest=v.flare.Attachment0.WorldPosition
 show(level,width,1.17,true)
 joined()
 assert(v.flare.Enabled and v.tail.Enabled and v.body.Enabled and atRest==v.flare.Attachment0.WorldPosition,
  "Quiet core missing or moving")
end
local culled=r.shaft
Visuals.Animate(r,r.born+1.3,vec(280,4,8),false)
assert(culled.body.dead and not r.shaft,"Culled cast retained a pooled core")
show(100,5.1,1.6,false)
local v=r.shaft
Visuals.Destroy(r)
assert(v.body.dead and v.tip.dead and v.flare.dead,"Core left on pooled beam")
print("PASS 11 core widths, live taper, inner motion and cleanup (Instance doubles)")
'''
RETIRE=r'''
local r=Visuals.Create()
Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,5.1,color,100,false)
Visuals.Animate(r,r.born+.1,Vector3.zero,false)
Visuals.Destroy(r)
local allocated,free=Visuals.Budget()
Visuals.Update(r,Vector3.zero,Vector3.zAxis,32,4.15,color,90,false)
Visuals.Animate(r,r.born+.2,Vector3.zero,false)
local after,remaining=Visuals.Budget()
assert(not r.shaft and not r.vfx and #r.parts==0 and allocated==after and free==remaining,
 "A late animation revived a retired cast")
assert(r.length~=32,"A late update accepted a retired cast")
Visuals.Clear()
print("PASS retired cast cannot reclaim parts or beams")
'''
COMFORT=r'''
local combat=require('../src/ReplicatedStorage/Shared/VoiceCombat')
for _,level in ipairs({50,80,90,100}) do
 local r=Visuals.Create()
 local width=combat.Stats(level,1,false).width
 local t=r.born
 local function render(mode)
  t+=.03
  Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,width,color,level,mode=="remote")
  Visuals.Animate(r,t,Vector3.zero,mode=="viewer",true,mode=="contact",false,mode=="camera")
 end
 render("full")
 for _,mode in ipairs({"viewer","contact","remote","camera"}) do
  local template=r.vfx
  local column=template.emitters[1].inst
  assert(column.Enabled and template.particleReach==40,"Expected a live column")
  local before=column.clearCount or 0
  render(mode)
  assert(not column.Enabled and column.clearCount==before+1 and not template.particleReach,
    "Quiet transition kept live particles")
  render(mode)
  assert(column.clearCount==before+1 and r.shaft.body.Enabled,"Repeated clear or lost core")
  render("full")
  assert(r.vfx==template and column.Enabled and template.particleReach==40,"Failed to resume the existing column")
 end
 Visuals.Destroy(r)
end
Visuals.Clear()
print("PASS 16 live-to-quiet emitter transitions and restorations (Instance doubles)")
'''
s=P.read_text()
for case in [RETIRE,COMFORT]:
 result=run(s,case);assert result.returncode==0,result.stdout+result.stderr;print(result.stdout.strip())
for old,new,case,message in [
 ('not live[rig] or direction.Magnitude','direction.Magnitude',RETIRE,'A late update accepted a retired cast'),
 ('not live[rig] or not rig.origin then','not rig.origin then',RETIRE,'A late animation revived a retired cast'),
 ('emitter.Enabled=false;emitter:Clear()','emitter.Enabled=false',COMFORT,'Quiet transition kept live particles'),
 ('rig.vfx.particles=false','rig.vfx.particles=true',COMFORT,'Failed to resume the existing column'),
]:
 assert s.count(old)==1
 result=run(s.replace(old,new),case);assert result.returncode and message in result.stderr,result.stderr
print('PASS 4 retirement and comfort negative controls')
result=run(s,BODY);assert result.returncode==0,result.stdout+result.stderr;print(result.stdout.strip())
result=run(s);assert result.returncode==0,result.stdout+result.stderr;print(result.stdout.strip())
for old,new in [('shaft.body.Width1=diameter','shaft.body.Width1=diameter*.7'),
                ('peak+blend','peak-blend'),
                ('shaft.tip.Width1=0','shaft.tip.Width1=diameter')]:
 assert old in s
 assert run(s.replace(old,new),BODY).returncode,"Core negative control passed"
controls=[
 ('elseif i==1 and zoomedOut then','elseif false then','Zoom left a faint or oversized shell'),
 ('if distance<=Style.DrawDistance or zoomedOut then','if distance<=Style.DrawDistance then','Zoom hid nearby attack'),
 ('avatar and (rig.origin-avatar).Magnitude<=Style.FarDistance','avatar~=nil','Zoom restored out-of-range attack'),
 ('fadeRibbons(vfx,.28,.45)','fadeRibbons(vfx,1,1)','High-tier mist washed out the arcs or faded the core'),
 ('travel*math.sin(age*5-off.phase)','0','Fire slash frozen at fixed aim'),
 ('length*.065,width*.85','length*.95,width*8.5','Fire slash separated or overshot'),
 ('Style.VisualWidth(rig.level)*.021','width*.021','Crowd progression lost spine widths'),
 ('*.021,color,.36','*.021,color,.12','Crowd core buried its folds'),
 ('then .58 else .25','then .25 else .25','Beam transparency did not settle to its native values'),
 ('quietCollar or (crowdedHigh and length<1)','quietCollar','Short crowded shot lost its collar'),
 ('local phase=age*4.6','local phase=0','Crowd accents frozen'),
 ('width*(.30+(tier-8)*.006)','width*.8','Crowd accent escaped beam'),
 ('side*.13+.045*wave','side*.01+.06*wave','Twin crests merged'),
 ('(.946+.044*wave)','(.946+.044*wave+.01*side)','Lance failed to converge'),
 ('-edge*.85','+edge*.85','Finale lost crossing'),
 ('emitter.LightEmission=.35','emitter.LightEmission=-5','Negative imported emission darkened high-tier sparks'),
 ('source.Name=="CoreFlow",.18','source.Name=="CoreFlow",.55','High-tier ribbon contrast lost'),
 ('if not particles and em.Enabled then em:Clear() end','if not particles and em.Enabled and showSecondary==false then em:Clear() end','Point-blank cutoff left live smoke'),
 ('showSecondary and length>=math.max(1,width*.5)','showSecondary','Point-blank smoke persisted or failed to recover'),
 ('emitter.ZOffset=0','emitter.ZOffset=-7.46','Camera depth separated smoke from the beam'),
 ('width*.48/entry.maxSize','width*4.8/entry.maxSize','Particle envelope exceeded shaft budget'),
 ('local offsetWidth=math.min(width,length*.5)*.48','local offsetWidth=math.min(width,length*.5)','Imported lightning anchor stayed away from a clipped shaft'),
 ('age,casterProfile and tier==10)','age,false)','Caster finale kept overlapping native ribbons'),
 ('p.LocalTransparencyModifier=0\n    elseif i==1 and zoomedOut then','p.LocalTransparencyModifier=casterProfile and 1 or 0\n    elseif i==1 and zoomedOut then','Native renderer hides or recolors a caster contour'),
 ('if part.Parent~=workspace then part.Parent=workspace end','part.Parent=workspace','Steady beam animations reparented visible geometry'),
 ('local offsetWidth=math.min(width,length*.5)','local offsetWidth=width','Imported lightning anchor stayed away from a clipped shaft'),
 ('if not entry.isCore then factor*=secondaryFit end','if not entry.isCore then factor*=1 end','Clipped wall hit retained an oversized decorative ribbon'),
 ('width*.22,length*.08','width*2.2,length*.8','Imported slash escaped the lightning envelope'),
 ('1-(1-kp.Value)*opacity','kp.Value','Fire ribbon washed out lightning or lost its authored gradient'),
 ('vfx.length~=length or vfx.width~=width','vfx.width~=width','Clipping or extending the shaft left a stale ribbon curve'),
 ('ringWidth,ringColor,ringAlpha','ringWidth,support and color:Lerp(black,.2) or color,ringAlpha','repeat tint calculations'),
 ('if rig.helixTint~=color then','if true then','Unchanged equipped color repeated helix tint calculations'),
 ('if rig.helixTint~=color then','if not rig.helixTint then','Changed equipped color did not rebuild both helix tints'),
 ('p.Color=detailTint','p.Color=color:Lerp(accent,.35)','repeat tint calculations'),
 ('if i>semanticCollarEnd and (not helixFirst or i<helixFirst or i>helixLast) then p.Color=detailTint end',
  'if helixFirst or i>semanticCollarEnd then p.Color=detailTint end','Changed equipped color did not rebuild both helix tints'),
 ('if i>semanticCollarEnd and (not helixFirst or i<helixFirst or i>helixLast) then p.Color=detailTint end',
  'if not helixFirst or i<helixFirst or i>helixLast then p.Color=detailTint end','Native tint diluted the sonic wave'),
 ('math.max(math.abs(emitter.Speed.Min),math.abs(emitter.Speed.Max))','math.abs(emitter.Speed.Max)','Column particles drift beyond shaft'),
 ('if drift>.4 then','if false then','Column particles drift beyond shaft'),
 ('emitter.Acceleration=Vector3.zero','emitter.Acceleration=Vector3.zAxis','Column particles drift beyond shaft'),
 ('emitter.LockedToPart=true','emitter.LockedToPart=false','Particle drift or overexposure'),
 ('then 1.35 else .65','then 10 else .65','Lost imported glare limits'),
 ('\n  vfx.particleReach=nil','\n  vfx.particleReach=vfx.particleReach','Pooled cast inherited stale column reach'),
 ('local peak=vfx.particleReach or length','local peak=vfx.length or length','Gradual shortening left stale column particles or cleared on jitter'),
 ('elseif clipped then length else math.max(peak,length)','else math.max(peak,length)','Column contraction clear mismatch'),
 ('if clipped and em.Enabled then','if false then','Column contraction clear mismatch'),
 ('starterGlow and .2 or entry.baseLightEmission','entry.baseLightEmission','Early near-template glow washed out the tint'),
 ('       b:Destroy()\n       continue','       continue',
  'Unavailable FireBeam slash remained in the cloned render tree'),
 ('slashIdx+=1','if b.Texture~="rbxassetid://129799098294780" then slashIdx+=1 end',
  'Healthy FireBeam slash lost its original slot or role'),
 ('cp.Color=i%2==1 and contactShadow or contactTint','cp.Color=i%2==1 and color:Lerp(black,.8) or color:Lerp(white,.45)','repeat tint calculations'),
 (' -- Apply native visibility once, after the beam and contact geometry are drawn.',
  ' if isRoblox then part.LocalTransparencyModifier=0 end','Procedural transparency was written more than once per part'),
 ('if vfx and not spareVfx[vfx.styleId] then','if vfx and false then','Ended cast did not release a reusable detached root'),
 ('if vfx and not spareVfx[vfx.styleId] then','if vfx then','Idle template cap retained a second spare'),
 ('if speedChanged then em.Speed=','if rescale then em.Speed=','Moving endpoint left particle speed at the old travel distance'),
 ('and vfx.far==far then','then','Near detail did not refresh after far movement'),
 ('if vfx.origin==origin and','if false and vfx.origin==origin and','Steady geometry rewrote imported transforms'),
 ('for _,entry in ipairs(vfx.emitters) do entry.inst:Clear() end','for _,entry in ipairs(vfx.emitters) do end','Ending a cast retained old particles'),
 ('for _,vfx in pairs(spareVfx) do vfx.root:Destroy() end','for _,vfx in pairs(spareVfx) do end','Clear left an idle imported root'),
 ('source.Name=="CoreSpine" or source.Name=="CoreFlow"','#vfx.beams<2','Hollow Purple chose core layers by sibling order'),
 ('elseif i==2 and hasVfx then','elseif partKind[p]=="detail" or (i==2 and hasVfx) then','native hides milestone decoration'),
 ('p.LocalTransparencyModifier=launchCollar and 0 or 1','p.LocalTransparencyModifier=1','Quiet high-tier launch collar missing'),
 ('if crowdedSignature or casterProfile','if false or casterProfile','Crowd accents hidden, emissive or untinted'),
 ('detailed and high and suppressSecondary','detailed and suppressSecondary','Crowded starter or mid-tier shell became visible'),
 ('local quietCollar=quiet and high and distance<=Style.FarDistance','local quietCollar=quiet','Quiet starter or mid-tier shell became visible'),
 ('local quietCollar=quiet and high and distance<=Style.FarDistance','local quietCollar=quiet and high',
  'Past the detail distance, a quiet beam must not render the collar'),
 ('wScale=Style.VisualWidth(rig.level)*importedWidthFraction/widest','wScale=width*importedWidthFraction/widest','Visible ribbon missed 30%'),
 ('if entry.inst.Enabled then widest','if true then widest','Visible ribbon missed 30%'),
 ('quiet and .13 or .35','quiet and .13 or .13','Spine missed 30%'),
 ('quiet and .13 or .35','quiet and .35 or .35','Quiet spine missed 30%'),
 ('local quiet=reduced or rig.reduced or contactReduced','local quiet=reduced or rig.reduced','quiet native retained dynamic parts'),
 ('b.TextureSpeed=far and 0 or entry.baseTextureSpeed','b.TextureSpeed=entry.baseTextureSpeed','distance template motion'),
 ('if rig.vfx and rig.vfx.root.Parent then rig.vfx.root.Parent=nil end','if false then end','Quiet comfort retained template glare'),
 ('local hasVfx=not quiet and not lane and rig.vfx~=nil','local hasVfx=not lane and rig.vfx~=nil','Quiet comfort retained template glare'),
 ('if quiet or lane then\n    if rig.vfx','if quiet or lane or fork then\n    if rig.vfx','Visible ribbon missed 30%'),
 ('styleId=="starter" then .22','styleId=="starter" then 1','Starter ribbon retained a square cut'),
 ('Beam11=true,Beam91=true','Beam11=true,Beam91=false','Wrong moving ribbons for fork'),
 ('local showSecondary=not far and not suppressSecondary','local showSecondary=not far','Crowded mode hid a core or kept a secondary template'),
 ('local crowded=not far and suppressSecondary','local crowded=false','Crowded native texture retained the broad firing width'),
 ('local endAlpha=suppressSecondary and .95 or rig.contactPosition and .86 or .58','local endAlpha=.58','Crowded mode retained the opaque endpoint lens'),
 ('local visibilityChanged=vfx.showSecondary~=showSecondary','local visibilityChanged=true','Steady mode rewrote template properties'),
 ('math.min(entry.baseRate,60/#vfx.emitters)','entry.baseRate','Initial aggregate particle rate cap missing'),
 ('entry.inst.Color=entry.isCore and core or accent','entry.inst.Color=entry.inst.Color','Explicit tint did not reach the cloned beam'),
 ('entry.inst.Color=accent','entry.inst.Color=entry.inst.Color','Explicit tint did not reach the cloned particles'),
 ('p.Color=color;p.LocalTransparencyModifier=.2','p.Color=styleColor(styleSpec.primary,color);p.LocalTransparencyModifier=.2','Explicit tint did not reach pooled geometry'),
 ('if vfx.tint==tint then return end','if false then return end','Steady tint rewrote or reallocated template'),
 ('vfx.tint=tint','if vfx.tint and tint.R==1 then return end;vfx.tint=tint','Default yellow did not return across beam tiers'),
]
for old,new,message in controls:
 assert old in s
 result=run(s.replace(old,new));assert result.returncode and message in result.stderr,(old,result.stdout+result.stderr)
print(f'PASS {len(controls)} native-path negative controls')

# Isolate procedural edges from the imported ribbon assertions, so a negative
# control in either group reports the regression it was designed to detect.
CUTS = r'''
local checks=0
local function check(v,msg) checks+=1;assert(v,msg) end
local function radial(p)return math.sqrt(p.X*p.X+p.Y*p.Y)end
local function angle(p,q)return math.atan2(p.X*q.Y-p.Y*q.X,p.X*q.X+p.Y*q.Y)end
local count={1,3,5,5,5,7,5,7,9,9,9}
local tint=Color3.fromRGB(76,165,202)
local rig=Visuals.Create()
local signatures={}
local impacts={}
local spans={}
local fan={1,1,1,1.04,1.11,1.18,1.28,1.38,1.5,1.65,1.8}
for tier=0,10 do
 local level=math.max(1,tier*10)
 local width=4+3*(level-1)/99
 local function pose(age,length,hue,reduced,crowded,far)
  Visuals.Update(rig,Vector3.zero,Vector3.zAxis,length,width,hue,level,false)
  Visuals.Animate(rig,rig.born+age,vec(far and 121 or 40,0,0),reduced,false,false,crowded,false,nil,not crowded)
  return rig.vfx
 end
 local v=pose(0,30,color)
 local owned=#objects
 local initial=v.edges[1].Width0
 local start,prior,sign={},nil,{}
 for frame=0,60 do
  pose(frame/30,30,color)
  check(#objects==owned,'Steady blades allocated instances')
  check(v.edgeCount==count[tier+1] and #v.edges<=9,'Wrong edge count')
  local extent=0
  for i,edge in ipairs(v.edges) do
   check(edge.Enabled==(i<=v.edgeCount),'Stale edge after tier change')
   if not edge.Enabled then continue end
   check(edge.FaceCamera and edge.Texture=='' and edge.Segments==1 and edge.LightEmission<=.1,'Expensive or texture-dependent edges')
   local gain=fan[tier+1]
   check(edge.Width1==0 and edge.Width0>0 and edge.Width0<=width*.16*(1+.4*(gain-1)),'Blunt or oversized edge')
   for _,att in {edge.Attachment0,edge.Attachment1} do
    local p=att.Position
    check(att.Parent==v.startAnchor and p.Z<=0 and p.Z>=-30,'Edge escaped its accepted segment')
    local reach=radial(p)+edge.Width0*.5
    check(reach<=width*math.min(.5*gain,.85),'Edge outside width envelope')
    extent=math.max(extent,reach)
   end
   if i==1 then
    check(edge.Attachment0.Position==Vector3.zero and edge.Attachment1.Position==vec(0,0,-30),'Needle missed the endpoints')
   elseif i%2==0 then
    local shoulder=edge.Attachment0.Position
    local front=v.edges[i+1]
    check(front.Attachment0.Position==shoulder and front.Width0<edge.Width0,'Broken shoulder')
    if frame==6 then start[i]=shoulder end
    if frame==20 then check((start[i]-shoulder).Magnitude>.06,'Frozen profile') end
    if frame==25 then
     table.insert(sign,vec(shoulder.X/(width*gain),shoulder.Y/(width*gain),shoulder.Z/30))
    end
   end
  end
  if frame==6 then check(v.edges[1].Width0>initial*1.3,'Missing launch expansion')end
  if frame>=6 then
   spans[tier]=math.max(spans[tier] or 0,extent)
   if tier>=9 then check(extent>spans[1]*3,'High-tier moving edges too small against level 10') end
  end
  if tier==3 then
   local top,bottom=v.edges[2].Attachment0.Position,v.edges[4].Attachment0.Position
   check(top.Y>radial(top)*.5 and bottom.Y < -radial(bottom)*.5,'Fork collapsed in side view')
  elseif tier>=1 then
   check(rig.parts[3].LocalTransparencyModifier>=.94 and rig.parts[4].LocalTransparencyModifier>=.94,
    'Flat caster cap showing through taper')
  end
  if tier==10 then
   local a,b=v.edges[2].Attachment0.Position,v.edges[6].Attachment0.Position
   if prior then check(angle(prior[1],a)*angle(prior[2],b)<0,'Finale lost counter rotation') end
   prior={a,b}
  end
 end
 for _,old in signatures do
  if #sign==#old then
   local d=0
   for i=1,#sign do d=math.max(d,(sign[i]-old[i]).Magnitude) end
   check(d>.18,'Two tiers share the same normalized silhouette')
  end
 end
 table.insert(signatures,sign)
 if tier>0 then
  local function shoulder(length,camera)
   pose(.55,length,color)
   Visuals.Animate(rig,rig.born+.55,camera,false,false,false,false,false,nil,true)
   return radial(v.edges[2].Attachment0.Position)
  end
  local atRest=shoulder(30,vec(0,0,-10))
  local full=shoulder(30,vec(40,0,15))
  local mid=shoulder(2.85*width,vec(40,0,1.425*width))
  check(atRest>0 and math.abs(full/atRest-fan[tier+1])<.0001,'Side profile gain changed at tier '..tier)
  check(math.abs(mid/atRest-(1+fan[tier+1])*.5)<.0001,'Short cast gain failed to interpolate')
 end
 if tier>=7 then
  -- Reuse the same width, camera, and rig. Short and end-on casts must contract.
  pose(.55,1.6*width,color)
  for i=2,v.edgeCount do
   check(radial(v.edges[i].Attachment0.Position)+v.edges[i].Width0*.5<=width*.5,'Short beam flared through cover')
  end
  for _,own in {false,true} do
   pose(.55,30,color)
   Visuals.Animate(rig,rig.born+.55,vec(0,0,-10),false,false,false,false,false,nil,own)
   for i=2,v.edgeCount do
    check(radial(v.edges[i].Attachment0.Position)+v.edges[i].Width0*.5<=width*.5,'End-on beam obscures target')
   end
  end
 end
 pose(.3,30,tint)
 for i=3,v.edgeCount,2 do check(v.edges[i].Color.Keypoints[1].Value==tint,'Blade ignored equipped tint')end
 for _,mode in {{.5,false,false,false},{30,false,true,false},{30,false,false,true},{30,true,false,false}}do
  pose(.3,mode[1],tint,mode[2],mode[3],mode[4])
  for _,edge in ipairs(v.edges)do check(not edge.Enabled or not v.root.Parent,'Retained decoration in fallback') end
  if tier>=8 then
   check(rig.parts[3].LocalTransparencyModifier<.9 and rig.parts[4].LocalTransparencyModifier<.9,'Fallback lost its shaft')
  end
  pose(.3,30,color)
  check(v.edgeCount==count[tier+1],'Missing restored profile')
 end
 check(#objects==owned,'Fallback allocated new edges')
 local hitTime=rig.born+3+tier
 check(#rig.contact.parts==0,'Decoration pretended to hit')
 check(Visuals.Contact(rig,vec(0,0,25),hitTime,tier),'Confirmed hit was lost')
 local function burst(when,reduced)
  Visuals.Animate(rig,hitTime+when,vec(40,0,0),reduced,true,false,false,false,nil,true)
  local shape={}
  check(#rig.contact.parts==(reduced and 8 or 16),'Contact budget changed')
  for slot=1,#rig.contact.parts,2 do
   local p=rig.contact.parts[slot]
   local tip=p.CFrame.Target
   local heel=p.CFrame.Position*2-tip
   check(math.abs(tip.Z-24.3)<.00001 and radial(heel)>.8 and radial(heel)<radial(tip)
    and radial(tip)<=math.min(2.4,width*.48)+.00001,'Hit lens moved or lost its open center')
   table.insert(shape,tip)
  end
  return shape
 end
 local shape=burst(0,false)
 for _,old in impacts do
  local d=0
  for i,v in ipairs(shape) do d=math.max(d,(old[i]-v).Magnitude)end
  check(d>.08,'Tiers lost their distinct impact')
 end
 table.insert(impacts,shape)
 local quiet=burst(.05,true)
 for i,v in ipairs(burst(.22,true))do check(v==quiet[i],'Reduced hit started moving')end
 Visuals.Animate(rig,hitTime+.3,vec(40,0,0),false,true,false,false,false,nil,true)
 check(#rig.contact.parts==0,'Expired hit lingered')
end
local cached=rig.vfx
Visuals.Destroy(rig)
local nextRig=Visuals.Create()
Visuals.Update(nextRig,Vector3.zero,Vector3.zAxis,30,7,tint,80,false)
Visuals.Animate(nextRig,nextRig.born+.7,vec(40,0,0),false)
check(nextRig.vfx==cached and cached.edges[3].Color.Keypoints[1].Value==tint,'Retained stale pooled hue')
Visuals.Destroy(nextRig);Visuals.Clear()
for _,edge in ipairs(cached.edges) do check(edge.dead and edge.Attachment0.dead and edge.Attachment1.dead,'Blade cleanup leak') end
print('PASS '..checks..' tapered edge checks, eleven profiles, mocked Instances')
'''
result=run(s,CUTS)
assert result.returncode==0,result.stdout+result.stderr
print(result.stdout.strip())
cut_controls=[
 ('local extra=(shoulderGain[tier]-1)*room*sideView','local extra=0','Side profile gain changed'),
 ('*room*sideView','*sideView','Short cast gain failed to interpolate'),
 ('*room*sideView','*room','Side profile gain changed'),
 ('1.28,1.38,1.50','1.28,1,1.50','Side profile gain changed at tier 7'),
 ('225,23,.135','135,23,.135','Fork collapsed in side view'),
 ('elseif fineTip then .94','elseif fineTip then .78','Flat caster cap showing through taper'),
 ('local fineTip=tapered and casterProfile','local fineTip=tapered and casterProfile and high','Flat caster cap showing through taper'),
 ('edge.Width1=0','edge.Width1=.1','Blunt or oversized edge'),
 ('detailed and not suppressSecondary,spread','detailed,spread','Retained decoration in fallback'),
 ('(i>2 and -1 or 1)','1','Finale lost counter rotation'),
 ('local spec=plumes[tier]','local spec=plumes[tier==4 and 3 or tier]','Two tiers share'),
 ('local gold=ColorSequence.new(tint)','local gold=ColorSequence.new(white)','Blade ignored equipped tint'),
 ('local radius=reach*cut.reach*flex','local radius=width','Edge outside width envelope'),
 ('local time=age*spec.speed','local time=0','Frozen profile'),
 ('ownCast and not quietContact and strikes[tier]','false','Tiers lost their distinct impact'),
]
for old,new,message in cut_controls:
 assert old in s
 result=run(s.replace(old,new),CUTS)
 assert result.returncode and message in result.stderr,(old,result.stdout+result.stderr)
print(f'PASS {len(cut_controls)} tapered edge negative controls')

# Exercise real packet widths and compare all samples on one reused rig. No
# hit event is sent, so movement can never be mistaken for contact feedback.
WAKES=r'''
local combat=require('../src/ReplicatedStorage/Shared/VoiceCombat')
local r=Visuals.Create()
local function render(tier,age,reduced,crowded)
 local level=math.max(1,tier*10)
 local width=combat.Stats(level,1,false).width
 Visuals.Update(r,Vector3.zero,Vector3.zAxis,30,width,color,level,false)
 Visuals.Animate(r,r.born+age,vec(40,0,15),reduced,false,false,crowded,false,nil,true)
 assert(#r.contact.parts==0 and r.shaft.body.Width1==width,"Wake changed gameplay readout")
 return r.shaft.body.Transparency
end
local signatures={}
for tier=0,10 do
 local signature={}
 local low,high=math.huge,0
 for i=0,44 do
  local keys=render(tier,i/30,false,false).Keypoints
  assert(#keys==15 and keys[1].Value==1 and keys[15].Value==1,"Unfeathered current")
  for j=2,14 do
   assert(keys[j].Value>=.37 and keys[j].Value<1,"Flash or absent crest")
   table.insert(signature,keys[j].Value)
  end
  if tier==0 then
   assert(r.used==15 and r.parts[6].Shape==Enum.PartType.Block,"Starter wake lost pooled strokes")
   local nose=r.parts[6].CFrame.Position*2-r.parts[6].CFrame.Target
   local other=r.parts[11].CFrame.Position*2-r.parts[11].CFrame.Target
   assert((nose-other).Magnitude<.0001 and nose.Z<=30,"Starter wake overshot")
   low,high=math.min(low,nose.Z),math.max(high,nose.Z)
  elseif tier==5 then
   local point=r.vfx.edges[2].Attachment0.Position
   local radius=math.sqrt(point.X^2+point.Y^2)
   if i>4 then low,high=math.min(low,radius),math.max(high,radius) end
  end
 end
 if tier==0 then assert(high-low>20,"Starter wake stopped moving") end
 if tier==5 then assert(high>low*1.65,"Nova bloom flattened") end
 for _,other in ipairs(signatures) do
  local delta=0
  for i,v in ipairs(signature)do delta+=math.abs(v-other[i]) end
  assert(delta/#signature>.065,"Moving tiers share the same current")
 end
 table.insert(signatures,signature)
 local still=render(tier,.55,true,false)
 assert(render(tier,.91,true,false)==still and r.used<=4,"Reduced wake moved")
 if tier==0 then
  render(tier,.4,false,true)
  assert(r.used==5,"Starter crowded the fight")
 end
end
Visuals.Destroy(r)
Visuals.Clear()
print("PASS 495 mocked cast frames, moving crest identities, dart, bloom and quiet treatment")
'''
result=run(s,WAKES)
assert result.returncode==0,result.stdout+result.stderr
print(result.stdout.strip())
for old,new,reason in [
    ('(age*.96)%1','.4','Starter wake stopped moving'),
    ('.54+.46*bloom','1','Nova bloom flattened'),
    ('flow(phase,tier) end','flow(phase,0) end','Moving tiers share the same current'),
]:
 assert s.count(old)==1
 mutated=s.replace(old,new)
 if reason.startswith('Moving tiers'):
  mutated=mutated.replace('local phase=age*tide[1]%1','local phase=age*tides[0][1]%1')
 result=run(mutated,WAKES)
 assert result.returncode and reason in result.stderr,result.stderr
print("PASS 3 wake negative controls")
