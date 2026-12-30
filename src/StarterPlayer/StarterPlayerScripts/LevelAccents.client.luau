-- Local celebration only. A replicated level also changes on load, resync
-- and Test Tools edits. Only xp() emits the levelStats receipt on a gain.
local player=game:GetService("Players").LocalPlayer
local storage=game:GetService("ReplicatedStorage")
local gui=game:GetService("GuiService")
local run=game:GetService("RunService")
local config=require(storage:WaitForChild("Shared"):WaitForChild("Config"))
if not (config.CompactCity or config.ResonanceLayout) then return end
local state=storage:WaitForChild("ScreamRemotes"):WaitForChild("State")
local sea=Color3.fromRGB(65,206,232)
local gold=Color3.fromRGB(255,178,61)
local white=Color3.fromRGB(255,246,207)
local cool=ColorSequence.new(sea,Color3.fromRGB(176,252,250))
local warm=ColorSequence.new(gold,white)
local clear=NumberSequence.new(.20)
local previous,life,pending,heartbeat

local function stop()
 if heartbeat then heartbeat:Disconnect();heartbeat=nil end
 if pending then
  for _,item in pending.items do item:Destroy() end
  pending=nil
 end
end

local function platformMotion()
 return gui.ReducedMotionEnabled
end
local function quiet()
 local known,system=pcall(platformMotion)
 local choice=player:GetAttribute("BossReducedEffects")
 if choice==true or known and system==true then return true end
 if known and system==false and choice==false then return false end
 -- Settings and the level receipt can arrive in either order. Return
 -- unknown until both sources explicitly permit animation.
 return nil
end
local function covered()
 local screen=player:FindFirstChild("PlayerGui")
 local hud=screen and screen:FindFirstChild("ScreamUI")
 if not hud or not hud.Enabled or screen:GetAttribute("PartyOpen") then return true end
 local menu=hud:FindFirstChild("Menu")
 local talk=hud:FindFirstChild("Conversation")
 local tools=hud:FindFirstChild("TestPanel")
 return not menu or menu.Visible or not talk or talk.Visible or not tools or tools.Visible
end

-- Two strokes share a bright crease. All vertices live on the existing
-- root, leaving the face, floor and central sightline open while moving.
local function fold(show,side,index)
 local function point()
  local a=Instance.new("Attachment")
  a.Name="LevelFold";a.Parent=show.root
  table.insert(show.items,a)
  return a
 end
 local function stroke(a,b,ramp)
  local edge=Instance.new("Beam")
  edge.Name=index==3 and "MasteryEchoRise" or show.tier and "TierRise" or "LevelRise"
  edge.Attachment0=a;edge.Attachment1=b
  edge.FaceCamera=true;edge.Segments=1;edge.LightEmission=.10
  edge.LightInfluence=0;edge.Color=ramp;edge.Transparency=clear
  edge.Width0=0;edge.Width1=0;edge.Parent=show.root
  table.insert(show.items,edge)
  return edge
 end
 local a,b,c=point(),point(),point()
 local amber=index==1 or index==3 or not show.tier
 table.insert(show.folds,{side=side,index=index,a=a,b=b,c=c,
  low=stroke(a,b,amber and warm or cool),high=stroke(b,c,amber and cool or warm)})
end

local function pose(show,elapsed)
 for _,wing in show.folds do
  local i,side=wing.index,wing.side
  -- Stagger the two sides, then answer a major unlock with a second
  -- crest. Closed tips, no emitted debris and no additive screen flash.
  local echo=i==3
  local delay=(echo and .42 or i*.075)+(side>0 and .038 or 0)
  local t=math.clamp((elapsed-delay)/(show.tier and .84 or .54),0,1)
  local attack=1-(1-math.min(t*4,1))^3
  local ascent=1-(1-t)^2
  local weight=attack*(1-t*t)^2
  local radius=echo and 2.35 or 1.5+i*.47
  local x=side*(radius+.54*ascent)
  local y=-1.12+ascent*(show.tier and 3.25 or 1.93)
  local z=.54*math.cos(i*1.65+side*.7+t*2.2)
  local height=(echo and 1.66 or i==1 and 1.35 or .79)*weight
  local width=(echo and .41 or show.tier and .31 or .20)*weight
  wing.a.Position=Vector3.new(x-side*.16,y-height*.65,z+.28)
  wing.b.Position=Vector3.new(x+side*.29*attack,y,z-.17)
  wing.c.Position=Vector3.new(x-side*.10,y+height,z+.08)
  wing.low.Width1=width;wing.high.Width0=width*.87
 end
end

local function step()
 local show=pending
 local now=os.clock()
 local comfort=quiet()
 if not show or now>=show.expires or comfort==true or life~=player.Character or not life.Parent
  or life:FindFirstChild("HumanoidRootPart")~=show.root or not show.humanoid.Parent or show.humanoid.Health<=0
  or player:GetAttribute("TestFlight") or player:GetAttribute("TestingPasses") then stop();return end
 local at=workspace:GetServerTimeNow()
 local root=show.root
 local camera=workspace.CurrentCamera
 local distance=camera and (camera.CFrame.Position-root.Position).Magnitude
 local busy=comfort==nil or gui.MenuIsOpen or covered() or not distance or distance<5 or distance>80
  or config.InArena(root.Position) or player:GetAttribute("DuelRing")
  or player:GetAttribute("BossCombatHint") or player:GetAttribute("ArenaBossCombatHint")
  or player:GetAttribute("SustainedActive") or (player:GetAttribute("DodgeEnds") or 0)>at
  or (life:GetAttribute("TrainingStrikeAt") or 0)+.2>at
 if busy then
  if show.born then stop() else show.after=now+.24 end
  return
 end
 if player:GetAttribute("ScreamLevel")~=show.level then
  if show.born then stop() end
  return
 end
 if now<show.after then return end
 if not show.born then
  show.born=now
  show.expires=now+(show.major and 1.32 or show.tier and 1.05 or .59)
  for side=-1,1,2 do
   for index=0,show.major and 3 or show.tier and 2 or 0 do fold(show,side,index) end
  end
 end
 show.after=now+1/30
 pose(show,now-show.born)
end

local receipt=state.OnClientEvent:Connect(function(packet)
 if type(packet)~="table" then return end
 local level=packet.level
 local current=player.Character
 if packet.testSession~=false or type(level)~="number" or level%1~=0 or level<1 or level>config.MaxLevel then
  previous,life=nil,nil;stop();return
 end
 local before=previous
 local fresh=life~=current or not before
 previous,life=level,current
 if fresh or not current or packet.flying or packet.testingPasses or packet.testBeamActive
  or packet.settings and packet.settings.reducedShake or quiet()==true then stop();return end
 if level==before then return end
 if level<before or packet.messageKey~="levelStats" then stop();return end
 local root=current:FindFirstChild("HumanoidRootPart")
 local human=current:FindFirstChildOfClass("Humanoid")
 if not root or not human or human.Health<=0 then stop();return end
 -- Several payouts in the same fight collapse to the highest earned tier.
 local tier=math.floor(level/10)>math.floor(before/10) or (pending and pending.tier)
 local major=before<50 and level>=50 or level==100 or (pending and pending.major)
 stop()
 local now=os.clock()
 pending={level=level,root=root,humanoid=human,tier=tier,major=major,
  after=now+.16,expires=now+5.25,items={},folds={}}
 heartbeat=run.Heartbeat:Connect(step)
end)
script.Destroying:Connect(function()
 receipt:Disconnect()
 stop()
end)
