-- Bounded notice geometry; coordinates share the existing HUD ScreenGui inset.
local Layout={}
function Layout.DesktopTestBesideMap(width,height,map)
 return width>=480 and height<220 and map and map.available
end
function Layout.CompactTouchTestWidth(width,height,map)
 -- Leave room for Talk between the status card and Test beneath collapsed MAP.
 if map and map.available and map.height==44 and width>=356 and width<386 and width>height then return 56 end
end
function Layout.Get(width,height,touch,map,testTools,talkVisible,statusPosition,statusSize,objectiveBottom,zoneRight,statusBadges,trainerTalk,trainerAim,travel,phoneBossRail)
 local right=width-14
 local mapAvailable=map and map.available
 local compactTestWidth=touch and Layout.CompactTouchTestWidth(width,height,map)
 local testLeft=testTools and width-14-(compactTestWidth or (width<432 and 86 or 112))
 if mapAvailable then right=math.min(right,width-map.width-22) end
 local toolsBesideMap=not touch and testTools and Layout.DesktopTestBesideMap(width,height,map)
 if toolsBesideMap then right=math.min(right,width-map.width-74)
 elseif testLeft then right=math.min(right,testLeft-8) end
 -- Keep travel left of the portal hand and above the stock movement area.
 if travel and touch and not talkVisible and not statusBadges and width>height
  and height>=280 and height<540 and right-272>=240 then
  if statusPosition and width>=660 then
   local y=math.ceil(math.max(statusPosition.Y+statusSize.Y,objectiveBottom or 0)+4)
   local room=height-98-y
   if room>=36 then return {x=14,y=y,width=242,height=math.min(64,room),available=true} end
  end
  -- With a tall objective, keep the fallback between Navigation and Test.
  -- Wider phones show a separate save warning starting at y40.
  return {x=272,y=2,width=math.min(360,right-272),height=width>=820 and 36 or 44,available=true}
 end
 if phoneBossRail and not talkVisible then
  -- The quest is in the header. Stop above the stock movement controls.
  local y=height>=304 and 158 or 146
  return {x=14,y=y,width=242,height=math.clamp(height-y-102,36,88),available=true}
 end
 local bottom=height-(touch and 203 or 110)
 local h=math.floor(math.min(height*.35,bottom-66))
 local w=math.floor(math.min(640,right-14))
 local result={x=14,y=66,width=math.max(0,w),height=math.max(0,h),available=w>=120 and h>=44 and (not touch or width>=312)}
 local status=statusPosition and {x=statusPosition.X,y=statusPosition.Y,width=statusSize.X,height=statusSize.Y}
 if status and result.available and Layout.Overlaps(result,status) then
  -- Keep health and progress readable while a notice is on screen.
  local beside=math.ceil(status.x+status.width+8)
  if right-beside>=120 then
   result.x=beside;result.width=math.floor(math.min(640,right-beside))
  else
   result.y=math.ceil(math.max(status.y+status.height,objectiveBottom or 0)+8)
   result.height=math.max(0,math.floor(math.min(height*.35,bottom-result.y)))
   result.available=result.height>=44
  end
 elseif not touch and objectiveBottom and objectiveBottom>66 and result.available and result.y<objectiveBottom+8 then
  local shiftedY=math.ceil(objectiveBottom+8)
  result.y=shiftedY
  result.height=math.max(0,math.floor(math.min(height*.35,bottom-shiftedY)))
  result.available=result.height>=44
 end
 if touch and statusBadges then
  -- Keep the 228px centered boss plate clear, with an 8px gap on each side.
  local centerClearance=114+8
  local leftTop=math.ceil(math.max(statusBadges.y+statusBadges.height,objectiveBottom or 0)+8)
  local leftHeight=math.floor(math.min(height*.35,bottom-leftTop,height*.6-leftTop))
  if leftHeight>=44 then
   result.x=statusBadges.x;result.y=leftTop
   result.width=math.floor(math.min(statusBadges.width,width/2-centerClearance-result.x))
   result.height=leftHeight
  else
   -- A shorter tablet has more usable scroll height below MAP and Test Tools.
   result.x=math.ceil(width/2+centerClearance)
   result.y=mapAvailable and math.max(66,math.ceil(map.height+(testTools and 74 or 22))) or 66
   result.width=math.floor(math.min(640,width-14-result.x))
   result.height=math.floor(math.min(height*.35,bottom-result.y))
  end
  result.available=result.width>=120 and result.height>=44
 elseif statusBadges and result.available and Layout.Overlaps(result,statusBadges) then
  local below=math.ceil(statusBadges.y+statusBadges.height+8)
  local belowHeight=math.floor(math.min(height*.35,bottom-below))
  if belowHeight>=result.height then
   result.y=below
  else
   -- On short desktops keep the scroll height by fitting alongside the badges.
   local left=math.floor(statusBadges.x-8)-result.x
   local beside=math.ceil(statusBadges.x+statusBadges.width+8)
   local rightWidth=math.floor(right-beside)
   if rightWidth>left then result.x=beside end
   result.width=math.min(result.width,math.max(left,rightWidth))
   result.available=result.width>=120
  end
 end
 -- Prefer the left rail below objectives. Keep the existing compact fallback
 -- when there is no room above movement controls or beside the target plate.
 if touch and not statusBadges and width>height and result.available then
  -- Fit between the status card and the aim point on landscape phones.
  local leftWidth=math.floor(width/2-result.x-12)
  if leftWidth>=120 then result.width=math.min(result.width,leftWidth) end
 end
 if not touch and width>=820 then
  local top=math.ceil(math.max(58,objectiveBottom or 0,status and status.y<bottom and status.y+status.height or 0,
   statusBadges and statusBadges.y+statusBadges.height or 0)+8)
  local room=math.floor(math.min(height*.35,bottom-top))
  if room>=88 then
   result.x=16;result.y=top;result.width=math.min(360,math.floor(width/2-155-8-result.x))
   result.height=room;result.available=true
  end
 end
 if not touch and talkVisible then
  local talkX=width/2-60
  local lastX=width-274-8-120 -- leave space to the left of the combat controls
  if talkX>lastX then
   local topX=(width<380 and 190 or 243)+8
   local topWidth=(height<156 or toolsBesideMap) and math.min(84,right-topX) or 120
   if height>=150 and height<318 and topWidth>=(toolsBesideMap and 64 or 72) and topX+topWidth<=right then
    -- The bottom lane crosses the status and quest rail at this height.
    result.baseTalkX=topX;result.baseTalkY=12;result.baseTalkWidth=topWidth
   elseif lastX>=14 then
    result.baseTalkX=lastX;result.baseTalkY=height-108
   end
  end
 end
 -- Keep both trainer controls outside the centered world plate on roomy tablets.
 if (trainerTalk or trainerAim) and touch and width>height and height>=540 and width>=820 and right-220>=width/2+122 then
  result.trainerAim={x=right-220,y=66,width=220,height=40}
 end
 if touch and talkVisible then
  local navRight=width<380 and 190 or 243
  local x=math.max(navRight,zoneRight or 0)+8
  local talk={x=width/2-60,y=height-249,width=120,height=44}
  -- Keep the default target clear of status and launchers even without a notice.
  local statusOverlap=status and Layout.Overlaps(status,talk)
  local sideWidth=math.min(talk.width,right-x)
  local positioned=false
  -- The trainer nameplate sits in the usual center Talk lane during sparring.
  -- Reserve the full centered readout width, plus clearance from MAP and Test.
  local trainerLeft=math.max(x,math.ceil(width/2+155+8))
  -- Test Tools starts below the top lane when MAP owns it.
  local trainerRight=mapAvailable and width-map.width-22 or right
  local trainerWidth=math.floor(math.min(84,trainerRight-trainerLeft))
  if trainerTalk and result.trainerAim then
   talk.x=right-talk.width;talk.y=14;positioned=true
  elseif trainerTalk and width>=600 and width<820 and height>=280 and height<450 and width>height and trainerWidth>=44 then
   talk.x=trainerRight-trainerWidth;talk.y=14;talk.width=trainerWidth;positioned=true
  elseif height>=239 and sideWidth>=44 and (statusOverlap or talk.y<0 or (talk.y<56 and talk.x<navRight)) then
   talk.x=x;talk.y=math.min(14,height-239);talk.width=sideWidth;positioned=true
  elseif statusOverlap and height>=299 and (not mapAvailable or map.height==44) then
   -- The launcher at y14 ends at 58. With MAP, Test Tools moves down alongside Talk.
   local belowRight=mapAvailable and testLeft and testLeft-2 or width-14
   local belowX=math.ceil(math.max(status.x+status.width,zoneRight or 0)+8)
   local belowWidth=math.min(84,belowRight-belowX)
   if belowWidth>=44 then talk.x=belowX;talk.y=60;talk.width=belowWidth;positioned=true end
  end
  if positioned then
   result.baseTalkX=talk.x;result.baseTalkY=talk.y;result.baseTalkWidth=talk.width
  end
  if Layout.Overlaps(result,talk) or status and Layout.Overlaps(status,talk) then
   -- Never move TALK into the native bottom-left thumbstick exclusion zone.
   if x+120<=right then result.moveTalk=true;result.talkX=x;result.talkY=14 else result.available=false end
  end
 end
 return result
end
-- Stay centered unless the navigation or map needs part of the top row.
function Layout.Unlock(width,height,right)
 local compact=height<440 or width<820
 local left=width>=480 and 272 or 8
 local top=width<480 and 66 or compact and 2 or 10
 local space=math.min(width-8,right or width-8)-left
 if space<162 or height<200 then return nil end
 local w=math.min(space,compact and 244 or 410)
 local x=math.clamp(math.floor((width-w)/2),left,left+space-w)
 return {x=x,y=top,width=w,height=compact and 44 or 70,available=true,unlock=true}
end
function Layout.Modal(width,height,shortLandscape,dailyTop)
 -- Daily grows into the normal toast lane. Lend the title slot to a
 -- receipt while reserving Close and the full first row of the board.
 if dailyTop and dailyTop<64 then
  local menuWidth=math.min(720,width-24)
  local w=menuWidth-72
  return {x=(width-menuWidth)/2+8,y=dailyTop+2,width=math.max(0,w),height=44,available=w>=120 and height>=128}
 end
 if shortLandscape then
  local menuWidth=math.min(720,width-24)
  local w=menuWidth-70
  return {x=(width-menuWidth)/2+8,y=8,width=math.max(0,w),height=44,available=w>=120 and height>=128}
 end
 local w=math.min(460,width-28)
 return {x=14,y=8,width=math.max(0,w),height=48,available=w>=120 and height>=128}
end
function Layout.Overlaps(a,b)
 return a.x<b.x+b.width and b.x<a.x+a.width and a.y<b.y+b.height and b.y<a.y+a.height
end
return Layout
