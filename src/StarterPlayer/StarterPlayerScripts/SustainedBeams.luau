-- Bounded client visual lifetime, independent of damage and microphone input.
local Beams={}
Beams.__index=Beams
Beams.Limit=24
Beams.Timeout=.5

function Beams.new(create,update,destroy,ownerId,viewerPosition,inBeam)
 return setmetatable({create=create,update=update,destroy=destroy,entries={},casts={},count=0,
  ownerId=ownerId,ownerTestKey=ownerId and ("test:"..ownerId),viewerPosition=viewerPosition,inBeam=inBeam},Beams)
end
-- The two modes have independent counters. Retain the most recent sequence
-- through visual eviction and occlusion, not past the attacker's departure.
function Beams:Admit(id,sequence,ended,now)
 if self.destroyed or type(sequence)~="number" or sequence<1 or sequence%1~=0 or sequence>2^31 then return false end
 local cast=self.casts[id]
 if cast and (sequence<cast.sequence or sequence==cast.sequence and cast.closed) then return false end
 if not cast or sequence>cast.sequence then
  -- End may be missing. A fresh cast must not inherit old contact marks.
  if cast then self:Remove(id) end
  cast={sequence=sequence,deadline=now+4.5};self.casts[id]=cast
 end
 if ended then cast.closed=true;return true end
 return now<cast.deadline
end
function Beams:Forget(id)
 self.casts[id]=nil
 self:Remove(id)
end
function Beams:Remove(id)
 local entry=self.entries[id]
 if not entry then return end
 self.entries[id]=nil
 self.count-=1
 self.destroy(entry.visual)
end
-- Cosmetic only. The server keeps its validated head-centre ray and clipped
-- endpoint. Rebuild the visible segment from the animated face, NEVER from
-- last frame's adjusted ray. Do not bridge a warp or a replacement rig.
function Beams.Mouth(player,character,origin,direction,length)
 if not character or player.Character~=character or not character.Parent then return end
 local head=character:FindFirstChild("Head")
 if not head or not head:IsA("BasePart") or (head.Position-origin).Magnitude>32 then return end
 local cf,size=head.CFrame,head.Size
 local mouth=head.Position+cf.LookVector*(size.Z*.48)-cf.UpVector*(size.Y*.15)
 local segment=origin+direction*length-mouth
 -- A wall between the sampled head centre and the lips can leave no beam.
 if not (segment:Dot(direction)>.01) then return end
 return mouth,segment.Unit,segment.Magnitude
end
function Beams:Track(id,player,character)
 local entry=self.entries[id]
 if not entry then return end
 local rig=entry.visual
 entry.player,entry.character=player,character
 entry.origin,entry.direction,entry.length=rig.origin,rig.direction,rig.length
end
function Beams:Expire(now,move)
 for id,entry in pairs(self.entries) do
  if now>=entry.expires then self:Remove(id)
  elseif move and entry.player then
   local origin,dir,length=Beams.Mouth(entry.player,entry.character,entry.origin,entry.direction,entry.length)
   if origin then move(entry.visual,origin,dir,length) else self:Remove(id) end
  end
 end
end
-- Match actorHit's torso span and tapered core for both admission and
-- eviction. This ranks visibility only. The server still checks cover.
local function crosses(self,point,origin,direction,length,width)
 if not self.inBeam or not origin or direction.Magnitude<.01 then return false end
 return self.inBeam(origin,direction.Unit,point,length,width,1,1.5)
end
function Beams:Update(id,now,...)
 if self.destroyed then return false end
 local entry=self.entries[id]
 if not entry then
  if self.count>=Beams.Limit then self:Expire(now) end
  if self.count>=Beams.Limit then
   local own=id==self.ownerId or id==self.ownerTestKey
   local point=self.viewerPosition and self.viewerPosition()
   if not own and not (point and type(id)=="number" and crosses(self,point,...)) then return false end
   local oldest,deadline,oldestCrosses=nil,math.huge,true
   for otherId,other in pairs(self.entries) do
    if otherId==self.ownerId or otherId==self.ownerTestKey then continue end
    local rig=other.visual
    local incoming=point~=nil and type(otherId)=="number" and crosses(self,point,rig.origin,rig.direction,rig.length,rig.width)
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
 local cast=self.casts[id]
 entry.expires=math.min(now+Beams.Timeout,cast and cast.deadline or math.huge)
 self.update(entry.visual,...)
 return true
end
function Beams:Clear()
 for _,key in ipairs({self.ownerId,self.ownerTestKey}) do
  if self.casts[key] then self.casts[key].closed=true end
 end
 for id in pairs(self.entries) do self:Remove(id) end
end
function Beams:Destroy()
 if self.destroyed then return end
 self.destroyed=true
 self:Clear()
 table.clear(self.casts)
end
return Beams
