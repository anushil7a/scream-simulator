local Haptics = {}
Haptics.__index = Haptics

local profiles = {
 Launch = {motor = "Small", intensity = .22, duration = .045, cooldown = .25},
 Hit = {motor = "Small", intensity = .35, duration = .05, cooldown = .28},
 SelfDodge = {motor = "Small", intensity = .28, duration = .055, cooldown = .25},
 EvadeConfirm = {motor = "Small", intensity = .30, duration = .055, cooldown = .25},
 TrainingWarning = {motor = "Small", intensity = .24, duration = .05, cooldown = .50},
 Hurt = {motor = "Large", intensity = .55, duration = .10, cooldown = .32, priority = true},
 LevelUp = {motor = "Small", intensity = .40, duration = .08, cooldown = .80},
 BeamUnlock = {motor = "Large", intensity = .50, duration = .12, cooldown = 1.00, priority = true},
}

local function finite(now)
 return type(now) == "number" and now == now and math.abs(now) < math.huge
end

function Haptics.new(serviceOverride)
 local service = serviceOverride
 if service == nil then
  local ok, found = pcall(function() return game:GetService("HapticService") end)
  if ok then service = found end
 end
 local ok, gamepad, motors = pcall(function()
  return Enum.UserInputType.Gamepad1, {Small = Enum.VibrationMotor.Small, Large = Enum.VibrationMotor.Large}
 end)
 return setmetatable({service = service, gamepad = if ok then gamepad else nil, motors = motors, ready = {}}, Haptics)
end

function Haptics:Stop()
 if not self.motor then return true end
 self.pulse = nil
 local ok = pcall(function() self.service:SetMotor(self.gamepad, self.motor, 0) end)
 -- Keep the motor reserved until zero succeeds, even if the device reports an error.
 if ok then
  self.motor = nil
  self.stopRetry = nil
 elseif not self.stopRetry and type(task) == "table" and type(task.defer) == "function" then
  local retry = {}
  self.stopRetry = retry
  pcall(task.defer, function()
   if self.stopRetry ~= retry or self:Stop() or type(task.delay) ~= "function" then return end
   -- Teardown can remove the frame callback before a reconnect finishes.
   pcall(task.delay, .1, function()
    if self.stopRetry == retry then self:Stop() end
   end)
  end)
 end
 return ok
end

function Haptics:Pulse(kind, now, blocked)
 if blocked == true then
  self:Stop()
  return false
 end
 if self.destroyed or not finite(now) or not self.gamepad or not self.service then return false end
 local profile = profiles[kind]
 if not profile or (self.ready[kind] and now < self.ready[kind]) then return false end
 local motor = self.motors[profile.motor]
 if not motor then return false end
 local ok, supported = pcall(function()
  return self.service:IsVibrationSupported(self.gamepad) == true
   and self.service:IsMotorSupported(self.gamepad, motor) == true
 end)
 if not ok or not supported then return false end
 if self.motor then
  if self.pulse and now < self.pulse.expires and not profile.priority then return false end
  if not self:Stop() then return false end
 end
 self.motor = motor
 ok = pcall(function() self.service:SetMotor(self.gamepad, motor, profile.intensity) end)
 if not ok then
  self:Stop()
  return false
 end
 local pulse = {expires = now + profile.duration}
 self.pulse = pulse
 self.ready[kind] = now + profile.cooldown
 if type(task) == "table" and type(task.delay) == "function" then
  pcall(task.delay, profile.duration, function()
   if self.pulse == pulse then self:Stop() end
  end)
 end
 return true
end

function Haptics:Step(now, blocked)
 if self.motor and (blocked == true or not finite(now) or not self.pulse or now >= self.pulse.expires) then
  self:Stop()
 end
end

function Haptics:Destroy()
 self.destroyed = true
 self:Stop()
end

return Haptics
