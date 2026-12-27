-- Presentation only. A kill, balance change or cooldown notice never starts this effect.
local Feedback={}
Feedback.__index=Feedback
local ARRIVAL,LIFETIME=.32,.98
local gold=Color3.fromRGB(255,214,102)
local ice=Color3.fromRGB(107,229,255)
local function element(class,name,parent)
 local v=Instance.new(class)
 v.Name=name;v.BorderSizePixel=0;v.BackgroundTransparency=1
 v.Active=false;v.Interactable=false;v.Selectable=false
 v.AnchorPoint=Vector2.new(.5,.5)
 v.Parent=parent
 return v
end
local function token(label,coin)
 local color=coin and gold or ice
 local root=element("Frame",coin and "BossCoin" or "BossXP",label)
 root.Visible=false;root.Size=UDim2.fromOffset(10,10)
 local rim=element("Frame","Rim",root)
 rim.Position=UDim2.fromScale(.5,.5);rim.BackgroundColor3=color
 rim.Size=coin and UDim2.fromOffset(10,10) or UDim2.fromOffset(7,7)
 if coin then
  local curve=Instance.new("UICorner");curve.CornerRadius=UDim.new(.5,0);curve.Parent=rim
 else
  rim.Rotation=45
 end
 local cut=element("Frame","Inset",rim)
 cut.Position=UDim2.fromScale(.5,.5)
 cut.Size=coin and UDim2.fromOffset(2,6) or UDim2.fromOffset(3,3)
 cut.BackgroundColor3=coin and Color3.fromRGB(158,87,18) or Color3.fromRGB(26,74,143)
 local glint=element("Frame","Glint",root)
 glint.BackgroundColor3=Color3.fromRGB(255,255,236);glint.Rotation=45
 local delta=element("TextLabel","Credit",root)
 delta.Text="";delta.Font=Enum.Font.GothamBold;delta.TextColor3=color;delta.TextSize=11
 delta.Size=UDim2.fromOffset(40,14)
 delta.Position=UDim2.new(.5,coin and -28 or 28,.5,0)
 delta.TextXAlignment=coin and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
 return {root=root,rim=rim,cut=cut,glint=glint,delta=delta,label=label,coin=coin}
end
function Feedback.new(coins,xpText,audio)
 return setmetatable({coins=token(coins,true),xp=token(xpText,false),audio=audio,seen={}},Feedback)
end
local function valid(n)
 return type(n)=="number" and n>=0 and n<math.huge and n%1==0
end
function Feedback:Clear()
 self.start=nil;self.pending=nil
 self.coins.root.Visible=false;self.xp.root.Visible=false
end
function Feedback:Observe(packet,now,levelCuePlayed)
 if self.destroyed or type(packet)~="table" or packet.messageKey~="bossReceipt" or packet.testSession
  or type(packet.message)~="string" or packet.message=="" then return false end
 local r=packet.bossReward
 if type(r)~="table" or type(r.id)~="string" or r.id=="" or not valid(r.coins) or not valid(r.xp)
  or r.coins+r.xp==0 then return false end
 -- The server issues one deadline per paid defeat. Replicated snapshots can repeat.
 local deadline=type(packet.bossRewardDeadlines)=="table" and packet.bossRewardDeadlines[r.id]
 if type(deadline)~="number" or not (deadline>(self.seen[r.id] or 0) and deadline<math.huge) then return false end
 self.seen[r.id]=deadline
 self:Clear()
 self.still=false
 self.coins.delta.Text=r.coins>0 and "+"..r.coins or ""
 self.xp.delta.Text=r.xp>0 and "+"..r.xp or ""
 local mix=self.audio
 self.pending=mix.enabled and not mix.suppressed and packet.message or nil
 -- A level-up can arrive in its own preceding State packet. Land the token
 -- after its sound ends, even if this packet did not itself advance the level.
 self.start=now
 if self.pending then
  local cues=mix.settings.Cues
  for _,entry in mix.entries do
   if entry.cue==cues.LevelUp or entry.cue==cues.BeamUnlock then
    self.start=math.max(self.start,entry.expires+.03-ARRIVAL)
   end
  end
  if levelCuePlayed then self.start=math.max(self.start,now+.16) end
 end
 return true
end
local function tick(mix,message,now)
 -- Keep the normal mute, calibration, voice ducking and polyphony rules.
 -- Shape only this disposable fallback sound. Never modify shared cue settings.
 if not mix:ObserveReceipt("bossReceipt",message,now,false) then return end
 local entry=mix.entries[#mix.entries]
 local sound=entry.handle.sound
 local fallback=mix.settings.Fallbacks.Receipt
 if sound and fallback and sound.SoundId==fallback.Asset then
  entry.cue=table.clone(entry.cue)
  -- Keep subsequent mixer ticks at the same relative gain as the onset.
  entry.cue.Gain=(entry.cue.Gain or 1)*.62
  entry.expires=now+.135
  sound.PlaybackSpeed=1.84
  sound.Volume*=.62
 end
end
local function paint(t,age,still)
 if t.delta.Text=="" then return end
 local width=t.label.AbsoluteSize.X
 local gap=width-t.label.TextBounds.X
 -- Coin total is right aligned and XP is left aligned. Never cover a digit.
 -- On the narrowest layouts use the existing 12px card margin for the token.
 local amount=gap>=60 and #t.delta.Text<=5
 local space=gap-(amount and 59 or 19)
 local x=width+6
 local progress=still and 1 or math.clamp(age/ARRIVAL,0,1)
 if space>=0 then
  local distance=9+math.min(26,space)*(1-progress)^2
  x=t.coin and gap-distance or width-gap+distance
 end
 local y=still and 0 or -2*math.sin(progress*math.pi)
 local fade=math.clamp((age-.68)/.30,0,1)
 t.root.Position=UDim2.new(0,math.floor(x+.5),.5,math.floor(y+.5))
 t.delta.Visible=amount;t.delta.TextTransparency=fade
 t.rim.BackgroundTransparency=fade;t.cut.BackgroundTransparency=fade
 local shine=still and 0 or math.max(0,1-math.abs(age-ARRIVAL)/.18)
 t.glint.Position=UDim2.fromOffset(8,2)
 t.glint.Size=UDim2.fromOffset(4*shine,4*shine)
 t.glint.BackgroundTransparency=1-shine
 t.root.Visible=true
end
function Feedback:Step(now,visible,reduced)
 if not self.start then return end
 local age=now-self.start
 if not visible or age>=LIFETIME then self:Clear();return end
 if reduced then self.still=true end
 if not self.audio.enabled or self.audio.suppressed then self.pending=nil end
 if age<0 then return end
 if self.pending and age>=ARRIVAL then
  local message=self.pending;self.pending=nil
  if age<ARRIVAL+.2 then pcall(tick,self.audio,message,now) end
 end
 paint(self.coins,age,self.still)
 paint(self.xp,age,self.still)
end
function Feedback:Destroy()
 if self.destroyed then return end
 self.destroyed=true;self:Clear()
 self.coins.root:Destroy();self.xp.root:Destroy()
end
return Feedback
