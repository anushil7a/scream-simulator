"""Actual local health presentation module with lifecycle/UI doubles; no native replication claim."""
from pathlib import Path
import subprocess,tempfile,argparse
R=Path(__file__).resolve().parents[1]
SOURCE=R/'src/StarterPlayer/StarterPlayerScripts/HealthBarPresentation.luau'
CATALOG=(R/'src/ReplicatedStorage/Shared/BossCatalog.luau').read_text().split('local Layout=',1)[0]
PRE=r'''
local checks=0;local function check(v,m)assert(v,m);checks+=1 end
local signals={}
local function signal()
 local s={items={}};signals[#signals+1]=s
 function s:Connect(f)local c={Connected=true};function c:Disconnect()self.Connected=false end;c.f=f;table.insert(self.items,c);return c end
 function s:Fire(...)local list=table.clone(self.items);for _,c in ipairs(list)do if c.Connected then c.f(...)end end end
 function s:Count()local n=0;for _,c in ipairs(self.items)do if c.Connected then n+=1 end end;return n end
 return s
end
local function node(class,name)
 local o={ClassName=class,Name=name or class,children={},attrs={},events={},ChildAdded=signal(),ChildRemoved=signal(),AncestryChanged=signal(),DescendantAdded=signal(),DescendantRemoving=signal()}
 function o:IsA(c)return self.ClassName==c end
 function o:FindFirstChild(n)for _,v in ipairs(self.children)do if v.Name==n then return v end end end
 function o:FindFirstChildOfClass(c)for _,v in ipairs(self.children)do if v.ClassName==c then return v end end end
 function o:GetChildren()return table.clone(self.children)end
 function o:IsDescendantOf(w)local p=self.Parent;while p do if p==w then return true end;p=p.Parent end;return false end
 function o:GetAttribute(n)return self.attrs[n]end
 function o:GetAttributeChangedSignal(n)self.events[n]=self.events[n]or signal();return self.events[n]end
 function o:SetAttribute(n,v)self.attrs[n]=v;if self.events[n]then self.events[n]:Fire()end end
 function o:Destroy()self.Parent=nil;self.destroyed=true end
 return o
end
local function add(parent,child)child.Parent=parent;table.insert(parent.children,child);parent.ChildAdded:Fire(child);child.AncestryChanged:Fire(child,parent)end
local function remove(parent,child)for i,v in ipairs(parent.children)do if v==child then table.remove(parent.children,i);break end end;child.Parent=nil;parent.ChildRemoved:Fire(child);child.AncestryChanged:Fire(child,nil)end
local testNow=10000
local workspace={GetServerTimeNow=function()return testNow end}
local timers={}
local task={}
function task.delay(delay,fn)
 local timer={due=testNow+delay,fn=fn};timers[timer]=true;return timer
end
function task.cancel(timer) timers[timer]=nil end
local function advance(now)
 testNow=now
 local ready={}
 for timer in pairs(timers)do if timer.due<=now then table.insert(ready,timer) end end
 for _,timer in ipairs(ready)do if timers[timer] then timers[timer]=nil;timer.fn() end end
end
local created={};Instance={new=function(c)local o=node(c);created[#created+1]=o;return o end}
local Vector2={new=function(x,y)return vector.create(x,y,0)end}
UDim2={new=function(...)return {...}end,fromOffset=function(...)return {...}end,fromScale=function(...)return {...}end}
Color3={fromRGB=function(...)return {...}end}
Enum={HumanoidHealthDisplayType={AlwaysOn='on',AlwaysOff='off'},HumanoidStateType={Dead='dead',Running='running'},Font={GothamMedium=1},TextXAlignment={Right=2}}
local function humanoid()
 local h=node('Humanoid');h.HealthDisplayType='original';h.Died=signal();h.StateChanged=signal();h.state='running'
 h.DisplayName='Native identity';h.NameDisplayDistance=73;h.HealthDisplayDistance=61;h.NameOcclusion='native-team-policy';h.DisplayDistanceType='viewer'
 function h:GetState()return self.state end
 return h
end
'''
POST=r'''
local ratio=P.Value(43.2,100,'Moving');check(math.abs(ratio-.432)<1e-9,'Actual HP/max fraction')
check(P.Value(200,100)==1,'Clamp over-max')
for _,v in ipairs({0,-1,math.huge,-math.huge,0/0,'20',true,{}})do check(P.Value(v,100)==nil,'Invalid/dead health shown')end
for _,v in ipairs({0,-1,math.huge,0/0,'100'})do check(P.Value(10,v)==nil,'Invalid maximum shown')end
check(P.Value(50,100,'Defeated')==nil,'Defeated boss shown')
local model=node('Model');local core=node('Part');add(model,core)
local board=node('BillboardGui');add(core,board);board.Size={X={Scale=0,Offset=228},Y={Scale=0,Offset=52}};board.MaxDistance=90;board.AlwaysOnTop=false
local name=node('TextLabel');add(board,name);name.Text='Whispering Metronome · Lv 10';name.Size={old='name'};name.TextColor3='teal'
local oldSize,oldLabel=board.Size,name.Size
local b=P.Boss(model,board,name);local row,track,fill=created[1],created[2],created[3]
check(name.Size==oldLabel,'Boss health binder resized the authored name')
check(board.Size[2]==228 and board.Size[4]==66 and row.Position[2]==52,'Boss health row overlaps the nameplate')
check(not row.Visible,'Missing authoritative attrs must fail closed')
model:SetAttribute('BossMaxHealth',320);model:SetAttribute('BossHealth',320);model:SetAttribute('BossState','Idle')
check(row.Visible and fill.Size[1]==1,'Initial HP not exact')
model:SetAttribute('BossHealth',160);check(fill.Size[1]==.5,'Server HP update missing')
model:SetAttribute('BossHealth',0);check(not row.Visible,'Dead boss bar visible')
local status=created[4]
check(status and status.Visible and status.Text=='Defeated','Zero HP did not show a defeated nameplate')
model:SetAttribute('BossRespawnAt',10090)
check(status.Text=='Returns in 90s','Plate ignored the server respawn deadline')
advance(10089.1);check(status.Text=='Returns in 1s','Plate countdown did not round up')
advance(10090);check(status.Text=='Defeated' and next(timers)==nil,'Expired plate countdown kept running')
model:SetAttribute('BossRespawnAt',10180)
check(status.Text=='Returns in 90s' and next(timers)~=nil,'Updated deadline did not start bounded ticking')
model:SetAttribute('BossState','Defeated');model:SetAttribute('BossHealth',320);check(not row.Visible,'Reset health before phase leaked defeated bar')
model:SetAttribute('BossState','Idle');check(row.Visible and fill.Size[1]==1 and not status.Visible and next(timers)==nil,'Boss reset not reflected')
check(name.Text=='Whispering Metronome · Lv 10','Name/level changed')
check(board.AlwaysOnTop==false and board.MaxDistance==90,'Boss depth/range policy wrong')
check(#created==4,'Boss presentation grew beyond four nodes')
check(track.Size[1]==130 and track.Size[2]==5 and track.Position[1]==.5 and track.Position[2]==-65,'Boss bar not short and centered')
for _,node in ipairs(created)do check(not node.Active and not node.Selectable and not node.Interactable,'Health strip captures input')end
for i=1,1000 do model:SetAttribute('BossHealth',i%320+1)end;check(#created==4,'Updates allocate GUI')
model:SetAttribute('BossHealth',0)
check(next(timers)~=nil,'Defeated plate failed to start timer before teardown')
b:Destroy();b:Destroy();check(row.destroyed and status.destroyed and board.Size==oldSize and name.Size==oldLabel,'Boss teardown did not restore')
check(next(timers)==nil,'Destroyed boss plate retained countdown timer')
check(model:GetAttributeChangedSignal('BossHealth'):Count()==0,'Boss event retained')
local h=humanoid();h.Parent={};local observer=P.NativePlayer(h)
check(h.HealthDisplayType=='on','Native strip not enabled')
check(h.DisplayName=='Native identity' and h.NameOcclusion=='native-team-policy' and h.NameDisplayDistance==73 and h.HealthDisplayDistance==61 and h.DisplayDistanceType=='viewer','Unrelated native identity/distance/occlusion mutated')
h.state='dead';h.Died:Fire();check(h.HealthDisplayType=='off','Dead player strip not hidden')
h.state='running';h.StateChanged:Fire();check(h.HealthDisplayType=='on','Revival state not restored')
observer:Destroy();check(h.HealthDisplayType=='original' and h.Died:Count()==0 and h.StateChanged:Count()==0,'Native teardown failed')
observer=P.NativePlayer(h);h.HealthDisplayType='later owner';observer:Destroy();check(h.HealthDisplayType=='later owner','Teardown overwrote later native policy')
local world=node('Workspace');local localPlayer={};local remote={CharacterAdded=signal(),CharacterRemoving=signal()}
local c=node('Model');add(world,c);h=humanoid();add(c,h);remote.Character=c
local localH=humanoid();localPlayer.Character={humanoid=localH}
local players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function()return{localPlayer,remote}end}
local manager=P.Players(players,localPlayer,world);check(h.HealthDisplayType=='on' and localH.HealthDisplayType=='original','Local HUD/self native policy altered')
remove(world,c);check(h.HealthDisplayType=='original','Stream-out did not release native owner')
add(world,c);check(h.HealthDisplayType=='on','Stream-in did not restore native owner')
local old=h;remote.CharacterRemoving:Fire(c);check(old.HealthDisplayType=='original','Respawn old character retained')
local c2=node('Model');add(world,c2);remote.CharacterAdded:Fire(c2)
local h2=humanoid();add(c2,h2);check(h2.HealthDisplayType=='on','Late humanoid not bound')
old.state='dead';old.Died:Fire();check(h2.HealthDisplayType=='on','Stale character event affected respawn')
remove(c2,h2);check(h2.HealthDisplayType=='original','Removed humanoid retained native owner')
add(c2,h2);check(h2.HealthDisplayType=='on','Replacement humanoid not attached')
players.PlayerRemoving:Fire(remote);check(h2.HealthDisplayType=='original','Player departure retained native owner')
manager:Destroy();manager:Destroy()
check(players.PlayerAdded:Count()==0 and players.PlayerRemoving:Count()==0,'Global player events retained')
for _,s in ipairs(signals)do check(s:Count()==0,'Lifecycle connection leak')end
print('PASS '..checks..' actual health presentation/value/native lifecycle assertions; mocked engine, NOT native replication/occlusion proof')
'''
CLIENT=(R/'src/StarterPlayer/StarterPlayerScripts/HealthBars.client.luau').read_text()
CLIENT_PRE=r'''
local scene=node('Folder','ScreamSimulatorWorld');add(world,scene)
local folder=node('Folder','BossEncounters');add(scene,folder)
local boss=node('Model','metronome');local bossCore=node('Part','Core');add(boss,bossCore)
local bossBoard=node('BillboardGui','BossNameplate');bossBoard.Size={X={Scale=0,Offset=228},Y={Scale=0,Offset=52}};bossBoard.MaxDistance=90;bossBoard.AlwaysOnTop=false;add(bossCore,bossBoard)
local render=signal()
local authored=Vector2.new(0,.5)
bossBoard.Enabled=true;bossBoard.SizeOffset=authored;bossBoard.StudsOffsetWorldSpace=vector.create(0,14,0)
bossCore.Position=vector.create(0,0,0)
local anchorY,coreY,depth,anchorX=21,304,45,400
world.CurrentCamera={ViewportSize=Vector2.new(1280,720),CFrame={Position=vector.create(0,0,45)},WorldToViewportPoint=function(_,point)
 local y=point.Y==14 and anchorY or coreY
 return vector.create(anchorX,y,depth),depth>0 and y>=0 and y<800
end}
local bossName=node('TextLabel','NameAndLevel');bossName.Size={original=true};bossName.Text='Whispering Metronome · Lv 10';bossName.TextColor3='teal';add(bossBoard,bossName)
boss:SetAttribute('BossHealth',100);boss:SetAttribute('BossMaxHealth',200);add(folder,boss)
local initialNodes=#created
local script={Destroying=signal(),Parent={WaitForChild=function()return {}end}}
local storage={WaitForChild=function(self,name)
 if name=='BossCatalog' then return name end
 check(name=='Shared','Unexpected dependency');return self
end}
local game={GetService=function(_,name)
 if name=='RunService' then return {PreRender=render} end
 if name=='ReplicatedStorage' then return storage end
 check(name=='Players','Unexpected service or remote');return players
end}
local workspace=world
players.LocalPlayer=localPlayer
local require=function(module)return module=='BossCatalog' and catalog or P end
'''
CLIENT_POST=r'''
check(#created==initialNodes+4,'Client did not attach exact existing boss plate')
local visibleRow=created[initialNodes+1];check(visibleRow.Visible,'Client HP missing')
local function drop()
 render:Fire()
 return (authored.Y-bossBoard.SizeOffset.Y)*bossBoard.Size[4]
end
check(math.abs(drop()-49)<.01,'Clipped boss name was not pulled into view')
anchorY=180;check(drop()==0,'Unclipped boss moved')
anchorY=-44;coreY=237;check(math.abs(drop()-114)<.01,'Visible boss lost its name at a steep angle')
coreY=90;check(drop()<=67,'Boss plate dropped over the head')
coreY=-5;check(drop()==0,'Offscreen boss pinned to viewport')
coreY=304;anchorY=21;depth=-5;check(drop()==0,'Behind-camera boss pinned to viewport')
depth=45;bossCore.Position=vector.create(0,0,-46);check(drop()==0,'Distant plate moved')
bossCore.Position=vector.create(0,0,0);bossBoard.Enabled=false;check(drop()==0,'Hidden plate moved')
bossBoard.Enabled=true;check(drop()>0,'Re-enabled plate not tracked')
-- Galaxy A06 approach. The full plate clips even at the maximum safe drop.
local fullSize,fullText,fullNameSize=bossBoard.Size,bossName.Text,bossName.Size
local function phone() world.CurrentCamera.ViewportSize=Vector2.new(705,338) end
phone();anchorY=19.48;coreY=104.54
local moved=drop()
check(math.abs(anchorY+moved-bossBoard.Size[4]-4)<.01 and moved<=(coreY-anchorY)*.5,'Short screen clips boss plate')
check(bossName.Text=='Metronome · Lv 10' and bossName.Size[4]==24,'Phone title lost name or level')
local statusLabel=created[initialNodes+4]
check(visibleRow.Position[2]==32 and visibleRow.Visible and statusLabel.Position[4]==32 and bossBoard.Size[4]==46,'Phone bar and respawn row conflict')
-- At the Conductor, the entire title can be above the top edge even with the safe drop.
anchorY=-25;coreY=89
check(math.abs(anchorY+drop()-50)<.01 and bossBoard.SizeOffset.X>.5,'Tall boss lost its phone title')
world.CurrentCamera.ViewportSize=Vector2.new(515,291);anchorX=257;render:Fire()
check(bossBoard.SizeOffset.X>.5 and anchorX+228*(bossBoard.SizeOffset.X+.5)<=511,'Narrow landscape ran out of room')
phone();anchorX=560;render:Fire();check(bossBoard.SizeOffset.X<-.5,'Right edge clipped the phone title')
anchorX=396;anchorY=3;coreY=100;render:Fire()
check(bossBoard.SizeOffset.X<-.5,'Small camera movement flipped the phone title')
anchorX=120;render:Fire();check(bossBoard.SizeOffset.X>.5,'Left edge clipped the phone title')
anchorX=400;anchorY=19.48;coreY=104.54;render:Fire()
check(bossBoard.SizeOffset.X==0,'Boss title stayed beside an unobstructed head')
local stableSize=bossBoard.Size;render:Fire();check(bossBoard.Size==stableSize,'Rebuilt stable phone layout')
boss:SetAttribute('BossState','Defeated');check(statusLabel.Visible and not visibleRow.Visible,'Phone defeat row missing')
boss:SetAttribute('BossState','Idle')
bossBoard.Enabled=false;check(drop()==0 and not bossBoard.Enabled,'Aimed HUD lost control of the boss plate')
bossBoard.Enabled=true;check(drop()>0 and not bossBoard.AlwaysOnTop,'Phone boss plate ignores occlusion policy')
world.CurrentCamera.ViewportSize=Vector2.new(1024,768);render:Fire()
check(bossName.Size==fullNameSize and bossName.Text==fullText and bossBoard.Size[4]==fullSize[4]
 and visibleRow.Position[2]==52 and statusLabel.Position[4]==52,'Full title or layout failed to restore')
phone();render:Fire()
local initial=initialNodes
folder.ChildAdded:Fire(boss);check(#created==initial+4,'Repeated boss discovery duplicated GUI')
local ignored=node('Model','not_a_boss');add(folder,ignored);check(#created==initial+4,'Unbounded nonboss model binding')
boss.DescendantRemoving:Fire(bossCore);remove(boss,bossCore);check(visibleRow.destroyed,'Stream-out retained boss GUI')
check(bossBoard.SizeOffset==authored,'Stream-out retained camera offset')
check(bossName.Size==fullNameSize and bossName.Text==fullText,'Stream-out retained phone title')
add(boss,bossCore);boss.DescendantAdded:Fire(bossCore);check(#created==initial+8,'Stream-in did not rebuild boss plate')
remove(folder,boss);check(created[initial+5].destroyed,'Boss removal retained bar')
add(folder,boss);check(#created==initial+12,'Boss replacement not attached')
remove(scene,folder);check(created[initial+9].destroyed,'Folder replacement retained bar')
add(scene,folder);check(#created==initial+16,'Late encounter folder not attached')
remove(world,scene);check(created[initial+13].destroyed,'World replacement retained bar')
add(world,scene);check(#created==initial+20,'New world not attached')
for _,id in ipairs({"aurelia","typhon"}) do
 local arenaBoss=node('Model',id);local arenaCore=node('Part','Core');add(arenaBoss,arenaCore)
 local arenaBoard=node('BillboardGui','BossNameplate')
 arenaBoard.Size={X={Scale=0,Offset=228},Y={Scale=0,Offset=52}};arenaBoard.MaxDistance=90
 add(arenaCore,arenaBoard)
 local arenaName=node('TextLabel','NameAndLevel');arenaName.TextColor3='purple';add(arenaBoard,arenaName)
 arenaBoss:SetAttribute('BossHealth',40);arenaBoss:SetAttribute('BossMaxHealth',80)
 local before=#created
 add(folder,arenaBoss)
 check(#created==before+4 and created[before+1].Visible and created[before+3].Size[1]==.5,
   "Arena boss missing its actual health bar: "..id)
 remove(folder,arenaBoss)
 check(created[before+1].destroyed,'Arena boss removal retained health bar')
end
check(drop()>0,'Recreated board lost tracking')
bossName.Text='External title';local replacement={external=true};bossName.Size=replacement
world.CurrentCamera.ViewportSize=Vector2.new(1200,800);render:Fire()
bossBoard.SizeOffset=Vector2.new(1,1);render:Fire()
script.Destroying:Fire();check(bossBoard.SizeOffset.X==1,'Clobbered a later offset owner')
check(bossName.Text=='External title' and bossName.Size==replacement,'Overwrote independent title owner')
check(created[initial+17].destroyed,'Script teardown retained boss GUI')
local count=#created;boss.DescendantAdded:Fire(bossCore);players.PlayerAdded:Fire(remote)
check(#created==count,'Retired LocalScript installed stale UI')
for _,s in ipairs(signals)do check(s:Count()==0,'Client integration event leak')end
print('PASS '..checks..' total actual health module + LocalScript discovery/streaming/teardown assertions; mocked engine only')
'''
def run(source,negative=False,client=CLIENT,expected=None):
 code=PRE+'\nlocal catalog=(function()\n'+CATALOG+'\nreturn Catalog\nend)()\nlocal P=(function()\n'+source+'\nend)()\n'+POST+'\n'+CLIENT_PRE+'\n(function()\n'+client+'\nend)()\n'+CLIENT_POST
 with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=R/'tests',delete=False)as f:f.write(code);p=Path(f.name)
 try:
  r=subprocess.run(['luau',str(p)],capture_output=True,text=True);out=r.stdout+r.stderr
  if negative:
   assert r.returncode and (expected is None or expected in out),out
   print('PASS negative control:',expected or out.splitlines()[0])
  else:assert not r.returncode,out;print(out,end='')
 finally:p.unlink()
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--negative-controls',action='store_true');a=p.parse_args();s=SOURCE.read_text();run(s)
 if a.negative_controls:
  run(s,True,CLIENT.replace('record.view.Fit(camera)',''),expected='Clipped boss name was not pulled into view')
  run(s.replace('(body.Y-anchor.Y)*.5','body.Y-anchor.Y'),True,expected='Boss plate dropped over the head')
  run(s.replace('    if visible then','    if true then'),True,expected='Offscreen boss pinned to viewport')
  run(s,True,CLIENT.replace('bossTitles[spec.id]=(', 'bossTitles[spec.id]=spec.id~="aurelia" and (',1),
      expected='Arena boss missing its actual health bar: aurelia')
  run(s.replace('fromOffset(8,nameplateHeight)', 'fromOffset(8,32)',1),True,
      expected='Boss health row overlaps the nameplate')
  run(s.replace('if side~=0 then drop=needed end',''),True,expected='Tall boss lost its phone title')
  run(s.replace('prior~=0 and needed+10>safe','false'),True,expected='Small camera movement flipped')
  run(s.replace('if right>=room and','if true and'),True,expected='Right edge clipped')
  run(s.replace('viewport.Y<=500','viewport.Y<300'),True,expected='Short screen clips boss plate')
  run(s.replace('height=rowY+14','height=66'),True,expected='Short screen clips boss plate')
  run(s.replace('new(.5,-65,0,rowY)','new(.5,-65,0,52)'),True,expected='Phone bar and respawn row conflict')
  run(s.replace('label.Text==ownedTitle','true').replace('label.Size==ownedLabelSize','true'),True,expected='Overwrote independent title owner')
  run(s.replace(' or state=="Defeated"',''),True)
  run(s.replace('"BossState","BossRespawnAt"','"BossState"'),True,expected='Plate ignored the server respawn deadline')
  run(s.replace('math.ceil(remaining)','math.floor(remaining)'),True,expected='Plate countdown did not round up')
  run(s.replace('alive=false;stopTimer();disconnect(connections)','alive=false;disconnect(connections)'),True,expected='Destroyed boss plate retained countdown timer')
  run(s.replace('humanoid.HealthDisplayType==owned','true'),True)
  run(s.replace('disconnect(record.characterConnections);','',1),True)
