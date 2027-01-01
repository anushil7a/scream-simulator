-- In-process server state only. Test doubles for Players, time and combat.
local PartyRoster=require("../../src/ServerScriptService/PartyRoster")
local n=0
local function check(ok,msg)
    assert(ok,msg)
    n+=1
end
local function peer(id)
    return {UserId=id,Name="User"..id,DisplayName="Player",secret="private"}
end
local a,b,c,d,e,f,g=peer(-1),peer(-2),peer(3),peer(4),peer(5),peer(6),peer(7)
local players={a,b,c,d,e,f,g}
local now,busy,roster
local function free(player) return player~=busy end
local function reset()
    now,busy,roster=100,nil,PartyRoster.new()
    for _,p in players do
        check(roster:Add(p),"Add failed")
        check(roster:Members(p)[1]==p and #roster:Members(p)==1,"Not solo")
    end
end
local function view(p) return roster:View(p,now) end
local function act(p,verb,arg,want)
    local ok,message=roster:Act(p,verb,arg,now,free)
    check(ok==want and type(message)=="string" and #message>0 and #message<90,
        tostring(verb).." expected "..tostring(want).." got "..tostring(ok).." "..tostring(message))
end
local function send(sender,target)
    act(sender,"invite",target.UserId,true)
    local rows=view(target).incoming
    local invite=rows[#rows]
    check(invite.userId==sender.UserId and invite.expiresAt==now+30,"Wrong sender or expiry")
    local members=roster:Members(sender)
    check(#invite.memberIds==#members,"Incomplete prospective members")
    for i,member in members do
        check(invite.memberIds[i]==member.UserId,"Wrong prospective member or order")
    end
    return invite.id
end
local function join(sender,target)
    local id=send(sender,target)
    act(target,"accept",id,true)
    now+=2
end

reset()
local key=roster:Group(a)
check(key~=roster:Group(b) and key==roster:Group(a),"Group identity unstable")
local impostor=peer(a.UserId)
check(not roster:Add(impostor) and not roster:Remove(impostor),"Duplicate identity registered")
check(not roster:Group(impostor) and #roster:Members(impostor)==0,"Unregistered identity had a group")
act(impostor,"invite",b.UserId,false)
act(a,"invite",a.UserId,false)
act(a,"invite",9999,false)
local first=send(a,b)
check(#view(c).incoming==0 and #view(c).outgoing==0,"Unrelated session saw private invite")
local sent=view(a).outgoing[1]
check(sent.id==first and sent.userId==b.UserId and not sent.sender and not sent.player and not sent.secret,"Invitation leaked internal objects")
check(not sent.memberIds,"Recipient members leaked to outgoing view")
view(b).incoming[1].memberIds[1]=999
check(view(b).incoming[1].memberIds[1]==a.UserId,"Mutated invitation changed server state")
sent.id=77
act(c,"accept",first,false)
act(c,"cancel",first,false)
act(a,"accept",first,false)
act(b,"cancel",first,false)
check(not roster:Act(b,"accept",first,now,nil),"Missing combat callback accepted")
for _,locked in {a,b} do
    busy=locked
    act(b,"accept",first,false)
    check(roster:Group(b)~=key and #view(b).incoming==1,"Failed accept changed roster or lost request")
end
busy=nil
act(b,"accept",first,true)
act(b,"accept",first,false)
check(key==roster:Group(a) and key==roster:Group(b),"Leader lost solo session on formation")
local copy=roster:Members(a)
copy[1]=g
local snapshot=view(b)
snapshot.members[1].name="spoof"
check(view(b).members[1].name==a.Name and roster:Members(a)[1]==a,"Public view mutated roster")
check(view(b).leaderId==a.UserId and view(b).max==4,"Wrong leader or cap")
now+=2
act(b,"invite",c.UserId,false)
act(b,"kick",a.UserId,false)
act(a,"kick",g.UserId,false)
local another=send(a,c)
busy=b
act(c,"accept",another,false)
busy=nil
act(c,"accept",another,true)
now+=2
join(a,d)
act(a,"invite",e.UserId,false)
for index,p in {a,b,c,d} do
    check(roster:Members(d)[index]==p,"Join order changed")
    busy=p
    act(a,"kick",c.UserId,false)
    act(b,"leave",nil,false)
    check(#roster:Members(a)==4 and roster:Group(c)==key,"Busy operation mutated party")
    now+=1
end
busy=nil
act(a,"kick",d.UserId,true)
check(roster:Group(d)~=key and #roster:Members(d)==1,"Kicked member retained party")
act(c,"leave",nil,true)
check(roster:Group(c)~=key and roster:Group(c)~=roster:Group(d),"Detached players share a group")
act(a,"leave",nil,true)
check(roster:Group(b)==key and view(b).leaderId==b.UserId and roster:Group(a)~=key,"Leader leave broke succession")
act(b,"leave",nil,false)

reset()
join(a,b)
join(a,c)
key=roster:Group(a)
local stale=send(a,d)
busy=b
check(roster:Remove(a) and not roster:Remove(a),"Disconnect not idempotent")
check(view(c).leaderId==b.UserId and roster:Group(c)==key and #roster:Members(c)==2,"Disconnect reset survivor identity")
check(not roster:Group(a) and #view(d).incoming==0,"Disconnected leader retained references")
act(d,"accept",stale,false)
check(roster:Add(impostor) and roster:Group(impostor)~=key,"Rejoin inherited party")
act(a,"invite",f.UserId,false)
act(impostor,"invite",d.UserId,false)
busy=nil
join(b,e)
check(roster:Group(e)==key,"Promoted leader could not invite")
roster:Remove(c)
roster:Remove(b)
check(view(e).leaderId==e.UserId and roster:Group(e)==key,"Last survivor got a new encounter")

reset()
local canceled=send(a,b)
act(a,"cancel",canceled,true)
act(b,"accept",canceled,false)
act(a,"invite",c.UserId,false)
now+=2
act(a,"invite",b.UserId,false)
local declined=send(a,c)
now+=29
act(c,"decline",declined,true)
act(c,"decline",declined,false)
check(#view(a).outgoing==0,"Decline left stale row")
now+=2
act(a,"invite",c.UserId,false)
now+=30
local expired=send(a,b)
now+=30
act(b,"accept",expired,false)
check(#view(a).outgoing==0 and #view(b).incoming==0,"Expiry not cleaned on both sides")
local fresh=send(a,b)
check(fresh~=expired,"Serial reused")
act(b,"accept",expired,false)
act(b,"invites",false,true)
check(not view(b).invites and #view(a).outgoing==0,"Opt-out kept pending requests")
act(b,"accept",fresh,false)
act(c,"invite",b.UserId,false)
act(b,"invites",true,true)
local blocked=send(c,b)
act(b,"block",c.UserId,true)
act(b,"accept",blocked,false)
check(#view(c).outgoing==0 and #view(c).blocked==0 and view(b).blocked[1]==c.UserId,"Block privacy or cancellation failed")
roster:Remove(c)
local returned=peer(c.UserId)
check(roster:Add(returned),"Rejoin failed")
now+=31
act(returned,"invite",b.UserId,false)
act(b,"unblock",c.UserId,true)
join(returned,b)

reset()
local left=send(a,b)
now+=2
local right=send(a,c)
act(c,"block",b.UserId,true)
act(b,"accept",left,true)
check(#view(c).incoming==0,"Newly incompatible invite survived")
act(c,"accept",right,false)
now+=2
act(a,"invite",c.UserId,false)

-- Simultaneous invitations require a fresh consent decision after each
-- addition. Rotation must neither consume new slots nor extend the timer.
reset()
local firstB=send(a,b)
now+=2
local firstC=send(a,c)
now+=2
local firstD=send(a,d)
act(b,"accept",firstB,true)
local secondC=view(c).incoming[1]
local secondD=view(d).incoming[1]
check(secondC.id~=firstC and secondD.id~=firstD and #view(a).outgoing==2,"Old invite survived party growth")
check(secondC.expiresAt==132 and secondD.expiresAt==134,"Invite refresh prolonged hidden slots")
check(#secondC.memberIds==2 and secondC.memberIds[1]==a.UserId and secondC.memberIds[2]==b.UserId,"New member hidden from invitee")
act(c,"accept",firstC,false)
act(d,"accept",firstD,false)
act(a,"cancel",firstC,false)
act(c,"accept",secondC.id,true)
local thirdD=view(d).incoming[1]
check(thirdD.id~=secondD.id and #thirdD.memberIds==3 and thirdD.memberIds[3]==c.UserId,"Second addition not disclosed")
act(d,"accept",secondD.id,false)
act(b,"leave",nil,true)
local subset=view(d).incoming[1]
check(subset.id==thirdD.id and #subset.memberIds==2 and subset.memberIds[2]==c.UserId,"Removal broke subset invite")
act(d,"accept",subset.id,true)
check(#roster:Members(a)==3 and #view(a).outgoing==0,"Refreshed invitation not usable")

reset()
send(a,b)
now+=29
local later=send(a,c)
now+=1
act(c,"accept",later,true)
check(#view(b).incoming==0 and #view(a).outgoing==0,"Expired invite resurrected by party change")

reset()
local toB=send(a,b)
local toA=send(c,a)
local fromB=send(b,e)
local alsoToB=send(d,b)
act(b,"accept",toB,true)
act(a,"accept",toA,false)
act(e,"accept",fromB,false)
act(b,"accept",alsoToB,false)
check(#view(c).outgoing==0 and #view(d).outgoing==0 and #view(e).incoming==0,"Formation left competing invites")
reset()
for _,sender in {a,b,c,d} do send(sender,e) end
act(f,"invite",e.UserId,false)
check(#view(e).incoming==4,"Unbounded incoming invitations")
roster:Remove(e)
for _,sender in {a,b,c,d} do check(#view(sender).outgoing==0,"Departed recipient leaked") end
reset()
for _,target in {b,c,d} do send(a,target);now+=2 end
act(a,"invite",e.UserId,false)
check(#view(a).outgoing==3,"Oversubscribed party")
reset()
for _,arg in {0/0,math.huge,-math.huge,2.25,"-2",b,{userId=b.UserId},true} do act(a,"invite",arg,false) end
act(a,"invites",1,false)
act(a,"kick",b,false)
act(a,"promote",a.UserId,false)
act(a,string.rep("x",1000),nil,false)
act(a,"invite",b.UserId,false)
send(c,b)
now+=1
send(a,b)
check(not roster:Act(a,"cancel",1,0/0,free),"Invalid time accepted")

-- Repeatable interleaving of ambiguous actions, disconnects and expiries.
-- Verify via public views, including the reverse side of every invitation.
reset()
math.randomseed(78279)
local actions={"invite","invite","invite","accept","decline","cancel","leave","kick","block","unblock","invites","rejoin"}
local joins=0
for step=1,1200 do
    now+=math.random(0,4)
    local actor=players[math.random(#players)]
    local other=players[math.random(#players)]
    local state=view(actor)
    local verb=actions[math.random(#actions)]
    local arg=other.UserId
    if state.incoming[1] and math.random(3)<=2 then verb="accept" end
    if verb=="accept" or verb=="decline" then arg=state.incoming[1] and state.incoming[1].id end
    if verb=="cancel" then arg=state.outgoing[1] and state.outgoing[1].id end
    if verb=="leave" then arg=nil end
    if verb=="invites" then arg=not state.invites end
    if verb=="rejoin" then
        roster:Remove(actor)
        roster:Add(actor)
    elseif roster:Act(actor,verb,arg,now,free) and verb=="accept" then
        joins+=1
    end
    local active,seen,pending={}, {}, {}
    for _,p in players do
        local key=roster:Group(p)
        local members=roster:Members(p)
        local snapshot=view(p)
        assert(key and #members>=1 and #members<=4 and table.find(members,p),"Missing player or overflow")
        assert(#snapshot.members==#members and snapshot.leaderId==members[1].UserId,"Inconsistent leader")
        if not active[key] then
            active[key]=members
            for _,member in members do
                assert(not seen[member] and roster:Group(member)==key,"Member in multiple groups")
                seen[member]=true
            end
        end
        for i,member in members do assert(active[key][i]==member and snapshot.members[i].userId==member.UserId,"Order mismatch") end
        assert(#snapshot.incoming<=4 and #snapshot.outgoing+#members<=4,"Invite limits exceeded")
        assert(#snapshot.incoming==0 or (snapshot.invites and #members==1),"Unsolicited invite")
        assert(#snapshot.outgoing==0 or members[1]==p,"Follower sent invite")
        for _,invite in snapshot.incoming do pending[invite.id]=(pending[invite.id] or 0)+1 end
        for _,invite in snapshot.outgoing do pending[invite.id]=(pending[invite.id] or 0)-1 end
    end
    for _,difference in pending do assert(difference==0,"One-sided invite") end
end
check(joins>=10,"Mixed sequence did not form enough parties")
print("PASS",n,"offline party membership, consent, session identity and abuse checks")
