-- The shared clock drives the display. The server judges each lane and
-- owns all results, including the career record. No input includes a score.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local run=game:GetService("RunService")
local gui=game:GetService("GuiService")
local input=game:GetService("UserInputService")
local actions=game:GetService("ContextActionService")
local player=game:GetService("Players").LocalPlayer
local rules=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ArcadeRules"))
local Lobby=require(script.Parent:WaitForChild("ArcadeLobby"))
local Board=require(script.Parent:WaitForChild("ArcadeBoard"))
local Audio=require(script.Parent:WaitForChild("ArcadeAudio"))
local Arcade={}
Arcade.__index=Arcade
local bindings={
 [Enum.KeyCode.One]=1,[Enum.KeyCode.Two]=2,[Enum.KeyCode.Three]=3,[Enum.KeyCode.Four]=4,
 [Enum.KeyCode.DPadLeft]=1,[Enum.KeyCode.DPadUp]=2,[Enum.KeyCode.DPadDown]=3,[Enum.KeyCode.DPadRight]=4,
}
local function inputKind()
 if input.PreferredInput==Enum.PreferredInput.Gamepad then return "gamepad" end
 return input.PreferredInput==Enum.PreferredInput.Touch and "touch" or "keyboard"
end
local function clock()
 return workspace:GetServerTimeNow()
end
local function stop(self)
 if self.render then self.render:Disconnect();self.render=nil end
 if self.bound then actions:UnbindAction(self.binding);self.bound=false end
 if self.board then self.board:Destroy();self.board=nil end
 if self.audio then self.audio:Clear() end
 self.match=nil;self.pending=nil
end
local function focus(self)
 if self.open and inputKind()=="gamepad" and not gui.MenuIsOpen and self.host.Visible then
  gui.SelectedObject=self:Focus()
 end
end
local function lobby(self,reason)
 stop(self)
 self.results=nil
 self.reason=reason
 self.lobby:Show(self.data,reason)
 focus(self)
end
local function quit(self)
 if self.match and not self.results and self.remote and self.remote.Parent then
  self.remote:FireServer("Quit",self.match.id)
 end
end
local function cancel(self,reason)
 quit(self)
 lobby(self,reason)
end
local function tap(self,lane)
 local m=self.match
 if not self.open or not m or self.results or gui.MenuIsOpen or input:GetFocusedTextBox() then return end
 local now=clock()
 local t=now-m.go
 local note=m.chart.notes[m.index]
 if not note or t<0 or now<m.nextTap or t>m.chart.duration then return end
 -- A chain is a memory challenge. Ignore taps during the demonstration.
 if m.mode=="chain" and (t<note.open or t>note.close) then return end
 m.nextTap=now+.045
 self.board:Press(lane)
 self.remote:FireServer("Press",m.id,lane)
end
local function finish(self,silent)
 local result,m=self.results,self.match
 result.previousBest=m.best
 stop(self)
 self.lobby:Results(m.mode,result,m.chart,self.data)
 if not silent then self.audio:Cue(result.newBest and "record" or "finish",1) end
 focus(self)
end
local function draw(self)
 local m=self.match
 if not m then return end
 local now=clock()
 if self.results and now>=self.resultsAt then finish(self);return end
 if now>m.go+m.chart.duration+4 then cancel(self,"Connection lost · try again");return end
 local t=now-m.go
 -- A resumed frame never plays an entire backlog of notes at once.
 if t>=0 and not m.started then
  m.started=true
  if t<.3 then self.audio:Cue("go",1) end
 end
 if m.mode=="chain" then
  local note=m.chart.notes[m.nextShow]
  while note and t>=note.show do
   if t-note.show<.18 then self.audio:Cue("show",note.lane) end
   m.nextShow+=1;note=m.chart.notes[m.nextShow]
  end
 end
 self.board:Step(m.chart,t,m,gui.ReducedMotionEnabled or (self.data.settings and self.data.settings.reducedShake)==true,inputKind())
end
local function begin(self,packet)
 local chart=rules.Build(packet.mode,packet.seed)
 if not chart then
  self.remote:FireServer("Quit",packet.id)
  lobby(self,"Round unavailable")
  return
 end
 self.pending=nil
 self.lobby:Hide()
 self.match={id=packet.id,go=packet.go,mode=packet.mode,best=packet.best,chart=chart,
  index=1,score=0,streak=0,hits=0,bestStreak=0,perfect=0,nextShow=1,nextTap=0}
 self.board=Board.new(self.host,function(lane)tap(self,lane)end)
 gui.SelectedObject=nil
 self.bound=true
 actions:BindActionAtPriority(self.binding,function(_,state,key)
  if gui.MenuIsOpen or input:GetFocusedTextBox() or not self.match then return Enum.ContextActionResult.Pass end
  local lane=bindings[key.KeyCode]
  if state==Enum.UserInputState.Begin and lane then tap(self,lane) end
  return Enum.ContextActionResult.Sink
 end,false,Enum.ContextActionPriority.High.Value+10,
  Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,
  Enum.KeyCode.DPadLeft,Enum.KeyCode.DPadUp,Enum.KeyCode.DPadDown,Enum.KeyCode.DPadRight)
 self.render=run.RenderStepped:Connect(function()draw(self)end)
 draw(self)
end
local function receive(self,kind,packet)
 if self.dead or type(packet)~="table" then return end
 local m=self.match
 if kind=="Start" then
  if m and packet.id==m.id then return end
  if not self.open or not self.pending or packet.nonce~=self.pending or packet.mode~=self.request then
   self.remote:FireServer("Quit",packet.id)
   return
  end
  begin(self,packet)
 elseif kind=="Denied" then
  if self.open and self.pending and packet.nonce==self.pending then lobby(self,packet.reason) end
 elseif self.open and m and m.id==packet.id and not self.results then
  if kind=="Stop" then lobby(self,packet.reason);return end
  if kind~="Progress" and kind~="Finish" then return end
  if packet.index<=m.index then return end
  m.index=packet.index;m.score=packet.score;m.hits=packet.hits
  m.streak=packet.streak;m.bestStreak=packet.bestStreak;m.perfect=packet.perfect
  local note=packet.judged and m.chart.notes[packet.judged]
  if note and packet.verdict then
   self.board:Judge(note.lane,packet.verdict)
   self.audio:Cue(packet.verdict,note.lane)
  end
  if kind=="Finish" then
   self.results=packet
   self.resultsAt=clock()+.36
  end
 end
end
local function choose(self,mode)
 if self.dead or not self.open or self.pending or self.match or gui.MenuIsOpen then return end
 local remote=self.remotes:FindFirstChild("Arcade")
 if not remote then lobby(self,"Still connecting · try again");return end
 if self.remote~=remote then
  if self.listener then self.listener:Disconnect() end
  self.remote=remote
  self.listener=remote.OnClientEvent:Connect(function(...)receive(self,...)end)
 end
 self.results=nil
 self.nonce+=1
 local nonce=self.nonce
 self.pending=nonce;self.request=mode
 self.audio:Clear()
 self.lobby:Show(self.data,"Connecting…")
 self.remote:FireServer("Start",mode,nonce)
 task.delay(5,function()
  if self.pending==nonce and self.open then lobby(self,"No response · try again") end
 end)
end
function Arcade.new(host,remotes)
 local self=setmetatable({host=host,remotes=remotes,nonce=math.floor(clock()*1000),data={}},Arcade)
 self.binding="ScreamArcadeLanes_"..self.nonce
 return self
end
function Arcade:Playing()
 return self.match~=nil
end
function Arcade:Focus()
 if self.open and not self.match then return self.lobby:Focus() end
end
function Arcade:Open(data)
 if self.dead then return end
 if self.open then self:Sync(data);return end
 self.open=true;self.data=data
 if not self.lobby then
  self.lobby=Lobby.new(self.host,function(mode)choose(self,mode)end,function()lobby(self)end,rules)
  self.audio=Audio.new()
  local function interrupt()
   if not self.open then return end
   -- A Finish receipt is final even during the last verdict animation.
   if self.match and self.results then finish(self,true)
   elseif self.match or self.pending then cancel(self,"Round stopped · try again") end
  end
  self.blur=input.WindowFocusReleased:Connect(interrupt)
  self.system=gui.MenuOpened:Connect(interrupt)
 end
 lobby(self)
end
function Arcade:Sync(data)
 local last=self.data
 self.data=data
 if not self.open or self.pending or self.match then return end
 local saveChanged=last.savingAvailable~=data.savingAvailable or last.savingDelayed~=data.savingDelayed
 if self.results then
  if saveChanged then self.lobby:UpdateStatus(self.results,data) end
 elseif last.testSession~=data.testSession or saveChanged
  or (last.records and last.records.revision)~=(data.records and data.records.revision) then
  self.lobby:Show(data,self.reason)
 end
end
function Arcade:Back()
 if not self.open or not (self.pending or self.match or self.results) then return false end
 cancel(self)
 return true
end
function Arcade:Close()
 if not self.open then return end
 self.open=false
 quit(self);stop(self)
 self.results=nil
 self.lobby:Hide()
end
function Arcade:Destroy()
 if self.dead then return end
 self:Close()
 self.dead=true
 for _,c in {self.listener,self.blur,self.system} do c:Disconnect() end
 if self.lobby then self.lobby:Destroy() end
 if self.audio then self.audio:Destroy() end
end
return Arcade
