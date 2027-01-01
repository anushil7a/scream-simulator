local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local source = fs.readFile("src/StarterPlayer/StarterPlayerScripts/HapticFeedback.luau")
local gamepad = rb.Enum.UserInputType.Gamepad1
local small = rb.Enum.VibrationMotor.Small
local large = rb.Enum.VibrationMotor.Large

local function loadHaptics(environment)
 return luau.load(source, {environment = environment or {Enum = rb.Enum}})()
end

local Haptics = loadHaptics()
local function fixture()
 local service = {calls = {}, powered = {}, vibration = true, support = true}
 function service:IsVibrationSupported(input)
  assert(input == gamepad, "Vibration support checked the wrong input")
  if self.failVibration then error("No gamepad") end
  return self.vibration
 end
 function service:IsMotorSupported(input, motor)
  assert(input == gamepad and (motor == small or motor == large), "Motor support checked an invalid input or motor")
  if self.failSupport then error("No motor") end
  return self.support
 end
 function service:SetMotor(input, motor, intensity)
  assert(input == gamepad and (motor == small or motor == large), "SetMotor targeted an invalid input or motor")
  table.insert(self.calls, {motor, intensity})
  if intensity == 0 and self.failStop then error("Cannot stop motor") end
  self.powered[motor] = if intensity > 0 then true else nil
  if intensity > 0 and self.failStart then error("Start may already have changed the motor") end
 end
 return Haptics.new(service), service
end

local function motorCall(service, index, motor, intensity)
 local call = service.calls[index]
 assert(call and call[1] == motor and call[2] == intensity, "Unexpected motor write at " .. index)
end

local profiles = {
 {"Launch", small, .22, .045, .25},
 {"Hit", small, .35, .05, .28},
 {"SelfDodge", small, .28, .055, .25},
 {"EvadeConfirm", small, .30, .055, .25},
 {"TrainingWarning", small, .24, .05, .50},
 {"Hurt", large, .55, .10, .32},
 {"LevelUp", small, .40, .08, .80},
 {"BeamUnlock", large, .50, .12, 1.00},
}
for _, profile in profiles do
 local kind, motor, intensity, duration, cooldown = table.unpack(profile)
 local haptics, service = fixture()
 assert(haptics:Pulse(kind, 0, false), kind)
 motorCall(service, 1, motor, intensity)
 haptics:Step(duration - .001, false)
 assert(#service.calls == 1, kind .. " ended early")
 haptics:Step(duration, false)
 motorCall(service, 2, motor, 0)
 assert(not haptics:Pulse(kind, cooldown - .001, false), kind .. " ignored cooldown")
 assert(haptics:Pulse(kind, cooldown, false), kind .. " held past cooldown")
 motorCall(service, 3, motor, intensity)
end

do
 local haptics, service = fixture()
 local headless = loadHaptics({}).new(service)
 assert(not headless:Pulse("Launch", 0), "A missing Enum should disable haptics")
 local nilService = loadHaptics({Enum = rb.Enum, game = {GetService = function() return nil end}}).new()
 assert(not nilService:Pulse("Launch", 0), "A nil service should disable haptics")
 assert(not Haptics.new():Pulse("Launch", 0), "A missing game should disable haptics")
 service.vibration = false
 assert(not haptics:Pulse("Launch", 0), "An unsupported gamepad should disable haptics")
 service.vibration, service.failVibration = true, true
 assert(not haptics:Pulse("Launch", 0), "A failed gamepad support check should disable haptics")
 service.failVibration, service.support = false, false
 assert(not haptics:Pulse("Launch", 0), "An unsupported motor should disable haptics")
 service.support, service.failSupport = true, true
 assert(not haptics:Pulse("Launch", 0), "A failed motor support check should disable haptics")
 assert(#service.calls == 0, "A disabled path wrote a motor value")
end

do
 local _, service = fixture()
 local withService = loadHaptics({Enum = rb.Enum, game = {GetService = function(_, name)
  assert(name == "HapticService", "Haptics requested an unrelated service")
  return service
 end}})
 assert(withService.new():Pulse("Launch", 0), "The default constructor did not use HapticService")
 motorCall(service, 1, small, .22)
end

for _, priority in {{"Hurt", .55}, {"BeamUnlock", .50}} do
 local haptics, service = fixture()
 assert(haptics:Pulse("Launch", 0), "Failed to start the pulse that should be overridden")
 assert(not haptics:Pulse("Hit", .01), "An ordinary cue interrupted an active pulse")
 assert(haptics:Pulse(priority[1], .02), "A priority cue failed to override the weaker pulse")
 motorCall(service, 2, small, 0)
 motorCall(service, 3, large, priority[2])
 assert(not service.powered[small] and service.powered[large], "The motor switch left the wrong motor powered")
end

do
 local haptics, service = fixture()
 assert(haptics:Pulse("Hurt", 0), "Expected Hurt to start")
 assert(haptics:Pulse("BeamUnlock", .02), "BeamUnlock should interrupt the active Hurt pulse")
 motorCall(service, 2, large, 0)
 motorCall(service, 3, large, .50)
 haptics:Stop()
 motorCall(service, 4, large, 0)

 assert(not haptics:Pulse("Hit", 1, true), "A blocked cue started")
 assert(not haptics:Pulse("Missing", 1), "An unknown cue started")
 for _, invalidTime in {"1", math.huge, -math.huge, 0/0} do
  assert(not haptics:Pulse("Hit", invalidTime), "An invalid clock started a cue")
 end
 assert(not haptics:Pulse("Hit", nil), "A missing clock started a cue")
 assert(haptics:Pulse("Hit", 1), "A rejected cue consumed the Hit cooldown")
 assert(not haptics:Pulse("Launch", 1, true), "A blocked pulse started during Hit")
 motorCall(service, 6, small, 0)
 assert(haptics:Pulse("SelfDodge", 1), "Blocking did not release the motor")
 haptics:Step(1, true)
 motorCall(service, 8, small, 0)
 assert(haptics:Pulse("TrainingWarning", 1), "An invalid clock did not release the motor")
 haptics:Step(math.huge, false)
 motorCall(service, 10, small, 0)
 assert(haptics:Pulse("LevelUp", 1), "A nonfinite clock did not release the motor")
 haptics:Destroy()
 motorCall(service, 12, small, 0)
 assert(not haptics:Pulse("Launch", 10), "A destroyed instance started a new pulse")
 haptics:Destroy()
 assert(#service.calls == 12, "Destroy wrote to an inactive motor")
end

do
 local haptics, service = fixture()
 assert(haptics:Pulse("Launch", 0), "Failed to start the first motor")
 service.failStop = true
 assert(not haptics:Pulse("Hurt", .02), "Hurt started after zeroing the first motor failed")
 motorCall(service, 2, small, 0)
 assert(#service.calls == 2 and service.powered[small] and not service.powered[large], "Failed zero did not reserve the first motor")
 haptics:Step(.03)
 motorCall(service, 3, small, 0)
 service.failStop = false
 haptics:Step(.04)
 motorCall(service, 4, small, 0)
 assert(haptics:Pulse("Hurt", .04), "Hurt could not start after a successful cleanup retry")
 motorCall(service, 5, large, .55)
end

do
 local haptics, service = fixture()
 service.failStart = true
 assert(not haptics:Pulse("Launch", 0), "A failed motor start was reported as successful")
 motorCall(service, 1, small, .22)
 motorCall(service, 2, small, 0)
 assert(not service.powered[small], "A partially successful start left the motor powered")
 service.failStart = false
 assert(haptics:Pulse("Launch", 0), "A failed start consumed the Launch cooldown")
end

do
 local _, service = fixture()
 local deferred, delayed
 local TestHaptics = loadHaptics({Enum = rb.Enum, task = {
  defer = function(callback) deferred = callback end,
  delay = function(_, callback) delayed = callback end,
 }})
 local haptics = TestHaptics.new(service)
 assert(haptics:Pulse("Launch", 0), "Failed to start the motor for teardown")
 service.failStop = true
 haptics:Destroy()
 assert(deferred and not haptics:Pulse("Hurt", 1), "A failed teardown should retry zero and reject new pulses")
 deferred()
 motorCall(service, 3, small, 0)
 service.failStop = false
 delayed()
 motorCall(service, 4, small, 0)
 assert(not service.powered[small], "Two failed writes abandoned a powered motor")
end

do
 local _, service = fixture()
 local scheduled = {}
 local TestHaptics = loadHaptics({Enum = rb.Enum, task = {delay = function(duration, callback)
  table.insert(scheduled, {duration, callback})
 end}})
 local haptics = TestHaptics.new(service)
 assert(haptics:Pulse("Launch", 0), "Failed to start the first timed pulse")
 assert(haptics:Pulse("Hurt", .01), "Failed to start the replacement timed pulse")
 assert(scheduled[1][1] == .045 and scheduled[2][1] == .10, "Failsafe timing did not match the pulse durations")
 scheduled[1][2]()
 assert(#service.calls == 3 and service.powered[large], "The superseded timer stopped Hurt")
 scheduled[2][2]()
 motorCall(service, 4, large, 0)
 assert(not service.powered[large], "The timer did not stop the motor with Step paused")
end

-- Exercise the production cue and preference closures with a delayed settings reply.
do
 local client = fs.readFile("src/StarterPlayer/StarterPlayerScripts/Client.client.luau"):gsub("\r", "")
 local function slice(first, last)
  local a = assert(client:find(first, 1, true), first)
  local b = assert(client:find(last, a, true), last)
  return client:sub(a,b-1)
 end
 local haptics, service = fixture()
 local env = {
  academy = {haptics = haptics}, data = {level = 9, settings = {reducedShake = false}},
  windowFocused = true, platformReducedMotion = false, cueContext = function() end,
  gameplayAudio = {Play = function() end, ObserveLevel = function() return true end},
  task = {delay = function() end}, action = {FireServer = function() end},
  p = {Character = {FindFirstChild = function() return {Position = rb.Vector3.zero} end}},
  gameplayAudioSettings = {Range = 50}, os = {clock = function() return 1 end},
 }
 local body = slice("function academy.hapticsBlocked()", "local function cueContext()")
  ..slice("local function playGameplayCue(", "-- Attribute edges")
  ..slice("local function requestSetting(", "  if not Config.ResonanceLayout then")
  .."local function level(nextData)\n local cueTime=3\n"
  ..slice(" local levelCuePlayed=", "if nextData.messageKey==").."end\nreturn playGameplayCue,requestSetting,level"
 local cue, setting, level = luau.load(body,{environment=env})()
 cue("Hurt",rb.Vector3.zero)
 assert(#service.calls==0, "Spatial cue vibrated")
 cue("Hit")
 motorCall(service,1,small,.35)
 setting("reducedShake",true)
 motorCall(service,2,small,0)
 cue("Hurt")
 assert(#service.calls==2, "Pending comfort setting allowed a new pulse")
 setting("reducedShake",false)
 level({level=10,settings={reducedShake=true}})
 assert(#service.calls==2, "Incoming reduced effects arrived too late for the unlock")
 level({level=10,settings={reducedShake=false}})
 motorCall(service,3,large,.50)
 haptics:Destroy()
end

print("PASS haptic profiles, cooldowns, comfort gates, lifecycle, and API failure recovery")
