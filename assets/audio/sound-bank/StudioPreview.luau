-- Run once in the Edit command bar of an unsaved disposable MixLab-<build>.rbxl.
-- Select all 28 WAVs inside Sounds. F5 after ready. Close without saving.
local run=game:GetService("RunService")
local function guard()
 assert(run:IsStudio() and not run:IsRunning() and game.PlaceId==0 and game.GameId==0
  and workspace:GetAttribute("LocalSustainedPrototype") and game.Name:match("^MixLab%-%x+%.rbxl$"),
  "Use a disposable local MixLab copy in Edit mode")
end
guard()
assert(not workspace:GetAttribute("LocalAudioStudy"),"Use a fresh disposable copy")
local player=game.StarterPlayer.StarterPlayerScripts
local shared=game.ReplicatedStorage.Shared
local cues={SelfDodge="dodge",Sprint="sprint",Rise="jump",Land="landing",BoardMount="board",
 BoardStow="board_off",DailyClaim="daily",Receipt="gear"}
local bosses={"metronome","aurelia","golem","typhon","ignis","leviathan","conductor"}
local tiers={1,10,20,30,40,50,60,70,80,90,100}
local names={choose=true,back=true}
for _,id in cues do names[id]=true end
for _,id in bosses do names[id]=true end
for _,id in tiers do names[string.format("beam%03d",id)]=true end
local function swap(src,old,new)
 local a,b=src:find(old,1,true)
 assert(a and not src:find(old,b+1,true),"Changed source at "..old)
 return src:sub(1,a-1)..new..src:sub(b+1)
end
local function setup()
 local files=game:GetService("StudioService"):PromptImportFilesAsync({"wav"})
 assert(files and #files==28,"Please select all 28 WAVs from Sounds")
 local ids,voices={},{}
 for _,f in files do
  local id=f.Name:match("^([a-z0-9_]+)%.wav$")
  assert(names[id] and not ids[id] and f.Size<=140000,"Unknown or duplicate effect")
  local uri=f:GetTemporaryId()
  assert(uri:sub(1,10)=="rbxtemp://","Expected a temporary local asset")
  ids[id]=string.format("%q",uri)
  local v=Instance.new("Sound")
  v.Volume=0;v.SoundId=uri;v.Name=id
  v.Parent=game:GetService("SoundService")
  table.insert(voices,v)
 end
 game:GetService("ContentProvider"):PreloadAsync(voices)
 local failed
 for _,v in voices do
  if not (v.IsLoaded and v.TimeLength>0) then failed=v.Name end
  v:Destroy()
 end
 assert(not failed,"Audio preflight failure "..tostring(failed))
 local source={}
 local byCue={}
 for key,id in cues do table.insert(byCue,key.."="..ids[id]) end
 local gc=shared.GameplayAudioConfig
 source[gc]=swap(gc.Source,"function Config.Asset(kind)","local localAssets={"..table.concat(byCue,",").."}\nfunction Config.Asset(kind)\n if localAssets[kind] then return localAssets[kind] end")
 local gamefx=player.GameplayAudio
 source[gamefx]=swap(gamefx.Source,'if isRoblox and asset:sub(1,11)=="rbxasset://" then',
  'if isRoblox and (asset:sub(1,11)=="rbxasset://" or asset:sub(1,10)=="rbxtemp://") then')
 local mc=player.MenuFeedback
 source[mc]=swap(mc.Source,'local overrides={Navigate="",Action="",Back=""}',
   "local overrides={Navigate="..ids.choose..",Action="..ids.choose..",Back="..ids.back.."}")
 local byHit={}
 for _,id in bosses do
  for i=1,2 do table.insert(byHit,id.."_impact_"..i.."="..ids[id]) end
 end
 local boss=shared.BossAudioConfig
 source[boss]=swap(boss.Source,"\nreturn Settings","\nlocal custom={"..table.concat(byHit,",").."}\n"..[=[
local get,speed,trim,interval=Settings.Asset,Settings.Speed,Settings.Trim,Settings.BeatInterval
function Settings.Asset(k) return custom[k] or get(k) end
function Settings.Speed(k) if custom[k] then return k:sub(-1)=="1" and 1 or 1.04 end return speed(k) end
function Settings.Trim(k) if custom[k] then return {gain=.87,eq={0,0,0}} end return trim(k) end
function Settings.BeatInterval(k) if not custom[k] then return interval(k) end end
return Settings]=])
 local accents=player.BeamAccents
 local list={}
 for _,level in tiers do table.insert(list,"[profiles["..level.."]]="..ids[string.format("beam%03d",level)]) end
 local code=swap(accents.Source,"local function start(v,","local original={"..table.concat(list,",").."}\nlocal function start(v,")
 code=swap(code,"if not v.sound.IsLoaded then return end",[=[
 local sample=original[profile]
 if position then
  v.sound:Stop()
  v.sound.Looped=not sample
  v.sound.PlaybackRegionsEnabled=not sample
  v.sound.SoundId=sample or "rbxasset://sounds/impact_explosion_03.mp3"
  for _,effect in v.sound:GetChildren() do
   if effect:IsA("SoundEffect") then effect.Enabled=not sample end
  end
 end
 v.localClip=sample
 if not sample and not v.sound.IsLoaded then return end]=])
 code=swap(code,"v.sound.PlaybackSpeed=profile.first","v.sound.PlaybackSpeed=sample and 1 or profile.first")
 code=swap(code,"v.sound.TimePosition=profile.offset","v.sound.TimePosition=sample and 0 or profile.offset")
 source[accents]=swap(code,"local held=v.held",[=[
 if v.localClip then
  if age<.08 and not v.sound.IsLoaded then v.sound.Volume=0;return end
  local remain=v.sound.TimeLength-age
  if remain<=0 or gain<=0 then silence(v);return end
  v.sound.Volume=gain*math.clamp(math.min(age/.012,remain/.05),0,1)
  return
 end
 local held=v.held]=])
 guard()
 -- Only the five cue modules are changed in this local copy.
 local undo={}
 local ok,why=pcall(function()
  for mod,edited in source do undo[mod]=mod.Source;mod.Source=edited end
 end)
 if not ok then for mod,old in undo do mod.Source=old end;error(why) end
 workspace:SetAttribute("LocalAudioStudy","Ready")
 print("28 temporary local WAVs ready. Press Play. Do not save or publish this copy.")
 -- Retain the temporary File handles while Studio owns this local place.
 local conn
 conn=workspace.Destroying:Connect(function()
  for _,f in files do f:Destroy() end
  for _,v in voices do v:Destroy() end
  conn:Disconnect()
 end)
end
task.spawn(function()
 local ok,why=pcall(setup)
 if not ok then workspace:SetAttribute("LocalAudioStudy",tostring(why));warn(why) end
end)
