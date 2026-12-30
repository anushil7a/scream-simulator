-- Production module, bank and chain chart. All audio devices, loads and
-- attribute updates are doubles. This does not measure audible timing.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local shared="src/ReplicatedStorage/Shared/"
local function load(name,environment)
    return luau.load(fs.readFile(name..".luau"),{environment=environment or {},debugName=name})()
end
local bank=load(shared.."SoundBank")
local chart=load(shared.."ArcadeRules").Build("chain",67)
local attrs,listeners,voices,jobs={},{},{},{}
local player={}
function player:GetAttribute(key) return attrs[key] end
function player:GetAttributeChangedSignal(key)
    return {Connect=function(_,fn)
        assert(not listeners[key])
        listeners[key]=fn
        return {Disconnect=function() listeners[key]=nil end}
    end}
end
local function set(key,value)
    attrs[key]=value
    listeners[key]()
end
local service={}
local content={}
local loads,plays=0,0
function content:PreloadAsync(batch)
    loads+=1
    for _,voice in batch do
        assert(voice.Parent==service and not voice.destroyed)
        if voice.SoundId:match("^rbxasset://") then
            voice.IsLoaded,voice.TimeLength=true,1
        end
    end
end
local function drain()
    for _,job in jobs do job() end
    table.clear(jobs)
end
local function new(class)
    local obj={IsLoaded=false,TimeLength=0,IsPlaying=false}
    if class=="Sound" then table.insert(voices,obj) else assert(class=="SoundGroup") end
    function obj:Play()
        assert(self.IsLoaded and not self.destroyed and not self.IsPlaying)
        assert(not self.Looped and not self.PlayOnRemove and self.TimePosition<self.TimeLength)
        assert(self.Volume>0 and self.SoundGroup.Volume>0)
        self.IsPlaying=true
        plays+=1
    end
    function obj:Stop() self.IsPlaying=false end
    function obj:Destroy()
        assert(not self.destroyed and not self.IsPlaying)
        self.destroyed=true
    end
    return obj
end
local function live()
    local n,gain=0,0
    for _,voice in voices do
        if voice.IsPlaying then
            n+=1
            gain+=voice.Volume*voice.SoundGroup.Volume
        end
    end
    assert(n<=2 and gain<=.05,"Arcade playback exceeded its budget")
    return n,gain
end
local services={
    ReplicatedStorage={WaitForChild=function(_,key)
        assert(key=="Shared")
        return {WaitForChild=function(_,name) assert(name=="SoundBank");return bank end}
    end},
    SoundService=service,ContentProvider=content,Players={LocalPlayer=player},
}
local audio=load("src/StarterPlayer/StarterPlayerScripts/ArcadeAudio",{
    Instance={new=new}, NumberRange=rb.NumberRange,
    require=function(module) assert(module==bank);return module end,
    game={GetService=function(_,name) return assert(services[name]) end},
    task={spawn=function(fn) table.insert(jobs,fn) end},
})
local a=audio.new()
assert(not a:Cue("go"),"Unknown preference played")
set("BossAudioEnabled",true)
set("BossAudioSuppressed",false)
assert(not a:Cue("go"),"Unloaded cue queued")
drain()
assert(loads==1 and plays==0 and #voices==12)
assert(not a:Cue("menu") and not a:Cue("show") and not a:Cue("show",0) and not a:Cue("show",5))
for lane=1,4 do
    assert(a:Cue("show",lane))
    local sound=a.active[#a.active]
    assert(sound.PlaybackRegionsEnabled and sound.TimePosition==sound.PlaybackRegion.Min)
    live()
end
local cold=a.active[#a.active]
for _,voice in voices do voice.IsLoaded,voice.TimeLength=true,.35 end
assert(cold.IsPlaying and plays==4,"Late load replaced a prompt")
a:Clear()
local sources={"landing","sprint","gear","jump"}
for _,note in chart.notes do
    assert(a:Cue("show",note.lane))
    local voice=a.active[#a.active]
    assert(voice.SoundId==bank.asset(sources[note.lane]) and voice.TimePosition==0)
    live()
end
for kind,source in {go="dodge",perfect="gear",good="landing",miss="board_off",finish="board",record="daily"} do
    assert(a:Cue(kind))
    assert(a.active[#a.active].SoundId==bank.asset(source))
    live()
end
assert(#voices==12 and plays==4+#chart.notes+6)
a:Clear()
assert(a:Cue("good"))
local first=a.active[1].Volume
assert(a:Cue("good") and live()==1 and a.active[1].Volume~=first)
assert(a:Cue("perfect") and live()==2)
local _,normal=live()
set("MusicVoiceActive",true)
local _,ducked=live()
assert(ducked>0 and ducked<normal*.35)
set("MusicVoiceActive",false)
set("TrainingAudioWarning",true)
assert(select(2,live())==ducked)
set("TrainingAudioWarning",nil)
set("BossCombatHint","Dodge")
assert(select(2,live())==ducked)
set("BossCombatHint",nil)
assert(select(2,live())==normal)
set("BossAudioSuppressed",true)
assert(live()==0 and not a:Cue("record"))
set("BossAudioSuppressed",false)
assert(live()==0 and a:Cue("finish"))
set("BossAudioEnabled",false)
assert(live()==0 and not a:Cue("perfect"))
set("BossAudioEnabled",true)
assert(live()==0 and a:Cue("miss"))
a:Destroy()
a:Destroy()
assert(not a:Cue("go") and live()==0 and next(listeners)==nil)
local stopped=audio.new()
stopped:Destroy()
drain()
assert(loads==1 and next(listeners)==nil,"Queued preload outlived playback")
for _,voice in voices do assert(voice.destroyed) end
print("PASS Arcade SFX: 4 lane voices, 18 chain prompts, 6 responses, cold fallback, caps, duck, mute and teardown")
