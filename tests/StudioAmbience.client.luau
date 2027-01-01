-- Append to Ambience in an unpublished Studio city. Native asset/settings
-- checks including a separate non-spatial music track. No human listening claim.
task.spawn(function()
 assert(game.PlaceId==0 and Run:IsStudio())
 local checks=0;local latest;local oldVolume=.55
 local receiver=state.OnClientEvent:Connect(function(data) latest=data end)
 local function check(v,message) assert(v,message);checks+=1 end
 local function send(volume)
  remotes.Action:FireServer("SetSettings",{volume=volume});task.wait(.4)
 end
 local ok,err=xpcall(function()
  remotes.Action:FireServer("Sync");task.wait(3)
  check(latest and not latest.savingAvailable,"Temporary profile required")
  oldVolume=latest.settings.volume
  local sounds={}
  for _,v in folder:GetDescendants() do if v:IsA("Sound") then table.insert(sounds,v);assert(v.SoundGroup==group and v.Looped and v.RollOffMaxDistance<=230) end end
  check(#sounds==1 and surf.Parent.Parent==folder,"Expected only the continuous coast")
  check(surf.Name=="CoastalBreeze" and surf.SoundId=="rbxasset://sounds/action_falling.ogg" and surf.PlaybackSpeed==.84,"Seaside did not use wind")
  check(surf.Volume<=.03201 and surf.RollOffMinDistance==26 and surf.RollOffMaxDistance==138,"Breeze mix exceeded shoreline budget")
  game:GetService("ContentProvider"):PreloadAsync(sounds)
  for _,sound in sounds do assert(sound.IsLoaded and sound.TimeLength>0) end
  check(true,"Audio assets did not load")
  send(0);check(group.Volume==0,"City mute did not apply through server settings")
  send(.4);check(math.abs(group.Volume-.4)<.001,"City volume did not apply")
  local track=SoundService:FindFirstChild("LocalWorldMusic")
  check(track and track.IsLoaded and track.Looped and track.IsPlaying,"Missing world music")
  check(track.Parent==SoundService and not track.SoundGroup,"Music incorrectly routed through positional city audio")
  local time=track.TimePosition;send(0);task.wait(.25)
  check(track.TimePosition~=time and track.IsPlaying,"City mute paused global music")
 end,debug.traceback)
 send(oldVolume);receiver:Disconnect()
 workspace:SetAttribute("AmbienceResult",game:GetService("HttpService"):JSONEncode({passed=ok,checks=checks,error=not ok and tostring(err) or nil}))
end)
