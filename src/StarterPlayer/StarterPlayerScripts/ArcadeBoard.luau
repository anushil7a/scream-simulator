-- The chart clock drives cues; only the server changes scores and verdicts.
local Board={}
Board.__index=Board
local rgb=Color3.fromRGB
local ink,panel,white,gold,ice=rgb(8,17,37),rgb(21,37,65),rgb(246,251,255),rgb(255,211,99),rgb(126,235,255)
local colors={rgb(64,220,255),rgb(186,148,255),rgb(255,202,83),rgb(255,126,153)}
local arrows={"←","↑","↓","→"}
local figures={"1","2","3","4"}
local calls={perfect="PERFECT",good="GOOD",miss="MISS"}
local paint={perfect=gold,good=ice,miss=rgb(255,145,148)}
local offset=UDim2.fromOffset
local full=UDim2.fromScale(1,1)

local function box(parent,name,color,z,radius,class)
 local f=Instance.new(class or "Frame")
 f.Name=name
 f.BorderSizePixel=0
 f.BackgroundColor3=color
 f.Size=full
 f.ZIndex=z
 f.Selectable=false
 if radius then
  local c=Instance.new("UICorner")
  c.CornerRadius=radius==1 and UDim.new(.5,0) or UDim.new(0,radius)
  c.Parent=f
 end
 f.Parent=parent
 return f
end

local function text(parent,name,color,maxSize,z)
 local label=box(parent,name,ink,z or 3,nil,"TextLabel")
 label.BackgroundTransparency=1
 label.Text=""
 label.TextColor3=color
 label.Font=Enum.Font.GothamBold
 label.TextScaled=true
 label.TextWrapped=false
 local fit=Instance.new("UITextSizeConstraint")
 fit.MaxTextSize=maxSize
 fit.MinTextSize=10
 fit.Parent=label
 return label
end

local function shade(f,top,bottom)
 local g=Instance.new("UIGradient")
 g.Color=ColorSequence.new(top,bottom)
 g.Rotation=90
 g.Parent=f
end

local function place(f,x,y,w,h)
 f.Position=offset(x,y)
 f.Size=offset(w,h)
end

local function lane(self,i,tap)
 local root=self.root
 local color=colors[i]
 local channel=box(root,"Lane"..i,white,1,6)
 shade(channel,ink,panel:Lerp(color,.12))
 local glow=box(channel,"Signal",white,2,6)
 shade(glow,panel,color)
 glow.Visible=false
 local stem=box(channel,"Spine",color,2)
 stem.BackgroundTransparency=.82
 local chevrons={}
 for j=1,4 do
  local slash=box(glow,"Pointer"..j,ink,3,2)
  slash.Rotation=j%2==1 and 29 or -29
  chevrons[j]=slash
 end

 local pad=box(root,"ArcadePad"..i,color:Lerp(ink,.75),4,8,"TextButton")
 pad.Text=""
 pad.Active=true
 pad.AutoButtonColor=false
 local rim=Instance.new("UIStroke")
 rim.Color=color
 rim.Thickness=2
 rim.Parent=pad
 local lit=box(pad,"Lit",color,1,8)
 lit.Visible=false
 local bevel=box(pad,"Lip",color,2,3)
 local cone=box(pad,"Cone",ink,2,1)
 local ring=box(cone,"Rim",color,2,1)
 local cap=box(ring,"Cap",white,2,1)
 shade(cap,panel,ink)
 local binding=text(pad,"Binding",white,44,3)
 binding.Text=figures[i]
 local fins={}
 for j=1,6 do
  local f=box(pad,"Meter"..j,color,2,2)
  f.Rotation=j<=3 and -16 or 16
  fins[j]=f
 end
 local verdict=text(root,"Verdict"..i,white,20,6)
 verdict.BackgroundTransparency=.05
 verdict.Visible=false
 local connection=pad.InputBegan:Connect(function(event)
  local kind=event.UserInputType
  if not self.dead and (kind==Enum.UserInputType.Touch or kind==Enum.UserInputType.MouseButton1) then
   tap(i)
  end
 end)
 return {pad=pad,lit=lit,glow=glow,rim=rim,channel=channel,cone=cone,ring=ring,cap=cap,bevel=bevel,
  binding=binding,fins=fins,chevrons=chevrons,verdict=verdict,connection=connection,stem=stem,
  pressUntil=0,judgeUntil=0}
end

local function layout(self)
 local size=self.host.AbsoluteSize
 local scale=self.host:GetAttribute("MenuScale") or 1
 local w,h=math.floor(size.X/scale),math.floor(size.Y/scale)
 if w==self.w and h==self.h then return end
 self.w,self.h=w,h
 if w<220 or h<80 then return end
 local micro=h<140
 local margin=math.clamp(math.floor(w*.018),6,16)
 local gap=math.clamp(math.floor(w*.016),8,14)
 local header=h<100 and 17 or math.clamp(math.floor(h*.09),23,48)
 local prompt=micro and 0 or math.clamp(math.floor(h*.09),22,46)
 local band=h<220 and 3 or 5
 local top=header+prompt+band+4
 local padH=math.clamp(math.floor(h*.31),44,164)
 local padY=h-padH-(micro and 3 or 6)
 local trackH=padY-top-3
 self.micro=micro
 self.phase=nil
 if micro then
  place(self.score,4,1,math.floor(w*.2),header-3)
  place(self.streak,math.floor(w*.21),1,math.floor(w*.19),header-3)
  place(self.prompt,math.floor(w*.41),1,math.floor(w*.44),header-3)
 else
  place(self.score,margin,2,math.floor(w*.36),header-4)
  place(self.streak,math.floor(w*.38),2,math.floor(w*.34),header-4)
  place(self.prompt,margin,header+band+2,w-2*margin,prompt-1)
 end
 place(self.time,math.floor(w*.85),2,math.floor(w*.15)-margin,header-4)
 place(self.progress,margin,header,w-2*margin,band)
 local laneW=math.floor((w-2*margin-3*gap)/4)
 local origin=math.floor((w-4*laneW-3*gap)/2)
 local diameter=math.floor(math.min(laneW*.81,padH*.81))
 local cx=math.floor(laneW/2)
 self.top=top
 self.noteH=math.clamp(math.floor(trackH*.14),6,32)
 self.travel=math.floor((trackH-self.noteH)*.82)
 self.noteW=math.floor(laneW*.8)
 -- In split view there may be only 6 px above a 44 px tap target.
 -- Sweep across each lane instead, keeping a visible approach to the beat.
 self.horizontal=trackH<36
 if self.horizontal then
  self.noteW=math.clamp(math.floor(laneW*.13),6,16)
  self.noteH=math.min(10,trackH)
  self.travel=math.floor((laneW-self.noteW)*.80)
 end
 local strike=top+self.travel+math.floor(self.noteH/2)
 place(self.strike,origin,strike-1,4*laneW+3*gap,3)
 local verdictH=math.min(trackH,math.clamp(math.floor(h*.064),16,30))
 place(self.groupVerdict,math.floor(w*.32),top,math.floor(w*.36),verdictH)
 for i,col in self.lanes do
  local x=origin+(i-1)*(laneW+gap)
  col.noteX=self.horizontal and x or x+math.floor((laneW-self.noteW)/2)
  place(col.beat,x+self.travel+math.floor(self.noteW/2)-1,top-1,3,trackH+2)
  place(col.channel,x,top,laneW,trackH)
  place(col.stem,cx-1,0,2,trackH)
  place(col.pad,x,padY,laneW,padH)
  place(col.verdict,x,top,laneW,verdictH)
  place(col.cone,math.floor((laneW-diameter)/2),math.floor((padH-diameter)/2),diameter,diameter)
  col.ring.Position=UDim2.fromScale(.065,.065)
  col.ring.Size=UDim2.fromScale(.87,.87)
  col.cap.Position=UDim2.fromScale(.087,.087)
  col.cap.Size=UDim2.fromScale(.826,.826)
  local letter=math.floor(diameter*.67)
  place(col.binding,math.floor((laneW-letter)/2),math.floor((padH-letter)/2),letter,letter)
  place(col.bevel,8,padH-5,laneW-16,3)
  local side=(laneW-diameter)/2
  for j,f in col.fins do
   f.Visible=side>=14
   local row=(j-1)%3
   local len=math.floor(side*(row==1 and .64 or .42))
   local left=math.floor(side*.18)
   place(f,j<=3 and left or laneW-left-len,math.floor(padH*(.32+.15*row)),len,math.max(2,math.floor(padH*.06)))
  end
  local arm=math.floor(math.min(laneW*.34,trackH*.55))
  for j,v in col.chevrons do
   v.Visible=j<=2 or trackH>=46
   local y=trackH*.66-(j>2 and math.min(trackH*.32,arm) or 0)
   place(v,math.floor(cx+(j%2==1 and -.93 or -.07)*arm),math.floor(y),arm,math.max(2,math.floor(arm*.23)))
  end
 end
 for _,note in self.falling do note.Size=offset(self.noteW,self.noteH) end
end

function Board.new(host,tap)
 local self=setmetatable({host=host,lanes={},falling={},used={},groupUntil=0},Board)
 local root=box(host,"ArcadeBoard",ink,1,10)
 root.ClipsDescendants=true
 self.root=root
 self.score=text(root,"Score",gold,24)
 self.score.TextXAlignment=Enum.TextXAlignment.Left
 self.streak=text(root,"Streak",ice,23)
 self.time=text(root,"Time",white,21)
 self.time.TextXAlignment=Enum.TextXAlignment.Right
 self.progress=box(root,"Progress",panel,1,1)
 self.fill=box(self.progress,"Fill",white,2,1)
 shade(self.fill,ice,ice:Lerp(white,.5))
 self.prompt=text(root,"Prompt",white,22)
 self.strike=box(root,"StrikeBand",gold,2,1)
 self.strike.Visible=false
 self.groupVerdict=text(root,"RecallVerdict",white,18,6)
 self.groupVerdict.BackgroundTransparency=.06
 self.groupVerdict.Visible=false
 for i=1,4 do
  self.lanes[i]=lane(self,i,tap)
  local beat=box(root,"Beat"..i,gold,2,1)
  beat.Visible=false
  self.lanes[i].beat=beat
  local f=box(root,"Note"..i,white,3,4)
  local glint=box(f,"Glint",white,2,1)
  glint.Size=UDim2.fromScale(.74,.22)
  glint.Position=UDim2.fromScale(.13,.14)
  f.Visible=false
  self.falling[i]=f
 end
 layout(self)
 return self
end

local function prompt(self,kind,a,b)
 if self.phase==kind and self.a==a and self.b==b then return end
 self.phase,self.a,self.b=kind,a,b
 local input=self.input
 local label=self.prompt
 local action=input=="touch" and "Tap" or "Press"
 label.TextColor3=white
 if kind=="start" then
  local bind=input=="gamepad" and "D-pad" or input=="touch" and "Tap pads" or "Keys 1–4"
  label.Text=bind.."   ·   Ready in "..a
 elseif kind=="precision" then
  label.Text=action.." the lit pad"
 elseif kind=="watch" then
  label.TextColor3=gold
  label.Text="WATCH    "..a.." / "..b
 elseif kind=="recall" then
  label.TextColor3=ice
  label.Text="REPEAT    "..a.." / "..b
 elseif kind=="tempo" then
  label.Text=action.." on the gold line"
 elseif kind=="pause" then
  label.Text="Next sequence"
 else
  label.Text="Round complete"
 end
end

-- One shared response window per group. Never read a lane while asking the
-- player to repeat. A late packet cannot resurrect an expired flash.
local function memory(self,notes,index,t)
 local start=1
 while notes[start] and t>notes[start].close do start+=1 end
 local first=notes[start]
 if not first then return nil end
 local last=start
 while notes[last+1] and notes[last+1].group==first.group do last+=1 end
 local count=last-start+1
 if t>=first.open then
  if index>last then
   prompt(self,"pause")
  else
   prompt(self,"recall",math.max(0,index-start),count)
  end
  return nil
 end
 local shown=0
 for i=start,last do
  local note=notes[i]
  if t<note.show then break end
  shown+=1
  if t<note.show+.42 then
   prompt(self,"watch",shown,count)
   return note.lane
  end
 end
 prompt(self,"watch",shown,count)
 return nil
end

local function play(self,chart,index,t)
 local notes=chart.notes
 if chart.mode=="chain" then return memory(self,notes,index,t) end
 while notes[index] and notes[index].close<t do index+=1 end
 if chart.mode=="precision" then
  prompt(self,"precision")
  local note=notes[index]
  return note and t>=note.open and note.lane or nil
 end
 prompt(self,"tempo")
 -- Three notes can coexist on the approach. Assign slots by note index so
 -- a confirmed early press never moves the following note between lanes.
 local lit
 for i=index,#notes do
  local n=notes[i]
  if n.show>t then break end
  local f=self.falling[(i-1)%4+1]
  local distance=math.round((t-n.show)/(n.at-n.show)*self.travel)
  local y=self.top+(self.horizontal and 0 or distance)
  local x=self.lanes[n.lane].noteX+(self.horizontal and distance or 0)
  if f.Position.Y.Offset~=y or f.Position.X.Offset~=x then f.Position=offset(x,y) end
  if not f.Visible then f.Visible=true end
  if f.BackgroundColor3~=colors[n.lane] then f.BackgroundColor3=colors[n.lane] end
  self.used[(i-1)%4+1]=true
  if t>=n.open then lit=n.lane end
 end
 return lit
end

function Board:Step(chart,t,state,reduced,input)
 if self.dead then return end
 layout(self)
 if self.w<220 or self.h<80 then return end
 if chart~=self.chart or self.lastT and t<0 and self.lastT>=0 then
  self.chart=chart
  self.groupUntil=0
  self.groupVerdict.Visible=false
  for _,col in self.lanes do
   col.pressUntil,col.judgeUntil=0,0
   col.verdict.Visible=false
  end
 end
 self.lastT=t
 self.reduced=reduced
 if input~=self.input then
  self.input=input
  self.phase=nil
  local labels=input=="gamepad" and arrows or figures
  for i,col in self.lanes do col.binding.Text=labels[i] end
 end
 local score,streak=state.score or 0,state.streak or 0
 if score~=self.points then self.score.Text="SCORE  "..score;self.points=score end
 if streak~=self.chain then self.streak.Text="CHAIN  "..streak;self.chain=streak end
 local seconds=math.ceil(math.max(chart.duration-math.max(t,0),0))
 if seconds~=self.seconds then self.time.Text=seconds.."s";self.seconds=seconds end
 local left=math.clamp(1-t/chart.duration,0,1)
 local coarse=math.round(left*self.w)
 if coarse~=self.left then self.fill.Size=UDim2.fromScale(left,1);self.left=coarse end
 local index=state.index or 1
 local lit
 local over=t>chart.duration or state.done or index>#chart.notes
 table.clear(self.used)
 if t<0 then
  prompt(self,"start",math.ceil(-t))
 elseif over then
  prompt(self,"done")
 else
  lit=play(self,chart,index,t)
 end
 for i,f in self.falling do if f.Visible and not self.used[i] then f.Visible=false end end
 local tempo=chart.mode=="tempo" and not over
 local band=tempo and not self.horizontal
 if self.strike.Visible~=band then self.strike.Visible=band end
 local now=os.clock()
 if self.groupVerdict.Visible and now>=self.groupUntil then self.groupVerdict.Visible=false end
 for i,col in self.lanes do
  local on=i==lit
  local marker=tempo and self.horizontal
  if col.beat.Visible~=marker then col.beat.Visible=marker end
  if col.lit.Visible~=on then
   col.lit.Visible=on
   col.glow.Visible=on and not tempo
   col.bevel.BackgroundColor3=on and ink or colors[i]
   for _,vent in col.fins do vent.BackgroundColor3=on and ink or colors[i] end
  elseif on and col.glow.Visible==tempo then
   col.glow.Visible=not tempo
  end
  if col.verdict.Visible and now>=col.judgeUntil then col.verdict.Visible=false end
  local pressed=now<col.pressUntil
  local color=pressed and white or colors[i]
  if col.rim.Color~=color then col.rim.Color=color end
  local thickness=pressed and 4 or on and 3 or 2
  if col.rim.Thickness~=thickness then col.rim.Thickness=thickness end
  if on then
   col.lit.BackgroundTransparency=reduced and 0 or .075+.075*math.cos(t*9)
  end
 end
end

function Board:Press(i)
 local col=self.lanes[i]
 if self.dead or not col then return end
 col.pressUntil=os.clock()+.12
 col.rim.Color=white
 col.rim.Thickness=4
end

function Board:Judge(i,verdict)
 local col=self.lanes[i]
 if self.dead or not col or not calls[verdict] then return end
 local group=self.chart and self.chart.mode=="chain"
 local label=group and self.groupVerdict or col.verdict
 label.Text=calls[verdict]
 label.TextColor3=paint[verdict]
 label.Visible=true
 local untilAt=os.clock()+.36
 if group then self.groupUntil=untilAt else col.judgeUntil=untilAt end
end

function Board:Destroy()
 if self.dead then return end
 self.dead=true
 for _,col in self.lanes do col.connection:Disconnect() end
 self.root:Destroy()
end

return Board
