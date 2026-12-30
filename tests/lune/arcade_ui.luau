-- Real arcade modules with synthetic GUI events and UDim2 rectangles. Native
-- glyphs, controller navigation and physical input still need a playtest.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local scale=1
local function signal()
    local listeners={}
    return {
        Connect=function(_,fn)
            local conn={Disconnect=function(self)listeners[self]=nil end}
            listeners[conn]=fn
            return conn
        end,
        Fire=function(_,...)for _,fn in table.clone(listeners) do fn(...) end end,
        clear=function()table.clear(listeners)end,
        empty=function()return next(listeners)==nil end,
    }
end
local function node(class,parent)
    local button=class=="TextButton"
    local n={Name=class,ClassName=class,Visible=true,Selectable=button,Active=button,Interactable=true,
        Position=rb.UDim2.new(),Size=rb.UDim2.new(),AnchorPoint=rb.Vector2.zero,Text="",children={},resize=signal()}
    if button then n.Activated=signal();n.InputBegan=signal() end
    function n:GetPropertyChangedSignal(name)
        assert(name=="AbsoluteSize",name)
        return self.resize
    end
    function n:FindFirstChildOfClass(kind)
        for child in self.children do if child.ClassName==kind then return child end end
    end
    function n:FindFirstChild(name,recursive)
        for child in self.children do
            if child.Name==name then return child end
            local found=recursive and child:FindFirstChild(name,true)
            if found then return found end
        end
    end
    function n:IsDescendantOf(root)
        local item=self.Parent
        while item do if item==root then return true end;item=item.Parent end
        return false
    end
    function n:Destroy()
        for child in table.clone(self.children) do child:Destroy() end
        self.resize.clear()
        if button then self.InputBegan.clear();self.Activated.clear() end
        self.Parent=nil
    end
    setmetatable(n,{
        __index=function(self,key)
            if key=="Parent" then return rawget(self,"owner") end
            if key=="AbsoluteSize" and self.Parent then
                local s=self.Parent.AbsoluteSize
                return rb.Vector2.new(s.X*self.Size.X.Scale+self.Size.X.Offset*scale,s.Y*self.Size.Y.Scale+self.Size.Y.Offset*scale)
            end
        end,
        __newindex=function(self,key,value)
            if key~="Parent" then rawset(self,key,value);return end
            if self.Parent then self.Parent.children[self]=nil end
            rawset(self,"owner",value)
            if value then value.children[self]=true end
        end,
    })
    n.Parent=parent
    return n
end
local gui={}
local env=table.clone(rb)
env.Instance={new=node}
env.game={GetService=function(_,name)assert(name=="GuiService",name);return gui end}
local function loadModule(name)
    local source=fs.readFile("src/StarterPlayer/StarterPlayerScripts/"..name..".luau")
    return luau.load(source,{environment=env,debugName=name})()
end
local host=node("Frame")
function host:GetAttribute(name)assert(name=="MenuScale",name);return scale end
local function resize(w,h,menuScale)
    scale=menuScale or 1
    host.Size=rb.UDim2.fromOffset(w,h)
    host.AbsoluteSize=rb.Vector2.new(w*scale,h*scale)
    host.resize:Fire()
end
local function get(name)
    return assert(host:FindFirstChild(name,true),"Missing "..name)
end
local function position(item)
    if item==host then return 0,0 end
    local x,y=position(item.Parent)
    local p,s,a=item.Parent.AbsoluteSize,item.AbsoluteSize,item.AnchorPoint
    return x+p.X*item.Position.X.Scale+item.Position.X.Offset*scale-a.X*s.X,
        y+p.Y*item.Position.Y.Scale+item.Position.Y.Offset*scale-a.Y*s.Y
end
local function targets(names,selectable)
    local boxes={}
    for _,name in names do
        local item=get(name)
        assert(item.ClassName=="TextButton" and item.Selectable==selectable and item.Active and item.Interactable,name)
        local cursor=item
        while cursor do assert(cursor.Visible,name.." hidden");cursor=cursor.Parent end
        local x,y=position(item)
        local w,h=item.AbsoluteSize.X,item.AbsoluteSize.Y
        assert(w>=44 and h>=44 and x>=0 and y>=0 and x+w<=host.AbsoluteSize.X and y+h<=host.AbsoluteSize.Y,
            string.format("%s %.1f x %.1f at %.1f, %.1f outside %s or too small",name,w,h,x,y,tostring(host.AbsoluteSize)))
        for _,box in boxes do
            assert(box.right<=x or box.bottom<=y or x+w<=box.x or y+h<=box.y,name.." overlaps "..box.name)
        end
        table.insert(boxes,{name=name,x=x,y=y,right=x+w,bottom=y+h})
    end
end
-- The short landscape menu reserves 10 pixels outside and 58 for chrome.
local sizes={{255,163},{448-24-24,150-10-58},{461,94},{337,507},{720,240},{820,660},{320,280,1.2},{255,163}}
local Rules=require("../../src/ReplicatedStorage/Shared/ArcadeRules")
local modes={"precision","chain","tempo"}
local function lobbyTest(Lobby)
    resize(255,163)
    local choices,home={},0
    local lobby=Lobby.new(host,function(mode)table.insert(choices,mode)end,function()home+=1 end,Rules)
    local data={records={career={precision=830,chain=920,tempo=1600}}}
    local names={"ArcadePrecision","ArcadeChain","ArcadeTempo"}
    local reason="Wait until combat clears"
    lobby:Show(data,reason)
    assert(get("ArcadeReason").Text:find(reason,1,true))
    lobby:Show(data)
    assert(get("ArcadeReason").Text=="Choose a game","Stale rejection")
    for _,size in sizes do
        resize(table.unpack(size))
        targets(names,true)
        assert(lobby:Focus()==get(names[1]))
        for i=1,2 do
            local a,b=get(names[i]),get(names[i+1])
            assert((a.NextSelectionRight==b and b.NextSelectionLeft==a)
                or (a.NextSelectionDown==b and b.NextSelectionUp==a),"Broken controller chain")
        end
    end
    for i,mode in modes do
        local chart=Rules.Build(mode,41)
        get(names[i]).Activated:Fire()
        assert(#choices==2*i-1 and choices[#choices]==mode,"Mode start")
        local result={score=chart.maxScore,hits=#chart.notes,perfect=#chart.notes,bestStreak=#chart.notes,
            practice=false,best=chart.maxScore,newBest=true}
        lobby:Results(mode,result,chart,data)
        local replay,back=get("ArcadeReplay"),get("ArcadeModes")
        for _,size in sizes do
            resize(table.unpack(size))
            targets({"ArcadeReplay","ArcadeModes"},true)
            assert(lobby:Focus()==replay and replay.NextSelectionRight==back and back.NextSelectionLeft==replay)
        end
        replay.Activated:Fire()
        assert(#choices==2*i and choices[#choices]==mode,"Replay dispatched the wrong mode or duplicated")
        result.practice=true;result.newBest=false;result.best=data.records.career[mode]
        lobby:Results(mode,result,chart,{testSession=true,savingAvailable=false})
        assert(get("ArcadeStatus").Text:lower():find("practice"),"Practice marked as a record")
        back.Activated:Fire()
        assert(home==i and #choices==2*i,"Back restarted the game")
        lobby:Show(data)
    end
    local best={score=100,hits=1,perfect=1,bestStreak=1,best=100,newBest=true}
    lobby:Show({savingAvailable=true})
    lobby:Results("tempo",best,Rules.Build("tempo",41),{savingAvailable=false})
    assert(get("ArcadeStatus").Text:find("Not saved") and get("ArcadeBest").Text:find("Personal best"))
    lobby:UpdateStatus(best,{savingAvailable=true,savingDelayed=true})
    assert(get("ArcadeStatus").Text:find("Save delayed") and get("ArcadeScore").Text=="100 / 2000")
    lobby:UpdateStatus(best,{savingAvailable=true})
    assert(get("ArcadeStatus").Text=="Tempo  ·  New best!")
    lobby:Results("tempo",{score=100,hits=1,perfect=1,bestStreak=1,best=1600,newBest=false},Rules.Build("tempo",41),{savingAvailable=false})
    assert(get("ArcadeStatus").Text:find("Not saved") and get("ArcadeBest").Text:find("1600"))
    lobby:Show({savingAvailable=true,savingDelayed=true})
    assert(get("ArcadeReason").Text:find("Save delayed"))
    lobby:Hide()
    assert(not get("ArcadeLobby").Visible and not get("ArcadeResults").Visible)
    lobby:Destroy()
    assert(not next(host.children) and host.resize.empty(),"Lobby leaked UI or resize listeners")
end

local pads={"ArcadePad1","ArcadePad2","ArcadePad3","ArcadePad4"}
local function lights(expected)
    for lane,name in pads do
        local lit=assert(get(name):FindFirstChild("Lit"))
        assert(lit.Visible==(lane==expected),"Wrong cue or leaked solution on "..name)
    end
end
local function boardTest(Board,mode,reduced,seed)
    resize(255,163)
    local taps={}
    local board=Board.new(host,function(lane)table.insert(taps,lane)end)
    local chart=Rules.Build(mode,seed)
    local state=Rules.New(chart)
    local prompts={}
    local function step(t,input)
        board:Step(chart,t,state,reduced,input or "touch")
    end
    for i,t in {-2.7,-1.9,-.3} do
        step(t)
        lights(nil)
        assert(get("Prompt").Text:find(tostring(4-i)),mode.." countdown")
    end
    for _,size in sizes do
        resize(table.unpack(size))
        step(0)
        targets(pads,false)
    end
    for i,name in pads do
        local button=get(name)
        assert(button:FindFirstChild("Binding").Text==tostring(i))
        for _,key in {"MouseMovement","Keyboard","Touch","MouseButton1"} do
            button.InputBegan:Fire({UserInputType=rb.Enum.UserInputType[key]})
        end
        assert(#taps==2*i and taps[2*i-1]==i and taps[2*i]==i,"Bad pad input on "..name)
    end
    step(.1,"gamepad")
    for i,name in pads do
        local hint=get(name):FindFirstChild("Binding").Text
        assert(hint~="" and hint~=tostring(i),"Missing gamepad cue")
    end
    local first=chart.notes[1]
    if mode=="chain" then
        local group=0
        for index,note in chart.notes do
            if note.group~=group then
                group=note.group
                for _,shown in chart.notes do
                    if shown.group==group then step(shown.show+.1);lights(shown.lane) end
                end
            end
            local t=note.open+.15*index
            step(t)
            lights(nil)
            prompts[index]=get("Prompt").Text
            assert(Rules.Press(state,t,note.lane)=="perfect")
        end
    elseif mode=="tempo" then
        step(1)
        local tile=get("Note1")
        assert(tile.Visible,"Missing falling note")
        local _,before=position(tile)
        step(first.at)
        local _,after=position(tile)
        assert(tile.Visible and after>before,"Note did not approach beat")
        for _,height in {80,82,94} do
            resize(400,height)
            step(1)
            local x=position(tile)
            step(first.at)
            local endX=position(tile)
            local beat=get("Beat"..first.lane)
            local marker=position(beat)
            assert(beat.Visible and endX-x>30 and marker>=endX and marker<endX+tile.AbsoluteSize.X)
        end
    else
        step(first.at+.05,"keyboard")
        lights(first.lane)
        local score=get("Score").Text
        board:Press(first.lane)
        local verdict=get("Verdict"..first.lane)
        assert(get("Score").Text==score and not (verdict.Visible and verdict.Text:lower():find("perfect")),
            "Client awarded unconfirmed result")
        board:Judge(first.lane,Rules.Press(state,first.at+.05,first.lane))
        step(first.at+.1)
        assert(get("Score").Text~=score and verdict.Visible,"Confirmed hit not reflected")
    end
    local stale=get(pads[1])
    board:Destroy()
    stale.InputBegan:Fire({UserInputType=rb.Enum.UserInputType.Touch})
    assert(#taps==8 and not next(host.children) and host.resize.empty(),"Board survived teardown")
    return table.concat(prompts,"|")
end
lobbyTest(loadModule("ArcadeLobby"))
local Board=loadModule("ArcadeBoard")
for _,mode in modes do
    for _,reduced in {false,true} do
        local prompts=boardTest(Board,mode,reduced,41)
        if mode=="chain" then
            assert(prompts==boardTest(Board,mode,reduced,290),"Chain recall prompts depend on the secret lanes")
        end
    end
end
print("PASS offline arcade lobby, controller links, replay, countdown, Chain recall, pads and teardown")
