-- Short current-step directions for the HUD; never grants progress or rewards.
local Guide={}
function Guide.Step(quest,progress,carrying,racing,soccerDetail,deliveryName)
 if not quest then return nil end
 if progress>=quest.goal then return "Complete · claim in Quests" end
 if quest.id=="nick" then return soccerDetail or "Return to Nick's coastal court" end
 if quest.id=="delivery" then return carrying and "Deliver to the "..(deliveryName or "boardwalk music stage") or "Pick up coffee at the market" end
 if quest.id=="sprint" then return racing and "Run east along the promenade!" or quest.startHint or "Start beside the lifeguard tower" end
 local directions={
  garden="Water flowerbeds in Rambla Gardens",
  beach="Collect bottles along the beach",
  crowd="Hit 3 different NPCs during one beam",
  arena_assist="Assist an equal/higher-level player KO",
  dodge="Dodge enemy beams in PvP",
  arena="KO an equal/higher-level player in PvP",
 }
 return directions[quest.id] or quest.description
end
return Guide
