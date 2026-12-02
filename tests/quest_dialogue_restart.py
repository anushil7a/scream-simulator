"""Actual NPC dialogue renderer/callback with mock GUI; no native text metrics."""
from pathlib import Path
import argparse,subprocess,tempfile
R=Path(__file__).resolve().parents[1];p=argparse.ArgumentParser();p.add_argument('--baseline',action='store_true');p.add_argument('--negative-controls',action='store_true');a=p.parse_args()
path='src/StarterPlayer/StarterPlayerScripts/Client.client.luau'
s=subprocess.check_output(['git','show','af8c277:'+path],cwd=R,text=True,encoding='utf-8') if a.baseline else (R/path).read_text(encoding='utf-8')
f=s[s.index('showConversation=function(info)'):s.index('\nlocal function refreshQuestObjects()')]
layout=s[s.index('function conversationView.orderOptions()'):s.index('closeConversation=function()')]+s[s.index('function conversationView.layout(viewport)'):s.index('showConversation=function(info)')] if 'function conversationView.layout(viewport)' in s else ''
setup=r'''
local n=0;local function check(v,m)assert(v,m);n+=1 end
local UDim2={new=function(...)return {...}end,fromOffset=function(...)return {...}end};local UDim={new=function(...)return {...}end};local Vector2={zero={}};local Enum={AutomaticSize={Y='Y'}}
local conversationRevision=0;local clientDestroyed=false
local conversationView={compact=false,close={},listLayout={}}
local modal={};local devPanel={};local conversationName={};local conversationPanel={};local conversationList={GetChildren=function()return {}end}
local texts,buttons,sent={},{},{};local closed=0
local function label(_,text)local l={Text=text};table.insert(texts,l);return l end
local function button(_,name,text,size,pos,callback)local b={Text=text,callback=callback};table.insert(buttons,b);return b end
local function cancelCapture()end;local function closeConversation()closed+=1 end
local function closeMenu()modal.Visible=false end -- Lifecycle exercised separately by shop_modal_lifecycle.py
local action={FireServer=function(_,verb,id)table.insert(sent,{verb,id})end}
local goals={garden=3,practice_beams=3,beach=6,delivery=1,arena_assist=1}
local names={arena_assist='Team Effort'}
local Config={GetQuest=function(id)return goals[id] and {goal=goals[id],name=names[id]}end}
local data={quests={}}
local route,selected
local academy={
 refreshTestLauncher=function()end,
 NavigationCatalog={Resolve=function(_,id)return id==route and {} or nil end},
 selectGuide=function(kind,id)selected={kind,id}end,
}
'''
checks=r'''
for _,id in ipairs({'garden','practice_beams','beach','delivery'})do
 for _,kind in ipairs({'zero','partial','active','complete','claimed','missing'})do
  texts={};buttons={};sent={};closed=0;data.quests={};data.activeQuest=nil
  local goal=goals[id];local progress=kind=='zero' and 0 or kind=='complete' and goal or kind=='claimed' and goal or math.max(0,goal-1)
  if kind~='missing'then data.quests[id]={progress=progress}end
  if kind=='active'then data.activeQuest=id end
  local q={id=id,name='Task',description='Objective',claimed=kind=='claimed',complete=kind=='complete' or kind=='claimed'}
  showConversation({name='NPC',line='Hello',hint='Hint',quests={q}})
  local b=buttons[2];local restart=kind=='partial' and goal>1
  local all='';for _,l in ipairs(texts)do all..=l.Text end
  check((all:find('Restarting resets this unfinished progress.',1,true)~=nil)==restart,'Restart disclosure mismatch '..id..' '..kind)
  check((b.Text:find('Restart: ',1,true)==1)==restart,'Restart label mismatch '..id..' '..kind)
  if kind=='active' then
   check(all:find('In progress: Task',1,true)~=nil and #buttons==3,'Active task without a route offered a duplicate action')
   check(#sent==0 and closed==0,'Rendering active task sent an action')
   continue
  end
  check(b.Active==(kind~='claimed') and b.AutoButtonColor==b.Active,'Claimed interaction changed')
  b.callback()
  if kind=='claimed'then check(#sent==0 and closed==0,'Claimed task sent action')
  else check(#sent==1 and sent[1][1]==(kind=='complete' and 'ClaimQuest' or 'AcceptQuest') and (kind=='complete' and sent[1][2]==id or kind~='complete' and sent[1][2].id==id) and closed==1,'Action contract changed')end
 end
end
-- Reopening Mar with a Garden task active should resume guidance without a duplicate accept.
texts={};buttons={};sent={};closed=0;data.activeQuest='garden';route='garden';selected=nil
local garden={id='garden',name='Rambla Gardens',description='Water three flowerbeds.'}
local dialogue={name='Mar Soler',line='Hello',hint='Hint',quests={garden}}
showConversation(dialogue)
check(#buttons==4 and buttons[2].Text=='Continue: Rambla Gardens','Active task did not promote its guide')
check(buttons[2].Active~=false,'Active task guide was disabled')
local click=buttons[2].callback
click()
check(#sent==0 and closed==1 and selected and selected[1]=='quest' and selected[2]=='garden','Continuing did not select only the active route')
closed=0;selected=nil;route=nil
click()
check(#sent==0 and closed==0 and not selected,'Stale continue action left dialogue')
route='garden';data.activeQuest='beach'
click()
check(#sent==0 and closed==0 and not selected,'Switched quest kept a stale continue action')
route=nil;data.activeQuest=nil
if not historical then
 texts={};buttons={};sent={};closed=0
 data.activeQuest='arena_assist';data.questAttempt=17;data.quests={garden={progress=1},beach={progress=6}}
 local beach={id='beach',name='Leave Only Footprints',description='Collect litter.',complete=true}
 showConversation({name='Mar Soler',line='Hello',hint='Hint',quests={garden,beach}})
 check(buttons[2].Text=='Switch to: Rambla Gardens','Dialogue hid that accepting replaces an active quest')
 check(buttons[3].Text=='Claim: Leave Only Footprints','Dialogue called an earned claim a switch')
 local copy='';for _,l in ipairs(texts)do copy..=l.Text..'\n' end
 check(copy:find('Switching ends Team Effort. Unfinished progress resets.',1,true)~=nil,'Dialogue hid the name or cost of the replaced quest')
 check(copy:find('Restarting resets this unfinished progress.',1,true)~=nil,'Switching hid the reset of the destination quest')
 check(#sent==0 and closed==0,'Rendering a switch changed quest state')
 buttons[2].callback()
 check(#sent==1 and sent[1][1]=='AcceptQuest' and sent[1][2].id=='garden' and sent[1][2].fromAttempt==17 and closed==1,'Switch omitted the rendered attempt')
 texts={};buttons={};sent={};closed=0
 showConversation({name='Mar Soler',line='Hello',hint='Hint',quests={beach}})
 for _,l in ipairs(texts)do check(not l.Text:find('Unfinished progress resets.',1,true),'Earned claims displayed a switch warning')end
 if conversationView.layout then
  texts={};buttons={};data.quests={}
  showConversation(dialogue)
  local warning,detail,choice=texts[2],texts[3],buttons[2]
  conversationView.layout({X=491,Y=145})
  check(warning.LayoutOrder<choice.LayoutOrder and choice.LayoutOrder<detail.LayoutOrder,'Short dialogue clipped the first switch behind the description')
  conversationView.layout({X=800,Y=375})
  check(warning.LayoutOrder<detail.LayoutOrder and detail.LayoutOrder<choice.LayoutOrder,'Wider dialogue did not restore the description before the switch')
  texts={};buttons={};data.quests={garden={progress=1}}
  showConversation(dialogue)
  conversationView.layout({X=491,Y=145})
  check(texts[3].LayoutOrder<buttons[2].LayoutOrder and texts[3].Text:find('Restarting resets',1,true),'Short dialogue moved a second reset warning after the switch')
 end
 data.activeQuest=nil;data.questAttempt=nil;data.quests={}
end
-- The server supplies unlocked dialogue choices; absent/locked choices stay absent.
texts={};buttons={};sent={};showConversation({name='NPC',line='Hello',hint='Hint',quests={}})
check(#buttons==3 and #sent==0,'Renderer invented locked quest choice')
if conversationView.layout then
 for _,height in ipairs({150,162,204,205,375})do
  for _,hasQuest in ipairs({true,false})do
   texts={};buttons={};data.activeQuest=nil
   local quest={id='garden',name='Task',description='Objective'}
   showConversation({name='NPC',line='Hello',hint='Hint',quests=hasQuest and {quest} or {}})
   conversationView.layout({X=509,Y=height})
   local compact=height<205
   check(conversationPanel.Size[2]==math.min(340,height-(compact and 16 or 36)) and conversationList.Size[4]==(compact and -52 or -66),'Dialogue body did not resize')
   check(conversationView.close.Size[1]==(compact and 44 or 38) and conversationView.close.Size[2]==(compact and 44 or 34),'Dialogue close was undersized')
   check(texts[1].LayoutOrder+1==buttons[1].LayoutOrder,'Greeting separated from optional hint')
   if hasQuest then
    check((buttons[2].LayoutOrder<buttons[1].LayoutOrder)==compact,'Compact dialogue did not prioritize quest')
    check(buttons[1].LayoutOrder<buttons[#buttons].LayoutOrder,'Hint appeared after the exit choice')
   else
    check(texts[1].LayoutOrder==1,'Dialogue without quests moved its greeting')
   end
   buttons[1].callback()
   check(texts[1].Text=='Hint','Optional hint failed to update the greeting')
  end
 end
end
print('PASS',n,'actual dialogue assertions; mocked GUI/catalog goals, no native fit')
'''
def run(fragment,error=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=R/'tests',encoding='utf-8',delete=False)as t:t.write(setup+layout+fragment+checks);q=Path(t.name)
 try:r=subprocess.run(['luau',str(q)],capture_output=True,text=True)
 finally:q.unlink()
 out=r.stdout+r.stderr
 if error:assert r.returncode and error in out,out;print('PASS expected failure:',error)
 else:print(out,end='');assert r.returncode==0
if a.baseline:
 setup+='\nlocal historical=true\n'
 checks=checks.replace("(kind=='complete' and sent[1][2]==id or kind~='complete' and sent[1][2].id==id)","sent[1][2]==id")
 run(f,'Restart disclosure mismatch garden partial')
else:
 run(f)
 if a.negative_controls:
  for old,new,error in [
   ('switching and "Switch to: " or ','','Dialogue hid that accepting replaces an active quest'),
   ('current and current.name or "your current task"','"your current task"','Dialogue hid the name or cost of the replaced quest'),
   ('if switching and not switchWarningShown then','if activeQuest and not switchWarningShown then','Earned claims displayed a switch warning'),
   ('restarting and "\\n\\nRestarting resets this unfinished progress."','false and "\\n\\nRestarting resets this unfinished progress."','Restart disclosure mismatch garden partial'),
   ('restarting and "Restart: "','false and "Restart: "','Restart label mismatch garden partial'),
   ('if not q.claimed and not q.complete and data.activeQuest==q.id then','if false then','Active task without a route offered a duplicate action'),
   ('if data.activeQuest~=q.id or not academy.NavigationCatalog.Resolve("quest",q.id,data) then return end','if false then return end','Stale continue action left dialogue'),
   ('if data.activeQuest~=q.id or not academy.NavigationCatalog.Resolve("quest",q.id,data) then return end','if not academy.NavigationCatalog.Resolve("quest",q.id,data) then return end','Switched quest kept a stale continue action'),
   ('action:FireServer("ClaimQuest",q.id)','action:FireServer("AcceptQuest",{id=q.id,fromAttempt=fromAttempt})','Action contract changed')]:
   assert f.count(old)==1,old;run(f.replace(old,new),error)

if a.negative_controls and not a.baseline:
 run(f.replace('  conversationView.orderOptions()', '  conversationView.secondaryOrder=-5;conversationView.orderOptions()'), 'Compact dialogue did not prioritize quest')
 run(f.replace('if firstSwitch and not restarting then','if false then'),'Short dialogue clipped the first switch behind the description')
 run(f.replace('if firstSwitch and not restarting then','if firstSwitch then'),'Short dialogue moved a second reset warning after the switch')
