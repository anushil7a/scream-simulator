-- Run both sides from the same source with independent state. Timing is
-- synthetic elapsed time from GO, not real device or network latency.
local Rules=require("../../src/ReplicatedStorage/Shared/ArcadeRules")
local checks=0
local function check(x,why)
    assert(x,why)
    checks+=1
end
local function near(x,y)
    return math.abs(x-y)<1e-6
end
local modes={precision={16,17.05},chain={18,32.15},tempo={20,16.54}}
for _,mode in {"","other","Tempo",1,true} do
    check(not Rules.Build(mode,123),"Unknown mode")
end
for _,bad in {math.huge,-math.huge,0/0,"seed",{},false,.3,2^53} do
    check(not Rules.Build("chain",bad),"Invalid seed")
end
check(not Rules.New(nil) and not Rules.New({notes={}}),"Missing chart")
for mode,spec in pairs(modes) do
    local count,duration=spec[1],spec[2]
    local seen={}
    for seed=-2,100 do
        local chart=Rules.Build(mode,seed)
        math.random() -- unrelated client randomness cannot advance the chart
        local client=Rules.Build(mode,seed)
        local notes=chart.notes
        check(chart.mode==mode and #notes==count and chart.duration==duration and chart.maxScore==count*100,"Wrong chart summary")
        check(notes[1].show==.5 and chart.duration==notes[count].close,"Lead-in or final deadline")
        local lanes={0,0,0,0}
        local groups={0,0,0,0}
        local sequence=""
        local state=Rules.New(chart)
        local localRun=Rules.New(client)
        check(state.index==1 and state.score==0 and state.streak==0 and not state.done,"Dirty initial state")
        check(not Rules.Press(state,-.1,1) and not Rules.Press(state,0,1) and state.index==1,"False start")
        for i,note in ipairs(notes) do
            local prior=notes[i-1]
            check(not prior or prior.lane~=note.lane,"Immediate lane repeat")
            check(note.lane%1==0 and note.lane>=1 and note.lane<=4,"Illegal lane")
            check(note.show>0 and note.show<=note.open and note.open<=note.at and note.at<note.close,"Impossible timing")
            for key,value in pairs(note) do check(client.notes[i][key]==value,"Independent build diverged") end
            lanes[note.lane]+=1
            sequence..=tostring(note.lane)
            local press=note.at
            if mode=="precision" then
                check(near(note.close-note.at,.95-(i-1)*.02) and note.at==note.open and note.open==note.show,"Reaction window")
                check(not prior or near(note.open-prior.close,.25),"Missing dark gap")
            elseif mode=="tempo" then
                check(near(note.at-note.show,1.5) and near(note.at-note.open,.29) and near(note.close-note.at,.29),"Timing tolerance")
                check(not prior or near(note.at-prior.at,.75),"Cadence drift")
            else
                local group=note.group
                groups[group]+=1
                check(note.at==note.open and near(note.close-note.open,group+2),"Chain window")
                if prior and prior.group==group then
                    check(prior.open==note.open and prior.close==note.close and near(note.show-prior.show,.55),"Shared recall window")
                else
                    check(not prior or near(note.show-prior.close,.65),"Recall rounds overlap")
                    check(not Rules.Press(state,note.show,note.lane) and state.index==i,"Preview press accepted")
                end
                press+=groups[group]*.67
            end
            local verdict,index=Rules.Press(state,press,note.lane)
            check(verdict=="perfect" and index==i,"Perfect run missed")
            check(state.done==(i==count) and localRun.index==1,"Cross-run mutation or early completion")
        end
        if mode=="chain" then
            for i,value in ipairs(groups) do check(value==i+2,"Wrong round length") end
        else
            for _,times in ipairs(lanes) do check(times==count/4,"Unbalanced lane distribution") end
        end
        seen[sequence]=true
        check(state.score==chart.maxScore and state.bestStreak==count and state.perfect==count and state.hits==count,"Cap miss")
        check(not Rules.Press(state,duration,notes[count].lane) and state.score==chart.maxScore,"Double scoring")
        check(Rules.Step(localRun,duration+.01) and localRun.score==0 and localRun.index==count+1,"Skipped frames did not expire")
    end
    local distinct=0
    for _ in pairs(seen) do distinct+=1 end
    check(distinct>96,"Weak seed variation")
    local chart=Rules.Build(mode,35)
    local first,second=chart.notes[1],chart.notes[2]
    local state=Rules.New(chart)
    check(not Rules.Press(state,first.open-.001,first.lane),"Early tap")
    for _,bad in {0,1.4,5,math.huge,-math.huge,0/0,"1",false,{}} do
        check(not Rules.Press(state,first.open,bad) and state.index==1,"Invalid lane consumed note")
    end
    for _,bad in {math.huge,-math.huge,0/0,"1",false,{}} do
        check(not Rules.Press(state,bad,first.lane) and not Rules.Step(state,bad) and state.index==1,"Invalid time corrupted state")
    end
    local miss,index=Rules.Press(state,first.open,first.lane%4+1)
    check(miss=="miss" and index==1 and state.score==0 and state.index==2,"Wrong lane did not consume exactly one")
    check(not Rules.Press(state,first.open-.05,second.lane) and state.index==2,"Rewind")
    check(Rules.Press(state,second.at,second.lane)=="perfect","Correct tap failed")
    local third=chart.notes[3]
    Rules.Step(state,third.close+.01)
    check(state.streak==0 and state.bestStreak==1 and state.index==4,"Expiry did not reset streak")
    if mode=="chain" then
        check(not Rules.Press(state,chart.notes[4].show,chart.notes[4].lane),"Inter-round read phase accepted")
        Rules.Step(state,chart.notes[4].close+.1)
        check(state.index==8 and state.score==100,"Chain expiry skipped too many or too few lights")
    else
        check(not Rules.Press(state,third.close+.02,chart.notes[4].lane) and state.index==4,"Gap swallowed next light")
        local tolerance=mode=="tempo" and .13 or .32
        for _,offset in {0,tolerance,tolerance+.001,first.close-first.at,first.open-first.at} do
            local fresh=Rules.New(chart)
            local perfect=math.abs(offset)<=tolerance+1e-7
            check(Rules.Press(fresh,first.at+offset,first.lane)==(perfect and "perfect" or "good"),"Timing grade")
            check(fresh.score==(perfect and 100 or 65) and fresh.perfect==(perfect and 1 or 0),"Grade points")
        end
    end
end
print("PASS",checks,"deterministic arcade checks: 309 charts, timing windows, four recall rounds, caps, misses, gaps and expired notes")
