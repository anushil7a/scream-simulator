-- Deterministic server/controller tests. Synthetic players and clock, no transport.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local layout=require("../../prototypes/resonance-arena/Layout")
local combat=require("../../src/ReplicatedStorage/Shared/VoiceCombat")
local V,CF=rb.Vector3.new,rb.CFrame.new
local cfg={ResonanceLayout=layout,WalkSpeed=16,SprintDuration=8,HealQuietSeconds=12,
 HealthForLevel=function(l) return combat.Stats(l,1).health end,
 GetSound=function() return {level=1} end,
 Gear={Multiplier=function(data)return data.amp end}}
local function compile(code,env)
 env.Vector3,env.CFrame=rb.Vector3,rb.CFrame
 return luau.load(code,{environment=env})()
end
local service=compile(fs.readFile("src/ServerScriptService/HallDuels.luau"),{})
local source=fs.readFile("src/ServerScriptService/Bootstrap.server.luau")
local function extract(name,env)
 local body=assert(source:match("local function "..name.."%(.-\nend"),name)
 return compile(body.."\nreturn "..name,env)
end
local sessions={}
local now=50
local spawn=CF(0,3,layout.HallEntry.z)
local function parts(p)
 if p.h.Health>0 then return p.Character,p.r,p.h end
end
local context=extract("sustainedContext",{Config=cfg,parts=parts,canCapture=function()return true end,
 attackOrigin=function(_,r)return r.Position end})
local mode=extract("sameCombatMode",{})
local duel=service.new({sessions=sessions,config=cfg,parts=parts,spawn=spawn,
 reset=function(_,s) s.lastDodge=nil end,protect=function(p)p.protected=true end,
 eligible=function(s)return s.micReady end,cancel=function(_,s)s.sustained.protocol.active=nil end,
 state=function(p,msg)p.message=msg end,clock=function()return now end})
local function create(name,level)
 local p={DisplayName=name,Character={},h={},r={Position=spawn.Position,Parent=true},DoubleSpeedPass=level>1}
 p.h.MaxHealth=cfg.HealthForLevel(level)
 p.h.Health=p.h.MaxHealth-7
 function p:SetAttribute(k,v)self[k]=v end
 function p:GetAttribute(k)return self[k] end
 function p.Character:FindFirstChild() end
 function p.Character:PivotTo(cf)p.r.Position=cf.Position end
 local s={data={level=level,amp=level>1 and 1.32 or 1,xp=25,coins=31},micReady=true,character=p.Character,
  voice={},sustained={protocol={nextStart=0}},dodgingUntil=0,sprintCharge=2,sprintLockedUntil=0,sprintRegenAt=0}
 sessions[p]=s
 return p,s
end
local function tick(seconds)
 now+=seconds
 duel:Step(now)
end
local function request(p,cmd,t)
 duel:Request(p,cmd,t,now)
end
local a,sa=create("Solo",1)
local b,sb=create("Veteran",100)
local outside,sc=create("Spectator",50)
assert(mode(sa,sb))
for _,key in {"testBeam","testBaseline","flight","portalTransfer","grouped","jumpPending","pveOnly","echoBoard"} do
 sa[key]=true
 request(a,"join")
 assert(not sa.hallCard,key)
 sa[key]=nil;tick(.3)
end
sa.micReady=false
assert(duel:Requirement(a,now)=="Mic and voice access needed")
request(a,"join");assert(not sa.hallCard);tick(.3)
sa.micReady=true
a.r.Position=V(0,-2,layout.HallEntry.z)
request(a,"join");assert(not sa.hallCard);tick(.3)
a.r.Position=V(0,3,layout.Rally.z)
assert(duel:Requirement(a,now)=="Return to cyan spawn")
sa.lastTravelCombatAt=now
assert(duel:Requirement(a,now)=="Wait for combat to clear")
sa.lastTravelCombatAt=nil
request(a,"join");assert(not sa.hallCard);tick(.3)
a.r.Position=spawn.Position
assert(not duel:Requirement(a,now))
request(a,"join");assert(sa.hallCard.phase=="queue");tick(layout.Duel.search)
assert(not sa.hallCard)
local function pair()
 tick(.4)
 request(a,"join");request(b,"join")
 assert(sa.hallCard.phase=="offer" and sa.hallCard.opponent==b.DisplayName)
 tick(.3)
 return sa.hallCard.token
end
local function ready(key)
 request(a,"ready",key)
 assert(sa.hallCard.ready and not sb.hallCard.ready and not sa.hallDuel)
 request(b,"ready",key)
 assert(sa.hallDuel==sb.hallDuel and sa.hallCard.phase=="countdown")
 assert(a.r.Anchored and b.r.Anchored and a.h.Health==b.h.Health and a.h.Health==cfg.HealthForLevel(30))
 assert(not mode(sa,sb) and not mode(sa,sc) and not context(a,sa,now))
 return sa.hallDuel
end
local key=pair()
request(a,"ready",key-1);request(b,"ready",key+1);request(outside,"ready",key)
assert(not sa.hallCard.ready and not sb.hallCard.ready)
tick(layout.Duel.confirm);assert(not sa.hallCard and not sb.hallCard)
key=pair()
request(a,"leave",key)
assert(not sa.hallCard and not sb.hallCard)
key=pair()
local m=ready(key)
local x=a.r.Position.X
request(b,"leave",key)
assert(sb.hallDuel==m,"old offer leaked")
tick(layout.Duel.countdown)
assert(not a.r.Anchored and not b.r.Anchored and mode(sa,sb) and not mode(sa,sc) and not mode(sc,sb))
local function verifyContact()
 local left,right=context(a,sa,now),context(b,sb,now)
 assert(left.level==30 and right.level==30 and left.gearMultiplier==1 and right.gearMultiplier==1)
 local l,r=combat.Stats(left.level,.5,false,false,left.gearMultiplier),combat.Stats(right.level,.5,false,false,right.gearMultiplier)
 assert(l.power==r.power and l.width==r.width and l.maxDps==r.maxDps and l.range==r.range)
 assert((a.r.Position-b.r.Position).Magnitude<l.range)
end
verifyContact()
m:Point(outside);assert(m.phase=="live")
m:Point(a);m:Point(b);tick(.1)
assert(sa.hallCard.score==1 and sa.hallCard.other==0 and a.r.Position.X~=x)
tick(layout.Duel.countdown)
verifyContact()
a.h.Health-=2
tick(layout.Duel.duration)
assert(m.round==3 and sa.hallCard.score==1 and sa.hallCard.other==1)
tick(layout.Duel.countdown)
assert(a.r.Position.X==x)
m:Point(b)
sa.lastTravelCombatAt=now
sb.sustained.protocol.nextStart=now+5
tick(.1)
local function restored()
 for p,s in {[a]=sa,[b]=sb} do
  assert(not s.hallDuel and not p.r.Anchored and s.sprintCharge==2)
  assert(p.h.MaxHealth==cfg.HealthForLevel(s.data.level) and p.h.Health==p.h.MaxHealth-7)
  assert(s.data.xp==25 and s.data.coins==31 and p.protected and p.r.Position==spawn.Position)
 end
 assert(mode(sa,sb) and b.DoubleSpeedPass and context(b,sb,now).gearMultiplier==1.32)
end
restored()
assert(sb.hallCard.phase=="result" and sb.hallCard.score==2 and sb.hallCard.other==1)
local rematch=sa.hallCard.token
assert(not duel:Requirement(a,now) and not duel:Requirement(b,now))
sa.baseDodgeReady,sa.extraDodgeReady,sa.nextDodge=now+2,now+3,now+2
a.DodgeReady,a.ExtraDodgeReady=now+2,now+3
m=ready(rematch)
assert(m.score[a]==0 and m.score[b]==0 and m.round==1)
request(a,"leave",m.token);restored()
assert(sa.baseDodgeReady==now+2 and sa.extraDodgeReady==now+3 and sa.nextDodge==now+2)
assert(a.DodgeReady==now+2 and a.ExtraDodgeReady==now+3 and not a.DuelRing and not b.DuelRing and not a.DuelCentre)
tick(11)
m=ready(pair())
tick(layout.Duel.countdown)
a.r.Position=V(0,3,layout.Rally.z)
assert(not context(a,sa,now))
tick(.1);restored()
m=ready(pair());duel:Remove(a,now);restored()
m=ready(pair())
tick(layout.Duel.countdown)
a.h.Health-=12;b.h.Health-=12
tick(layout.Duel.duration)
assert(m.round==2 and m.score[a]==0 and m.score[b]==0,"tied active round ended series")
duel:Remove(b,now);restored()
m=ready(pair())
tick(layout.Duel.countdown+1)
tick(layout.Duel.duration)
assert(sa.hallCard.phase=="result" and sa.hallCard.score==0)
tick(layout.Duel.rematch)
assert(not sa.hallCard and not sb.hallCard)
m=ready(pair())
a.h.Health=0
tick(.1)
assert(not a.r.Anchored and not b.r.Anchored and not sb.hallDuel and not sa.hallDuel and b.h.MaxHealth==cfg.HealthForLevel(100))
print("PASS Hall duels: L1 vs L100, queue, bilateral consent, stale actions, shield, side swap, timeout, rematch, ring, leave, disconnect, death and restoration")

-- Execute the actual Hall illustration with Roblox datatypes. Font metrics
-- and physical control focus remain native Studio checks.
local client=fs.readFile("src/StarterPlayer/StarterPlayerScripts/Client.client.luau"):gsub("\r","")
local begin=assert(client:find("function academy.hallDuelHeader(",1,true))
local finish=assert(client:find("\nfunction academy.hallDuelCard(",begin,true))
local panel
local ui=table.clone(rb)
ui.academy={}
ui.white=rb.Color3.new(1,1,1)
ui.card=function(height)
 panel=rb.Instance.new("Frame")
 panel.Size=rb.UDim2.fromOffset(0,height)
 return panel
end
ui.label=function(parent,text,size,pos,font,color)
 local t=rb.Instance.new("TextLabel")
 t.Text=text;t.Size=size;t.Position=pos;t.TextSize=font;t.TextColor3=color
 t.Parent=parent
 return t
end
compile(client:sub(begin,finish),ui)
for _,case in {false,{phase="queue"},{phase="offer",opponent="Another player",ready=false},
 {phase="live",active=true,round=2,score=1,other=0,opponent="Rival"},
 {phase="result",score=1,other=2,opponent="Victor"}} do
 for _,size in {{792,606},{318,536},{300,572},{502,475},{597,236}} do
  local w,room=size[1],size[2]
  panel=nil
  local duel=case or nil
  ui.academy.hallDuelHeader(duel,30,w,room)
  if room==236 then assert(not panel,"Short controls displaced");continue end
  assert(panel and panel.LayoutOrder<0,"Artwork missing above controls")
  local h=panel.Size.Y.Offset
  assert(h>=116 and h+(duel and 306 or 174)<=room)
  local won,open,blue,amber=0,0,0,0
  for _,v in panel:GetChildren() do
   if not v:IsA("GuiObject") then continue end
   assert(not v.Interactable and not v.Active and not v.Selectable)
   local x,y=v.Position.X.Offset,v.Position.Y.Offset
   local dx,dy=v.Size.X.Offset/2,v.Size.Y.Offset/2
   local angle=math.rad(v.Rotation)
   local c,s=math.abs(math.cos(angle)),math.abs(math.sin(angle))
   local rx,ry=dx*c+dy*s,dx*s+dy*c
   assert(x>=rx and x+rx<=w and y>=ry and y+ry<=h,"Clipped "..v.Name)
   if v.Name=="RoundWon" then won+=1
   elseif v.Name=="RoundOpen" then open+=1
   elseif v.Name=="Core" then
    if x<w/2 then blue+=1 else amber+=1 end
   end
  end
  assert(blue==1 and amber==1 and won+open==6)
  assert(won==(duel and duel.score or 0)+(duel and duel.other or 0))
  assert(panel.Clash.Text=="VS" and panel.Challenger.Text==(duel and duel.opponent or "RIVAL"))
  if duel and duel.phase=="result" then assert(panel.DuelStatus.Text=="DEFEAT") end
  local beat=ui.academy.duelBeat
  beat(1,false)
  local first=panel.Surge.Position
  beat(1.5,false)
  assert(panel.Surge.Position~=first,"Faceoff stuck")
  beat(2,true)
  first=panel.Surge.Position
  beat(8,true)
  assert(panel.Surge.Position==first,"Reduced motion ignored")
  panel:Destroy()
 end
end
print("PASS Hall illustration at five sizes and five session states, score pips, angular bounds, animation and reduced motion")
