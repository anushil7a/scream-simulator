-- Offline rectangles and focus graph. Native glyphs and scrolling still need Studio.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local env=table.clone(rb)
env.Instance={new=function(class)
 assert(class=="UITextSizeConstraint")
 return {}
end}
local source=fs.readFile("src/StarterPlayer/StarterPlayerScripts/RecordsView.luau")
local view=luau.load(source,{environment=env})()
local offset=rb.UDim2.fromOffset
local draws=0
local function mount(data,width,hall,scope)
 local cards,objects={},{}
 local function node(parent,name,size,pos)
  local item={Name=name,Size=size,Position=pos,children={}}
  if parent then table.insert(parent.children,item) end
  table.insert(objects,item)
  return item
 end
 local chosen
 local focus=view.Draw(data,{
  width=width,hall=hall,scope=scope,
  card=function(h)
   local box=node(nil,"Card",offset(width-8,h),offset(0,0))
   table.insert(cards,box)
   return box
  end,
  frame=node,
  label=function(parent,value,size,pos)
   local item=node(parent,"Label",size,pos)
   item.Text=value
   return item
  end,
  button=function(parent,name,value,size,pos,callback)
   local item=node(parent,name,size,pos)
   item.Text=value
   item.invoke=callback
   return item
  end,
  choose=function(nextScope) chosen=nextScope end,
 })
 local items={}
 for _,obj in objects do
  assert(not items[obj.Name],"Repeated control "..obj.Name)
  items[obj.Name]=obj
  local w,h=obj.Size.X.Offset,obj.Size.Y.Offset
  for i,child in obj.children do
   local x,y=child.Position.X.Offset,child.Position.Y.Offset
   local right,base=x+child.Size.X.Offset,y+child.Size.Y.Offset
   assert(x>=0 and y>=0 and right>x and base>y and right<=w and base<=h,"Bad bounds "..child.Name)
   for j=1,i-1 do
    local other=obj.children[j]
    local ox,oy=other.Position.X.Offset,other.Position.Y.Offset
    assert(ox>=right or oy>=base or ox+other.Size.X.Offset<=x or oy+other.Size.Y.Offset<=y,
     "Overlapping "..child.Name.." and "..other.Name)
   end
  end
 end
 local visit,career=items.RecordsVisit,items.RecordsCareer
 assert(visit.Size.Y.Offset>=44 and career.Size.Y.Offset>=44)
 assert(focus==(scope=="career" and career or visit))
 assert(visit.NextSelectionRight==career and career.NextSelectionLeft==visit)
 assert(visit.NextSelectionDown==cards[2] and career.NextSelectionDown==cards[2])
 local last=focus
 for i,box in cards do
  assert(box.LayoutOrder==i and box.Size.Y.Offset<=128)
  if i>1 then
   assert(box.Selectable and not box.invoke,"Reading section should not be a button")
   assert(last.NextSelectionDown==box and box.NextSelectionUp==last,"Broken controller chain")
   last=box
  end
 end
 assert(not last.NextSelectionDown)
 career.invoke()
 assert(chosen=="career")
 visit.invoke()
 assert(chosen=="visit")
 draws+=1
 return items
end

local visit=table.freeze({casts=3,connects=2,damage=1284.5,best=701.5,dodges=7,trainerWins=3,precision=1565,chain=800,
 bossWins=1,pvpWins=2,assists=4,duels=8,duelWins=3,duelDraws=1,dashStandard=24125,dashBoosted=9050})
local career=table.freeze({casts=10,damage=5000,connects=10,best=2999,duels=3,duelDraws=1,dashBoosted=18000})
local snapshot=table.freeze({visit=visit,career=career,revision=35})
for _,width in {260,268,322,368,452,527,528,667,668,800} do
 for _,hall in {false,true} do
  local v=mount({records=snapshot},width,hall,"visit")
  assert(v.BestCast.Text=="701.5" and v.TotalDamage.Text=="1,284.5")
  assert(v.ContactRate.Text=="67%" and v.ContactCount.Text=="2 of 3 casts")
  assert(v.precision.Text=="1,565" and v.chain.Text=="800" and v.tempo.Text=="—")
  assert(v.WinNote.Text:find("credited") and v.BestCastTitle.Text:find("DAMAGE"))
  assert(math.abs(v.ContactFill.Size.X.Offset-(width-32)*2/3)<1)
  for _,key in {"dodges","trainerWins","bossWins","pvpWins","assists","duels"} do
   assert(v[key].Text==tostring(visit[key]),key)
  end
  assert(v.DuelWins.Text=="3" and v.DuelDraws.Text=="1" and v.DuelLosses.Text=="4")
  assert(v.dashStandard.Text=="24.125 s" and v.dashBoosted.Text=="9.050 s")
  assert(not v.CareerNote and v.RecordsStatus.Text=="Only visible to you")
  local c=mount({records=snapshot,testSession=true,savingAvailable=false},width,hall,"career")
  assert(c.RecordsStatus.Text:find("paused") and c.NextTitle.Text=="REAL RECORDS ONLY")
  assert(c.CareerNote.Text:find("this update") and c.BestCast.Text=="2,999")
  assert(c.ContactRate.Text=="100%" and c.DuelWins.Text=="0" and c.DuelLosses.Text=="2")
  assert(c.dashStandard.Text=="—" and c.dashBoosted.Text=="18.000 s")
  local empty=mount({records={visit={},career={}},savingAvailable=false},width,hall,"visit")
  assert(empty.BestCast.Text=="—" and empty.TotalDamage.Text=="—")
  assert(empty.ContactRate.Text=="—" and not empty.ContactFill and empty.ContactCount.Text=="No casts yet")
  assert(empty.DuelTitle.Text:find("No matches") and empty.DashTitle.Text:find("No finishes"))
  assert(empty.NextTarget.Text:find(hall and "cyan line" or "Rookie"))
  assert(empty.RecordsStatus.Text:find("Not saved"))
 end
end
local miss=mount({records={visit={casts=2}},savingDelayed=true},268,false,"visit")
assert(miss.RecordsStatus.Text:find("delayed") and miss.ContactRate.Text=="0%" and not miss.ContactFill)
local big=mount({records={career={casts=1e12,connects=1e12-1,damage=1e12,best=.01}}},268,true,"career")
assert(big.TotalDamage.Text=="1T" and big.BestCast.Text=="<0.1" and big.ContactRate.Text==">99%")
local rare=mount({records={visit={casts=10000,connects=1}}},268,false,"visit")
assert(rare.ContactRate.Text=="<1%" and rare.ContactFill.Size.X.Offset==1)
assert(mount({},280,true,"visit").RecordsLoading)
print("PASS Records view",draws,"offline layouts, scope actions, focus, stats and save states")
