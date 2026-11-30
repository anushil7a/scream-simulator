-- Bounded notice geometry; coordinates share the existing HUD ScreenGui inset.
local Layout={}
function Layout.DesktopTestBesideMap(width,height,map)
 return width>=480 and height<220 and map and map.available
end
function Layout.CompactTouchTestWidth(width,height,map)
 -- Leave room for Talk between the status card and Test beneath collapsed MAP.
 if map and map.available and map.height==44 and width>=356 and width<386 and width>height then return 56 end
end
function Layout.Get(width,height,touch,map,testTools,talkVisible,statusPosition,statusSize,objectiveBottom,zoneRight)
 local right=width-14
 local mapAvailable=map and map.available
 local compactTestWidth=touch and Layout.CompactTouchTestWidth(width,height,map)
 local testLeft=testTools and width-14-(compactTestWidth or (width<432 and 86 or 112))
 if mapAvailable then right=math.min(right,width-map.width-22) end
 local toolsBesideMap=not touch and testTools and Layout.DesktopTestBesideMap(width,height,map)
 if toolsBesideMap then right=math.min(right,width-map.width-74)
 elseif testLeft then right=math.min(right,testLeft-8) end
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
 if touch and talkVisible then
  local navRight=width<380 and 190 or 243
  local x=math.max(navRight,zoneRight or 0)+8
  local talk={x=width/2-60,y=height-249,width=120,height=44}
  -- Keep the default target clear of status and launchers even without a notice.
  local statusOverlap=status and Layout.Overlaps(status,talk)
  local sideWidth=math.min(talk.width,right-x)
  local positioned=false
  if height>=239 and sideWidth>=44 and (statusOverlap or talk.y<0 or (talk.y<56 and talk.x<navRight)) then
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
function Layout.Modal(width,height,shortLandscape)
 if shortLandscape then
  local menuWidth=math.min(720,width-24)
  local w=menuWidth-70
  return {x=(width-menuWidth)/2+8,y=8,width=math.max(0,w),height=44,available=w>=120 and height>=128}
 end
 local w=math.min(640,width-28)
 return {x=(width-w)/2,y=8,width=math.max(0,w),height=48,available=w>=120 and height>=128}
end
function Layout.Overlaps(a,b)
 return a.x<b.x+b.width and b.x<a.x+a.width and a.y<b.y+b.height and b.y<a.y+a.height
end
return Layout
