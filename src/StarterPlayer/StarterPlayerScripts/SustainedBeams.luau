-- Bounded client visual lifetime, independent of damage and microphone input.
local Beams={}
Beams.__index=Beams
Beams.Limit=24
Beams.Timeout=.5

function Beams.new(create,update,destroy,ownerId)
 return setmetatable({create=create,update=update,destroy=destroy,entries={},count=0,
  ownerId=ownerId,ownerTestKey=ownerId and ("test:"..ownerId)},Beams)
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
function Beams:Update(id,now,...)
 if self.destroyed then return false end
 local entry=self.entries[id]
 if not entry then
  if self.count>=Beams.Limit then self:Expire(now) end
  if self.count>=Beams.Limit and (id==self.ownerId or id==self.ownerTestKey) then
   -- Make room for the viewer's beam without raising the visual budget.
   local oldest,deadline=nil,math.huge
   for otherId,other in pairs(self.entries) do
    if otherId~=self.ownerId and otherId~=self.ownerTestKey and other.expires<deadline then
     oldest,deadline=otherId,other.expires
    end
   end
   if oldest then self:Remove(oldest) end
  end
  if self.count>=Beams.Limit then return false end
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
