-- Owner-only, short-lived feedback. A ricochet identifies physical cover.
-- Paired open chevrons are reserved for an attack the server says was evaded.
local Accents={}
Accents.__index=Accents
local upAxis=Vector3.yAxis
local amber=Color3.fromRGB(255,173,71)
local ivory=Color3.fromRGB(255,235,178)
local mint=Color3.fromRGB(94,255,200)
local ice=Color3.fromRGB(203,255,248)
local function finite(x)
 return type(x)=="number" and math.abs(x)<math.huge
end
local function vector(v)
 return typeof(v)=="Vector3" and finite(v.Magnitude)
end
local function visible(origin,viewer)
 local distance=(origin-viewer).Magnitude
 return distance>=2 and distance<=120
end
local function hide(self)
 for i=1,self.used do self.parts[i].Parent=nil end
 self.used=0
end
function Accents.new()
 return setmetatable({parts={},used=0},Accents)
end
function Accents:Active()
 return self.used>0 or self.evade~=nil or self.cover~=nil
end
function Accents:Clear()
 self.cover=nil
 self.evade=nil
 hide(self)
end
function Accents:Destroy()
 self:Clear()
 self.stopped=true
 for _,part in self.parts do part:Destroy() end
 table.clear(self.parts)
end
function Accents:Cover(pos,normal,sequence,now)
 if self.stopped or not vector(pos) or not vector(normal) or math.abs(normal.Magnitude-1)>.002
  or not finite(now) or not finite(sequence) or sequence<1 or sequence%1~=0 then return end
 local tangent=normal:Cross(math.abs(normal.Y)<.9 and Vector3.yAxis or Vector3.xAxis).Unit
 self.cover={at=now,pos=pos,normal=normal,seq=sequence,tangent=tangent,bitangent=normal:Cross(tangent)}
end
function Accents:Evade(humanoid,now)
 if self.stopped or not humanoid or not humanoid.Parent or humanoid.Health<=0 or not finite(now) then return end
 self.evade={at=now,life=humanoid}
end
local function stroke(self,a,b,width,tint,fade,name)
 local i=self.used+1
 local part=self.parts[i]
 if not part then
  part=Instance.new("Part")
  part.Anchored=true
  part.CanCollide=false
  part.CanQuery=false
  part.CanTouch=false
  part.CastShadow=false
  part.Material=Enum.Material.Neon
  self.parts[i]=part
 end
 self.used=i
 part.Name=name
 part.Color=tint
 part.Size=Vector3.new(width,width,(a-b).Magnitude)
 part.CFrame=CFrame.lookAt((a+b)*.5,b)
 part.Transparency=fade
 if not part.Parent then part.Parent=workspace end
end
function Accents:Step(now,root,humanoid,viewer,sequence,reduced)
 if self.stopped or (not self.cover and not self.evade and self.used==0) then return end
 if reduced or not finite(now) or not vector(viewer) or not root or not root.Parent
  or not humanoid or humanoid.Parent~=root.Parent or humanoid.Health<=0 then self:Clear();return end
 local old=self.used
 self.used=0
 local c=self.cover
 if c then
  local t=(now-c.at)/.21
  if sequence~=c.seq or t<0 or t>=1 or not visible(c.pos,viewer) then self.cover=nil
  else
   -- Skim along the plane, with a short lift away from the struck face.
   -- Broken, uneven streaks cannot be mistaken for the radial damage stamp.
   for i,angle in {-.46,.42,2.46,3.38} do
    local ray=c.tangent*math.cos(angle)+c.bitangent*math.sin(angle)
    local far=.82+(1-(1-t)^2)*(i%2==1 and 1.42 or .90)
    local tip=c.pos+ray*far+c.normal*(.19+.5*t)
    local tail=c.pos+c.normal*.12+ray*(.16+far*t*t)
    stroke(self,tail,tip,.07+.115*(1-t),i%2==1 and ivory or amber,.12+.87*t*t,"CoverSkim")
   end
  end
 end
 local e=self.evade
 if e then
  local t=(now-e.at)/.26
  if e.life~=humanoid or t<0 or t>=1 or not visible(root.Position,viewer) then self.evade=nil
  else
   local side=upAxis:Cross(viewer-root.Position)
   if side.Magnitude<.01 then side=root.CFrame.RightVector else side=side.Unit end
   local spread=1-(1-t)^3
   for _,sign in {-1,1} do
    local tip=root.Position+side*sign*(1.61+1.12*spread)+Vector3.yAxis*(.48*spread-.25)
    local heel=tip-side*sign*(.47-.18*t)
    local alpha=.14+.84*t*t
    stroke(self,heel+Vector3.yAxis*.51,tip,.125-.06*t,mint,alpha,"CleanEvade")
    stroke(self,tip,heel-Vector3.yAxis*.29,.098-.05*t,ice,alpha,"CleanEvade")
   end
  end
 end
 for i=self.used+1,old do self.parts[i].Parent=nil end
end
return Accents
