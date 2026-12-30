-- Execute the staging LocalScript, including its scheduler and teardown.
-- Real Roblox color/vector math, simulated Lighting and avatar lifecycle.
-- This measures update and effect bounds, not GPU cost or pixel contrast.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local source=fs.readFile("staging/master-overworld/Atmosphere.client.luau")
local V,white=rb.Vector3.new,rb.Color3.new(1,1,1)
local checks=0
local function check(ok,message)
    assert(ok,message)
    checks+=1
end
local function delta(a,b)
    return math.max(math.abs(a.R-b.R),math.abs(a.G-b.G),math.abs(a.B-b.B))
end
local function signal()
    local event={}
    function event:Connect(callback)
        assert(not self.callback,"Duplicate lighting listener")
        self.callback=callback
        return {Disconnect=function()self.callback=nil end}
    end
    function event:fire(...)
        if self.callback then self.callback(...) end
    end
    return event
end
-- Surveyed compact island coordinates. The encounter table is loaded from
-- the real catalog so an id change cannot silently skip an encounter.
local layout={
    BossHomes={
        metronome={x=-450,y=32,z=-300},golem={x=-440,y=0,z=350},
        typhon={x=8,y=32.6,z=-282},ignis={x=162,y=32,z=-70},
        leviathan={x=240,y=0,z=292},conductor={x=228,y=64,z=-440},
    },
    MapRegions={{name="Coast",x=-60,z=300,width=512,depth=84}},
}
local catalog=luau.load(fs.readFile("src/ReplicatedStorage/Shared/BossCatalog.luau"),{
    environment={script={Parent={CompactLayout=layout}},require=function(m)return m end}
})()
local function scenario(entries,noHaze)
    local heartbeat,teardown=signal(),signal()
    local screen={ReducedMotionEnabled=false}
    local root={Position=V(-900,32,-900)}
    local character={FindFirstChild=function(_,key)assert(key=="HumanoidRootPart");return root end}
    local player={Character=character,GetAttribute=function(self,key)return self[key] end}
    local initial=1.05
    local haze={Haze=initial,IsA=function(_,class)return class=="Atmosphere" end}
    local currentHaze=if noHaze then nil else haze
    local lighting=setmetatable({FindFirstChild=function(_,name)
        assert(name=="CityHaze")
        return currentHaze
    end},{__newindex=function(_,key)error("Changed server lighting field "..key)end})
    haze.Parent=lighting
    local shared={CompactLayout=layout,BossCatalog={Entries=entries or catalog.Entries}}
    local services={Lighting=lighting,Players={LocalPlayer=player},GuiService=screen,
        RunService={Heartbeat=heartbeat},ReplicatedStorage={Shared=shared}}
    local function child(self,name)return assert(self[name],name)end
    shared.WaitForChild=child
    services.ReplicatedStorage.WaitForChild=child
    local effects={}
    local frames=0
    local function instance(class)
        check(not effects[class] and (class=="ColorCorrectionEffect" or class=="BloomEffect"),"Post effect budget exceeded")
        local props={TintColor=white,Brightness=0,Contrast=0,Saturation=0,Enabled=true}
        local view=setmetatable({Destroy=function()props.Parent=nil;props.removed=true end},{
            __index=props,
            __newindex=function(_,key,value)
                if key=="TintColor" then frames+=1 end
                props[key]=value
            end,
        })
        effects[class]=view
        return view
    end
    local env=table.clone(rb)
    env.script={Parent=true,Destroying=teardown}
    env.game={GetService=child}
    for name,service in services do env.game[name]=service end
    env.Instance={new=instance}
    env.require=function(m)assert(m==shared.CompactLayout or m==shared.BossCatalog);return m end
    env.task={wait=function()error("Lighting should not run a polling loop")end}
    luau.load(source,{environment=env})()
    local grade,bloom=effects.ColorCorrectionEffect,effects.BloomEffect
    check(grade.Parent==lighting and grade.Name=="RegionalDaylight","Missing local daylight grade")
    check(bloom.Parent==lighting and bloom.Name=="LandmarkHighlights","Missing highlight effect")
    check(heartbeat.callback and teardown.callback,"Lighting lifecycle not connected")
    local function tick(dt)
        heartbeat:fire(dt)
        check(grade.Brightness==0 and grade.Contrast==0 and grade.Saturation==0,"Grade changed combat contrast")
        local c=grade.TintColor
        check(math.max(c.R,c.G,c.B)<=1.00001 and math.min(c.R,c.G,c.B)>.80,"Out-of-bounds tint")
        check(math.abs(haze.Haze-initial)<=.12001,"Haze exceeded local budget")
        check(bloom.Intensity>0 and bloom.Intensity<=.06 and bloom.Size<=12 and bloom.Threshold>=1.65,"Bloom exceeded budget")
        return c
    end
    local function settle(x,z)
        root.Position=V(x,32,z)
        for _=1,64 do tick(.05) end
        return grade.TintColor,haze.Haze
    end
    local function close()
        teardown:fire()
        check(grade.removed and bloom.removed and not heartbeat.callback,"Lighting leaked after teardown")
        check(haze.Haze==initial,"Did not restore the original haze")
    end
    return {root=root,player=player,screen=screen,bloom=bloom,tick=tick,settle=settle,close=close,
        replace=function(node)currentHaze=node end,
        writes=function()return frames end}
end

local s=scenario()
check(delta(s.tick(.05),white)<.001 and not s.bloom.Enabled,"Unknown comfort must default to reduced")
s.player.BossReducedEffects=false
local warm,fog=s.settle(162,-70)
check(s.bloom.Enabled and warm.R>warm.B+.03,"Missing warm caldera")
check(fog>1.11 and fog<1.15,"Caldera haze absent or disproportionate")
local settled=s.writes()
s.settle(162,-70)
check(s.writes()==settled,"Stationary lighting kept rewriting unchanged tint")
local cool=s.settle(240,292)
check(cool.B>cool.R+.03 and delta(cool,warm)>.04,"Harbor indistinguishable from caldera")
local coast=s.settle(-60,320)
check(coast.B>coast.R+.01,"Coast missing away from Captain")
check(delta(coast,s.settle(-60,500))<.002,"Pier lost the sea grade")
local shrine=s.settle(228,-440)
check(shrine.B>shrine.R+.02 and shrine.B>shrine.G+.02,"Missing shrine cast")
for _,entry in catalog.Entries do
    local tint=s.settle(entry.x,entry.z)
    check(delta(tint,white)>.005,"Skipped regional grade: "..entry.id)
end
s.player.BossReducedEffects=true
local quiet,quietFog=s.settle(162,-70)
check(not s.bloom.Enabled and delta(quiet,white:Lerp(warm,.5))<.004,"Reduced grade or bloom")
check(math.abs(quietFog-(1.05+fog)*.5)<.004,"Reduced haze")
s.screen.ReducedMotionEnabled=true
s.player.BossReducedEffects=false
check(delta(quiet,s.settle(162,-70))<.004 and not s.bloom.Enabled,"Platform setting lost priority")
s.screen.ReducedMotionEnabled=nil
check(delta(quiet,s.settle(162,-70))<.004 and not s.bloom.Enabled,"Unknown platform preference added bloom")
s.screen.ReducedMotionEnabled=false
s.player.Character=nil
check(delta(s.settle(0,0),white)<.001 and not s.bloom.Enabled,"Despawn retained a regional effect")
s.close()

-- A late/replaced atmosphere must recover its own value. Never overwrite
-- fresher lighting changes on exit, even between heartbeat ticks.
do
    local localScene=scenario()
    localScene.player.BossReducedEffects=false
    localScene.settle(162,-70)
    local replacement={Haze=.34}
    localScene.replace(replacement)
    localScene.tick(.05)
    check(math.abs(replacement.Haze-.43)<.001,"Late atmosphere used the old baseline")
    replacement.Haze=.75
    localScene.tick(.05)
    check(math.abs(replacement.Haze-.84)<.001,"New baseline ignored")
    localScene.replace(nil)
    localScene.tick(.05)
    check(replacement.Haze==.75,"Replaced atmosphere was not restored")
    localScene.replace(replacement)
    localScene.tick(.05)
    replacement.Haze=.61
    localScene.close()
    check(replacement.Haze==.61,"Teardown overwrote a newer setting")
end

-- Two fully overlapping regional influences must blend rather than
-- selecting a winner based on catalog order or a one-stud step.
local a,b={id="ignis",x=-65,z=0},{id="leviathan",x=65,z=0}
local function seam(entries)
    local scene=scenario(entries,true)
    scene.player.BossReducedEffects=false
    local l=scene.settle(-1,0)
    local r=scene.settle(1,0)
    check(delta(l,r)<.006,"One-stud seam caused a color jump")
    local center=scene.settle(0,0)
    check(delta(center,warm)>.01 and delta(center,cool)>.01,"One biome won the overlap")
    scene.close()
    return center
end
check(delta(seam({a,b}),seam({b,a}))<.001,"Regional priority depended on list order")
-- Keep camera-cut and frame-hitch transitions bounded at multiple rates.
for _,hz in {30,60,120} do
    local scene=scenario()
    scene.player.BossReducedEffects=false
    scene.settle(-900,-900)
    local start=scene.writes()
    scene.root.Position=V(162,32,-70)
    local previous=white
    for _=1,hz do
        local tint=scene.tick(1/hz)
        check(delta(tint,previous)<delta(warm,white)*.32,"Single-frame grade snap")
        check(delta(tint,warm)<=delta(previous,warm)+.0001,"Tint overshot its target")
        previous=tint
    end
    local afterOne=white:Lerp(warm,1-math.exp(-1/.32))
    check(scene.writes()-start<=20 and delta(previous,afterOne)<.0015,"Update budget or convergence drift")
    scene.root.Position=V(240,0,292)
    check(delta(previous,scene.tick(.9))<delta(warm,cool)*.32,"Hitch snapped the camera grade")
    scene.close()
end
print("PASS "..checks.." Overworld lighting checks, simulated 30/60/120 Hz, region overlap, comfort, budget and cleanup")
