-- Private, server-only challenge book. Counters attach to a credit entry,
-- so replacing a fight, participant or session naturally retires a setup.
local Mastery={}
local challenges={
 metronome={"Offbeat","Sidestep the marked Pendulum sweep."},
 aurelia={"Needle Threader","Step into a gap between Anthem lanes."},
 golem={"Fault Runner","Bait a Woofer slam, then leave its circle."},
 typhon={"Thunder Reply","Dodge a marked drum attack during its tell."},
 ignis={"Cold Feet","Walk out of Organ flames without dodging."},
 leviathan={"Calm Waters","Move into the gap between Twin sirens."},
 conductor={"Last Word","Evade a marked bell, baton or Eclipse chord."},
}
local function week(at)
 -- 1970-01-05 00:00 UTC is the first Monday of the Unix epoch.
 return math.floor((at-345600)/604800)
end
local function lineup(catalog,index)
 local selected={}
 for i=0,2 do selected[catalog[(index+i*2)%#catalog+1].id]=true end
 return selected
end
function Mastery.View(data,catalog,at)
 local book=data.bossMastery or {}
 local w=week(at)
 local trio=lineup(catalog,w)
 local page={endsAt=(w+1)*604800+345600,completed=0,earned=0,crowns=book.crowns or 0,slots={}}
 for _,spec in ipairs(catalog) do
  local id=spec.id
  local info=challenges[id]
  if info then
   local earned=book.medals and book.medals[id]==true
   local done=trio[id] and book.week==w and book.weekly and book.weekly[id]==true
   if done then page.completed+=1 end
   if earned then page.earned+=1 end
   page.slots[id]={title=info[1],hint=info[2],earned=earned,weekly=trio[id],done=done}
  end
 end
 return page
end

local function qualified(id,strike,position,dodged)
 local style=strike.style
 if id=="metronome" then return style=="PendulumSweep" end
 if id=="golem" then return style=="WooferSlam" end
 if id=="typhon" then return dodged and (style=="TremorCross" or style=="DrumRoll") end
 if id=="ignis" then return style=="OrganFlames" and not dodged end
 if id=="conductor" then return style=="BellCascade" or style=="BatonSweep" or style=="EclipseChord" end
 -- Require the interior channel, not merely running outside the pattern.
 local lane=strike.shapes[1]
 local across=math.abs(math.cos(lane.angle)*(position.X-strike.x)-math.sin(lane.angle)*(position.Z-strike.z))
 local along=math.abs(math.sin(lane.angle)*(position.X-strike.x)+math.cos(lane.angle)*(position.Z-strike.z))
 if along>lane.length/2 then return false end
 if id=="aurelia" then return style=="AnthemLanes" and across>1.75 and across<6.25 end
 return id=="leviathan" and style=="TwinSirens" and across<4
end

function Mastery.Evade(s,p,b,strike,now,position,inside)
 local credit=b.credit[p.UserId]
 if not credit or not s or not s.data or s.testBaseline or s.testBeam or s.flight
  or not p.Character or credit.identity~=s.rewardIdentity or s.data.level<b.spec.level then return false end
 local dodged=(s.lastDodge or -math.huge)>=strike.at-b.spec.windup
 if inside and (not dodged or (s.dodgingUntil or 0)<=now or b.spec.id~="typhon" and b.spec.id~="conductor") then return false end
 if not qualified(b.spec.id,strike,position,dodged) then return false end
 credit.counter={character=p.Character,cast=(s.acceptedCasts or 0)+1,untilAt=now+15}
 return true
end

function Mastery.Hit(s,p,spec,credit,now,catalog,at)
 local mark=credit and credit.counter
 if not mark or not s or not s.data or s.testBaseline or s.testBeam or s.flight
  or mark.character~=p.Character or s.rewardIdentity~=credit.identity or credit.damage<spec.health*.05
  or s.data.level<spec.level or mark.cast~=s.acceptedCasts or now>mark.untilAt then return end
 credit.counter=nil
 local w=week(at)
 local id=spec.id
 local book=s.data.bossMastery or {medals={},crowns=0}
 s.data.bossMastery=book
 local changed=not book.medals[id]
 book.medals[id]=true
 -- Never roll the journal back on an older clock or pay for a repeat.
 if not book.week or w>book.week then book.week=w;book.weekly={} end
 local crown=false
 if w==book.week and lineup(catalog,w)[id] and not book.weekly[id] then
  book.weekly[id]=true
  changed=true
  if Mastery.View(s.data,catalog,at).completed==3 then
   book.crowns=math.min(100000,book.crowns+1)
   crown=true
  end
 end
 if changed then return crown and "Weekly crown" or challenges[id][1] end
end
return Mastery
