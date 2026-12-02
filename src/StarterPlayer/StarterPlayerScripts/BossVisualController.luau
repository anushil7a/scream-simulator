-- One nearby boss at a time; tokens cancel stale asynchronous visual construction.
local Controller={}
local VISUAL_RANGE=180
local SWITCH_ADVANTAGE=16
function Controller.new(options)
 local self={current=nil,generation=0,stopped=false}
 local canBuild=options.canBuild or function()return true end
 function self:Clear()
  self.generation+=1
  if self.current then
   if self.current.motion then self.current.motion:Destroy() end
   self.current.visual:Destroy();self.current=nil
  end
 end
 function self:Step(origin,candidates)
  if self.stopped then return end
  local current=self.current
  local chosen,best=nil,VISUAL_RANGE
  if origin then
   for _,candidate in ipairs(candidates) do
    local distance=((candidate.home or candidate.center)-origin).Magnitude
    local same=current and current.source==candidate.source and current.scale==candidate.scale and current.id==candidate.id
    local rank=same and distance-SWITCH_ADVANTAGE or distance
    if distance<VISUAL_RANGE and rank<best and (canBuild(candidate.source) or current and current.ready and current.source==candidate.source) then
     chosen=candidate;best=rank
    end
   end
  end
  if current and chosen and current.source==chosen.source and current.scale==chosen.scale and current.id==chosen.id then
   current.candidate=chosen;return
  end
  self:Clear()
  if not chosen then return end
  local generation=self.generation;local visual=options.create(chosen.id)
  self.current={source=chosen.source,visual=visual,scale=chosen.scale,center=chosen.center,id=chosen.id,candidate=chosen,ready=false}
  options.spawn(function()
   local function alive()return not self.stopped and self.generation==generation and chosen.source.Parent~=nil and visual.Parent~=nil and canBuild(chosen.source) end
   if not alive() then if self.generation==generation then self:Clear() end;return end
   local ok,result=pcall(options.build,visual,chosen.id,chosen.center,alive,options.pause,chosen.scale)
   if self.generation==generation then
    if not ok or not result or not alive() then self:Clear();return end
    if options.prepare then
     local prepared,motion=pcall(options.prepare,visual,chosen.id,chosen.center,chosen.scale)
     if not prepared then self:Clear();return end
     self.current.motion=motion
    end
    self.current.ready=true
   end
  end)
 end
 function self:Animate(now,dt,reduced)
  local current=self.current
  if self.stopped or not current then return end
  if not current.source.Parent or not current.visual.Parent then self:Clear();return end
  if current.ready and options.animate then
   if options.show and not current.shown and not canBuild(current.source) then self:Clear();return end
   local ok,healthy,finished=pcall(options.animate,current,now,dt,reduced)
   if not ok or healthy==false or finished==true then self:Clear();return end
   if options.show and not current.shown then
    options.show(current.visual);current.shown=true
   end
  end
 end
 function self:Destroy() self.stopped=true;self:Clear() end
 return self
end
return Controller
