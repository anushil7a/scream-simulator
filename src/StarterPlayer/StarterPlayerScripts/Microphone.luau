local Players=game:GetService('Players')
local Voice=game:GetService('VoiceChatService')
local Run=game:GetService('RunService')
local Power=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MicPower"))
local Microphone={};Microphone.__index=Microphone
local DISCOVERY_INTERVAL, MISSING_INPUT_GRACE=.5,2
function Microphone.new()
 local self=setmetatable({model=Power.new(),power=0,eligible=false,ready=false,status='Checking Roblox voice access…',captureStarted=nil,phase=nil,quiet={},spoken={},generation=0,interruptionEpoch=0},Microphone)
 self.connection=Run.Heartbeat:Connect(function(dt) self:Step(dt) end)
 self:Check()
 return self
end
function Microphone:Check()
 if self.destroyed or self.checkPending then return end
 if os.clock()<(self.nextCheckAt or 0) then
  if not self.eligible then self.status='Please wait two seconds after a check finishes before checking again.' end
  return
 end
 self:Interrupt()
 self.nextInputSearchAt=nil;self.inputMissingSince=nil;self.missingInput=false
 self.generation+=1;local generation=self.generation
 self.status='Checking Roblox voice access…';self.eligible=false;self.ready=false;self.checkPending=true;self.checkStalled=false;self.checkStarted=os.clock();self:CancelCalibration();self:Cancel()
 -- One actual call owns the slot until return, including after the notice timeout.
 task.spawn(function()
  if self.destroyed or self.generation~=generation then return end
  local ok,enabled=pcall(function() return Voice:IsVoiceEnabledForUserIdAsync(Players.LocalPlayer.UserId) end)
  if self.destroyed or self.generation~=generation then return end
  self.checkPending=false;self.nextCheckAt=os.clock()+2;self.checkStalled=false
  self.eligible=ok and enabled==true
  self.status=self.eligible and 'Unmute your Roblox microphone. Beams stay OFF until you turn them on.' or not ok and 'Voice access check failed. Wait two seconds, then check again.' or 'Roblox voice access is required. Enable eligible voice access in your account and allow microphone permission.'
 end)
end
-- Monotonic loss marker survives a replacement graph becoming ready in the same Step.
function Microphone:Interrupt()
 self.interruptionEpoch+=1;self.ready=false;self.power=0;self:CancelCalibration();self:Cancel()
end
function Microphone:CancelCalibration()
 self.phase=nil;self.phaseStarted=nil;self.quiet={};self.spoken={};self.calibrationMessage=nil
end
local function connectAnalyzer(input,analyzer)
 local wire=Instance.new('Wire');wire.SourceInstance=input;wire.TargetInstance=analyzer;wire.Parent=analyzer
 return wire
end
-- Assigned endpoints don't guarantee a connected audio graph. Silence on a
-- connected wire is valid. Fence capture immediately, but allow startup time
-- before showing a fault or repairing the wire once per interruption.
function Microphone:WireReady()
 if self.wire.Connected then
  self.wireLostAt=nil;self.wireRetried=false
  return true
 end
 local now=os.clock()
 if not self.wireLostAt then
  self.wireLostAt=now
  self:Interrupt()
 end
 if now-self.wireLostAt>=MISSING_INPUT_GRACE then
  self.signalUnavailable=true
  self.status='Microphone signal unavailable. Check your input.'
  if not self.wireRetried then
   self.wireRetried=true
   self.wire:Destroy()
   self.wire=connectAnalyzer(self.input,self.analyzer)
  end
 else
  self.status='Waiting for Roblox microphone connection…'
 end
 return false
end
function Microphone:FindInput(background)
 if self.destroyed then return nil end
 if self.input and self.input.Parent and self.analyzer and self.analyzer.Parent
  and self.wire and self.wire.Parent==self.analyzer
  and self.wire.SourceInstance==self.input and self.wire.TargetInstance==self.analyzer then return self.input end
 local hadGraph=self.input or self.analyzer or self.wire or self.ready
 if hadGraph then
  -- Loss must fence the current cast even if this frame finds a replacement.
  self:Interrupt();self.model=Power.new()
  self.input=nil
  if self.wire then self.wire:Destroy();self.wire=nil end
  if self.analyzer then self.analyzer:Destroy();self.analyzer=nil end
 end
 local now=os.clock()
 -- Only empty background polls wait. Explicit input requests and graph loss probe immediately.
 if background and not hadGraph and now<(self.nextInputSearchAt or 0) then return nil end
 local input=Players.LocalPlayer:FindFirstChildWhichIsA('AudioDeviceInput',true)
 if not input then
  self.nextInputSearchAt=now+DISCOVERY_INTERVAL
  if self.eligible and not self.inputMissingSince then self.inputMissingSince=now end
  return nil
 end
 self.nextInputSearchAt=nil;self.inputMissingSince=nil;self.missingInput=false
 self.input=input
 local analyzer=Instance.new('AudioAnalyzer');analyzer.Name='ScreamInputMeter';analyzer.SpectrumEnabled=false;analyzer.Parent=Players.LocalPlayer
 self.analyzer=analyzer;self.wire=connectAnalyzer(input,analyzer)
 self.wireLostAt=nil;self.wireRetried=false;self.signalUnavailable=false
 self.status='Microphone input found. Beams stay OFF until you turn them on.'
 return input
end
function Microphone:Calibrate()
 if self.destroyed or self.checkPending then return end
 local input=self:FindInput()
 if not self.eligible or not input then self.status='Enable Roblox voice and reconnect your microphone first.';return end
 if input.Muted then self:HandleMute();self.status='Unmute using the Roblox microphone control, then calibrate.';return end
 if input.Active==false then self:HandleInactive();return end
 if not self:WireReady() then return end
 -- A new attempt supersedes the previous calibration, including failed retries.
 self:Cancel();self:CancelCalibration();self.model=Power.new();self.power=0;self.ready=false;self.phase='quiet';self.phaseStarted=os.clock()
 self.status='Calibration 1/2: stay quiet for two seconds.'
end
function Microphone:Cancel()
 self.captureStarted=nil;self.model:BeginCapture()
end
function Microphone:Begin()
 if self.destroyed then return false end
 local input=self:FindInput();if not input then return false end
 if input.Muted then self:HandleMute();return false end
 if input.Active==false then self:HandleInactive();return false end
 if not self:WireReady() or not self.ready then return false end
 self.model:BeginCapture();self.captureStarted=os.clock();return true
end
function Microphone:CapturePower()
 return self.captureStarted and self.ready and self:WireReady() and self.model:CapturePower() or 0
end
function Microphone:Release()
 local input=not self.destroyed and self:FindInput()
 if not input then self:Cancel();return 0,'Microphone capture canceled. Try again.' end
 if input.Muted then self:HandleMute();return 0,'Microphone muted. Unmute in Roblox to continue.' end
 if input.Active==false then self:HandleInactive();return 0,self.status end
 if not self:WireReady() then return 0,self.status end
 local started=self.captureStarted;self.captureStarted=nil
 if not started or not self.ready then self.model:BeginCapture();return 0,'Microphone capture canceled. Try again.' end
 local elapsed=os.clock()-started
 if elapsed<.25 then self.model:BeginCapture();return 0,'Hold attack while speaking for at least 0.25 seconds.' end
 if elapsed>8 then self.model:BeginCapture();return 0,'Capture expired. Start a new live beam.' end
 local power=self.model:Release()
 return power,power<.08 and 'Hold attack FIRST, speak immediately, then release within 1.25 seconds.' or nil
end
function Microphone:HandleMute()
 if not self.wasMuted then self:Interrupt() end
 self.wasMuted=true;self.ready=false;self:CancelCalibration();self:Cancel();self.model:Reset();self.power=0
 self.status='Microphone muted. Unmute in Roblox to continue.'
end
-- Active is publicly readable; only Roblox controls it. Do not use restricted IsReady.
function Microphone:HandleInactive()
 self.inactiveSince=self.inactiveSince or os.clock()
 if not self.wasInactive then self:Interrupt() end
 self.wasInactive=true;self.ready=false;self:CancelCalibration();self:Cancel();self.model:Reset();self.power=0
 self.status='Microphone input inactive. Check Roblox microphone controls and your input.'
end
function Microphone:Step(dt)
 if self.destroyed then return end
 if self.checkPending and os.clock()-self.checkStarted>=10 then
  self.checkStalled=true
  self.status='Voice access check is still pending. Wait for it to finish; if it stays stuck, leave and rejoin.'
 end
 if not self.eligible then self.power=0;return end
 local input=self:FindInput(true)
 if not input or input.Active~=false then self.inactiveSince=nil end
 if not input then
  self.missingInput=self.missingInput or (self.inputMissingSince~=nil and os.clock()-self.inputMissingSince>=MISSING_INPUT_GRACE)
  self.status=self.missingInput and 'No Roblox microphone input found. Check the microphone controls in Roblox Voice.'
   or 'Waiting for Roblox microphone input…'
  self.power=0;return
 end
 if input.Muted then
  self:HandleMute();return
 end
 if input.Active==false then self:HandleInactive();return end
 if not self:WireReady() then return end
 if self.wasInactive then
  self.wasInactive=false
  if not self.model.calibrated and not self.phase then self.status='Microphone input active. Beams stay OFF until you turn them on.' end
 end
 if self.wasMuted then
  self.wasMuted=false
  if not self.model.calibrated and not self.phase then self.status='Microphone unmuted. Beams stay OFF until you turn them on.' end
 end
 local rms=self.analyzer.RmsLevel
 if type(rms)~="number" or rms~=rms or math.abs(rms)==math.huge or rms<0 then
  if not self.signalUnavailable then self:Interrupt() end
  self.signalUnavailable=true;self.ready=false;self.power=0;self:CancelCalibration();self:Cancel()
  self.status='Microphone signal unavailable. Check your input.';return
 end
 if self.signalUnavailable then
  self.signalUnavailable=false
  if not self.model.calibrated and not self.phase then self.status='Microphone signal restored. Beams stay OFF until you turn them on.' end
 end
 self.power=self.model:Step(rms,dt)
 if self.phase then
  table.insert(self.phase=='quiet' and self.quiet or self.spoken,rms)
  if os.clock()-self.phaseStarted>=2 then
   if self.phase=='quiet' then self.phase='voice';self.phaseStarted=os.clock();self.status='Speak comfortably for two seconds.'
   else
    local ok,message=self.model:Calibrate(self.quiet,self.spoken)
    self:CancelCalibration() -- Discard the local volume samples immediately.
    self.ready=ok;self.calibrationMessage=ok and '3 / 3   Aim, turn beams on, then speak.' or message
    self.status=self.calibrationMessage
   end
  end
 else self.ready=true;self.status='Microphone ready • live input detected' end
 if self.captureStarted and os.clock()-self.captureStarted<=1.25 then self.model:Capture(self.power) end
end
function Microphone:Destroy()
 if self.destroyed then return end
 self.destroyed=true;self.generation+=1;self.checkPending=false;self.checkStalled=false
 self.ready=false;self.eligible=false;self.power=0
 self:CancelCalibration();self:Cancel();self.model.calibrated=false
 self.connection:Disconnect()
 if self.wire then self.wire:Destroy();self.wire=nil end
 if self.analyzer then self.analyzer:Destroy();self.analyzer=nil end
 self.input=nil;self.inputMissingSince=nil;self.nextInputSearchAt=nil;self.missingInput=false
end
return Microphone
