-- Bounded client visual lifetime, independent of damage and microphone input.
local Beams={}
Beams.__index=Beams
Beams.Limit=24
Beams.Timeout=.5

function Beams.new(create,update,destroy,ownerId,viewerPosition)
 return setmetatable({create=create,update=update,destroy=destroy,entries={},count=0,
  ownerId=ownerId,ownerTestKey=ownerId and ("test:"..ownerId),viewerPosition=viewerPosition},Beams)
end
function Beams:Remove(id)
 local entry=self.entries[id]
 if not entry then return end
 self.entries[id]=nil
 self.count-=1
 self.destroy(entry.visual)
end
function Beams:Expire(now)
 for id,entry in pairs(self.entries) do
  if now>=entry.expires then self:Remove(id) end
 end
end
-- Rank visibility by the finite rendered path. The server alone decides hits.
local function crosses(point,origin,direction,length,width)
 if not origin or direction.Magnitude<.01 then return false end
 local delta=point-origin
 local unit=direction.Unit
 local depth=delta:Dot(unit)
 if depth<0 or depth>length then return false end
 local lateral=delta-unit*depth
 return lateral:Dot(lateral)<=(width*.5+1)^2
end
function Beams:Update(id,now,...)
 if self.destroyed then return false end
 local entry=self.entries[id]
 if not entry then
  if self.count>=Beams.Limit then self:Expire(now) end
  if self.count>=Beams.Limit then
   local own=id==self.ownerId or id==self.ownerTestKey
   local point=self.viewerPosition and self.viewerPosition()
   if not own and not (point and type(id)=="number" and crosses(point,...)) then return false end
   local oldest,deadline,oldestCrosses=nil,math.huge,true
   for otherId,other in pairs(self.entries) do
    if otherId==self.ownerId or otherId==self.ownerTestKey then continue end
    local rig=other.visual
    local incoming=point~=nil and type(otherId)=="number" and crosses(point,rig.origin,rig.direction,rig.length,rig.width)
    if (own or not incoming) and (not oldest or oldestCrosses and not incoming
      or oldestCrosses==incoming and other.expires<deadline) then
     oldest,deadline,oldestCrosses=otherId,other.expires,incoming
    end
   end
   if not oldest then return false end
   self:Remove(oldest)
  end
  entry={visual=self.create()}
  self.entries[id]=entry
  self.count+=1
 end
 entry.expires=now+Beams.Timeout
 self.update(entry.visual,...)
 return true
end
function Beams:Clear()
 for id in pairs(self.entries) do self:Remove(id) end
end
function Beams:Destroy()
 if self.destroyed then return end
 self.destroyed=true
 self:Clear()
end
return Beams
