-- Append to Client with the matching server fixture. Measures rendered tracker text.
task.spawn(function()
 assert(game.PlaceId==0 and game.GameId==0 and game:GetService("RunService"):IsStudio() and not Config.ResonanceLayout)
 local texts={};local clipped={};local started=os.clock()
 local expected={}
 local function expect(q,step,progress)
  expected[q.name.."\n"..step.."\n"..progress.."/"..q.goal]=true
 end
 local guide=require(game:GetService("ReplicatedStorage").Shared.QuestGuide)
 for _,q in ipairs(Config.Quests) do
  if not q.retired then
   expect(q,guide.Step(q,0,false,false),0)
   expect(q,"Complete · claim in Quests",q.goal)
  end
 end
 for _,stop in ipairs(Config.DeliveryStops) do
  expect(Config.GetQuest("delivery"),"Deliver to the "..stop.name,0)
 end
 expect(Config.GetQuest("sprint"),"Run east along the promenade!",0)
 repeat
  task.wait(.1)
  if expected[tracked.Text] then texts[tracked.Text]=true;if not tracked.TextFits then clipped[tracked.Text]=true end end
 until workspace:GetAttribute("QuestGuideFixtureDone") or os.clock()-started>30
 local count=0;local missing={}
 for text in expected do
  if texts[text] then count+=1 else table.insert(missing,text) end
 end
 local passed=workspace:GetAttribute("QuestGuideFixtureDone")==true and #missing==0 and next(clipped)==nil
 workspace:SetAttribute("QuestGuideResult",game:GetService("HttpService"):JSONEncode({passed=passed,textVariants=count,clipped=clipped,missing=missing}))
 print("Quest guide",passed,count)
end)
