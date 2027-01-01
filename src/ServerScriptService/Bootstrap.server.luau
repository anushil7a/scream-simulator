local TestFlight=require(script.Parent.TestFlight)
local DodgeMotion=require(game:GetService("ReplicatedStorage").Shared.DodgeMotion)
local DamageSummary=require(script.Parent.DamageSummary)
local Credit=require(game:GetService("ReplicatedStorage").Shared.CombatCredit)
local TrainingRules=require(game:GetService("ReplicatedStorage").Shared.TrainingRules)
local Healing=require(game:GetService("ReplicatedStorage").Shared.Healing)
local SustainedRewards=require(game:GetService("ReplicatedStorage").Shared.SustainedRewards)
local InteractionRules=require(game:GetService("ReplicatedStorage").Shared.InteractionRules)
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local VoiceChatService=game:GetService("VoiceChatService")
local VoiceEligibility=require(script.Parent.VoiceEligibility)
local Config=require(ReplicatedStorage.Shared.Config)
local World=require(script.Parent.World)
local Profiles=require(script.Parent.Profiles)
local Access=require(script.Parent.DeveloperAccess)
local Rules=require(script.Parent.CombatRules)
local bossRules=require(ReplicatedStorage.Shared.BossRules)
local VoiceCombat=require(ReplicatedStorage.Shared.VoiceCombat)
local TestBeamRules=require(script.Parent.TestBeam)
local testBeam=TestBeamRules.new(VoiceCombat,require(script.Parent.SustainedAim),require(ReplicatedStorage.Shared.SustainedAttack))
local Entitlements=require(script.Parent.Entitlements)
local Commerce=require(script.Parent.Commerce)
local ShopCatalog=require(ReplicatedStorage.Shared.ShopCatalog)
local Soccer=require(script.Parent.SoccerChallenge)
local BeachVolley=require(script.Parent.BeachVolley)
local QuestLifecycle=require(ReplicatedStorage.Shared.QuestLifecycle)
local QuestGuide=require(ReplicatedStorage.Shared.QuestGuide)
local NavigationCatalog=require(ReplicatedStorage.Shared.NavigationCatalog)
local Equipment=require(script.Parent.Equipment)
local StateSnapshot=require(script.Parent.StateSnapshot)
local PlayerRecords=require(script.Parent.PlayerRecords)
-- Only disposable local fixtures bypass persistent profiles. Attack mode is independent.
local localFixture=RunService:IsStudio() and game.PlaceId==0 and workspace:GetAttribute("LocalSustainedPrototype")==true
local function onlinePreviewTools()
 return Access.IsOnlinePreviewTools(game.CreatorType,game.CreatorId,RunService:IsStudio(),game.GameId,game.PlaceId)
end
local function toolAuthorized(p)
 return TestBeamRules.Available(Access.IsAuthorized(p,game.CreatorType,game.CreatorId,RunService:IsStudio(),game.GameId,game.PlaceId),localFixture)
end
local flightBounds={min=Vector3.new(Config.MapMin.X+8,-4,Config.MapMin.Z+8),max=Vector3.new(Config.MapMax.X-8,220,Config.MapMax.Z-8),localOnly=localFixture,
 check=toolAuthorized,previewAuthorized=function(p)return onlinePreviewTools() and toolAuthorized(p)end}
local sustainedEnabled=Config.AutomaticVoice==true or localFixture
local sustained
if sustainedEnabled then
 sustained=require(script.Parent.SustainedAttackAdapter).new(require(ReplicatedStorage.Shared.SustainedAttack),
  VoiceCombat,require(script.Parent.SustainedAim))
end
World.Build()
local questGivers=NavigationCatalog.IndexQuestGivers(World.Bots)
if Config.CompactCity and not Config.ResonanceLayout then
 World.SoundCheck=require(script.Parent.SoundCheck).new(workspace,World.SafeSpawn.Position,VoiceCombat)
end
BeachVolley.Start(workspace.ScreamSimulatorWorld)
local Destruction=require(script.Parent.Destruction)
if Config.ObjectDestruction==true then Destruction.Start(workspace.ScreamSimulatorWorld) end
World.FindMaintenance=function(bot)
 if Config.ObjectDestruction~=true then return nil end
 if os.clock()<(bot.nextMaintenance or 0) then return nil end
 local station=Destruction.MaintenanceTarget(bot.root.Position,80)
 if station then bot.nextMaintenance=os.clock()+30 end
 return station
end
World.FinishMaintenance=function(bot,station)
 if Config.ObjectDestruction~=true then return false end
 if bot.alive and bot.working and (bot.reactionUntil or 0)<=os.clock() and (bot.socialUntil or 0)<=os.clock() then
  return Destruction.FinishMaintenance(station,bot.root.Position)
 end
 return false
end
local old=ReplicatedStorage:FindFirstChild("ScreamRemotes");if old then old:Destroy() end
local remotes=Instance.new("Folder");remotes.Name="ScreamRemotes"
remotes:SetAttribute("AutomaticVoice",sustainedEnabled)
remotes:SetAttribute("TestToolsAvailable",TestBeamRules.LocalFixture(localFixture) or onlinePreviewTools())
remotes.Parent=ReplicatedStorage
local function remote(name) local r=Instance.new("RemoteEvent");r.Name=name;r.Parent=remotes;return r end
local action=remote("Action");local stateRemote=remote("State");local effect=remote("Effect")
local function publishDamageNumber(attacker,recipient,model,actual,position)
 if not model or not VoiceCombat.IsFinite(actual) or actual<=0 then return end
 if typeof(position)~="Vector3" or not VoiceCombat.IsFinite(position.X) or not VoiceCombat.IsFinite(position.Y) or not VoiceCombat.IsFinite(position.Z) then return end
 local sent=attacker and attacker.Parent and attacker.Character
 if sent then
  effect:FireClient(attacker,"DamageNumber",model,actual,position,attacker.Character)
 end
 if recipient and recipient~=attacker and recipient.Parent and recipient.Character then
  effect:FireClient(recipient,"DamageNumber",model,actual,position,recipient.Character)
 end
 return sent~=nil and sent~=false
end
local damageSummary=remote("DamageSummary")
local function recordDamage(p,s,now,actual)
 s.lastTravelCombatAt=now
 local nextState,finished=DamageSummary.Record(s.damageSummary,now,actual)
 s.damageSummary=nextState
 if finished then damageSummary:FireClient(p,"recap",0,finished) end
end
local function stepDamageSummary(p,s,now)
 local nextState,phase,dps,total=DamageSummary.Step(s.damageSummary,now)
 s.damageSummary=nextState
 if phase then damageSummary:FireClient(p,phase,dps,total) end
end
local function clearDamageSummary(p,s)
 if not s.damageSummary then return end
 s.damageSummary=nil
 if p.Parent then damageSummary:FireClient(p,"clear",0,0) end
end
local sessions={}
local bosses
local closing=false
local shutdownSaveDeadline
local joinsInFlight=0
local rewardHistory={pairs={}} -- survives reconnects in this server
local testRewardHistory={pairs={}} -- temporary fights never consume normal-play anti-farm history
local function parts(p): (Model?, BasePart?, Humanoid?)
 local c=p.Character;local r=c and c:FindFirstChild("HumanoidRootPart");local h=c and c:FindFirstChildOfClass("Humanoid")
 if r and h and h.Health>0 then
  -- A hit can resolve between movement replication and the next Heartbeat.
  if Config.ResonanceLayout and World.CheckApron then World.CheckApron(p,c,r) end
  return c,r,h
 end
 return nil,nil,nil
end
local function sustainedEnd(p,ended,now)
 if not ended then return end
 local s=sessions[p];if s then s.lastTravelCombatAt=now end
 -- The trailing flag distinguishes a missing replicated Player from a legacy
 -- packet without a sender. A UserId alone cannot distinguish a rapid rejoin.
 effect:FireAllClients("SustainedBeamEnd",nil,p.UserId,ended.sequence,p,true)
 p:SetAttribute("SustainedInterruptedSequence",ended.reason=="timeout" and ended.sequence or nil)
 p:SetAttribute("SustainedActive",false)
 if ended.holdPvE then p:SetAttribute("HoldPvEActive",nil) end
 p:SetAttribute("SustainedRangeProfile",nil)
 p:SetAttribute("SustainedStance",nil)
 p:SetAttribute("SustainedEndsAt",0)
 p:SetAttribute("SustainedReadyAt",workspace:GetServerTimeNow()+math.max(0,ended.nextStart-now))
end
local function testBeamEnd(p,s,now,ended)
 if ended or testBeam.Stop(s,now) then
  s.lastTravelCombatAt=now
  -- Don't let alternating test and microphone attacks bypass either cooldown.
  local ready=s.testBeamReadyAt or now
  local protocol=s.sustained and s.sustained.protocol
  if protocol then
   protocol.nextStart=math.max(protocol.nextStart or 0,ready)
   p:SetAttribute("SustainedReadyAt",workspace:GetServerTimeNow()+math.max(0,protocol.nextStart-now))
  end
  s.voice.nextCast=math.max(s.voice.nextCast or 0,ready)
  s.nextCast=math.max(s.nextCast or 0,ready)
  effect:FireAllClients("TestBeamEnd",nil,p.UserId,s.testBeamSequence,p,true)
  return true
 end
 return false
end
local function cancelSustained(p,s,now)
 if s.sustained then sustainedEnd(p,sustained.Cancel(s.sustained,now),now) end
end
-- Do not rely on automatic Player destruction to release session closures.
-- Disconnect before any departure/shutdown save yields; running callbacks still
-- use their existing session/character guards and may finish independently.
local function disconnectSessionSignals(s)
 local added,removing=s.characterAddedConnection,s.characterRemovingConnection
 s.characterAddedConnection=nil;s.characterRemovingConnection=nil
 if added then added:Disconnect() end
 if removing then removing:Disconnect() end
end
local function beamColor(p,s)
 if s.data.useCustomColor and s.data.customColor and Entitlements.HasSpectrum(p) then return Color3.fromHex(s.data.customColor) end
 return "Gold"
end
-- Private to the player who landed the final blow. This is independent of
-- participation credit, payout eligibility and repeated-kill cooldowns.
local function beamVictory(p,s,position,level)
 if p.Parent and p.Character and typeof(position)=="Vector3" then
  effect:FireClient(p,"BeamVictory",position,level,beamColor(p,s),p.Character)
 end
end
-- Check the real session level before a friendly duel normalizes its stats.
-- Ownership is the existing server cache, including isolated tester grants.
local function hasVoiceMastery(p,s)
 return s.data.level>=Config.VoiceMasteryLevel or Entitlements.HasVoiceMastery(p)
end
-- Publish the input unlock separately from the owner's visual benefit.
local function state(p,message,conversation,messageUrgent,messageKey,changedOnly,bossReward)
 local s=sessions[p];if not s or not p.Parent then return end
 local mastery=hasVoiceMastery(p,s)
 local cosmetic=Entitlements.HasVoiceMastery(p)
 if p:GetAttribute("VoiceMasteryReady")~=mastery then p:SetAttribute("VoiceMasteryReady",mastery) end
 if p:GetAttribute("VoiceMasteryCosmetic")~=cosmetic then p:SetAttribute("VoiceMasteryCosmetic",cosmetic) end
 if p:GetAttribute("ScreamLevel")~=s.data.level then p:SetAttribute("ScreamLevel",s.data.level) end
 local _,r,h=parts(p)
 local soccer=Soccer.Status(p)
 local quest=Config.GetQuest(s.activeQuest);local progress=quest and s.data.quests[quest.id]
 local deliveryStop=Config.GetDeliveryStop(s.deliveryStop)
 local step=QuestGuide.Step(quest,progress and progress.progress or 0,s.carrying,s.raceStart~=nil,soccer and soccer.detail,deliveryStop and deliveryStop.name)
 Equipment.SyncGear(p,Config.Gear.Selected(s.data))
 -- Publish only the validated active choices. Saved presets remain private.
 local styles=Config.StyleKit.Active(s.data,function(key)
  local read=Entitlements["Has"..key]
  return read~=nil and read(p)==true
 end)
 for key,value in pairs(styles) do
  if key~="slots" then
   local attribute=key=="vip" and "KitVIP" or "Kit"..key:sub(1,1):upper()..key:sub(2)
   if p:GetAttribute(attribute)~=value then p:SetAttribute(attribute,value) end
  end
 end
 local packet={bossRewardDeadlines=bosses and not s.testBaseline and bosses:RewardDeadlines(p.UserId) or nil,coins=s.data.coins,level=s.data.level,xp=s.data.xp,xpNext=Config.XPToNext(s.data.level),sound=s.data.sound,aura="Gold",
 styleKit=styles,
 pveStance=not Config.ResonanceLayout and (s.pveStance and Config.Gear.Stance(s.data,s.pveStance) or "Standard") or nil,
 nickRetry=s.nickRetry,
 nickPhase=soccer and soccer.phase,
 canTestPasses=s.testBeamAvailable==true and Entitlements.CanTestPasses(p),
 testingPasses=s.testBaseline~=nil and Entitlements.TestingPasses(p),
 infiniteStamina=s.testBaseline~=nil and s.infiniteStamina==true,
 shop=Commerce.Status(p),spectrumPass=Entitlements.HasSpectrum(p),encorePass=Entitlements.HasEncore(p),afterimagePass=Entitlements.HasAfterimage(p),cityGlowPass=Entitlements.HasCityGlow(p),signalDeckPass=Entitlements.HasSignalDeck(p),cityCrestPass=Entitlements.HasCityCrest(p),pulseFramePass=Entitlements.HasPulseFrame(p),routeLightsPass=Entitlements.HasRouteLights(p),harborBadgePass=Entitlements.HasHarborBadge(p),sprintRibbonPass=Entitlements.HasSprintRibbon(p),customColor=s.data.customColor,useCustomColor=s.data.useCustomColor,
 premiumBeamPass=Entitlements.HasPremiumBeam and Entitlements.HasPremiumBeam(p) or false,
 doubleXPPass=Entitlements.HasDoubleXP and Entitlements.HasDoubleXP(p) or false,
 doubleSpeedPass=Entitlements.HasDoubleSpeed and Entitlements.HasDoubleSpeed(p) or false,
 echoBoardPass=Entitlements.HasEchoBoard and Entitlements.HasEchoBoard(p) or false,
 loadoutsPass=Entitlements.HasLoadouts and Entitlements.HasLoadouts(p) or false,
 finishersPass=Entitlements.HasFinishers and Entitlements.HasFinishers(p) or false,
 auraCollectionPass=Entitlements.HasAuraCollection and Entitlements.HasAuraCollection(p) or false,
 combatChallenges=s.data.combatChallenges,training=TrainingRules.Recommended(s.data.level).name,milestone=s.milestone,
 gearOwned=s.data.gearOwned,gearEquipped=s.data.gearEquipped,gearMultiplier=Config.Gear.Multiplier(s.data),amplifierOwned=s.data.amplifierOwned,amplifierEquipped=s.data.amplifierEquipped,megaphoneOwned=s.data.megaphoneOwned,megaphoneEquipped=s.data.megaphoneEquipped,movementPass=Entitlements.HasMovement(p),achievements=s.data.achievements,
 questNavigation=NavigationCatalog.QuestTargets(s,questGivers),availableQuests=not Config.ResonanceLayout and s.data.availableQuests or {},quests=not Config.ResonanceLayout and s.data.quests or {},collected=s.collected,activeQuest=s.activeQuest,questAttempt=s.activeQuest and s.questAttempt or nil,questStep=step,questTime=soccer and soccer.remaining or s.questDeadline and math.max(0,math.ceil(s.questDeadline-os.clock())) or 0,
 health=h and math.ceil(h.Health) or Config.HealthForLevel(s.data.level),maxHealth=Config.HealthForLevel(s.hallDuel and s.hallDuel.level or s.data.level),inWarZone=not s.pveOnly and r and Config.InArena(r.Position) or false,
 voiceEligible=VoiceEligibility.Allowed(s.voiceEligibility,os.clock()),voiceStatus=VoiceEligibility.Status(s.voiceEligibility,os.clock()),
 micReady=s.micReady,
 hallCard=s.hallCard,
 hallDuelBlocker=Config.ResonanceLayout and World and World.Duels and World.Duels:Requirement(p,os.clock()) or nil,
 conversation=conversation,settings=s.data.settings,devAccess=Access.IsAuthorized(p,game.CreatorType,game.CreatorId,RunService:IsStudio(),game.GameId,game.PlaceId),savingAvailable=s.canSave and not s.testBaseline,savingDelayed=s.saveDelayed==true,recoveryWarning=s.recoveryWarning==true,testSession=s.testBaseline~=nil,flying=s.flight~=nil,
 testCodeWait=messageKey=="testCode" and math.ceil(s.nextTestAttempt-os.clock()) or nil,
 testCodeAvailable=Access.HasPrompt(game.CreatorType,game.CreatorId,RunService:IsStudio(),game.GameId,game.PlaceId),
 testBeamAvailable=s.testBeamAvailable==true,testBeamDamageAvailable=s.testBeamAvailable==true,
 testBeamLevel=s.testBeam and s.testBeam.level,testBeamEffectivePower=s.testBeam and s.testBeam.effectivePower,
 testBeamActive=s.testBeam~=nil,testBeamPower=s.testBeam and s.testBeam.power or 0,testBeamCooldown=math.max(0,(s.testBeamReadyAt or 0)-os.clock()),message=message,messageUrgent=messageUrgent==true,messageKey=(messageKey=="save" or messageKey=="questClaim" or messageKey=="questReceipt" or messageKey=="trainingReceipt" or messageKey=="bossReceipt" or messageKey=="gearReceipt" or messageKey=="knockout" or messageKey=="levelStats" or messageKey=="welcome") and messageKey or nil}
 -- Keep transient court instructions out of the general notice queue.
 if messageKey=="nickInstruction" then packet.nickInstruction=message;packet.message=nil end
 if packet.messageKey=="bossReceipt" and not packet.testSession then packet.bossReward=bossReward end
 -- Only the owner receives this snapshot. Keep personal totals off public attributes.
 if s.records then packet.records=s.records:Snapshot() end
 if changedOnly and StateSnapshot.Equal(packet,s.lastStatePacket) then return end
 local snapshot=StateSnapshot.Copy(packet)
 -- Timestamp only outgoing packets. Time alone does not change the boost ledger.
 if packet.testBeamCooldown>0 then
  packet.testBeamReadyAt=workspace:GetServerTimeNow()+math.max(0,s.testBeamReadyAt-os.clock())
 end
 packet.shop.serverNow=os.time()
 stateRemote:FireClient(p,packet)
 s.lastStatePacket=snapshot
end
-- No remote can enqueue voice checks. Retry state belongs only to live sessions;
-- at most eight actual API calls exist, with one new start per quarter-second.
local voiceRequestBudget={inFlight=0,nextStart=0}
local function stepVoiceEligibility(p: Player,s,now: number): ()
 if closing or sessions[p]~=s or not p.Parent then return end
 VoiceEligibility.MarkWaiting(s.voiceEligibility,now)
 local status=VoiceEligibility.Status(s.voiceEligibility,now)
 if not VoiceEligibility.Allowed(s.voiceEligibility,now) then
  local active=s.sustained and s.sustained.protocol.active
  if active and not active.holdPvE then cancelSustained(p,s,now) end
  if s.voice.capture then VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0) end
 end
 if status~=s.voiceEligibilityStatus then s.voiceEligibilityStatus=status;state(p) end
end
local function voiceRequestCurrent(p,identity,token,now)
 local s=sessions[p];local eligibility=s and s.voiceEligibility
 return not closing and p.Parent~=nil and eligibility~=nil and eligibility.identity==identity
  and eligibility.pending~=nil and eligibility.pending.token==token and now<eligibility.pending.deadline
end
local function runVoiceRequest(p,identity,token)
 -- No session/profile local or closure is retained across the engine yield.
 local ok,result=false,nil
 if voiceRequestCurrent(p,identity,token,os.clock()) then
  ok,result=pcall(VoiceChatService.IsVoiceEnabledForUserIdAsync,VoiceChatService,p.UserId)
 end
 -- Deadline/departure never releases an in-flight call prematurely.
 voiceRequestBudget.inFlight-=1
 local s=sessions[p]
 if closing or not p.Parent or not s or s.voiceEligibility.identity~=identity then return end
 VoiceEligibility.Complete(s.voiceEligibility,token,os.clock(),ok,result)
 stepVoiceEligibility(p,s,os.clock())
end
local function dispatchVoiceEligibility(now)
 if closing or voiceRequestBudget.inFlight>=VoiceEligibility.MaxConcurrent or now<voiceRequestBudget.nextStart then return end
 -- Oldest due first; new joins use their arrival time, not zero. No persistent
 -- roster/queue retains departed sessions, and retrying users cannot jump ahead.
 local chosen,dueAt
 for p,s in pairs(sessions) do
  local due=VoiceEligibility.DueAt(s.voiceEligibility)
  if p.Parent and due and due<=now and (not dueAt or due<dueAt or (due==dueAt and p.UserId<chosen.UserId)) then chosen=p;dueAt=due end
 end
 if not chosen then return end
 local eligibility=sessions[chosen].voiceEligibility
 voiceRequestBudget.inFlight+=1;voiceRequestBudget.nextStart=now+VoiceEligibility.StartInterval
 local token=VoiceEligibility.Poll(eligibility,now)
 if not token then voiceRequestBudget.inFlight-=1;return end
 task.spawn(runVoiceRequest,chosen,eligibility.identity,token)
end
Commerce.Start(function(p)
 local s=sessions[p]
 return s~=nil and s.canSave and not s.testBaseline and not localFixture and not RunService:IsStudio()
end,state)
-- VIP adds one point per ten base points, independent of timed boosts.
-- Keep sub-point remainders per currency in this session only.
local function rewardAmount(p,s,kind,amount)
 -- Timed and permanent XP are alternatives. VIP adds its share of the
 -- original base below. Fixed grants continue to bypass this helper.
 local permanent=kind=="xp" and Entitlements.HasDoubleXP and Entitlements.HasDoubleXP(p)
 local reward=math.max(0,math.floor(amount*(permanent and 2 or Commerce.Multiplier(p,kind))))
 if amount<=0 or not Entitlements.HasEncore(p) then return reward end
 local carry=s.vipRemainder or {}
 s.vipRemainder=carry
 local points=(carry[kind] or 0)+math.floor(amount)
 carry[kind]=points%10
 return reward+math.floor(points/10)
end
local function coins(p,amount)
 local s=sessions[p];if not s then return 0 end
 local reward=rewardAmount(p,s,"coins",amount)
 local before=s.data.coins
 s.data.coins=math.min(1000000000,s.data.coins+reward)
 if s.journey and s.data.coins>before then s.journey("Reward") end
 return s.data.coins-before
end
local function syncHealth(p,full)
 local s=sessions[p];local _,_,h=parts(p);if not s or not h then return end
 if s.hallDuel then return end
 local maximum=Config.HealthForLevel(s.data.level);local gain=maximum-h.MaxHealth
 h.MaxHealth=maximum;h.Health=full and maximum or math.clamp(h.Health+gain,1,maximum)
end
local function xp(p,amount,fixed)
 local s=sessions[p];if not s then return 0 end
 local d=s.data;if d.level>=Config.MaxLevel then return 0 end
 local credited=fixed and amount or rewardAmount(p,s,"xp",amount)
 d.xp+=credited;local before=d.level
 while d.level<Config.MaxLevel and d.xp>=Config.XPToNext(d.level) do d.xp-=Config.XPToNext(d.level);d.level+=1 end
 if d.level==Config.MaxLevel then credited-=d.xp;d.xp=0 end
 if s.journey and credited>0 then
  s.journey("Reward")
  if before<10 and d.level>=10 then s.journey("Level") end
 end
 if d.level>before then
  syncHealth(p,false)
  local unlockedBeam
  for _,style in ipairs(Config.Sounds) do
   if style.level>before and style.level<=d.level then unlockedBeam=style.name end
  end
  local unlock=unlockedBeam and " · Unlocked "..unlockedBeam or ""
  local stats=VoiceCombat.Stats(d.level,1,false)
  if unlockedBeam then s.milestone=unlockedBeam.." unlocked!" end
  state(p,string.format("Level %d%s · %d HP · %.1f max DPS",d.level,unlock,stats.health,stats.maxDps),nil,false,"levelStats")
 end
 return credited
end
local function questProgress(p,event,amount,progressMessage)
 if Config and Config.ResonanceLayout then return end
 local s=sessions[p];if not s or not s.activeQuest then return end
 if s.hallDuel then return end
 local q=Config.GetQuest(s.activeQuest);if not q or q.retired==true or q.event~=event then return end
 local v=s.data.quests[q.id];if not v or v.claimed or v.progress>=q.goal then return end
 v.progress=math.min(q.goal,v.progress+(amount or 1))
 if s.journey and v.progress==q.goal then s.journey("Complete",q.event) end
 if v.progress==q.goal then state(p,"Quest complete! Claim your reward in Quests.",nil,false,"questClaim")
 else state(p,progressMessage) end
end
local function confirmBeamDodge(target,now)
 questProgress(target,"Evade")
 local s=sessions[target]
 -- The hit resolver deduplicates per cast. The visual cue has a separate throttle.
 if s and s.records then s.records:Add("dodges") end
 if not s or now<(s.nextBeamDodgeCueAt or 0) then return end
 local _,_,humanoid=parts(target)
 if not humanoid then return end
 s.nextBeamDodgeCueAt=now+1
 effect:FireClient(target,"BeamDodged",humanoid)
end
local function combatChallenge(p,id,quiet)
 local s=sessions[p];if not s then return 0,0 end
 local reward,name,goal=Config.Progression.Advance(s.data.combatChallenges,id,s.data.level)
 local credited=0
 if reward>0 then
  credited=xp(p,reward)
  if not quiet then state(p,name.." · +"..credited.." XP · challenge renewed") end
 end
 return reward,credited,goal
end
local function sameCombatMode(a,b)
 if a and b and (a.hallDuel or b.hallDuel) then
  return a.hallDuel==b.hallDuel and a.hallDuel.phase=="live"
 end
 return a~=nil and b~=nil and not a.flight and not b.flight and (a.testBaseline~=nil)==(b.testBaseline~=nil)
end
local function canDamageBots(s)
 -- Both live and local tests keep sandbox HP separate from shared NPCs.
 return s~=nil and not s.flight and s.testBaseline==nil
end
-- Ledger ownership uses an opaque session token, never a profile/session table.
local function recordCredit(ledger,p,damage,maximum,now)
 local s=sessions[p];if not s or type(s.rewardIdentity)~="table" or damage<=0 then return end
 local previous=ledger[p.UserId]
 Credit.Add(ledger,p.UserId,damage,now,maximum)
 local entry=ledger[p.UserId]
 if entry and entry~=previous then
  entry.rewardIdentity=s.rewardIdentity;entry.rewardTest=s.testBaseline~=nil
 elseif entry and (entry.rewardIdentity~=s.rewardIdentity or entry.rewardTest~=(s.testBaseline~=nil)) then
  -- Keep damage in the denominator, but never inherit another session/mode's credit.
  entry.rewardIdentity=false
 end
end
local function awardCombatKO(ledger,finisher,targetLevel,maximum,pool,now,victim,tier)
 local fs=sessions[finisher]
 if not fs or (victim and not sameCombatMode(fs,sessions[victim])) or (not victim and not canDamageBots(fs)) then table.clear(ledger);return end
 local attribution=table.clone(ledger)
 local shares,meaningful=Credit.Split(ledger,finisher.UserId,now,maximum)
 for id,share in pairs(shares) do
  local recipient=Players:GetPlayerByUserId(id);local rs=recipient and sessions[recipient]
  local entry=attribution[id]
  if victim and rs and rs.pveOnly then continue end
  if not rs or type(rs.rewardIdentity)~="table" or not entry or entry.rewardIdentity~=rs.rewardIdentity or entry.rewardTest~=(rs.testBaseline~=nil) or not sameCombatMode(rs,fs) then continue end
  local factor=Config.Progression.RewardFactor(rs.data.level,tier and TrainingRules.RewardLevel(tier,rs.data.level) or targetLevel)
  local repeatFactor=victim and Credit.RepeatFactor(rs.testBaseline and testRewardHistory or rewardHistory,id,victim.UserId,now) or 1
  local reward=math.floor(pool*share*factor*repeatFactor)
  local hallKnockout=Config.ResonanceLayout~=nil and victim~=nil and recipient==finisher
  if reward>0 then
   if rs.records then
    if recipient==finisher then
     if victim then rs.records:Add("pvpWins")
     elseif tier then rs.records:Add("trainerWins") end
    elseif meaningful[id] then rs.records:Add("assists") end
   end
   local underdog=targetLevel>=rs.data.level
   local credited=xp(recipient,reward)
   local coinCredit=coins(recipient,math.floor((victim and 20 or 5)*share*factor*repeatFactor))
   if victim and recipient==finisher and underdog then questProgress(recipient,"Underdog") end
   if victim and recipient~=finisher and underdog and meaningful[id] then questProgress(recipient,"ArenaAssist") end
   local bonus,bonusXP,goal=0,0,nil
   if tier and factor>=.5 and meaningful[id] then
    bonus,bonusXP,goal=combatChallenge(recipient,"fighters",true)
   end
   local summary=recipient==finisher and "KO" or "Assist"
   if tier then summary=tier.name..(recipient==finisher and " defeated" or " assist") end
   local receipt=tier and (credited+bonusXP>0 or coinCredit>0) and "trainingReceipt" or nil
   local challengeNote=bonus>0 and " · challenge completed & renewed" or ""
   if bonusXP>0 then
    challengeNote="\nChallenge renewed · +"..bonusXP.." XP included"
   elseif bonus==0 and goal and receipt and rs.data.level<Config.Progression.MaxLevel then
    challengeNote=string.format("\nFighters %d/%d · Bonus XP at %d",rs.data.combatChallenges.fighters,goal,goal)
   end
   state(recipient,summary.." · +"..(credited+bonusXP).." XP"..((tier or coinCredit>0) and " · +"..coinCredit.." coins" or "")
    ..(factor<1 and " · weaker opponent" or "")..challengeNote,nil,hallKnockout,receipt)
  elseif recipient==finisher then state(recipient,"KO · no reward awarded",nil,hallKnockout) end
 end
end
local function stopQuest(p)
 local s=sessions[p];if not s then return end
 s.nickRetry=nil
 Soccer.Cancel(p);QuestLifecycle.Clear(s,Config.GetQuest)
end
local function protect(p,s)
 s.apronPrevious=nil -- A knockout or respawn can legitimately land inside the cyan area.
 s.apronBlocked=nil
 if s.damageSummary then clearDamageSummary(p,s) end
 if s.testBeam then testBeamEnd(p,s,os.clock()) end
 s.credit={}
 cancelSustained(p,s,os.clock())
 VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0)
 s.protectedUntil=os.clock()+Config.SpawnProtection
 p:SetAttribute("ProtectionEnds",workspace:GetServerTimeNow()+Config.SpawnProtection)
 local c=p.Character;if c then local oldField=c:FindFirstChild("SpawnProtection");if oldField then oldField:Destroy() end
  local f=Instance.new("ForceField");f.Name="SpawnProtection";f.Parent=c
  task.delay(Config.SpawnProtection,function() if f.Parent then f:Destroy() end end)
 end
end
local function resetMovement(p,s,h,root)
 -- Detach only this avatar before relocating; a seat weld can otherwise keep
 -- the rescued character attached to anchored furniture.
 local seat=h.SeatPart
 if seat and p.Character then
  for _,weld in ipairs(seat:GetChildren()) do
   if weld:IsA("Weld") and weld.Name=="SeatWeld" and weld.Part1 and weld.Part1:IsDescendantOf(p.Character) then weld:Destroy() end
  end
 end
 h.Sit=false
 s.dodgingUntil=0;s.knockedUntil=0;s.jumpOriginY=nil;s.sprintRequested=false
 if s.echoBoard then s.echoBoard=nil;p:SetAttribute("EchoBoardRiding",false) end
 p:SetAttribute("DodgeEnds",0);p:SetAttribute("DodgeStarted",0);p:SetAttribute("KnockdownEnds",0);p:SetAttribute("Sprinting",false)
 h.PlatformStand=false;h.AutoRotate=true
 if root then
  root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
  if not root.Anchored then root:SetNetworkOwnershipAuto() end
 end
end
local function eject(p,h,attackerName)
 local s=sessions[p];local character=p.Character;local root=character and character:FindFirstChild("HumanoidRootPart")
 h.Health=Config.HealthForLevel(s.data.level)
 resetMovement(p,s,h,root)
 character:PivotTo(World.SafeSpawn);protect(p,s)
 s.nextHeal=os.clock()+Config.HealQuietSeconds
 local message=attackerName and (attackerName.." knocked you out") or "Knocked out"
 state(p,message.." · back at "..(World.SafeSpawnLabel or "the safe hub"),nil,true,"knockout")
end
local function audible(c,origin,target,targetModel)
 local ignore={c,targetModel}
 if Config.ResonanceLayout then
  local source=sessions[Players:GetPlayerFromCharacter(c)]
  for player,other in sessions do
   if player.Character and source and other.hallDuel~=source.hallDuel then
    table.insert(ignore,player.Character)
   end
  end
 end
 -- A PvE player cannot screen a duel. A party beam still respects map cover.
 if bosses and bosses.roster then
  local source=sessions[Players:GetPlayerFromCharacter(c)]
  for player,other in sessions do
   if player.Character and (other.pveOnly or (source and source.pveOnly)) then table.insert(ignore,player.Character) end
  end
 end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances=ignore;params.RespectCanCollide=true
 local hit=workspace:Raycast(origin,target-origin,params)
 return hit==nil,hit
end
-- Preserve the root sightline. A head- or foot-height graze also has to
-- reach its own contact plane without shooting through cover.
local function actorHit(character,origin,direction,length,width,targetPosition,model)
 local landed,offset=Rules.InBeam(origin,direction,targetPosition,length,width,1,1.5)
 if not landed then return false end
 local clear,hit=audible(character,origin,targetPosition,model)
 if not clear or offset==0 then return clear,hit end
 return audible(character,origin,targetPosition+Vector3.new(0,offset,0),model)
end
-- The server resolves a single hit per boss. Never trust a client-supplied body part.
local function bossInBeam(boss,c,origin,direction,length,width)
 local depth,sample=bossRules.BodyHit(boss.model,origin,direction,length,width)
 if depth~=nil and audible(c,origin,sample,boss.model) then return sample end
 return nil
end
local function canCapture(p,s,now,holdPvE)
 if s.flight or s.testBeam or s.echoBoard or s.portalTransfer then return false end
 local _,r,h=parts(p)
 local bot=s.conversationBot
 if r and bot and bot.alive and bot.root.Parent and bot.talkingTo==p and (bot.socialUntil or 0)>now
  and (bot.root.Position-r.Position).Magnitude<=14 then return false end
 if not r or not h or h.PlatformStand or now<s.protectedUntil or now<s.dodgingUntil or now<(s.knockedUntil or 0) then return false end
 if holdPvE then
  -- HoldBegin is only an input choice. Never take level or mastery from a packet.
  if hasVoiceMastery(p,s) then
   if Config.ResonanceLayout and not Config.InArena(r.Position) then return false end
   return true,true
  end
  return not Config.ResonanceLayout and not Config.InArena(r.Position) and not s.grouped
 end
 return s.micReady and VoiceEligibility.Allowed(s.voiceEligibility,now)
end
local function attackOrigin(c,r)
 local head=c:FindFirstChild("Head")
 if head and head:IsA("BasePart") and (head.Position-r.Position).Magnitude<5 then return head.Position end
 return r.Position+Vector3.new(0,1,0)
end
local function beamObstruction(c,origin,direction,range,players)
 local exclude={c};for _,bot in ipairs(World.Bots) do table.insert(exclude,bot.model) end
 for _,other in ipairs(players) do if other.Character then table.insert(exclude,other.Character) end end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances=exclude;params.RespectCanCollide=true
 return workspace:Raycast(origin,direction*range,params)
end
-- Personal bosses already live in private rooms. Residents and trainers are
-- shared, so rehearsal hits use per-session HP, never a shared KO or ledger.
local function privatePve(p,s)
 return s and type(s.testBaseline)=="table" and not s.flight and not s.grouped and toolAuthorized(p)
end
local function practiceTarget(s,bot,position,c,origin,direction,length,width,now)
 local record=s.practiceBots and s.practiceBots[bot]
 return bot.alive and bot.root.Parent and (not record or now>=record.readyAt)
  and (not bot.training or (position-bot.start).Magnitude<=TrainingRules.Radius)
  and actorHit(c,origin,direction,length,width,bot.root.Position,bot.model)
end
local function practiceHit(p,s,bot,damage,now)
 if not privatePve(p,s) or not bot.alive or not bot.root.Parent or damage<=0 then return 0 end
 local maximum=bot.maxHealth or Config.BotMaxHealth
 s.practiceBots=s.practiceBots or {}
 local record=s.practiceBots[bot]
 if record and now<record.readyAt then return 0 end
 if not record or record.health==0 then
  record={health=maximum,readyAt=0}
  s.practiceBots[bot]=record
 end
 local actual=math.min(record.health,damage)
 record.health-=actual
 -- Practice HP and retaliation belong to this tester. Never claim the
 -- shared trainer's target, cooldown, animation, reward or credit ledger.
 if bot.training and record.health>0 and actual>0 and not (s.practiceTrainer and s.practiceTrainer.strike and s.practiceTrainer~=record) then
  record.source=bot
  record.lastTrainingHit=now
  s.practiceTrainer=record
 end
 if record.health==0 then record.readyAt=now+Config.BotRespawnSeconds end
 effect:FireClient(p,"PracticeHealth",bot.model,record.health,maximum,p.Character)
 return actual,record.health==0
end
-- Dedicated sandbox targets. Normal combat keeps its own resolver, credit
-- ledger and rewards; do not call those from a Test Beam.
local function resolveTestBeam(p,s,ctx,direction,stats,now)
 if type(s.testBaseline)~="table" or s.flight or now<s.protectedUntil then return end
 local inArena=not s.pveOnly and Config.InArena(ctx.root.Position)
 local isolated=privatePve(p,s)
 if not inArena and not isolated then return end
 local ids,details={},{}
 local players=Players:GetPlayers()
 local obstruction=beamObstruction(ctx.character,ctx.origin,direction,stats.range,players)
 local length=obstruction and obstruction.Distance or stats.range
 details.length=length
 -- Step may retire the test cast before applying its last damage tick.
 details.castLevel=s.testBeam and s.testBeam.level
 if inArena then
  for _,target in ipairs(players) do
   local ts=sessions[target]
   if target~=p and ts and not ts.pveOnly and type(ts.testBaseline)=="table" and not ts.flight and toolAuthorized(target) then
    local c,r,h=parts(target)
    if r and Rules.CanTarget(ctx.root.Position,r.Position,ts.protectedUntil,now,stats.range+2)
     and now>=ts.dodgingUntil
     and actorHit(ctx.character,ctx.origin,direction,length,stats.width,r.Position,c) then
     local id="player:"..target.UserId
     table.insert(ids,id);details[id]={player=target,session=ts,humanoid=h}
    end
   end
  end
 end
 if isolated then
  for _,bot in ipairs(World.Bots) do
   if practiceTarget(s,bot,ctx.root.Position,ctx.character,ctx.origin,direction,length,stats.width,now) then
    local id="practice:"..bot.id
    table.insert(ids,id);details[id]={practice=bot}
   end
  end
 end
 if isolated and bosses then
  for _,boss in ipairs(bosses:List(p)) do
   if bosses:CanHit(boss,p,now) and bossInBeam(boss,ctx.character,ctx.origin,direction,length,stats.width) then
    local id="boss:"..boss.spec.id
    table.insert(ids,id);details[id]={boss=boss}
   end
  end
 end
 return ids,details
end
local function applyTestBeam(p,s,now,hits,details)
 if not hits or not details then return end
 local total=0;local numberCount=0
 for _,hit in ipairs(hits) do
  local target=details[hit.id]
  if not target then continue end
  if target.practice then
   local bot=target.practice
   local actual,ko=practiceHit(p,s,bot,hit.damage,now)
   total+=actual
   if ko and details.castLevel then beamVictory(p,s,bot.root.Position,details.castLevel) end
   if publishDamageNumber(numberCount<8 and p or nil,nil,bot.model,actual,bot.root.Position) then numberCount+=1 end
   continue
  end
  if target.boss then
   if privatePve(p,s) then
    local boss=target.boss
    local position=boss.root and boss.root.Position
    local actual=bosses:Hit(boss,p,hit.damage,now)
    total+=actual
    if actual>0 and boss.health<=0 and details.castLevel then beamVictory(p,s,position,details.castLevel) end
    if publishDamageNumber(numberCount<8 and p or nil,nil,boss.views and boss.views[p] or boss.model,actual,position) then numberCount+=1 end
   end
   continue
  end
  local ts,h=target.session,target.humanoid
  local actual=math.min(hit.damage,h.Health)
  if actual<=0 then continue end
  total+=actual;ts.nextHeal=now+Config.HealQuietSeconds;ts.lastTravelCombatAt=now
  local model,root=parts(target.player)
  local position=root and root.Position
  if publishDamageNumber(numberCount<8 and p or nil,target.player,model,actual,position) then numberCount+=1 end
  if h.Health<=actual then
   if details.castLevel then beamVictory(p,s,position,details.castLevel) end
   eject(target.player,h)
  else h.Health-=actual end
 end
 if total>0 then
  s.nextHeal=now+Config.HealQuietSeconds
  recordDamage(p,s,now,total)
 end
end
local function stepTestBeam(p,s,now)
 local preview,ended,hits,details=testBeam.Step(p,s,Access.IsAuthorized(p,game.CreatorType,game.CreatorId,RunService:IsStudio(),game.GameId,game.PlaceId),localFixture,now,function(ctx,direction,stats,at)
  return resolveTestBeam(p,s,ctx,direction,stats,at)
 end)
 applyTestBeam(p,s,now,hits,details)
 if ended then testBeamEnd(p,s,now,true);state(p) end
 return preview,details
end
local function sustainedContext(p,s,now,holdPvE)
 local allowed,mastered=canCapture(p,s,now,holdPvE)
 if not allowed then return nil end
 local c,r=parts(p)
 local style=Config.GetSound(s.data.sound)
 if not style or style.level>s.data.level then return nil end
 if s.hallDuel then
  local m=s.hallDuel
  if m.phase~="live" or now>=m.deadline or not m:Inside(r.Position) then return nil end
  return {player=p,character=c,origin=attackOrigin(c,r),position=r.Position,
   holdPvE=holdPvE==true,voiceMastery=mastered==true,
   level=m.level,gearMultiplier=1,amplifier=false,megaphone=false}
 end
 return {player=p,character=c,origin=attackOrigin(c,r),position=r.Position,holdPvE=holdPvE==true,
  voiceMastery=mastered==true,
  level=s.data.level,gearMultiplier=Config.Gear.Multiplier(s.data),amplifier=s.data.amplifierEquipped,megaphone=s.data.megaphoneEquipped}
end
local function resolveSustained(ctx,direction,stats,now)
 local ids,details,dodged={},{},{}
 if ctx.pveStance and not Config.ResonanceLayout and not Config.InArena(ctx.position) then
  VoiceCombat.WithStance(stats,ctx.pveStance)
  ids.sharedBudget=true
 end
 local bodyBlocked=false
 local function add(id,detail)
  if not details[id] then table.insert(ids,id);details[id]=detail end
 end
 local players=Players:GetPlayers()
 local obstruction=beamObstruction(ctx.character,ctx.origin,direction,stats.range,players)
 local length=obstruction and obstruction.Distance or stats.range
 local beam={origin=ctx.origin,direction=direction,length=length,width=stats.width,power=stats.power,
  obstruction=obstruction,dodged=dodged,bodyBlocked=false}
 -- A resident walking across the speaker drill must not take damage.
 if World.SoundCheck then
  beam.soundCheck=World.SoundCheck.Resolve(beam)
  if beam.soundCheck=="hit" then return ids,details,beam end
 end
 if (not ctx.holdPvE or ctx.voiceMastery) and Config.InArena(ctx.position) then
  for _,p in ipairs(players) do
   local ts=sessions[p];local c,r,h=parts(p)
   if p~=ctx.player and sameCombatMode(sessions[ctx.player],ts) and not sessions[ctx.player].pveOnly and not ts.pveOnly and r and Rules.CanTarget(ctx.position,r.Position,ts.protectedUntil,now,stats.range+2) then
    local clear,hit=actorHit(ctx.character,ctx.origin,direction,length,stats.width,r.Position,c)
    if clear then
     if now<ts.dodgingUntil then table.insert(dodged,p)
     else add("player:"..p.UserId,{player=p,session=ts,humanoid=h}) end
    elseif hit and h and now>=ts.dodgingUntil then
     local ancestor=hit.Instance
     while ancestor and ancestor~=workspace do
      local blocker=ancestor:IsA("Model") and Players:GetPlayerFromCharacter(ancestor)
      if blocker and blocker~=p and blocker~=ctx.player and blocker.Character==ancestor then
       bodyBlocked=true
       if now>=(ts.nextBeamBodyBlockCueAt or 0) then
        ts.nextBeamBodyBlockCueAt=now+1
        effect:FireClient(p,"BeamBodyBlocked",h)
       end
       break
      end
      ancestor=ancestor.Parent
     end
    end
   end
  end
 end
 if not ctx.holdPvE and Config.ObjectDestruction==true and obstruction then
  local model=obstruction.Instance
  while model and not Destruction.objects[model] do model=model.Parent end
  local id=model and model:GetAttribute("ObjectId")
  if type(id)=="string" and not model:GetAttribute("Destroyed") then add("object:"..id,{object=model}) end
 end
 local session=#World.Bots>0 and sessions[ctx.player]
 local practice=session and not canDamageBots(session) and privatePve(ctx.player,session)
 for _,bot in ipairs(World.Bots) do
  if canDamageBots(sessions[ctx.player]) and bot.alive and bot.root.Parent and (not ctx.holdPvE or ctx.voiceMastery or bot.training)
   and (not bot.training or (ctx.position-bot.start).Magnitude<=TrainingRules.Radius)
   and actorHit(ctx.character,ctx.origin,direction,length,stats.width,bot.root.Position,bot.model) then
   add("bot:"..tostring(bot.id),{bot=bot})
  elseif practice and (not ctx.holdPvE or ctx.voiceMastery or bot.training) and practiceTarget(session,bot,ctx.position,ctx.character,ctx.origin,direction,length,stats.width,now) then
   add("practice:"..bot.id,{bot=bot,practice=true})
  end
 end
 if bosses then
  for _,boss in ipairs(bosses:List(ctx.player)) do
   local sample=bosses:CanHit(boss,ctx.player,now) and bossInBeam(boss,ctx.character,ctx.origin,direction,length,stats.width)
   if sample then
    add("boss:"..boss.spec.id,{boss=boss,bossContact=sample})
   end
  end
 end
 beam.bodyBlocked=bodyBlocked
 return ids,details,beam
end
local function clearTrainingStrike(bot)
 local strike=bot.strike
 bot.strike=nil
 if strike then
  if bot.source then strike.character:SetAttribute("PracticeWindupEnds",nil)
  else bot.model:SetAttribute("TrainingWindupEnds",nil) end
 end
 if strike and strike.warning then strike.warning:Destroy() end
 if strike and strike.cueUntil and strike.character:GetAttribute("TrainingStrikeAt")==strike.cueUntil then
  strike.character:SetAttribute("TrainingStrikeAt",nil)
  strike.character:SetAttribute("TrainingStrikeCenter",nil)
  strike.character:SetAttribute("TrainingStrikeTier",nil)
  strike.character:SetAttribute("TrainingStrikeOrigin",nil)
  strike.character:SetAttribute("TrainingStrikeHome",nil)
 end
 return strike
end
local function restoreBot(bot)
 if not bot.model.Parent then return end
 bot.recoveryVersion=(bot.recoveryVersion or 0)+1
 clearTrainingStrike(bot)
 if bot.training then bot.model:SetAttribute("TrainingReleaseAt",nil) end
 bot.health=bot.maxHealth or Config.BotMaxHealth;bot.alive=true;bot.credit={};bot.trainingTarget=nil;World.UpdateBot(bot)
end
local function knockOutBot(bot)
 if not bot.alive then return end
 clearTrainingStrike(bot)
 if bot.training then bot.model:SetAttribute("TrainingReleaseAt",nil) end
 bot.trainingTarget=nil;bot.alive=false;bot.recoveryVersion=(bot.recoveryVersion or 0)+1
 local version=bot.recoveryVersion
 task.delay(Config.BotRespawnSeconds,function()
  if bot.model.Parent and not bot.alive and bot.recoveryVersion==version then restoreBot(bot) end
 end)
end
local function destructionHint(intent,result)
 if not result then return nil end
 if result.reason=="level" and not intent.destructionHintShown then
  intent.destructionHintShown=true
  return "This object needs beam level "..tostring(result.required).." to damage"
 end
 if not result.reason and result.destroyed and not intent.destructionBreakShown then
  intent.destructionBreakShown=true
  local name=result.model:GetAttribute("ObjectName") or result.kind or "Object"
  return name.." destroyed · repairs automatically"
 end
 return nil
end
local function defenderBearing(position,source)
 if typeof(position)~="Vector3" or typeof(source)~="Vector3" then return nil end
 local x,z=source.X-position.X,source.Z-position.Z
 local distance=math.sqrt(x*x+z*z)
 -- Very near sources can be on the opposite side of a third-person camera.
 if not VoiceCombat.IsFinite(distance) or distance<=6 then return nil end
 return Vector3.new(x/distance,0,z/distance)
end
local function stepSustained(p,s,now)
 local intent=s.sustained.intent
 local context=sustainedContext(p,s,now,intent and intent.holdPvE)
 if context and intent and intent.pveStance then
  if Config.ResonanceLayout or Config.InArena(context.position) then
   -- Entering PvP restores the standard hitbox before acquiring targets.
   -- Do not re-arm the sidegrade if this cast exits the arena again.
   intent.pveStance=nil;p:SetAttribute("SustainedStance",nil)
  else context.pveStance=intent.pveStance end
 end
 local hits,ended,details,beam=sustained.Step(s.sustained,now,context,resolveSustained)
 sustainedEnd(p,ended,now)
 if beam and not ended then
  local checking=s.soundCheck and s.soundCheck.Contact(p,s,now,beam)
  intent.evaded=intent.evaded or {}
  for _,target in ipairs(beam.dodged) do
   if not intent.evaded[target.UserId] then
    intent.evaded[target.UserId]=true
    confirmBeamDodge(target,now)
   end
  end
  -- One successful impulse per activity per scream, not five impulses per second.
  if not intent.holdPvE or intent.voiceMastery then
   if not intent.soccerHit then intent.soccerHit=Soccer.Hit(p,beam.origin,beam.direction,beam.length,beam.width,beam.power)==true end
   if not intent.volleyHit then intent.volleyHit=BeachVolley.Hit(p,beam.origin,beam.direction,beam.length,beam.width,beam.power)==true end
  end
  local noContact=not checking and #hits==0 and not intent.soccerHit and not intent.volleyHit
  local noHit=noContact and not intent.damageTotal
  local obstructed=beam.obstruction or beam.bodyBlocked
  if noContact and #beam.dodged>0 and not intent.evadeReported then
   intent.evadeReported=true
   local lastDamage=intent.damageTotal and math.floor(intent.damageTotal+.5)
   effect:FireClient(p,"SustainedEvaded",nil,p:GetAttribute("SustainedSequence"),lastDamage)
  end
  if not intent.coverReported then
   local blocked=obstructed and noContact and #beam.dodged==0
   intent.coverTicks=blocked and (intent.coverTicks or 0)+1 or nil
   if intent.coverTicks==2 then
    intent.coverReported=true
    local lastDamage=intent.damageTotal and math.floor(intent.damageTotal+.5)
    -- Never turn another player's block into a wall spark at a farther hit.
    local wall=not beam.bodyBlocked and beam.obstruction or nil
    effect:FireClient(p,"SustainedCover",wall and wall.Position,p:GetAttribute("SustainedSequence"),lastDamage,wall and wall.Normal)
   end
  end
  if not intent.openMissReported then
   local open=noHit and not obstructed and #beam.dodged==0 and not intent.coverReported and not intent.evadeReported
   intent.openTicks=open and (intent.openTicks or 0)+1 or nil
   if intent.openTicks==4 then
    intent.openMissReported=true
    effect:FireClient(p,"SustainedNoHit",nil,p:GetAttribute("SustainedSequence"))
   end
  end
  local tint
  for _,viewer in ipairs(Players:GetPlayers()) do
   local _,root=parts(viewer)
   if root and (root.Position-beam.origin).Magnitude<=180 then
    tint=tint or beamColor(p,s)
     -- Four expression strengths based on the accepted attack, shared by Hold and Mic.
     effect:FireClient(viewer,"SustainedBeam",beam.origin,p.UserId,tint,beam.direction,beam.length,beam.width,intent.audioStyleId,intent.level,s.sustained.protocol.active.sequence,p,true,p.Character,math.round(beam.power*3))
   end
  end
 end
 local dealt=0;local summaryDamage=0;local numberCount=0
 local contactPosition,contactModel,contactChosen
 for _,hit in ipairs(hits) do
  local target=details[hit.id]
  if target.player and ((intent.holdPvE and not intent.voiceMastery) or s.pveOnly or target.session.pveOnly) then continue end
  local dealtBefore=dealt
  local targetModel=(target.bot and target.bot.model) or (target.boss and target.boss.model)
  if target.boss and target.boss.views then targetModel=target.boss.views[p] end
  local targetRoot=(target.bot and target.bot.root) or (target.boss and target.boss.root)
  if target.player then
   local character=target.player.Character
   targetModel=character
   targetRoot=typeof(character)=="Instance" and character:IsA("Model") and character:FindFirstChild("HumanoidRootPart") or nil
  end
  local position=typeof(targetRoot)=="Instance" and targetRoot:IsA("BasePart") and targetRoot.Parent and targetRoot.Position
  if typeof(position)~="Vector3" or not VoiceCombat.IsFinite(position.X) or not VoiceCombat.IsFinite(position.Y) or not VoiceCombat.IsFinite(position.Z) then position=nil end
  -- Ejection can restore health and relocate a player in this same step.
  local lethalPlayer=target.player and target.humanoid.Health<=hit.damage
  if target.player then
   local ts,h=target.session,target.humanoid
   local actual=math.min(hit.damage,h.Health);dealt+=actual
   if actual>0 then ts.lastTravelCombatAt=now end
   if not s.hallDuel then
    ts.credit=ts.credit or {};recordCredit(ts.credit,p,actual,h.MaxHealth,now)
   end
   ts.nextHeal=now+Config.HealQuietSeconds
   if s.hallDuel and h.Health<=hit.damage then
    s.hallDuel:Point(p)
   elseif h.Health<=hit.damage then
    awardCombatKO(ts.credit,p,ts.data.level,h.MaxHealth,Config.PlayerKOXP(ts.data.level),now,target.player)
    eject(target.player,h,p.DisplayName)
   else
    local previous=h.Health
    h.Health-=hit.damage
    if h.Health<previous and now>=(ts.nextBeamCueAt or 0) then
     -- Refresh the 1.4-second defender cue at most once per second across all beams.
     ts.nextBeamCueAt=now+1
     effect:FireClient(target.player,"SustainedDamageTaken",h,defenderBearing(position,beam and beam.origin))
    end
   end
  elseif target.practice then
   local actual,ko=practiceHit(p,s,target.bot,hit.damage,now)
   dealt+=actual
   if ko then beamVictory(p,s,position,intent.level) end
  elseif target.boss then
   dealt+=bosses:Hit(target.boss,p,hit.damage,now)
  elseif target.object then
   local previous=target.object:GetAttribute("ObjectHealth") or 0
   local result=Destruction.Damage(target.object,intent.level,hit.damage)
   local hint=destructionHint(intent,result);if hint then state(p,hint) end
   if result and not result.reason then dealt+=math.max(0,previous-result.health) end
   if result and result.destroyed then
    effect:FireAllClients("Break",result.position,beamColor(p,s))
   end
  else
   local bot=target.bot
   dealt+=math.min(hit.damage,bot.health)
   if hit.firstHit then
    intent.crowdHits=(intent.crowdHits or 0)+1
    if intent.crowdHits==3 then questProgress(p,"Crowd") end
   end
   if bot.training then
    recordCredit(bot.credit,p,math.min(hit.damage,bot.health),bot.maxHealth,now)
    bot.trainingTarget=p;bot.lastTrainingHit=now
    if intent.holdPvE then s.holdTrainerUntil=now+TrainingRules.ResetAfter end
   end
   bot.health=math.max(0,bot.health-hit.damage)
   local ko=bot.health==0
   if ko then
    if bot.training then awardCombatKO(bot.credit,p,bot.training.level,bot.maxHealth,bot.training.xp,now,nil,bot.training) end
    knockOutBot(bot)
   elseif hit.firstHit then World.ReactToScream(bot,context.position) end
   World.UpdateBot(bot)
   if not bot.training then
    local rewardCoins,rewardXP=SustainedRewards.Hit(intent,s.botRewards,bot.id,now,hit.firstHit,ko)
    if bosses and bosses.roster then
     bosses:ResidentHit(bot,p,dealt-dealtBefore,now,ko,intent.rewardedBots and intent.rewardedBots[bot.id]~=nil,rewardCoins,rewardXP)
    elseif rewardCoins>0 or rewardXP>0 then coins(p,rewardCoins);xp(p,rewardXP) end
   end
  end
  if not target.object then
   local actual=dealt-dealtBefore
   summaryDamage+=actual
   if publishDamageNumber(numberCount<8 and p or nil,target.player,targetModel,actual,position) then numberCount+=1 end
  end
  if dealt>dealtBefore and target.boss and s.journey then
   s.journey("Boss")
   if target.boss.health==0 then s.journey("Win") end
  end
  if dealt>dealtBefore and not contactChosen then
   -- Keep damage numbers at the root, but spark where the server checked cover.
   contactChosen=true;contactPosition=target.bossContact or position
   contactModel=(target.bot or target.boss) and targetModel or nil
  end
  if dealt>dealtBefore and (lethalPlayer or target.boss and target.boss.health==0 or target.bot and target.bot.health==0) then
   beamVictory(p,s,position,intent.level)
  end
 end
 if summaryDamage>0 then recordDamage(p,s,now,summaryDamage) end
 if s.records and summaryDamage>0 then s.records:Hit(intent,summaryDamage) end
 if s.journey and summaryDamage>0 then s.journey("Contact",intent.holdPvE) end
 if dealt>0 then
  s.nextHeal=now+Config.HealQuietSeconds
  intent.damageTotal=(intent.damageTotal or 0)+dealt
  effect:FireClient(p,"SustainedHit",contactPosition,p:GetAttribute("SustainedSequence"),math.floor(intent.damageTotal+.5),contactModel)
 end
end
local function cast(p,request)
 local s=sessions[p];local c,r=parts(p);if not s or not r or type(request)~="table" then return end
 p:SetAttribute("CaptureStarted",0)
 local now=os.clock();local style=Config.GetSound(s.data.sound)
 local aim=request.aim
 if typeof(aim)~="Vector3" or not VoiceCombat.IsFinite(aim.X) or not VoiceCombat.IsFinite(aim.Y) or not VoiceCombat.IsFinite(aim.Z) then VoiceCombat.Cancel(s.voice);return end
 local origin=attackOrigin(c,r)
 local delta=aim-origin
 if delta.Magnitude<.01 or delta.Magnitude>2048 then VoiceCombat.Cancel(s.voice);return end
 if not VoiceCombat.Release(s.voice,now,request.sequence,request.power,style~=nil and style.level<=s.data.level and canCapture(p,s,now)) then return end
 local releaseRecord={}
 if s.records then s.records:Begin(releaseRecord) end
 s.acceptedCasts=(s.acceptedCasts or 0)+1
 s.lastTravelCombatAt=now
 local sound=VoiceCombat.Stats(s.data.level,request.power,s.data.amplifierEquipped==true,s.data.megaphoneEquipped==true,Config.Gear.Multiplier(s.data))
 local direction=delta.Unit
 s.nextCast=s.voice.nextCast;p:SetAttribute("ScreamReleased",workspace:GetServerTimeNow());p:SetAttribute("CaptureStarted",0)
 local obstruction=beamObstruction(c,origin,direction,sound.range,Players:GetPlayers())
 local length=obstruction and obstruction.Distance or sound.range
 effect:FireAllClients("Scream",origin,style.id,beamColor(p,s),direction,length,sound.width,nil,nil,nil,p,true,c)
 Soccer.Hit(p,origin,direction,length,sound.width,sound.power)
 BeachVolley.Hit(p,origin,direction,length,sound.width,sound.power)
 local castMessage
 if obstruction then
  local result=Config.ObjectDestruction==true and Destruction.Damage(obstruction.Instance,s.data.level,sound.damage) or nil
  if result then
   if result.reason=="level" then castMessage="Requires level "..result.required
   elseif not result.reason then
    s.nextHeal=now+Config.HealQuietSeconds
    local name=result.model:GetAttribute("ObjectName") or result.kind
    castMessage=result.destroyed and name.." destroyed" or string.format("%s hit · %d durability left",name,result.health)
    if result.destroyed then effect:FireAllClients("Break",result.position,beamColor(p,s)) end
   end
  end
 end
 local hits=0;local paid=0;local playerHits=0;local evades=0;local knockoutMessage;local summaryDamage=0;local bossDamage=0;local numberCount=0
 local practice=#World.Bots>0 and not canDamageBots(s) and privatePve(p,s)
 for _,bot in ipairs(World.Bots) do
  if canDamageBots(s) and bot.alive and bot.root.Parent and (not bot.training or (r.Position-bot.start).Magnitude<=TrainingRules.Radius) and actorHit(c,origin,direction,length,sound.width,bot.root.Position,bot.model) then
   local actual=math.min(sound.damage,bot.health)
   local position=bot.root.Position
   hits+=1;summaryDamage+=actual
   if publishDamageNumber(numberCount<8 and p or nil,nil,bot.model,actual,position) then numberCount+=1 end
   if bot.training then recordCredit(bot.credit,p,math.min(sound.damage,bot.health),bot.maxHealth,now);bot.trainingTarget=p;bot.lastTrainingHit=now end
   bot.health=math.max(0,bot.health-sound.damage);local ko=bot.health==0
   if ko then
    if bot.training then awardCombatKO(bot.credit,p,bot.training.level,bot.maxHealth,bot.training.xp,now,nil,bot.training) end
    knockOutBot(bot)
   else World.ReactToScream(bot,r.Position) end
   World.UpdateBot(bot)
   if not bot.training then
    local eligible=now>=(s.botRewards[bot.id] or 0) and paid<5
    if eligible then s.botRewards[bot.id]=now+VoiceCombat.Cooldown;paid+=1 end
    local awardCoins=eligible and (ko and 5 or 2) or 0
    local awardXP=eligible and (ko and SustainedRewards.KOXP or SustainedRewards.HitXP) or 0
    if bosses and bosses.roster then bosses:ResidentHit(bot,p,actual,now,ko,eligible,awardCoins,awardXP)
    elseif eligible then coins(p,awardCoins);xp(p,awardXP) end
   end
  elseif practice and practiceTarget(s,bot,r.Position,c,origin,direction,length,sound.width,now) then
   local actual=practiceHit(p,s,bot,sound.damage,now)
   summaryDamage+=actual
   if publishDamageNumber(numberCount<8 and p or nil,nil,bot.model,actual,bot.root.Position) then numberCount+=1 end
  end
 end
 if bosses then
  for _,boss in ipairs(bosses:List(p)) do
   if bosses:CanHit(boss,p,now) and bossInBeam(boss,c,origin,direction,length,sound.width) then
    local position=boss.root and boss.root.Position
    local actual=bosses:Hit(boss,p,sound.damage,now)
    if actual>0 then bossDamage+=actual;summaryDamage+=actual;s.nextHeal=now+Config.HealQuietSeconds end
    if publishDamageNumber(numberCount<8 and p or nil,nil,boss.views and boss.views[p] or boss.model,actual,position) then numberCount+=1 end
   end
  end
 end
 if hits>=3 then questProgress(p,"Crowd") end
 if Config.InArena(r.Position) then
  for _,target in ipairs(Players:GetPlayers()) do
   local ts=sessions[target];local tc,tr,th=parts(target)
   if target~=p and sameCombatMode(s,ts) and not s.pveOnly and not ts.pveOnly and tr and Rules.CanTarget(r.Position,tr.Position,ts.protectedUntil,now,sound.range+2) and actorHit(c,origin,direction,length,sound.width,tr.Position,tc) then
    if now<ts.dodgingUntil then evades+=1;confirmBeamDodge(target,now)
    else
     local actual=math.min(sound.damage,th.Health)
     playerHits+=1;summaryDamage+=actual
     if publishDamageNumber(numberCount<8 and p or nil,target,tc,actual,tr.Position) then numberCount+=1 end
     ts.lastTravelCombatAt=now
     ts.nextHeal=now+Config.HealQuietSeconds
     ts.credit=ts.credit or {};recordCredit(ts.credit,p,math.min(sound.damage,th.Health),th.MaxHealth,now)
     if th.Health<=sound.damage then
      awardCombatKO(ts.credit,p,ts.data.level,th.MaxHealth,Config.PlayerKOXP(ts.data.level),now,target)
      eject(target,th,p.DisplayName);knockoutMessage="Player knockout"
     else
      th.Health-=sound.damage
      if sound.damage>0 and now>=(ts.nextBeamCueAt or 0) then
       ts.nextBeamCueAt=now+1
       effect:FireClient(target,"SustainedDamageTaken",th,defenderBearing(tr.Position,origin))
      end
      state(target)
     end
    end
   end
  end
 end
 if summaryDamage>0 then recordDamage(p,s,now,summaryDamage) end
 if s.records and summaryDamage>0 then s.records:Hit(releaseRecord,summaryDamage) end
 local totalHits=hits+playerHits
 if totalHits>0 then s.nextHeal=now+Config.HealQuietSeconds end
 if knockoutMessage then castMessage=knockoutMessage
 elseif totalHits>0 then castMessage=string.format("Hit %d %s · %d damage each",totalHits,totalHits==1 and "target" or "targets",sound.damage)
 elseif bossDamage>0 and not castMessage then castMessage=string.format("Boss hit · %g damage",bossDamage)
 elseif not castMessage then castMessage=evades>0 and "Beam dodged" or obstruction and "Beam stopped by cover" or "Beam missed" end
 state(p,castMessage)
end
local function finishDodge(p,s,c,r,h,started,now)
 if sessions[p]~=s or p.Character~=c or s.lastDodge~=started or not h.Parent or h.Health<=0
  or now<(s.knockedUntil or 0) or h.PlatformStand then return end
 s.dodgeStride=nil
 h.AutoRotate=true
 if r.Parent and not r.Anchored then
  -- Hand control back immediately instead of waiting for the 10 Hz movement
  -- tick. A held sprint must still have stamina and be out of recovery.
  local resume=s.sprintRequested and s.sprintCharge>0 and now>=s.sprintLockedUntil
   and not h.Sit and not h.SeatPart
  local speed=resume and Config.SprintSpeed or Config.WalkSpeed
  h.WalkSpeed=speed*(not s.hallDuel and not s.doubleSpeedOff and Entitlements.HasDoubleSpeed(p) and 2 or 1)
 end
end
local function dodge(p)
 local s=sessions[p];local c,r,h=parts(p);local now=os.clock()
 if not s or not r or r.Anchored or h.Sit or h.SeatPart or h.PlatformStand or now<s.nextDodge or now<(s.knockedUntil or 0) or h.FloorMaterial==Enum.Material.Air then return end
 -- A second, independently recharging dodge. Recheck current ownership
 -- before touching the attack. Never let charges overlap or extend evasion.
 local premium=not s.hallDuel and Entitlements.CanUseMovement(p,r.Position)
 local extra=now<(s.baseDodgeReady or 0)
 if now<s.dodgingUntil or extra and (not premium or now<(s.extraDodgeReady or 0)) then return end
 cancelSustained(p,s,now);VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0)
 if extra then s.extraDodgeReady=now+Config.DodgeCooldown
 else s.baseDodgeReady=now+Config.DodgeCooldown end
 local cooldown=math.min(s.baseDodgeReady,s.extraDodgeReady or 0)
 s.lastDodge=now;s.dodgingUntil=now+Config.DodgeDuration
 s.nextDodge=math.max(s.dodgingUntil,cooldown)
 local synced=workspace:GetServerTimeNow()
 p:SetAttribute("DodgeEnds",synced+Config.DodgeDuration)
 p:SetAttribute("DodgeReady",synced+math.max(Config.DodgeDuration,s.baseDodgeReady-now))
 p:SetAttribute("ExtraDodgeReady",synced+math.max(Config.DodgeDuration,(s.extraDodgeReady or 0)-now))
 local direction,side,front=DodgeMotion.Direction(r.CFrame)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={c};params.RespectCanCollide=true
 local sprint=s.sprintRequested and s.sprintCharge>=Config.DodgeDuration and now>=s.sprintLockedUntil
 local speed=(sprint and Config.SprintSpeed or Config.WalkSpeed)*(not s.hallDuel and not s.doubleSpeedOff and Entitlements.HasDoubleSpeed(p) and 2 or 1)
 local travel,path,carry=DodgeMotion.Budget(direction,r.AssemblyLinearVelocity,speed,Config.DodgeDistance,Config.DodgeDuration)
 local hit=workspace:Blockcast(r.CFrame,Vector3.new(2,3,2),direction*path,params)
 local distance=hit and math.max(0,hit.Distance-1) or path
 local origin=r.Position
 local _,clear=DodgeMotion.Step(workspace,r.CFrame,direction,distance,params,h)
 if clear then distance=math.max(0,clear-.25) end
 s.dodgeStride=carry>1.5
 h.AutoRotate=false
 if s.dodgeStride then
  h.WalkSpeed=speed
  if sprint then s.sprintRunning=true end
 else h.WalkSpeed=0 end
 p:SetAttribute("DodgeSide",side);p:SetAttribute("DodgeForward",front)
 p:SetAttribute("DodgeStarted",synced);p:SetAttribute("DodgeDirection",direction)
 effect:FireAllClients("Dodge",origin,p.UserId,direction,distance,synced,c,travel)
 task.spawn(function()
  local previous=r.CFrame
  while sessions[p]==s and s.lastDodge==now and p.Character==c and c.Parent and r.Parent and h.Parent
   and h.Health>0 and not r.Anchored and not h.PlatformStand and not h.Sit and not h.SeatPart
   and not s.flight and s.dodgingUntil>os.clock() do
   if r.Position~=previous.Position then
    if not DodgeMotion.Safe(workspace,origin,previous,r.Position,distance,params,h) then
     r.CFrame=previous;r.AssemblyLinearVelocity=Vector3.zero
     break
    end
    previous=r.CFrame
   end
   RunService.Heartbeat:Wait()
  end
  if sessions[p]==s and s.lastDodge==now then
   s.dodgingUntil=math.min(s.dodgingUntil,os.clock());p:SetAttribute("DodgeEnds",workspace:GetServerTimeNow())
  end
  finishDodge(p,s,c,r,h,now,os.clock())
 end)
 state(p)
end
local function closeConversation(p)
 local s=sessions[p];local bot=s and s.conversationBot
 if bot and bot.talkingTo==p then bot.talkingTo=nil;bot.socialUntil=0 end
 if s then s.conversationBot=nil end
end
local function gearAction(p,s,id,intent)
 local before=s.data.coins
 local ok,message=Config.Gear.Act(s.data,id,intent)
 local spent=ok and before-s.data.coins or 0
 if spent>0 then
  state(p,Config.Gear.Get(id).name.." equipped\n"..spent.." coins spent",nil,false,"gearReceipt");return
 end
 state(p,message,nil,not ok)
end
local function megaphone(p,s,toggle) gearAction(p,s,"Megaphone",toggle) end
local function microSpeaker(p,s,toggle) gearAction(p,s,"MicroSpeaker",toggle) end
local function vendorPurchase(p,s,arg)
 local bot=s.conversationBot;local _,root=parts(p)
 if type(arg)~="table" or not Config.Gear.Get(arg.product) or not bot or arg.npc~=bot.id or bot.role~="Vendor" or not bot.alive or not bot.root.Parent or bot.talkingTo~=p or (bot.socialUntil or 0)<=os.clock() or not root or not InteractionRules.CanReachNpc(p.Character,bot.model,14) then
  state(p,"Speak with the market vendor nearby before buying.",nil,true);return
 end
 -- No yielding between ownership check and debit: duplicate requests never charge twice.
 gearAction(p,s,arg.product,false)
end
local function talk(p,id)
 local s=sessions[p];local _,r=parts(p);if not s or not r or type(id)~="string" or os.clock()<(s.nextTalk or 0) then return end
 for _,b in ipairs(World.Bots) do if b.id==id and b.alive and b.root.Parent and InteractionRules.CanReachNpc(p.Character,b.model,14) then
  if b.training then state(p,"Stand on the pad and hit to spar. Move out of red strikes or dodge.");return end
  if b.talkingTo and b.talkingTo~=p and (b.socialUntil or 0)>os.clock() then state(p,b.name.." is speaking with someone. Try again shortly.");return end
  -- Dialogue cancellation is authoritative, even if the client stop packet
  -- is delayed or omitted. The availability gate keeps subsequent pulses out.
  cancelSustained(p,s,os.clock());VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0)
  closeConversation(p);s.conversationBot=b;b.talkingTo=p
  s.nextTalk=os.clock()+2
  local contextLine
  for _,questId in ipairs(b.questIds or {}) do
   local q=Config.GetQuest(questId);local progress=s.data.quests[questId]
   if q and progress and not progress.claimed then
    if progress.progress>=q.goal then contextLine="You finished my task! Your reward is waiting in Quests.";break
    elseif s.activeQuest==questId then
     local soccer=Soccer.Status(p)
     local deliveryStop=Config.GetDeliveryStop(s.deliveryStop)
     contextLine="For our task: "..QuestGuide.Step(q,progress.progress,s.carrying,s.raceStart~=nil,soccer and soccer.detail,deliveryStop and deliveryStop.name)
    end
   end
  end
  if not contextLine and b.name=="Nick Booty" and s.data.achievements.NickChampion then contextLine="My champion is back! I have practiced. The goal is still winning." end
  local message=b.name..": "..World.Talk(b,p,contextLine)
  if b.name=="Nick Booty" and not s.data.achievements.FoundNick then
   s.data.achievements.FoundNick=true;local foundCoins=coins(p,50);message="Hidden achievement: Found Nick Booty! +"..foundCoins.." coins. "..message
  end
  if b.questIds then
   for _,questId in ipairs(b.questIds) do s.data.availableQuests[questId]=true end
   message..=" · Tasks available in Quests"
  end
  b.socialUntil=os.clock()+20
  local choices={}
  for _,questId in ipairs(b.questIds or {}) do
   local q=Config.GetQuest(questId);local progress=s.data.quests[questId]
   if q then table.insert(choices,{id=questId,name=q.name,description=q.description,claimed=progress and progress.claimed==true,complete=progress and progress.progress>=q.goal}) end
  end
  local gardenPvp=Config.HasGardenPvp()
  local pvpHint=gardenPvp and "PvP is active in the stadium arena and on marked lower Garden terraces. Check the map for red areas." or "Player combat stays inside the central arena."
  local gardenHint=gardenPvp and "Water each flowerbed with its prompt. On the way to the beach, check the PvP status on the lower Garden terraces." or "The raised flowerbeds in Rambla Gardens need water. Use the interaction prompt beside each bed after accepting my task."
  local hints={Gardener=gardenHint,Vendor="The café sends orders along the waterfront. Collect one, then check your objective for its destination.",Soccer="I call it an assist when I miss. Your microphone can steer a training ball; softer shots give you more control.",BeachWorker="Please keep the sand clear. You can follow the promenade to the pier and the hidden courts beyond it.",Busker=gardenPvp and pvpHint or "Come for the music, stay for the beach. The central arena is the only place where players can damage each other."}
  state(p,message,{npc=b.model,name=b.name,line=message,hint=hints[b.role] or (gardenPvp and pvpHint or "Explore the courtyards, shops and waterfront. Some residents offer tasks; player combat stays inside the central arena."),quests=choices,products=b.role=="Vendor" and Config.Gear.Products(s.data) or nil});return
 end end
end
local function dev(p,command)
 if Commerce.Busy(p) then state(p,"Wait for your purchase to finish saving.");return end
 local s=sessions[p];if not s or not Access.IsAuthorized(p,game.CreatorType,game.CreatorId,RunService:IsStudio(),game.GameId,game.PlaceId) then return end
 local valid={Coins=true,XP=true,AddLevels=true,MaxLevel=true,LevelOne=true,Heal=true,Hub=true,Arena=true,Beach=true,ResetQuests=true,ResetBots=true,StudioMovement=true,Fly=true,TestPasses=true,InfiniteStamina=true}
 if type(command)~="string" or not valid[command] then return end
 if s.grouped then state(p,"Leave the party before testing.");return end
 if command=="Beach" and Config.ResonanceLayout then return end
 if command=="Fly" and not toolAuthorized(p) then return end
 if command=="InfiniteStamina" and not toolAuthorized(p) then return end
 if command=="TestPasses" and (not toolAuthorized(p) or not Entitlements.CanTestPasses(p)) then return end
 if command=="StudioMovement" and not game:GetService("RunService"):IsStudio() then return end
 if command=="ResetBots" and not localFixture then state(p,"Reset bots requires the isolated local Studio fixture; shared fights are unchanged.");return end
 if s.testBeam then testBeamEnd(p,s,os.clock()) end
 -- Freeze legitimate progress before any test mutation. Keep renewing/releasing its lease.
 if not s.testBaseline then
  cancelSustained(p,s,os.clock());VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0);s.credit={}
  s.testBaseline=Profiles.Sanitize(s.data);s.data=Profiles.Sanitize(s.data)
 end
 local c,_,h=parts(p)
 local positions={Hub=World.SafeSpawn,
  Arena=World.TestArenaSpawn or (Config.CompactCity and CFrame.new(Config.CityLayout.Teleports.Arena) or CFrame.new(0,6,0)),
  Beach=Config.CompactCity and CFrame.new(Config.CityLayout.Teleports.Beach) or CFrame.new(0,4,403)}
 if command=="InfiniteStamina" then
  s.infiniteStamina=not s.infiniteStamina
  if s.infiniteStamina then
   s.sprintCharge=Config.SprintDuration;s.sprintLockedUntil=0;s.sprintRegenAt=0
  end
  state(p,s.infiniteStamina and "Infinite stamina ON · Temporary session" or "Infinite stamina OFF · Rejoin to resume saving.")
  return
 elseif command=="TestPasses" then
  local enabled=not Entitlements.TestingPasses(p)
  if not Entitlements.SetTestPasses(p,s,enabled) then return end
  if not enabled and s.echoBoard and not Entitlements.HasEchoBoard(p) then
   s.echoBoard=nil;p:SetAttribute("EchoBoardRiding",false)
  end
  -- Preserve the original save snapshot on both transitions.
  state(p,enabled and "12 test passes ON · Open Passes to try them. No purchase." or "Test passes OFF · Rejoin to resume saving.")
  return
 elseif command=="Fly" then
  if s.flight then TestFlight.Stop(p,s,true)
  else
   cancelSustained(p,s,os.clock());VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0)
   local ok,reason=TestFlight.Start(p,s,toolAuthorized(p),flightBounds,os.clock())
   if not ok then state(p,reason or "Flight unavailable");return end
   if s.damageSummary then clearDamageSummary(p,s) end
   closeConversation(p);Soccer.Cancel(p);s.sprintRequested=false
  end
 elseif command=="Coins" then s.data.coins+=1000
 elseif command=="XP" then xp(p,500)
 elseif command=="AddLevels" then
  s.data.level=math.min(Config.MaxLevel,s.data.level+10)
  if s.data.level==Config.MaxLevel then s.data.xp=0 end
 elseif command=="MaxLevel" then s.data.level=Config.MaxLevel;s.data.xp=0
 elseif command=="LevelOne" then s.data.level=1;s.data.xp=0;s.data.sound="TinyAah"
 elseif command=="Heal" and h then h.Health=h.MaxHealth
 elseif positions[command] and c then c:PivotTo(positions[command]);protect(p,s)
 elseif command=="ResetQuests" then stopQuest(p);s.data.quests={}
 elseif command=="StudioMovement" then Entitlements.SetStudioMovement(p,not Entitlements.HasStudioMovement(p))
 elseif command=="ResetBots" then for _,b in ipairs(World.Bots) do restoreBot(b) end
 else return end
 syncHealth(p,command=="Heal");state(p,command=="Fly" and (s.flight and "Test flight ON · Camera steering · combat disabled" or "Test flight OFF · landing here") or command=="StudioMovement" and ("Studio movement test "..(Entitlements.HasStudioMovement(p) and "ON" or "OFF").." · not saved") or "Test applied · temporary progress. PvP requires another tester.")
end
World.OnVehicleSweep=function(car,previous,nextFrame)
 for player,s in pairs(sessions) do
  local character,root,humanoid=parts(player);local now=os.clock()
  if root and not s.flight and now>=s.protectedUntil and now>=(s.nextCarHit or 0) and Rules.VehicleSweep(previous*CFrame.new(0,.55,0),nextFrame*CFrame.new(0,.55,0),root.Position,Vector3.new(8,4,4.5)) then
   cancelSustained(player,s,now);VoiceCombat.Cancel(s.voice);player:SetAttribute("CaptureStarted",0)
   s.nextCarHit=now+4;s.knockedUntil=now+1.3;s.dodgingUntil=0;s.sprintRequested=false;s.nextHeal=now+Config.HealQuietSeconds
   player:SetAttribute("DodgeEnds",0);player:SetAttribute("KnockdownEnds",workspace:GetServerTimeNow()+1.3)
   local damage=math.clamp(math.floor(car.speed*1.1),15,35)
   publishDamageNumber(nil,player,character,math.min(damage,humanoid.Health),root.Position)
   if humanoid.Health<=damage then eject(player,humanoid);s.knockedUntil=0
   else
    humanoid.Health-=damage;humanoid.PlatformStand=true;humanoid.AutoRotate=false;root:SetNetworkOwner(nil)
    local direction=(nextFrame.Position-previous.Position).Unit
    local sideways=Vector3.new(0,0,car.lane%240<120 and -1 or 1)
    root.AssemblyLinearVelocity=direction*8+sideways*28+Vector3.new(0,12,0);root.AssemblyAngularVelocity=Vector3.new(0,0,4)*car.direction
    local recoveryEnds=s.knockedUntil
    task.delay(1.3,function()
     if sessions[player]==s and s.knockedUntil==recoveryEnds and player.Character==character and humanoid.Parent and humanoid.Health>0 then
      s.knockedUntil=0;player:SetAttribute("KnockdownEnds",0)
      humanoid.PlatformStand=false;humanoid.AutoRotate=true;root.AssemblyAngularVelocity=Vector3.zero
      local look=root.CFrame.LookVector;look=Vector3.new(look.X,0,look.Z);if look.Magnitude<.01 then look=Vector3.new(0,0,-1) end
      local recovered=root.Position+Vector3.new(0,2,0)
      root.AssemblyLinearVelocity=Vector3.zero
      root.CFrame=CFrame.lookAt(recovered,recovered+look)
      humanoid:ChangeState(Enum.HumanoidStateType.GettingUp);root:SetNetworkOwnershipAuto()
     end
    end)
   end
   state(player,"Traffic hit · -"..damage.." HP")
  end
 end
end
local function interactQuest(p,obj)
  if not obj.Enabled or not obj:IsDescendantOf(workspace.ScreamSimulatorWorld) then return end
  local s=sessions[p];local _,r=parts(p);local marker=obj.Parent
  if not s or s.flight or not r or not marker or not marker:IsA("BasePart") or (r.Position-marker.Position).Magnitude>12 then return end
  local kind=marker:GetAttribute("QuestAction")
  if kind=="RaceStart" and Config.CompactCity and s.data.quests.sprint and s.data.quests.sprint.claimed then
   require(script.Parent.BoardwalkDash).Join(p,sessions,parts,Entitlements,state)
   return
  end
  local markerQuest=kind=="Garden" and "garden" or kind=="Litter" and "beach"
  local markerProgress=markerQuest and s.data.quests[markerQuest]
  if markerProgress and markerProgress.claimed then return end
  local active=Config.GetQuest(s.activeQuest)
  local progress=active and s.data.quests[active.id]
  if progress and progress.claimed then return end
  if progress and progress.progress>=active.goal then state(p,"Task complete · claim your reward in Quests.",nil,false,"questClaim");return end

  if kind=="Garden" and s.activeQuest=="garden" then
   if s.collected[marker.Name] then state(p,"This bed is already watered.");return end
   s.collected[marker.Name]=true
   s.questMarkerOrigin=marker.Position
   questProgress(p,"Garden",1,"Flowers watered · thanks for helping the neighborhood!")
  elseif kind=="Litter" and s.activeQuest=="beach" then
   if s.collected[marker.Name] then state(p,"Already collected this bottle.");return end
   s.collected[marker.Name]=true
   s.questMarkerOrigin=marker.Position
   questProgress(p,"Litter")
  elseif kind=="Pickup" and s.activeQuest=="delivery" then
   if s.carrying then state(p,"You already have an order. Check your objective for its destination.");return end
   local stop=Config.DeliveryStops[math.random(1,#Config.DeliveryStops)]
   s.deliveryStop=stop.id;s.questDeadline=os.clock()+90;s.carrying=true;state(p,"Order collected · "..stop.name.." · 90s")
  elseif kind=="Dropoff" and s.activeQuest=="delivery" then
   if s.carrying and s.questDeadline and os.clock()<=s.questDeadline then
    if marker:GetAttribute("DeliveryStop")~=s.deliveryStop then local stop=Config.GetDeliveryStop(s.deliveryStop);state(p,"This order is for the "..(stop and stop.name or "assigned stop")..".");return end
    s.carrying=false;s.questDeadline=nil;s.deliveryStop=nil;questProgress(p,"Delivery")
   else state(p,"Pick up a fresh order from the café first.") end
  elseif kind=="RaceStart" and s.activeQuest=="sprint" then
   if s.raceStart then state(p,"Your race is already running. Follow the boardwalk to the finish.");return end
   s.raceStart=os.clock();s.questDeadline=s.raceStart+25;state(p,"Go! Follow the promenade east to the finish · 25s")
  elseif kind=="RaceFinish" and s.activeQuest=="sprint" then
   if s.raceStart and os.clock()-s.raceStart>=3 and s.questDeadline and os.clock()<=s.questDeadline then s.questDeadline=nil;s.raceStart=nil;questProgress(p,"Race")
   else state(p,QuestGuide.Step(active,0).." and beat 25 seconds.") end
  else state(p,"Accept the matching quest from the Quests menu first.") end
end
for _,obj in ipairs(workspace.ScreamSimulatorWorld:GetDescendants()) do
 if obj:IsA("ProximityPrompt") and obj.Parent:GetAttribute("QuestAction") then obj.Triggered:Connect(function(p) interactQuest(p,obj) end) end
end
local function boardAllowed(p,s,r,h,now)
 if Config.ResonanceLayout or not Entitlements.HasEchoBoard(p) then return false end
 if not r or not h or h.Health<=0 or r.Anchored or h.Sit or h.SeatPart or h.PlatformStand
  or s.flight or s.portalTransfer or s.testBeam
  or now<s.dodgingUntil or now<(s.knockedUntil or 0) then return false end
 -- Mount on land. An existing ride follows the character through a jump,
 -- including the short gap between the floor and state changes.
 if not s.echoBoard then
  if h.FloorMaterial==Enum.Material.Air or h.Jump then return false end
 elseif h.FloorMaterial==Enum.Material.Air then
  local motion=h:GetState()
  if motion==Enum.HumanoidStateType.Swimming or motion==Enum.HumanoidStateType.Climbing then return false end
 end
 if s.voice.capture or (s.sustained and s.sustained.protocol.active)
  or now<(s.lastTravelCombatAt or -math.huge)+4 then return false end
 return true
end
action.OnServerEvent:Connect(function(p,verb,arg)
 local s=sessions[p];if not s or type(verb)~="string" then return end
 if s.portalTransfer and verb~="Sync" then return end
 if s.hallDuel and (verb=="DevCommand" or verb=="TestBeamBegin" or verb=="DoubleSpeed") then return end
 if verb=="TestBeamStop" and arg==nil then
  local now=os.clock()
  if s.testBeam and now>=s.testBeam.started+TestBeamRules.MaxDuration then stepTestBeam(p,s,now)
  elseif testBeamEnd(p,s,now) then state(p) end
  return
 end
 if verb=="FlightStop" then if s.flight then TestFlight.Stop(p,s) end;return end
 if verb=="FlightInput" then
  if s.flight then
   if toolAuthorized(p) then TestFlight.Input(p,s,arg,os.clock()) else TestFlight.Stop(p,s) end
  end
  return
 end
 if s.flight and not (verb=="DevCommand" and arg=="Fly") and verb~="SetSettings" and verb~="Sync" then return end
 -- Validated idempotent stops must survive saturation; they grant no new action.
 if verb=="Sprint" and arg==false then s.sprintRequested=false;return end
 if verb=="EndConversation" and arg==nil then
  if s.conversationBot then closeConversation(p) end
  return
 end
 local now=os.clock()
 if verb=="SustainedStop" and s.sustained then
  local active=s.sustained.protocol.active
  -- Stop can expire state before validating; only the current sequence bypasses quota.
  if active and arg==active.sequence then
   -- A packet may reach the cap before the server loop. Resolve the old aim once.
   if now>=active.started+require(ReplicatedStorage.Shared.SustainedAttack).MaxDuration then stepSustained(p,s,now)
   else sustainedEnd(p,sustained.Stop(s.sustained,now,arg),now) end
   return
  end
 elseif verb=="CancelCast" and not s.sustained and arg==nil then
  if s.voice.capture then VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0) end
  return
 elseif verb=="MicReady" and arg==false then
  -- Graph loss cannot invalidate a separate, explicitly held input.
  local active=s.sustained and s.sustained.protocol.active
  if active and active.holdPvE then s.micReady=false;return end
  -- Clean leftover attacks too, but do not amplify repeated idle false packets.
  if s.micReady~=false or (s.sustained and s.sustained.protocol.active) or s.voice.capture then
   s.micReady=false;cancelSustained(p,s,now);VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0)
  end
  return
 end
 if s.testBeam and verb~="TestBeamPulse" and verb~="TestBeamBegin" and verb~="DevCommand" and verb~="SetSettings" and verb~="Sync" then return end
 s.requestWindow=s.requestWindow or now;s.requestCount=s.requestCount or 0
 if now-s.requestWindow>=1 then s.requestWindow=now;s.requestCount=0 end
 s.requestCount+=1;if s.requestCount>30 then return end
 if verb=="TestBeamBegin" or verb=="TestBeamPulse" then
  if s.grouped then state(p,"Leave the party before testing.");return end
  local authorized=Access.IsAuthorized(p,game.CreatorType,game.CreatorId,RunService:IsStudio(),game.GameId,game.PlaceId)
  if verb=="TestBeamPulse" then
   if s.testBeam and now>=s.testBeam.started+TestBeamRules.MaxDuration then stepTestBeam(p,s,now);return end
   local _,ended=testBeam.Pulse(p,s,authorized,localFixture,now,arg)
   if ended then testBeamEnd(p,s,now,true);state(p) end
  else
   if Commerce.Busy(p) then state(p,"Wait for your purchase to finish saving.");return end
   local ok,reason=testBeam.ValidateStart(p,s,authorized,localFixture,now,arg)
   if not ok then
    -- Do not return detailed test information to callers outside the guard.
    if TestBeamRules.Available(authorized,localFixture) then state(p,reason) end
    return
   end
   local protocol=s.sustained and s.sustained.protocol
   if (protocol and (protocol.active or now<protocol.nextStart)) or now<(s.voice.nextCast or 0) then
    state(p,"Finish the microphone attack and cooldown before Test Beam.")
    return
   end
   if not s.testBaseline then s.testBaseline=Profiles.Sanitize(s.data);s.data=Profiles.Sanitize(s.data);s.credit={} end
   cancelSustained(p,s,now);VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0)
   ok,reason=testBeam.Start(p,s,authorized,localFixture,now,arg,Config.Gear.Multiplier(s.data))
   if ok then s.lastTravelCombatAt=now end
   state(p,ok and "Test damage only. No saves." or reason)
  end
  return
 end
 if s.sustained then
  if verb=="BeginCast" or verb=="Cast" or verb=="CancelCast" then return end
  if verb=="SustainedBegin" or verb=="HoldBegin" then
   local active=s.sustained.protocol.active
   if active and now>=active.started+require(ReplicatedStorage.Shared.SustainedAttack).MaxDuration then stepSustained(p,s,now) end
   local context=sustainedContext(p,s,now,verb=="HoldBegin")
   -- Reject new Hall casts off the floor through the normal sequence fence.
   if context and Config.ResonanceLayout and not Config.InArena(context.position) then context=nil end
   local ok,_,ended=sustained.Begin(s.sustained,now,arg,context)
   sustainedEnd(p,ended,now)
   if ok then
    s.lastTravelCombatAt=now
    s.sustained.intent.audioStyleId=s.data.sound
    s.acceptedCasts=(s.acceptedCasts or 0)+1
    p:SetAttribute("SustainedInterruptedSequence",nil)
    local intent=s.sustained.intent
    if s.records then s.records:Begin(intent) end
    if intent.holdPvE then p:SetAttribute("HoldPvEActive",true) end
    if s.pveStance and not Config.ResonanceLayout and not Config.InArena(context.position) then
     intent.pveStance=Config.Gear.Stance(s.data,s.pveStance)
     p:SetAttribute("SustainedStance",intent.pveStance)
    end
    if s.journey then s.journey("Cast",intent.holdPvE) end
    p:SetAttribute("SustainedRangeProfile",string.format("%d|%d|%.17g",arg.sequence,intent.level,intent.gearMultiplier))
    p:SetAttribute("SustainedSequence",arg.sequence)
    p:SetAttribute("SustainedEndsAt",workspace:GetServerTimeNow()+require(ReplicatedStorage.Shared.SustainedAttack).MaxDuration)
    p:SetAttribute("SustainedActive",true)
   end
   return
  elseif verb=="SustainedPulse" or verb=="HoldPulse" then
   local active=s.sustained.protocol.active
   if active and type(arg)=="table" and arg.sequence==active.sequence and now>=active.started+require(ReplicatedStorage.Shared.SustainedAttack).MaxDuration then
    stepSustained(p,s,now);return
   end
   local _,_,ended=sustained.Pulse(s.sustained,now,arg,sustainedContext(p,s,now,verb=="HoldPulse"))
   sustainedEnd(p,ended,now);return
  elseif verb=="SustainedStop" then return end -- Matching stops already ran above the quota.
 end
 if verb=="BeginCast" then
  p:SetAttribute("CaptureStarted",0)
  if VoiceCombat.Begin(s.voice,now,arg,canCapture(p,s,now)) then s.lastTravelCombatAt=now;p:SetAttribute("CaptureStarted",workspace:GetServerTimeNow()) end;return
 elseif verb=="CancelCast" then VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0);return
 elseif verb=="MicReady" then s.micReady=arg==true;if not s.micReady then cancelSustained(p,s,now);VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0) end;return
 elseif verb=="Cast" then cast(p,arg);return elseif verb=="Dodge" then dodge(p);return
 elseif verb=="ExtraJump" then
  if s.hallDuel then return end
  if arg~=nil or s.jumpPending then return end
  local character,root,h=parts(p)
  local requestedAt=workspace:GetServerTimeNow()
  -- A second press can arrive before the server observes takeoff. Hold
  -- only that request, never extend it, and recheck all guards on grant.
  if h and h.FloorMaterial~=Enum.Material.Air then
   if not s.jumpOriginY or root.Anchored or h.Sit or h.SeatPart or h.PlatformStand
    or now<(s.nextExtraJump or 0) or now<s.dodgingUntil or now<(s.knockedUntil or 0)
    or not Entitlements.CanUseMovement(p,root.Position) then return end
   local deadline=now+.22
   s.jumpPending=true
   repeat
    RunService.Heartbeat:Wait()
    now=os.clock()
    local avatar,body,humanoid=parts(p)
    if now>=deadline or sessions[p]~=s or avatar~=character or body~=root or humanoid~=h
     or not s.jumpOriginY or s.flight or s.portalTransfer or s.testBeam or closing then
     s.jumpPending=nil;return
    end
   until h.FloorMaterial==Enum.Material.Air
   s.jumpPending=nil
  end
  if root and not root.Anchored and not h.Sit and not h.SeatPart and not h.PlatformStand and Entitlements.CanUseMovement(p,root.Position) and now>=(s.nextExtraJump or 0) and now>=s.dodgingUntil and now>=(s.knockedUntil or 0) and h.FloorMaterial==Enum.Material.Air and s.jumpOriginY and root.Position.Y<s.jumpOriginY+24 then
   -- Preserve the Freerunner jump inside PvP, but keep its apex below
   -- this volume's roof. The upper Bowl overlaps the Garden on the ground.
   local ceiling=s.jumpOriginY+24
   if Config.InArena(root.Position) then
    local garden=Config.CompactCity and Config.InGardenPvp(root.Position)
     and not (Config.InMeridianBowl and Config.InMeridianBowl(root.Position))
    local roof=garden and Config.CityLayout.GardenPvpMaxY or Config.ZoneMax.Y
    ceiling=math.min(ceiling,roof-1)
   end
   local remaining=ceiling-root.Position.Y
   if remaining<=0 then return end
   local impulse=math.min(45,math.sqrt(2*workspace.Gravity*remaining))
   s.nextExtraJump=now+.25
   p:SetAttribute("ExtraJumpAt",workspace:GetServerTimeNow())
   s.jumpOriginY=nil -- consumed until the server sees a landing
   -- Only the simulation owner applies this grant. Never add a second
   -- impulse on the server or move root ownership during airborne travel.
   effect:FireClient(p,"ExtraJump",root.Position,p.UserId,impulse,ceiling,workspace:GetServerTimeNow(),p.Character,requestedAt)
  end
  return
 elseif verb=="Sprint" then if type(arg)=="boolean" then s.sprintRequested=arg end;return end
 -- Opening dialogue must not consume the cooldown for its first choice.
 if verb=="Talk" then
  if now<(s.nextTalkRequest or 0) then return end
  s.nextTalkRequest=now+0.15
  talk(p,arg);return
 end
 -- Accessibility changes shouldn't be dropped by an unrelated menu action.
 if verb~="SetSettings" then
  if now<s.nextAction then return end;s.nextAction=now+0.15
 end
 if verb=="EchoBoard" and arg==nil then
  if s.echoBoard then
   s.echoBoard=nil;p:SetAttribute("EchoBoardRiding",false)
   state(p,"Echo Board stowed.")
  elseif not Config.ResonanceLayout and Entitlements.HasEchoBoard(p) then
   local _,r,h=parts(p)
   if boardAllowed(p,s,r,h,now) then
    s.sprintRequested=false;s.echoBoard={speed=42};p:SetAttribute("EchoBoardRiding",true)
    state(p,"Echo Board · sprint or select the board again to dismount.")
   else state(p,"Stand on land and wait 4s after combat to ride.") end
  end
 elseif verb=="DoubleSpeed" and arg==nil then
  if Entitlements.HasDoubleSpeed(p) then
   s.doubleSpeedOff=not s.doubleSpeedOff;p:SetAttribute("DoubleSpeedOff",s.doubleSpeedOff)
   state(p,s.doubleSpeedOff and "Normal speed." or "2× walk and sprint enabled.")
  end
 elseif verb=="Sync" then state(p)
 elseif verb=="UnlockTestTools" then
  local accepted=Access.Unlock(p,s,arg,now,game.CreatorType,game.CreatorId,RunService:IsStudio(),game.GameId,game.PlaceId)
  if accepted==nil then return end
  if accepted then s.testBeamAvailable=toolAuthorized(p) end
  if accepted then state(p,"Test Tools unlocked for this visit.")
  else state(p,nil,nil,nil,"testCode") end
 elseif verb=="DevCommand" then dev(p,arg)
 elseif verb=="EquipSound" then local sound=type(arg)=="string" and Config.GetSound(arg);if sound and sound.level<=s.data.level then s.data.sound=sound.id;state(p,sound.name.." equipped") end
 elseif verb=="PvEStance" and not Config.ResonanceLayout and s.sustained then
  local stance=Config.Gear.Stance(s.data,arg)
  if arg~="Standard" and not stance then return end
  s.pveStance=stance
  state(p,(stance or "Standard").." · next PvE cast")
 elseif verb=="Gear" then
  if type(arg)=="string" then gearAction(p,s,arg,true)
  elseif type(arg)=="table" and type(arg.id)=="string" and (arg.intent=="buy" or arg.intent=="equip" or arg.intent=="unequip") then
   gearAction(p,s,arg.id,arg.intent)
  end
 elseif verb=="MicroSpeaker" then microSpeaker(p,s,true)
 elseif verb=="Megaphone" then megaphone(p,s,true)
 elseif verb=="VendorPurchase" then vendorPurchase(p,s,arg)
 elseif verb=="StyleKit" then
  if now<(s.nextStyleAt or 0) then return end
  s.nextStyleAt=now+.18
  local ok,message=Config.StyleKit.Apply(s.data,arg,function(key)
   local read=Entitlements["Has"..key]
   return read~=nil and read(p)==true
  end)
  if ok or message then state(p,message) end
 elseif verb=="ShopPurchase" then
  if (arg=="XP" or arg=="DoubleXP") and s.data.level>=Config.MaxLevel then state(p,"Max level reached. XP boosts are unavailable.")
  else Commerce.Prompt(p,arg) end
 elseif verb=="ActivateBoost" then
  if arg=="xp" and s.data.level>=Config.MaxLevel then state(p,"Max level reached. Your XP boost is still saved.")
  else Commerce.Activate(p,arg) end
 elseif verb=="ShopRefresh" then task.spawn(Commerce.Load,p)
 elseif verb=="SetCustomColor" then
  local hex=ShopCatalog.Hex(arg)
  if hex and Entitlements.HasSpectrum(p) then s.data.customColor=hex;s.data.useCustomColor=true;state(p,"Signature color equipped") end
 elseif verb=="SetAura" and arg=="Gold" then s.data.aura=arg;s.data.useCustomColor=false;state(p)
 elseif verb=="AcceptQuest" then
  if Config and Config.ResonanceLayout then return end
  if type(arg)~="table" or type(arg.id)~="string" or (arg.fromAttempt~=nil and type(arg.fromAttempt)~="number") then return end
  -- Retry uses the same discovery, location and completion checks as a
  -- normal start. A delayed click must never replace a different task.
  if arg.retryAttempt~=nil and (arg.id~="nick" or s.activeQuest or not s.nickRetry
   or s.nickRetry.attempt~=arg.retryAttempt or s.questAttempt~=arg.retryAttempt) then
   state(p);return
  end
  if arg.fromAttempt~=(s.activeQuest and s.questAttempt or nil) then
   state(p,"Your active task changed. Review Quests before switching.");return
  end
  local q=Config.GetQuest(arg.id)
  if q and q.retired==true then return end
  if q and q.menuAvailable~=true and not s.data.availableQuests[q.id] then state(p,"Meet "..(q.giver or "the quest giver").." to unlock this task.");return end
  if q and q.id=="nick" then
   local _,root=parts(p)
   if not root or (root.Position-(Config.CompactCity and Config.CityLayout.Soccer.center or Vector3.new(647,4,547))).Magnitude>90 then state(p,"Return to Nick's coastal court to start.");return end
  end
  if q then local v=s.data.quests[q.id];if not v then v={progress=0,claimed=false};s.data.quests[q.id]=v end
   if not v.claimed and v.progress>=q.goal then state(p,"Task complete · claim your reward.",nil,false,"questClaim");return end
   if s.activeQuest==q.id then state(p,"Task already active · continue your current attempt.");return end
   if not v.claimed then
    stopQuest(p);v.progress=0;s.activeQuest=q.id;s.questAttempt=(s.questAttempt or 0)+1
    if s.journey then s.journey("Quest",q.event) end
    if q.id=="garden" or q.id=="beach" then
     -- Keep the guide stable while walking. The next successful interaction advances the origin.
     local _,root=parts(p)
     s.questMarkerOrigin=root and root.Position or nil
    end
    if q.id~="nick" then state(p,q.name.." accepted") end
    if q.id=="nick" then
     local attempt=s.questAttempt
     local function current() return sessions[p]==s and s.activeQuest=="nick" and s.questAttempt==attempt end
     Soccer.Start(p,function(message) if current() then state(p,message,nil,false,"nickInstruction") end end,function()
      if current() then s.questDeadline=nil;questProgress(p,"Soccer");state(p,"Nick: WE DID IT!") end
     end,function(result)
      if not current() then return end
      stopQuest(p)
      result.attempt=attempt
      s.nickRetry=result
      state(p)
     end)
    end
   end end
 elseif verb=="AbandonQuest" then
  if Config and Config.ResonanceLayout then return end
  if type(arg)~="table" or type(arg.id)~="string" or type(arg.attempt)~="number" then return end
  if s.activeQuest~=arg.id or s.questAttempt~=arg.attempt then state(p);return end
  stopQuest(p);state(p,"Task abandoned. Unfinished progress was reset; earned rewards remain claimable.")
 elseif verb=="ClaimQuest" then
  if Config and Config.ResonanceLayout then return end
  local q=type(arg)=="string" and Config.GetQuest(arg);local v=q and s.data.quests[q.id]
  if v and not v.claimed and v.progress>=q.goal then
   v.claimed=true
   if q.id=="nick" then s.data.achievements.NickChampion=true end
   local coinCredit=coins(p,q.coins);local xpCredit=xp(p,q.xp)
   if s.activeQuest==q.id then stopQuest(p) end
   state(p,"Quest reward · +"..xpCredit.." XP · +"..coinCredit.." coins · "..q.name,nil,false,"questReceipt")
  end
 elseif verb=="SetSettings" and type(arg)=="table" then
  local settings=s.data.settings
  local volume=arg.volume
  local changed=false
  if type(volume)=="number" and math.abs(volume)<math.huge then
   volume=math.clamp(volume,0,1)
   if settings.volume~=volume then settings.volume=volume;changed=true end
  end
  if type(arg.reducedShake)=="boolean" and settings.reducedShake~=arg.reducedShake then
   settings.reducedShake=arg.reducedShake;changed=true
  end
  -- Commit immediately for saves and travel. Coalesce only the costly state
  -- replies, and never carry a delayed notification into another session.
  if not changed or s.settingsReplyPending then return end
  local waitTime=(s.nextSettingsReply or 0)-now
  if waitTime<=0 then
   s.nextSettingsReply=now+.15
   state(p)
  else
   s.settingsReplyPending=true
   task.delay(waitTime,function()
    s.settingsReplyPending=nil
    if sessions[p]~=s or closing or s.portalTransfer or not p.Parent then return end
    s.nextSettingsReply=os.clock()+.15
    state(p)
   end)
  end
 end
end)
-- Private arcade runs use the same monotonic server clock as the board.
-- They do not request combat actions, award currency or alter the character.
local arcade=require(script.Parent.ArcadeService).new(remote("Arcade"),
 require(ReplicatedStorage.Shared.ArcadeRules),sessions,Config,parts)
local arcadeClock=RunService.Heartbeat:Connect(function()
 if not closing then arcade:Step(workspace:GetServerTimeNow()) end
end)
if Config.ResonanceTravel and Config.ResonanceLayout and sustainedEnabled then
 World.Duels=require(script.Parent.HallDuels).new({
  mastery=hasVoiceMastery,
  sessions=sessions,config=Config,parts=parts,spawn=World.SafeSpawn,
  reset=resetMovement,protect=protect,cancel=cancelSustained,state=state,
  clock=function() return workspace:GetServerTimeNow() end,
  eligible=function(s,now) return s.micReady and VoiceEligibility.Allowed(s.voiceEligibility,now) end,
 })
 remote("HallDuel").OnServerEvent:Connect(function(p,command,token)
  if not closing then World.Duels:Request(p,command,token,os.clock()) end
 end)
end
do
 local travelModule=script.Parent:FindFirstChild("TravelGate")
 if travelModule then
  local travel=require(travelModule)
  -- The portal and cyan line must use the same server clock and combat state.
  local function combatLock(s,now)
   if s.hallDuel then return true end
   local protocol=s.sustained and s.sustained.protocol
   if s.testBeam or s.voice.capture or (protocol and protocol.active) then return true end
   local remaining=(s.lastTravelCombatAt or -math.huge)+10-now
   if remaining>0 then return true,math.min(10,remaining) end
   return false
  end
  if World.EnforceApron then
   function World.CheckApron(p,c,r)
    local s=sessions[p]
    if s and c==s.character and s.apronPrevious and Config.ResonanceLayout.IsSafeApron(r.Position)
     and combatLock(s,os.clock()) and World.EnforceApron(s,r,true) then
     s.apronBlocked=true
    end
   end
   RunService.Heartbeat:Connect(function()
    local now=os.clock()
    for p,s in sessions do
     local c,r=parts(p)
     if r and c==s.character then
      local locked,remaining=combatLock(s,now)
      if locked~=s.apronLocked then
       s.apronLocked=locked
       p:SetAttribute("HallCombatLock",locked)
      end
      local blocked=World.EnforceApron(s,r,locked) or s.apronBlocked
      s.apronBlocked=nil
      if locked and not s.flight and now>=(s.nextApronHint or 0)
       and (blocked or Config.ResonanceLayout.AtApronEdge(r.Position)) then
       s.nextApronHint=now+2
       state(p,remaining and ("Cyan zone locked · %ds left"):format(math.ceil(remaining))
        or "End your attack before entering the cyan zone.")
      end
     end
    end
   end)
  end
  local function travelBlocked(p,character)
   local s=sessions[p]
   local c,_,h=parts(p)
   if closing or not s or s.character~=character or c~=character or not h or h.PlatformStand or s.flight then
    return "Travel cancelled. Wait until your character is ready."
   end
   local locked,remaining=combatLock(s,os.clock())
   local combatNotice="Travel unavailable during combat. Wait 10 seconds after combat ends."
   if locked then return combatNotice,remaining,s.lastTravelCombatAt end
   if Commerce.Busy(p) then return "Wait for your purchase to finish saving before travelling." end
   return nil
  end
  travel.SetPreparation(function(p,character,requireSave,transferring)
   local s=sessions[p]
   -- Test changes stay in this server. Checkpoint only the pre-test profile below.
   if requireSave and not s.canSave then
    return false,"Saving is unavailable. Rejoin before travelling."
   end
   if transferring and s.canSave then
    -- Keep the lease until PlayerRemoving so a failed transfer can resume here.
    local saved,reason=Profiles.Save(p.UserId,s.testBaseline or s.data,false,os.clock()+8)
    -- The checkpoint yields. Never notify a replacement session of an old lease loss.
    if sessions[p]~=s or not p.Parent then return false end
    if not saved then
     if reason=="ownership" or reason=="unavailable" then
      s.canSave=false;s.saveDelayed=false
      state(p,"Saving is unavailable. Progress from here is temporary; rejoin before continuing progression.",nil,true,"save")
      return false,"Saving is unavailable. Please rejoin before travelling."
     end
     return false,"Progress could not be saved. Travel cancelled. Please try again."
    end
   end
   if sessions[p]~=s or s.character~=character then return false end
   if transferring then
    s.portalTransfer=true
    return true,function()s.portalTransfer=nil end
   end
   return true
  end,travelBlocked)
  travel.BindButton(remote("PortalTravelRequest"))
 end
end
local function arrivedFromAnotherPlace(p)
 if game.GameId==0 then return false end
 local join=p:GetJoinData()
 local source=join.SourcePlaceId
 return join.SourceGameId==game.GameId and type(source)=="number" and source>0 and source~=game.PlaceId
end
-- PlayerAdded and the startup roster may name the same Player. Reserve
-- that object before any load yields, without blocking a new Player on rejoin.
local joiningPlayers={}
local function joined(p)
 if closing then return end
 task.spawn(Entitlements.Refresh,p)
 local data,save,loadMessage,recoveryWarning
 if localFixture then data,save,loadMessage=Profiles.Default(),false,"Local sustained prototype · saving disabled"
 else data,save,loadMessage,recoveryWarning=Profiles.Load(p.UserId,arrivedFromAnotherPlace(p)) end
 if closing or not p.Parent then
  if save then
   local completed,ok,reason=pcall(Profiles.Save,p.UserId,data,true,shutdownSaveDeadline)
   if not completed or not ok then
    warn("ScreamSimulator late profile release failed",p.UserId,completed and reason or ok)
   end
  end
  return
 end
 local s={data=data,canSave=save,recoveryWarning=recoveryWarning,rewardIdentity={},voice=VoiceCombat.New(),voiceEligibility=VoiceEligibility.New(localFixture,os.clock(),p.UserId),micReady=false,protectedUntil=0,nextCast=0,nextDodge=0,dodgingUntil=0,nextAction=0,nextHeal=os.clock()+Config.HealQuietSeconds,
 botRewards={},credit={},collected={},sprintRequested=false,sprintRunning=false,sprintRegenAt=0,sprintCharge=Config.SprintDuration,sprintLockedUntil=0,lastStep=os.clock(),nextAutosaveAt=save and os.clock()+30 or nil};sessions[p]=s
 s.soundCheck=World.SoundCheck
 s.records=PlayerRecords.new(s)
 if bosses then bosses:Add(p) end
 if save and not localFixture and game.GameId~=0 then
  require(script.Parent.Journey).Start(p,s,Config.ResonanceLayout~=nil,onlinePreviewTools() or remotes:GetAttribute("DailySignalMode")=="QA")
 end
 -- Visibility cache only. Every activation, pulse and tick rechecks the dynamic server guard.
 s.testBeamAvailable=toolAuthorized(p)
 task.spawn(Commerce.Load,p)
 if sustainedEnabled then
  s.sustained=sustained.New()
  p:SetAttribute("SustainedActive",false);p:SetAttribute("SustainedReadyAt",0);p:SetAttribute("SustainedEndsAt",0)
 end
 local function spawn(c)
  local h=c:WaitForChild("Humanoid",10)
  if not h or not p.Parent or sessions[p]~=s or p.Character~=c or s.character==c then return end
  if s.testBeam then testBeamEnd(p,s,os.clock()) end
  if s.flight then TestFlight.Stop(p,s) end;s.character=c;closeConversation(p)
  s.jumpPower=h.JumpPower;s.jumpHeight=h.JumpHeight
  h.MaxHealth=Config.HealthForLevel(s.data.level);h.Health=h.MaxHealth;h.WalkSpeed=16
  s.sprintCharge=Config.SprintDuration;s.sprintRequested=false;s.sprintRunning=false;s.sprintRegenAt=0;s.lastStep=os.clock();s.sprintLockedUntil=0;s.dodgingUntil=0;s.knockedUntil=0;s.jumpOriginY=nil
  s.nextHeal=os.clock()+Config.HealQuietSeconds;s.nextBeamCueAt=nil;s.nextBeamBodyBlockCueAt=nil
  p:SetAttribute("DodgeEnds",0);p:SetAttribute("DodgeStarted",0);p:SetAttribute("KnockdownEnds",0)
  p:SetAttribute("ExtraJumpAt",nil)
  p:SetAttribute("Sprinting",false);p:SetAttribute("SprintCooldown",0);p:SetAttribute("SprintCharge",Config.SprintDuration)
  s.echoBoard=nil;p:SetAttribute("EchoBoardRiding",false)
  protect(p,s);state(p)
 end
 s.characterRemovingConnection=p.CharacterRemoving:Connect(function(c)
  if sessions[p]~=s or s.character~=c then return end
  s.practiceBots=nil
  if s.hallCard then World.Duels:Remove(p,os.clock()) end
  if s.damageSummary then clearDamageSummary(p,s) end
  if s.testBeam then testBeamEnd(p,s,os.clock()) end
  if s.flight then TestFlight.Stop(p,s) end;closeConversation(p);cancelSustained(p,s,os.clock());VoiceCombat.Cancel(s.voice)
  p:SetAttribute("CaptureStarted",0);s.sprintRequested=false;s.character=nil
 end)
 s.characterAddedConnection=p.CharacterAdded:Connect(spawn);if p.Character then task.spawn(spawn,p.Character) end
 stepVoiceEligibility(p,s,os.clock());dispatchVoiceEligibility(os.clock())
 state(p,loadMessage or (Config.ResonanceLayout
  and ("PvP past cyan line once shield ends.\n"
   ..(Config.ResonanceTravel and "Overworld" or "Training").." portal behind spawn.")
  or "Welcome · train for XP, unlock beam styles, and explore the coast"),nil,false,
  (localFixture or not loadMessage) and "welcome" or nil)
end
local function joinTracked(p)
 if closing or not p.Parent or sessions[p] or joiningPlayers[p] then return end
 joiningPlayers[p]=true
 joinsInFlight+=1
 local ok,err=pcall(joined,p)
 joinsInFlight-=1
 joiningPlayers[p]=nil
 if not ok then warn("ScreamSimulator profile join failed",err) end
end
Players.PlayerAdded:Connect(joinTracked);for _,p in ipairs(Players:GetPlayers()) do task.spawn(joinTracked,p) end
local departuresInFlight=0
local function leaving(p)
 if arcade then arcade:Remove(p) end
 if sessions[p] and sessions[p].hallCard then World.Duels:Remove(p,os.clock()) end
 if bosses then bosses:Remove(p) end
 closeConversation(p)
 local s=sessions[p]
 if not s then return end
 if s.testBeam then testBeamEnd(p,s,os.clock()) end
 if s.flight then TestFlight.Stop(p,s) end;disconnectSessionSignals(s)
 cancelSustained(p,s,os.clock());VoiceCombat.Cancel(s.voice)
 s.damageSummary=nil
 -- Release gameplay ownership before Save yields. Delayed gameplay callbacks
 -- must not mutate a departing profile or clear a replacement session later.
 sessions[p]=nil
 if s.canSave then
  departuresInFlight+=1
  local completed,ok,reason=pcall(Profiles.Save,p.UserId,s.testBaseline or s.data,true,shutdownSaveDeadline)
  departuresInFlight-=1
  if not completed or not ok then warn("ScreamSimulator departure save failed",p.UserId,completed and reason or ok) end
 end
end
Players.PlayerRemoving:Connect(leaving)
-- Bosses are separate from residents/trainers: no crowd quests, NPC hit coins or KO credit.
if Config.CompactCity and not Config.ResonanceLayout then
 local knockback=require(script.Parent.BossKnockback)
 bosses=require(script.Parent.BossRooms).new(remote("Party"),sessions,parts,{
  resident=function(owner,grant)
   local p=grant.player
   local c=coins(p,grant.coins)
   local x=xp(p,grant.xp)
   if p~=owner then state(p,"Assist · +"..x.." XP · +"..c.." coins") end
  end,
  player=function(id) return Players:GetPlayerByUserId(id) end,
  rewardIdentity=function(p)
   local s=sessions[p]
   return (canDamageBots(s) or privatePve(p,s)) and s.rewardIdentity or nil
  end,
  context=function(p,now)
   local s=sessions[p];local _,r,h=parts(p)
   if not (canDamageBots(s) or privatePve(p,s)) or not r or h.PlatformStand
    or now<s.protectedUntil or now<(s.knockedUntil or 0) then return nil end
   return {position=r.Position,level=s.data.level,identity=s.rewardIdentity,inPvp=Config.InArena(r.Position),practice=s.testBaseline~=nil}
  end,
  rewardCoolingDown=function(p,_,remaining)
   if sessions[p].testBaseline then return end
   if sessions[p].journey then sessions[p].journey("Win") end
   state(p,"Boss defeated · Reward cooldown "..math.ceil(remaining).."s")
  end,
  reward=function(p,spec,share)
   if sessions[p].testBaseline then return end
   if sessions[p].records then sessions[p].records:Add("bossWins") end
   if sessions[p].journey then sessions[p].journey("Win") end
   local coinCredit=coins(p,math.floor(spec.coins*share))
   local xpCredit=xp(p,math.floor(spec.xp*share))
   local reward=if xpCredit==0 and coinCredit==0 then "no XP or coins credited" else "+"..xpCredit.." XP · +"..coinCredit.." coins"
   local receipt=(xpCredit>0 or coinCredit>0) and "bossReceipt" or nil
   state(p,spec.name.." defeated · "..reward,nil,false,receipt,false,receipt and {id=spec.id,coins=coinCredit,xp=xpCredit})
  end,
  canCounter=function(p,boss)
   local character,root=parts(p)
   return root and audible(character,boss.root.Position,root.Position,boss.model)
  end,
  damage=function(p,amount,now,boss,strike)
   local s=sessions[p];local c,r,h=parts(p)
   if not s or not r or not h or now<s.protectedUntil then return end
   if not audible(c,boss.root.Position,r.Position,boss.model) then return end
   if now<s.dodgingUntil then
    if s.records then s.records:Add("dodges") end
    effect:FireClient(p,"BossDodged",h)
    return
   end
   s.nextHeal=now+Config.HealQuietSeconds
   s.lastTravelCombatAt=now
   publishDamageNumber(nil,p,c,math.min(amount,h.Health),r.Position)
   if h.Health<=amount then eject(p,h,boss.spec.name);return end
   h.Health-=amount
   effect:FireClient(p,"BossHit",h)
   if strike.push and not r.Anchored and not h.Sit and not h.SeatPart and h.FloorMaterial~=Enum.Material.Air then
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={c};params.RespectCanCollide=true
    local target=knockback.Target(workspace,r.CFrame,boss,strike,params,h,function(pos)
     return pos.X>=Config.MapMin.X+2 and pos.X<=Config.MapMax.X-2 and pos.Z>=Config.MapMin.Z+2 and pos.Z<=Config.MapMax.Z-2
      and Config.InArena(pos)==Config.InArena(r.Position)
    end)
    if target then
     r.CFrame=CFrame.new(target)*r.CFrame.Rotation
     r.AssemblyLinearVelocity=Vector3.zero
    end
   end
   state(p)
  end,
 })
end
local function stepTraining(now)
 local function advance(bot,practice)
  -- Hits during a windup select the next target, not the strike already on the ground.
  local strike=bot.strike
  local p=if strike then strike.target else bot.trainingTarget
  local s=p and sessions[p];local c,r,h
  if p then c,r,h=parts(p) end
  local valid=s and not s.flight and r and not Config.InArena(r.Position) and (r.Position-bot.start).Magnitude<=TrainingRules.Radius
   and now>=s.protectedUntil and now>=(s.knockedUntil or 0)
  if not valid or (strike and strike.character~=c) or (not practice and s.testBaseline)
   or (not strike and ((not practice and not s.micReady and now>=(s.holdTrainerUntil or 0)) or not audible(bot.model,bot.root.Position,r.Position,c))) then
   clearTrainingStrike(bot)
   if bot.trainingTarget==p then bot.trainingTarget=nil end
   return
  end
  if strike then
   if now>=strike.at then
    clearTrainingStrike(bot)
    if practice then
     c:SetAttribute("PracticeReleaseAt",workspace:GetServerTimeNow())
    else
     bot.model:SetAttribute("TrainingReleaseAt",workspace:GetServerTimeNow())
    end
    -- An announced strike resolves against the same character; cover matters at impact.
    if not practice and bot.training.id=="rookie" then bot.trackingPoint=r.Position end
    local inside=if strike.lanes then TrainingRules.InLanes(strike.lanes,strike.position,r.Position)
     else TrainingRules.Hits(strike.position,r.Position,now<s.protectedUntil,false)
    if inside
     and audible(bot.model,bot.root.Position,r.Position,c) then
     if now<s.dodgingUntil then
      if s.records then s.records:Add("dodges") end
      effect:FireClient(p,"TrainingDodged",h)
      return
     end
     s.nextHeal=now+Config.HealQuietSeconds
     s.lastTravelCombatAt=now
     publishDamageNumber(nil,p,c,math.min(bot.training.damage,h.Health),r.Position)
     if h.Health<=bot.training.damage then eject(p,h,bot.training.name)
     else
      h.Health-=bot.training.damage
      effect:FireClient(p,"TrainingHit",h)
      state(p)
     end
    end
   elseif not practice then
    local remaining=math.clamp((strike.at-now)/TrainingRules.Windup,0,1)
    if strike.fills then
     for _,fill in ipairs(strike.fills) do fill.BackgroundTransparency=.24+.41*remaining end
    else strike.warning.Transparency=.24+.41*remaining end
   end
  elseif now>=(bot.nextStrike or 0) then
   bot.nextStrike=now+TrainingRules.AttackInterval
   -- The first warning part owns the entire committed pattern, so the same
   -- cancellation, knockout and Debris cleanup applies to every prong.
   local center=Vector3.new(r.Position.X,bot.trainingSurfaceY,r.Position.Z)
   local tier=bot.training and bot.training.id
   local lanes=tier and TrainingRules.Lanes(tier,center,bot.root.Position,bot.start)
   local fills,disc
   if not practice then
   disc=Instance.new("Part");disc.Name="TrainingStrikeWarning";disc.Anchored=true
   disc.CanCollide=false;disc.CanTouch=false;disc.CanQuery=false;disc.CastShadow=false
   if lanes then
    fills={}
    for index,lane in ipairs(lanes) do
     local tile=if index==1 then disc else Instance.new("Part")
     tile.Name="TrainingStrikeWarning";tile.Anchored=true;tile.Transparency=1
     tile.CanCollide=false;tile.CanTouch=false;tile.CanQuery=false;tile.CastShadow=false
     tile.Size=Vector3.new(lane.width,.1,lane.length)
     tile.CFrame=CFrame.new(lane.x,center.Y+.07+index*.007,lane.z)*CFrame.Angles(0,lane.angle,0)
     -- Keep the high-contrast border inside the exact hit region, just
     -- like the boss warnings. Never put a luminous wall above the floor.
     local surface=Instance.new("SurfaceGui")
     surface.Face=Enum.NormalId.Top;surface.Active=false;surface.LightInfluence=0;surface.Brightness=2.5
     surface.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;surface.PixelsPerStud=12
     local fill=Instance.new("Frame")
     fill.Name="Fill";fill.Size=UDim2.fromScale(1,1);fill.BorderSizePixel=0
     fill.BackgroundColor3=Color3.fromRGB(255,90,70);fill.BackgroundTransparency=.65
     local outline=Instance.new("UIStroke")
     outline.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;outline.BorderStrokePosition=Enum.BorderStrokePosition.Inner
     outline.LineJoinMode=Enum.LineJoinMode.Miter;outline.Thickness=5;outline.Color=Color3.fromRGB(42,31,34)
     outline.Parent=fill;fill.Parent=surface;surface.Parent=tile
     if tile~=disc then tile.Parent=disc end
     table.insert(fills,fill)
    end
   else
    local diameter=TrainingRules.StrikeRadius*2
    disc.Shape=Enum.PartType.Cylinder
    disc.Size=Vector3.new(.1,diameter,diameter);disc.CFrame=CFrame.new(center.X,center.Y+.07,center.Z)*CFrame.Angles(0,0,math.pi/2)
    disc.Color=Color3.fromRGB(255,90,70);disc.Material=Enum.Material.Neon;disc.Transparency=.65
   end
   disc.Parent=workspace
   game:GetService("Debris"):AddItem(disc,TrainingRules.Windup+.5)
   end
   if lanes then
    c:SetAttribute("TrainingStrikeOrigin",bot.root.Position)
    c:SetAttribute("TrainingStrikeHome",bot.start)
   end
   local cueUntil=workspace:GetServerTimeNow()+TrainingRules.Windup
   bot.strike={at=now+TrainingRules.Windup,position=center,warning=disc,target=p,character=c,cueUntil=cueUntil,lanes=lanes,fills=fills}
   if practice then
    c:SetAttribute("PracticeTrainer",bot.model.Name)
    c:SetAttribute("PracticeWindupEnds",cueUntil)
   else
    bot.model:SetAttribute("TrainingWindupEnds",cueUntil)
   end
   c:SetAttribute("TrainingStrikeTier",tier)
   c:SetAttribute("TrainingStrikeCenter",bot.strike.position)
   c:SetAttribute("TrainingStrikeAt",cueUntil)
  end
 end
 for _,bot in ipairs(World.Bots) do
  if not bot.training or not bot.alive then continue end
  if now-(bot.lastTrainingHit or now)>TrainingRules.ResetAfter and bot.health<bot.maxHealth then restoreBot(bot) end
  advance(bot,false)
 end
 for p,s in pairs(sessions) do
  local record=s.practiceTrainer
  if not record then continue end
  local source=record.source
  if not privatePve(p,s) or record.health<=0 or not source.alive or not source.root.Parent
   or not s.practiceBots or s.practiceBots[source]~=record or now-record.lastTrainingHit>TrainingRules.ResetAfter then
   clearTrainingStrike(record)
   s.practiceTrainer=nil
  else
   record.root,record.model,record.start=source.root,source.model,source.start
   record.training,record.trainingSurfaceY,record.trainingTarget=source.training,source.trainingSurfaceY,p
   advance(record,true)
   if not record.trainingTarget then s.practiceTrainer=nil end
  end
 end
end
local function stepSprint(s,root,humanoid,now,dt)
 -- Charge the interval for which the server granted sprint speed. A release
 -- received just before this tick must not turn that interval into regeneration.
 if s.testBaseline and s.infiniteStamina then
  s.sprintCharge=Config.SprintDuration;s.sprintLockedUntil=0
 elseif s.sprintRunning then
  s.sprintCharge=math.max(0,s.sprintCharge-dt)
  s.sprintRegenAt=now+Config.SprintRegenDelay
  if s.sprintCharge<=1e-6 then s.sprintCharge=0;s.sprintLockedUntil=now+Config.SprintRecovery end
 end
 if s.sprintLockedUntil>0 and now>=s.sprintLockedUntil then
  s.sprintLockedUntil=0;s.sprintCharge=Config.SprintDuration
 elseif not s.sprintRunning and now>=s.sprintLockedUntil then
  local recoveryDt=math.clamp(now-(s.sprintRegenAt or 0),0,dt)
  s.sprintCharge=math.min(Config.SprintDuration,s.sprintCharge+recoveryDt*2)
 end
 local velocity=root and root.AssemblyLinearVelocity
 local moving=velocity and velocity.X*velocity.X+velocity.Z*velocity.Z>2.25
 local running=root~=nil and not root.Anchored and humanoid~=nil and not humanoid.Sit and not humanoid.SeatPart and not humanoid.PlatformStand and s.sprintRequested and moving==true
  and (now>=s.dodgingUntil or s.dodgeStride==true) and now>=(s.knockedUntil or 0) and s.sprintCharge>0 and now>=s.sprintLockedUntil
 s.sprintRunning=running==true
 return running
end
task.spawn(function()
 local tick=0
 while true do task.wait(0.1);tick+=1;local now=os.clock()
  dispatchVoiceEligibility(now)
  stepTraining(now)
  if Config.ResonanceLayout and World.Duels then World.Duels:Step(now) end
  if bosses then bosses:Step(now) end
  local toolsAvailable=TestBeamRules.LocalFixture(localFixture) or onlinePreviewTools()
  if remotes:GetAttribute("TestToolsAvailable")~=toolsAvailable then remotes:SetAttribute("TestToolsAvailable",toolsAvailable) end
  for p,s in pairs(sessions) do
   s.testBeamAvailable=toolsAvailable and toolAuthorized(p)
   if s.flight then
    -- Pause timed quest counters while traversal/interactions are disabled.
    local pause=math.clamp(now-(s.lastStep or now),0,1)
    if s.questDeadline then s.questDeadline+=pause end
    if s.raceStart then s.raceStart+=pause end
   end
   if s.testBeam then
    local preview,details=stepTestBeam(p,s,now)
    if preview then
     local length=details and details.length
     if not length then
      local obstruction=beamObstruction(s.testBeam.character,preview.origin,preview.direction,preview.length,Players:GetPlayers())
      length=obstruction and obstruction.Distance or preview.length
     end
     for _,viewer in ipairs(Players:GetPlayers()) do
      local _,root=parts(viewer)
      if root and (root.Position-preview.origin).Magnitude<=180 then
       effect:FireClient(viewer,"TestBeam",preview.origin,p.UserId,beamColor(p,s),preview.direction,length,preview.width,nil,preview.level,s.testBeamSequence,p,true,p.Character)
      end
     end
    end
   end
   stepVoiceEligibility(p,s,now)
   local dt=math.max(0,now-s.lastStep);s.lastStep=now;local _,r,h=parts(p)
   if s.echoBoard then
    if s.sprintRequested or not boardAllowed(p,s,r,h,now) then
     s.echoBoard=nil;p:SetAttribute("EchoBoardRiding",false)
    elseif h.FloorMaterial~=Enum.Material.Air and not h.Jump then
     local v=r.AssemblyLinearVelocity
     s.echoBoard.speed=if v.X*v.X+v.Z*v.Z>4 then math.min(Config.EchoBoardSpeed,s.echoBoard.speed+dt*56) else 42
    end
   end
   if s.sustained and s.sustained.protocol.active then stepSustained(p,s,os.clock()) end
   if s.damageSummary then
    if h and not s.flight then stepDamageSummary(p,s,os.clock()) else clearDamageSummary(p,s) end
   end
   if s.voice.capture and now-s.voice.capture.started>VoiceCombat.CaptureExpiry then VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0) end
   local running=stepSprint(s,r,h,now,dt)
   if h then
    if h.FloorMaterial~=Enum.Material.Air then s.jumpOriginY=r.Position.Y end
    h.WalkSpeed=now<(s.knockedUntil or 0) and 0 or now<s.dodgingUntil and not s.dodgeStride and 0 or s.echoBoard and s.echoBoard.speed
     or (running and Config.SprintSpeed or Config.WalkSpeed)*(not s.hallDuel and not s.doubleSpeedOff and Entitlements.HasDoubleSpeed(p) and 2 or 1)
    h.JumpPower=s.jumpPower or 50;h.JumpHeight=s.jumpHeight or 7.2
    if s.hallDuel then s.nextHeal=math.huge end
    local healed,nextHeal=Healing.Step(h.Health,h.MaxHealth,s.nextHeal,now)
    if healed~=h.Health then h.Health=healed end;s.nextHeal=nextHeal
    if Config.CompactCity and (r.Position.X<Config.MapMin.X-10 or r.Position.X>Config.MapMax.X+10 or r.Position.Z<Config.MapMin.Z-10 or r.Position.Z>Config.MapMax.Z+10 or r.Position.Y< -15) then
     resetMovement(p,s,h,r);running=false
     p.Character:PivotTo(World.SafeSpawn);protect(p,s)
     r.AssemblyLinearVelocity=Vector3.zero;r.AssemblyAngularVelocity=Vector3.zero
     state(p,"Returned to the safe courtyard")
    elseif not Config.CompactCity and not Config.ResonanceLayout and r.Position.Z>600 and (r.Position.Z>780 or math.abs(r.Position.X)>700) then
     resetMovement(p,s,h,r);running=false
     p.Character:PivotTo(CFrame.new(math.clamp(r.Position.X,-670,670),5,594));protect(p,s)
     state(p,"Lifeguard rescue · stay inside the gold buoys.")
    elseif r.Position.Y< -20 then
     local rescue,notice
     if World.FallRescue then rescue,notice=World.FallRescue(r.Position) end
     resetMovement(p,s,h,r);running=false;p.Character:PivotTo(rescue or World.SafeSpawn);protect(p,s)
     state(p,notice or "Rescued · back at "..(World.SafeSpawnLabel or "the safe hub"))
    end
   end
   if s.questDeadline and now>s.questDeadline then stopQuest(p);state(p,"Time's up · accept the task again to restart.") end
   p:SetAttribute("SprintCharge",s.sprintCharge);p:SetAttribute("SprintCooldown",math.max(0,s.sprintLockedUntil-now));p:SetAttribute("Sprinting",running==true)
   if tick%5==0 then state(p,nil,nil,nil,nil,true) end
  end
 end
end)
local function autosave(p,s)
 local completed,ok,reason=pcall(Profiles.Save,p.UserId,s.testBaseline or s.data)
 if not completed then ok=false;reason="exception" end
 -- A leave/rejoin can finish while UpdateAsync is yielding.
 if sessions[p]~=s or not p.Parent then return end
 if ok then s.saveDelayed=false
 elseif reason=="ownership" or reason=="unavailable" then
  s.canSave=false;s.saveDelayed=false;state(p,"Saving is unavailable. Progress from here is temporary; rejoin before continuing progression.",nil,true,"save")
 else
  local first=not s.saveDelayed;s.saveDelayed=true
  if first then state(p,"Save delayed. Your progress is still in this server; saving will retry automatically.",nil,true,"save") end
 end
end
local function stepAutosaves(now)
 if closing then return end
 local player,session
 for p,s in pairs(sessions) do
  if s.canSave and p.Parent and not s.autosaveInFlight and now>=s.nextAutosaveAt
   and (not session or s.nextAutosaveAt<session.nextAutosaveAt) then
   player,session=p,s
  end
 end
 if not session then return end
 -- Pace starts, including after a slow frame, without stacking a player's saves.
 session.nextAutosaveAt=now+60
 session.autosaveInFlight=true
 task.defer(function()
  if not closing and sessions[player]==session and player.Parent and session.canSave then
   autosave(player,session)
  end
  session.autosaveInFlight=false
 end)
end
task.spawn(function()
 while not closing do
  task.wait(.25)
  stepAutosaves(os.clock())
 end
end)
local function shutdown()
 local deadline=os.clock()+25
 shutdownSaveDeadline=deadline
 closing=true
 if arcadeClock then arcadeClock:Disconnect();arcade:Destroy() end
 Commerce.BeginShutdown(deadline)
 local pending=0
 local finalSaves={}
 -- Freeze gameplay before any final save can yield or release its lease.
 -- In-flight joins see closing and release their acquired profile instead.
 for p,s in pairs(sessions) do
  if s.testBeam then testBeamEnd(p,s,os.clock()) end
  if s.flight then TestFlight.Stop(p,s) end;disconnectSessionSignals(s)
  closeConversation(p);cancelSustained(p,s,os.clock());VoiceCombat.Cancel(s.voice)
  sessions[p]=nil
  if s.canSave then table.insert(finalSaves,{player=p,session=s}) end
 end
 for _,entry in ipairs(finalSaves) do
  local p,s=entry.player,entry.session
  if s.canSave then
   pending+=1
   task.spawn(function()
    local completed,ok,reason=pcall(Profiles.Save,p.UserId,s.testBaseline or s.data,true,deadline)
    pending-=1
    if not completed or not ok then warn("ScreamSimulator shutdown save failed",completed and reason or ok) end
   end)
  end
 end
 while pending>0 or departuresInFlight>0 or joinsInFlight>0 or Commerce.HasTransactions() do
  local remaining=deadline-os.clock()
  if remaining<=0 then break end
  task.wait(math.min(.1,remaining))
 end
end
game:BindToClose(shutdown)
