-- Real service, rules and records. Synthetic remote, clocks and avatars.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local V=require("@lune/roblox").Vector3.new
local Rules=require("../../src/ReplicatedStorage/Shared/ArcadeRules")
local Records=require("../../src/ServerScriptService/PlayerRecords")
local Hall=require("../../prototypes/resonance-arena/Layout")
local now,clock,seed=1700000000,1,100
local Service=luau.load(fs.readFile("src/ServerScriptService/ArcadeService.luau"),{environment={
 os={clock=function()return clock end},
 workspace={GetServerTimeNow=function()return now end},
 Random={new=function()return {NextInteger=function()seed+=1;return seed end} end},
}})()
local remote={OnServerEvent={}}
local request
function remote.OnServerEvent:Connect(fn)
 request=fn
 return {Disconnect=function()request=nil end}
end
function remote:FireClient(p,kind,packet)
 if packet.reason then assert(utf8.len(packet.reason)<=40) end
 table.insert(p.events,{kind,packet})
end
local sessions,config={},{}
config.InArena=function(pos)
 if config.ResonanceLayout then return not Hall.IsSafeApron(pos) end
 return pos.X>=-420 and pos.X<=-240 and pos.Z>=30 and pos.Z<=210
end
local service=Service.new(remote,Rules,sessions,config,function(p)return p.Character,p.root,p.h end)
local function player(ping)
 local p={Parent=true,Character={},root={Position=config.ResonanceLayout and V(0,4,Hall.HallEntry.z) or V(-300,36,-260)},
  h={Health=80,WalkSpeed=16},events={},ping=ping}
 function p:GetNetworkPing()return self.ping end
 local s={character=p.Character,voice={},sustained={protocol={}},lastTravelCombatAt=0,data={coins=70,xp=25}}
 sessions[p]=s
 s.records=Records.new(s)
 s.calls=0
 function s.records:Score(mode,value)
  assert(not s.testBaseline and value>=0 and value%1==0)
  s.calls+=1
  return Records.Score(self,mode,value)
 end
 return p,s
end
local function event(p,kind)
 local pair=p.events[#p.events]
 assert(pair and pair[1]==kind,"Expected "..kind..", got "..tostring(pair and pair[1]))
 return pair[2]
end
local function step(t)
 assert(t>=now)
 clock+=t-now;now=t
 service:Step(now)
end
local nonce=0
local function begin(p,mode)
 nonce+=1
 local previous=#p.events
 request(p,"Start",mode,nonce)
 local run=event(p,"Start")
 assert(#p.events==previous+1 and run.mode==mode and run.nonce==nonce and run.go==now+2.8)
 return run,Rules.Build(run.mode,run.seed)
end
for _,mode in {"precision","tempo","chain"} do
 config.ResonanceLayout=mode~="precision" and Hall or nil
 local p,s=player(.12)
 local run,chart=begin(p,mode)
 assert(not run.practice and run.best==0)
 local origin=p.root.Position
 local group,offset=nil,0
 for i,note in chart.notes do
  if group~=note.group then group,offset=note.group,0 end
  step(run.go+note.at+.06+offset)
  request(p,"Press",run.id,note.lane)
  local packet=event(p,i==#chart.notes and "Finish" or "Progress")
  assert(packet.id==run.id and packet.index==i+1 and packet.judged==i and packet.verdict=="perfect")
  assert(packet.score==i*100 and packet.streak==i and packet.bestStreak==i and packet.hits==i and packet.perfect==i)
  request(p,"Press",run.id,note.lane)
  assert(#p.events==i+1,"Duplicate press advanced a note")
  offset+=.14
 end
 local result=event(p,"Finish")
 assert(result.best==chart.maxScore and result.newBest and not result.practice and s.calls==1)
 assert(s.data.records[mode]==chart.maxScore and s.data.xp==25 and s.data.coins==70)
 assert(p.h.WalkSpeed==16 and p.h.Health==80 and p.root.Position==origin)
 step(now+1)
 local retry,newChart=begin(p,mode)
 assert(retry.id~=run.id and retry.seed~=run.seed and retry.best==chart.maxScore)
 request(p,"Quit",run.id)
 request(p,"Press",run.id,1)
 step(retry.go+newChart.notes[1].close+.1)
 local miss=event(p,"Progress")
 assert(miss.verdict=="miss" and miss.index>1 and miss.streak==0)
 step(retry.go+newChart.duration+1)
 local idle=event(p,"Finish")
 assert(idle.score==0 and idle.best==chart.maxScore and not idle.newBest and s.calls==2)
 step(now+5)
 assert(s.calls==2)
 service:Remove(p)
end
config.ResonanceLayout=nil
do
 local p,s=player(100)
 local q=player()
 for _,bad in {0,-1,math.huge,0/0,1.5,2^53,{},true,"1"} do request(p,"Start","tempo",bad) end
 step(now+1)
 request(p,"Start",{},1)
 request(p,"Start","TEMPO",1)
 request(p,"Start","tempo",1,1)
 request(p,"Finish","tempo",999999)
 assert(#p.events==0)
 local run,chart=begin(p,"tempo")
 request(p,"Start",run.mode,run.nonce)
 request(p,"Press",run.id,chart.notes[1].lane)
 request(q,"Press",run.id,1)
 request(q,"Quit",run.id)
 assert(#p.events==1 and #q.events==0)
 local first=chart.notes[1]
 step(run.go+first.at+.1)
 for _,bad in {0,-1,math.huge,0/0,1.5,5,{},true,"1"} do request(p,"Press",run.id,bad) end
 request(p,"Press",run.id,first.lane,0)
 assert(#p.events==1)
 step(now+.2)
 request(p,"Press",run.id,first.lane)
 assert(event(p,"Progress").verdict=="good","Round trip cap or score boundary failed")
 local second=chart.notes[2]
 step(run.go+second.at+.1)
 request(p,"Press",run.id,second.lane%4+1)
 local wrong=event(p,"Progress")
 assert(wrong.verdict=="miss" and wrong.judged==2 and wrong.streak==0 and wrong.score==65)
 step(run.go+chart.duration+.15)
 assert(event(p,"Finish").best==65 and s.calls==1)
end
-- Deny at start and interrupt before either a press or automatic expiry can score.
for _,block in {
 function(p)p.root.Position=V(-330,4,120) end,
 function(p)p.h.Health=0 end,
 function(_,s)s.flight={} end,
 function(_,s)s.hallDuel={} end,
 function(_,s)s.hallCard={phase="queue"} end,
 function(_,s)s.dashRun={} end,
 function(_,s)s.raceStart=clock end,
 function(_,s)s.testBeam={} end,
 function(_,s)s.echoBoard={} end,
 function(_,s)s.portalTransfer=true end,
 function(_,s)s.sustained.protocol.active={} end,
 function(_,s)s.voice.capture={} end,
 function(_,s)s.knockedUntil=clock+3 end,
 function(_,s)s.lastTravelCombatAt=clock end,
} do
 local p,s=player()
 block(p,s)
 request(p,"Start","chain",1)
 assert(event(p,"Denied").nonce==1)
 for _,byPress in {false,true} do
  p,s=player()
  local run,chart=begin(p,"tempo")
  step(run.go+chart.notes[1].at)
  request(p,"Press",run.id,chart.notes[1].lane)
  assert(event(p,"Progress").score==100)
  now=run.go+chart.duration+1
  block(p,s)
  if byPress then request(p,"Press",run.id,1) else service:Step(now) end
  assert(event(p,"Stop").id==run.id and s.calls==0)
 end
end
for _,replace in {
 function(p,s)p.Character={};s.character=p.Character end,
 function(p)p.h=table.clone(p.h) end,
 function(p)p.root=table.clone(p.root) end,
 function(p)p.h.Health-=1 end,
 function(_,s)s.testBaseline={} end,
 function(p,s)sessions[p]=table.clone(s) end,
} do
 local p,s=player()
 local run=begin(p,"tempo")
 replace(p,s)
 step(run.go+40)
 assert(event(p,"Stop").id==run.id and s.calls==0)
end
do
 local p,s=player(0/0)
 s.testBaseline={records={precision=80}}
 local run,chart=begin(p,"precision")
 assert(run.practice and run.best==80)
 step(run.go+chart.notes[1].at+.1)
 request(p,"Press",run.id,chart.notes[1].lane)
 step(run.go+chart.duration+1)
 local result=event(p,"Finish")
 assert(result.practice and result.score==100 and not result.newBest and result.best==80 and s.calls==0)
 assert(not s.data.records and s.records.revision==0)
end
do
 local p,s=player()
 local run=begin(p,"tempo")
 for i=1,500 do request(p,"Start","chain",i+nonce) end
 assert(#p.events<=10 and seed==run.seed)
 request(p,"Quit",run.id)
 assert(event(p,"Stop").id==run.id)
 step(now+1)
 local q,t=player()
 local fresh=begin(q,"tempo")
 service:Remove(q)
 step(fresh.go+60)
 assert(#q.events==1 and s.calls==0 and t.calls==0)
 begin(p,"tempo")
 service:Destroy();service:Destroy()
 step(now+60)
 assert(not request and s.calls==0)
end
print("PASS simulated arcade server: three modes, records, latency bounds, expiry, sandbox, interruptions, identity, spam and cleanup")
