-- Pure replicated-attribute event gate; no local damage inference or late replay.
local Events={}
local function serial(v)return type(v)=='number' and v%1==0 and v>=0 and v<=1e9 and v or 0 end
function Events.new(play,cancel)
 local events={seen={}}
 function events:Step(source,id,number,deadline,impactNumber,impactAt,state,now,position,eligible,rhythm)
  local current,impact=serial(number),serial(impactNumber)
  local entry=self.seen[id]
  if state=="Defeated" then
   if entry and not entry.silent then cancel(id,true) end
   if not entry or entry.source~=source then entry={source=source};self.seen[id]=entry end
   entry.serial=current;entry.impact=impact;entry.impactTime=type(impactAt)=="number" and impactAt or 0
   entry.tell=true;entry.silent=true;entry.rhythm=nil;entry.pendingImpact=nil
   return
  end
  if entry then entry.silent=nil end
  if not eligible and entry and not entry.outside then cancel(id,true) end
  if entry then entry.outside=not eligible end
  if not entry or entry.source~=source then
   if entry then cancel(id,true) end
   self.seen[id]={source=source,serial=current,impact=impact,impactTime=type(impactAt)=='number' and impactAt or 0,tell=true}
   return -- joining/streaming in never replays historical attacks
  end
  if current>entry.serial then
   if entry.rhythm then cancel(id) end
   entry.rhythm=nil
   entry.serial=current;entry.tell=false;entry.pendingAt=now;entry.expectedAt=nil
  end
  -- The impact serial can arrive before the phase or impact timestamp.
  local confirmed=impact>0 and impact==entry.serial
  if not entry.tell then
   if confirmed then entry.tell=true
   elseif state=='Windup' and type(deadline)=='number' and deadline>now and deadline-now<=4 then
    entry.tell=true;entry.expectedAt=deadline
    if eligible and rhythm then
     entry.rhythm=rhythm;entry.nextBeat=1
    elseif eligible then play(id,'tell',current,position,now) end
   else
    if now-(entry.pendingAt or now)>.3 then entry.tell=true end
   end
  end
  -- Never queue late taps. A canceled, muted or streamed-out windup cannot
  -- resume mid-pattern, and no tap can be mistaken for a confirmed impact.
  if entry.rhythm then
   if not eligible or confirmed or state~='Windup' or current~=entry.serial
    or deadline~=entry.expectedAt or deadline<=now or rhythm~=entry.rhythm then
    entry.rhythm=nil;cancel(id)
   else
    local remaining=deadline-now
    while entry.nextBeat<=#rhythm and remaining<=rhythm[entry.nextBeat]+.000001 do
     if rhythm[entry.nextBeat]-remaining<=.10 then
      play(id,'tell',current,position,now,rhythm,entry.nextBeat)
     end
     entry.nextBeat+=1
    end
   end
  end
  if impact>entry.impact then
   if entry.pendingImpact~=impact then
    entry.pendingImpact=impact;entry.impactSeenAt=now;entry.suppressedImpact=false
   end
   if not eligible then entry.suppressedImpact=true end
   -- Impact serial/time may replicate separately; a brief retry never extends cue freshness.
   local fresh=type(impactAt)=='number' and impactAt>entry.impactTime and now>=impactAt and now-impactAt<=.25
    and (not entry.expectedAt or impactAt>=entry.expectedAt-.25)
   -- An impact may arrive before its matching attack number. Keep that cue
   -- pending while eligible, without reviving a cue first observed suppressed.
   if fresh and (impact<=entry.serial or entry.suppressedImpact) then
    entry.impact=impact;entry.impactTime=impactAt
    if eligible and not entry.suppressedImpact and impact==entry.serial then cancel(id);play(id,'impact',impact,position,now) end
   elseif now-(entry.impactSeenAt or now)>.3 then entry.impact=impact end
  end
  if not eligible or ((confirmed or state~='Windup') and entry.impact~=entry.serial) then cancel(id) end
 end
 function events:RemoveAbsent(present)
  for id in pairs(self.seen) do if not present[id] then cancel(id,true);self.seen[id]=nil end end
 end
 function events:Clear()for id in pairs(self.seen)do cancel(id,true)end;table.clear(self.seen)end
 return events
end
return Events
