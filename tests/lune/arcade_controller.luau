-- Run the real controller against a synthetic clock, wire, UI and action service.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rules=require("../../src/ReplicatedStorage/Shared/ArcadeRules")
local function signal()
 local s={}
 function s:Connect(fn)
  assert(not self.fn)
  self.fn=fn
  return {Disconnect=function()self.fn=nil end}
 end
 function s:fire(...)self.fn(...)end
 return s
end
local now,timeout=100,nil
local wire={Parent=true,OnClientEvent=signal()}
function wire:FireServer(...)self.last={...}end
local function child(t,k)return t[k]end
local storage={WaitForChild=child,Shared={WaitForChild=child,ArcadeRules=rules},
 FindFirstChild=child,ScreamRemotes={FindFirstChild=child,Arcade=wire}}
local gui={MenuOpened=signal()}
local input={WindowFocusReleased=signal(),PreferredInput=rb.Enum.PreferredInput.Gamepad,GetFocusedTextBox=function()return nil end}
local run={RenderStepped=signal()}
local actions={}
function actions:BindActionAtPriority(key,fn,touch,priority,...)
 assert(not self.fn and not touch and priority>rb.Enum.ContextActionPriority.High.Value and select("#",...)==8)
 self.fn=fn;self.key=key
end
function actions:UnbindAction(key)assert(self.fn and self.key==key);self.fn=nil end
local lobby={Show=function(self,data,msg)self.msg=msg;self.data=data end,Hide=function()end,
 Focus=function()return "first" end,Results=function(self,mode,result,_,data)self.result=result;self.mode=mode;self.data=data end,
 UpdateStatus=function(self,result,data)assert(result==self.result);self.data=data end,
 Destroy=function(self)self.destroyed=true end}
local board={Step=function()end,Judge=function(self,l,v)self.judge=v end,Press=function(self,l)self.press=l end,
 Destroy=function(self)self.active=false end}
local audio={Cue=function(self,c)self.last=c end,Clear=function()end,Destroy=function(self)self.destroyed=true end}
local modules={WaitForChild=child,
 ArcadeLobby={new=function(_,choose)lobby.choose=choose;return lobby end},
 ArcadeBoard={new=function(_,tap)board.tap=tap;board.active=true;return board end},
 ArcadeAudio={new=function()return audio end}}
local env={Enum=rb.Enum,game={GetService=child,Players={},UserInputService=input,GuiService=gui,ReplicatedStorage=storage,
 ContextActionService=actions,RunService=run},workspace={GetServerTimeNow=function()return now end},
 script={Parent=modules},require=function(m)return m end,task={delay=function(_,cb)timeout=cb end}}
local Arcade=luau.load(fs.readFile("src/StarterPlayer/StarterPlayerScripts/Arcade.luau"),{environment=env})()
local a=Arcade.new({Visible=true},storage.ScreamRemotes)
local receive=wire.OnClientEvent
a:Open({savingAvailable=true})
assert(a:Focus()=="first" and not a:Back())
gui.SelectedObject="third"
a:Sync({savingAvailable=true,savingDelayed=true})
assert(lobby.data.savingDelayed and gui.SelectedObject=="third","Save warning lost or reset menu focus")
local function request(id)
 lobby.choose("precision")
 assert(wire.last[1]=="Start" and wire.last[2]=="precision")
 return {id=id,mode="precision",go=now+3,best=10,nonce=wire.last[3],seed=41}
end
local late=request(1)
assert(a:Back())
local start=request(2)
receive:fire("Start",late)
assert(wire.last[1]=="Quit" and wire.last[2]==1 and not a:Playing())
receive:fire("Start",start)
timeout()
assert(a:Playing() and board.active and not a:Focus())
local function press(code)
 assert(actions.fn("",rb.Enum.UserInputState.Begin,{KeyCode=code})==rb.Enum.ContextActionResult.Sink)
end
press(rb.Enum.KeyCode.One)
assert(not board.press)
now=start.go+.6
run.RenderStepped:fire()
press(rb.Enum.KeyCode.DPadRight)
assert(wire.last[1]=="Press" and wire.last[2]==2 and wire.last[3]==4 and board.press==4)
now+=.1
press(rb.Enum.KeyCode.Two)
assert(wire.last[3]==2)
receive:fire("Progress",{id=1,index=9})
assert(a.match.index==1)
receive:fire("Progress",{id=2,index=2,score=100,judged=1,verdict="perfect"})
assert(a.match.score==100 and board.judge=="perfect")
a:Sync({savingAvailable=false})
assert(a:Playing() and board.active,"Lost save permission cancelled the game")
receive:fire("Finish",{id=2,index=17,score=200,newBest=true})
now+=.4
run.RenderStepped:fire()
assert(lobby.result.score==200 and lobby.result.previousBest==10 and audio.last=="record")
assert(lobby.data and lobby.data.savingAvailable==false,"Result ignored mid-round save failure")
assert(not actions.fn and not board.active and not run.RenderStepped.fn and not a:Playing())
gui.SelectedObject="modes"
a:Sync({savingAvailable=true,savingDelayed=true})
assert(lobby.data.savingDelayed and gui.SelectedObject=="modes","Visible result missed save retry or reset focus")
a:Sync({savingAvailable=true})
assert(not lobby.data.savingDelayed and gui.SelectedObject=="modes","Stale retry warning")
receive:fire("Start",request(3))
input.WindowFocusReleased:fire()
assert(not actions.fn and wire.last[1]=="Quit" and wire.last[2]==3)
request(4);timeout()
assert(lobby.msg:find("No response"))
receive:fire("Start",request(5))
receive:fire("Finish",{id=5,index=17,score=300,newBest=true})
a:Sync({savingAvailable=false})
audio.last=nil
gui.MenuOpened:fire()
assert(lobby.result.score==300 and lobby.data.savingAvailable==false and not actions.fn and not audio.last,
 "A system menu interrupted an already confirmed result")
assert(a:Back(),"Missing results after system menu")
receive:fire("Start",request(6))
a:Destroy();a:Destroy()
assert(not receive.fn and not gui.MenuOpened.fn and not input.WindowFocusReleased.fn and not actions.fn)
assert(board.active==false and audio.destroyed and lobby.destroyed and wire.last[2]==6)
print("PASS arcade controller, lane keys, save transitions, focus, interruption, timeout, replay and teardown")
