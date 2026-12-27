-- Run once in a fresh local Hall playtest, Client only. Stop Play to discard.
-- Real public Test Tools commands, real server cooldown, no synthetic beams.
-- Record each shot between Prepare:Invoke(index) and Shoot:Invoke(), indices 0..10.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and game.GameId==0 and game.PlaceId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true,"Not a rehearsal")
local players=game:GetService("Players")
assert(#players:GetPlayers()==1,"Solo Play required")
local p=players.LocalPlayer
local gui=p.PlayerGui
assert(not gui:FindFirstChild("BeamProof"),"Already running")
local shared=game.ReplicatedStorage.Shared
local layout=require(shared.ResonanceLayout)
local remotes=game.ReplicatedStorage.ScreamRemotes
assert(remotes:GetAttribute("TestToolsAvailable")==true)
local action=remotes.Action
local start=os.clock()
local function since() return math.round((os.clock()-start)*1000)/1000 end
local function waitFor(fn)
 local deadline=os.clock()+4
 repeat
  task.wait(.04)
  if fn() then return end
 until os.clock()>deadline
 error("Expected a local Test Tools state update")
end
local function level() return p:GetAttribute("ScreamLevel") end
local function advance(command,n)
 action:FireServer("DevCommand",command)
 waitFor(function()return level()==n end)
end
local character=assert(p.Character)
local root=character.HumanoidRootPart
local target=Vector3.new(layout.Rally.x,3,layout.Rally.z)
action:FireServer("DevCommand","Arena")
waitFor(function()return (root.Position-target).Magnitude<4 end)
task.wait(.45)
advance("LevelOne",1)
local origin=root.Position+Vector3.yAxis*1.5
local aim=origin-Vector3.zAxis*120
local camera=workspace.CurrentCamera
-- The old rear camera sat inside a speaker after Hall compaction.
local focus=origin-Vector3.zAxis*26
local pose=CFrame.lookAt(origin+Vector3.new(34,9,-20),focus)
local function frame()
 camera.CameraType=Enum.CameraType.Scriptable
 camera.CFrame=pose
 camera.Focus=CFrame.new(focus)
 camera.FieldOfView=46
end
frame()
run:BindToRenderStep("QAFrame",Enum.RenderPriority.Last.Value+10,frame)
local board=Instance.new("ScreenGui")
board.Name="BeamProof";board.ResetOnSpawn=false;board.IgnoreGuiInset=true;board.DisplayOrder=1000
board.Parent=gui
local title=Instance.new("TextLabel")
title.AnchorPoint=Vector2.new(.5,0);title.Position=UDim2.fromScale(.5,.085)
title.Size=UDim2.fromScale(.44,.055);title.BackgroundColor3=Color3.fromRGB(17,28,45)
title.BorderSizePixel=0;title.BackgroundTransparency=.1
title.Font=Enum.Font.GothamBold;title.TextColor3=Color3.fromRGB(255,211,111)
title.TextScaled=true;title.Text="TEST BEAM";title.Parent=board
local padding=Instance.new("UIPadding")
padding.PaddingTop=UDim.new(.16,0);padding.PaddingBottom=UDim.new(.16,0);padding.Parent=title
local function hook(name)
 local b=Instance.new("BindableFunction");b.Name=name;b.Parent=board;return b
end
local prepared,record,readyAt=nil,nil,0
remotes.Effect.OnClientEvent:Connect(function(kind,pos,id,tint,dir,length,width,_,actual,seq)
 if not record or kind~="TestBeam" or id~=p.UserId then return end
 record.packets+=1
 record.first=record.first or since()
 record.last=since();record.sequence=seq;record.actual=actual
 record.minLength=math.min(record.minLength,length);record.maxLength=math.max(record.maxLength,length)
 record.wrongLevel=record.wrongLevel or record.expected~=actual
end)
local function prepare(index)
 assert(not record and index%1==0 and index>=0 and index<=10)
 assert(#players:GetPlayers()==1 and p.Character==character and (root.Position-target).Magnitude<4)
 local expected=math.min(100,1+index*10)
 if level()>expected then advance("LevelOne",1) end
 while level()<expected do advance("AddLevels",math.min(100,level()+10)) end
 assert(level()==expected)
 local unlock=math.max(index*10,1)
 title.Text=string.format("TIER %02d     /     LEVEL %d     /     TEST BEAM 100%%",unlock,expected)
 frame()
 local remaining=math.max(readyAt-os.clock(),(p:GetAttribute("ProtectionEnds") or 0)-workspace:GetServerTimeNow(),.15)
 task.wait(remaining+.15)
 prepared=expected
 return string.format("Ready for level %d, t=%.3f",expected,since())
end
local function shoot()
 assert(prepared and prepared==level() and not record)
 local packet={power=100,aim=aim}
 local data={expected=prepared,packets=0,minLength=110,maxLength=0,began=since(),wrongLevel=false,
  lighting=game:GetService("Lighting").ClockTime,camera=tostring(camera.CFrame),renderFrames=0}
 record=data;prepared=nil
 local began=os.clock()
 local nextPulse=began+.125
 action:FireServer("TestBeamBegin",packet)
 while os.clock()-began<2.2 do
  run.RenderStepped:Wait()
  if os.clock()>=nextPulse then
   nextPulse=os.clock()+.125
   action:FireServer("TestBeamPulse",packet)
  end
  if workspace:FindFirstChild("VoiceEnergy") then data.renderFrames+=1 end
 end
 action:FireServer("TestBeamStop")
 data.stopped=since();readyAt=os.clock()+5.15
 task.wait(.25)
 data.ok=data.packets>=10 and not data.wrongLevel and data.renderFrames>=10
 record=nil
 return game:GetService("HttpService"):JSONEncode(data)
end
hook("Prepare").OnInvoke=prepare
hook("Shoot").OnInvoke=shoot
hook("Batch").OnInvoke=function(first,last)
 assert(first<=last and first>=0 and last<=10)
 local reports={}
 for index=first,last do
  if index~=first or prepared~=math.min(100,1+index*10) then prepare(index) end
  table.insert(reports,shoot())
 end
 return table.concat(reports,"\n")
end
return prepare(0)
