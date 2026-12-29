-- A short, silent illustration of the same silhouettes used by BeamVisuals.
-- No world instances, attack events or render connections belong to this menu.
local Style=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BeamStyle"))
local Collection={}
local white=Color3.fromRGB(255,253,240)
local amber=Color3.fromRGB(255,207,96)
local ice=Color3.fromRGB(99,235,222)

local function bar(parent,name,x,y,w,h,color,alpha,angle)
 local f=Instance.new("Frame")
 f.Name=name;f.AnchorPoint=Vector2.new(.5,.5);f.Position=UDim2.fromScale(x,y)
 f.Size=UDim2.new(w,0,0,h);f.BorderSizePixel=0
 f.BackgroundColor3=color;f.BackgroundTransparency=alpha or 0;f.Rotation=angle or 0
 f.Parent=parent
 return f
end

local function glyph(parent,x,y,size,color,angle)
 local f=bar(parent,"Glint",x,y,0,size,color,0,angle or 45)
 f.Size=UDim2.fromOffset(size,size)
 return f
end

local function arc(parent,pixels,x1,y1,x2,y2,color)
 local dx,dy=(x2-x1)*pixels,y2-y1
 local segment=bar(parent,"Arc",(x1+x2)/2,.5,0,2,color,.08,math.deg(math.atan2(dy,dx)))
 segment.Size=UDim2.fromOffset(math.sqrt(dx*dx+dy*dy)+1,2)
 segment.Position=UDim2.new((x1+x2)/2,0,.5,(y1+y2)/2)
end

local function illustrate(parent,level,tint,scale,gradients,pixels,movers)
 local detail=Style.Detail(level,false,0)
 local width=Style.VisualWidth(level)*scale
 local bright=tint:Lerp(white,.48)
 -- Vertical falloff makes a corona without a texture or a stack of transparent layers.
 local glow=bar(parent,"Corona",.5,.5,.82,width+26,tint)
 local fade=Instance.new("UIGradient")
 fade.Rotation=90
 fade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.34),NumberSequenceKeypoint.new(1,1)})
 fade.Parent=glow
 for i=1,detail.rings do
  local ring=glyph(parent,.28+(i-1)*.34,.5,1,bright,14)
  ring.BackgroundTransparency=1
  ring.Size=UDim2.fromOffset(10+i*3,width+15+i*4)
  local round=Instance.new("UICorner");round.CornerRadius=UDim.new(1,0);round.Parent=ring
  local rim=Instance.new("UIStroke");rim.Thickness=1.5;rim.Color=bright;rim.Parent=ring
  if movers then
   table.insert(movers,{part=ring,style=detail,phase=(i-1)*.45,home=ring.Position,size=ring.Size})
  end
 end
 if detail.collar=="sonic" or detail.collar=="fork" then
  for _,sign in {-1,1} do
   local y=sign*(width/2+6)
   arc(parent,pixels,.35,0,.56,y,tint)
   arc(parent,pixels,.56,y,.77,detail.forkSegments and y or 0,bright)
  end
 end
 for i=1,detail.strands do
  local x=.14+(i-1)*.19
  local y=(i%2==1 and -1 or 1)*(width/2+7)
  arc(parent,pixels,x,0,x+.16,y,bright)
  arc(parent,pixels,x+.16,y,x+.13,y*.42,tint)
  arc(parent,pixels,x+.13,y*.42,x+.29,y*.84,bright)
  arc(parent,pixels,x+.29,y*.84,x+.37,0,tint)
 end
 for i=1,math.ceil(detail.sparks/2) do
  local spark=glyph(parent,.16+(i*.29)%.68,i%2==1 and .19 or .81,2+i%3,bright)
  if movers then table.insert(movers,{part=spark,style=detail,phase=i*.29,home=spark.Position}) end
 end
 bar(parent,"Envelope",.5,.5,.82,width,tint)
 bar(parent,"Core",.5,.5,.83,math.max(1,width*.38),white)
 local r=width*.55+6
 if detail.collar=="star" then glyph(parent,.1,.5,r*1.45,tint,15) end
 if detail.tier==10 then
  -- Crown the final unlock at both ends so it reads even at phone scale.
  for _,x in {.1,.9} do
   for _,direction in {-1,1} do
    local ray=bar(parent,"Crown",x,.5,0,r*2.24,bright,0,direction*32)
    ray.Size=UDim2.fromOffset(3,r*2.24)
   end
   glyph(parent,x,.5,r*1.42,bright)
  end
 end
 local origin=glyph(parent,.1,.5,r*1.4,tint)
 if movers then table.insert(movers,{part=origin,style=detail,phase=0,home=origin.Position,emitter=true}) end
 if detail.collar=="round" then
  local round=Instance.new("UICorner");round.CornerRadius=UDim.new(1,0);round.Parent=origin
 end
 glyph(parent,.1,.5,r*.82,white)
 glyph(parent,.9,.5,r,tint)
 glyph(parent,.9,.5,r*.63,white)
 local flash=bar(parent,"Pulse",.5,.5,.8,width+5,white)
 local sheen=Instance.new("UIGradient")
 sheen.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.4,1),
  NumberSequenceKeypoint.new(.5,.04),NumberSequenceKeypoint.new(.6,1),NumberSequenceKeypoint.new(1,1)})
 sheen.Offset=Vector2.new(-1,0);sheen.Parent=flash
 table.insert(gradients,sheen)
end

function Collection.Draw(card,label,level,current,nextStyle,tint,width,short,compare,selected)
 local small=width<440
 local pixels=(width-8)*(nextStyle and .5 or 1)*.88
 short=short and not small
 local height=short and 124 or 162
 local root=card(height);root.Name="BeamProgress";root.BackgroundColor3=Color3.fromRGB(16,26,46)
 local gradients={}
 local movers={}
 local scale=math.min(short and 4 or 5,(short and 15 or 24)/Style.VisualWidth(nextStyle and nextStyle.level or level))
 local function panel(style,left,heading,accent)
  local pane=bar(root,left and "Current" or "Next",nextStyle and (left and .25 or .75) or .5,.5,nextStyle and .5 or 1,height,accent,1)
  local function line(text,y,h,size,color)
   local l=label(pane,text,UDim2.new(1,-8,0,h),UDim2.fromOffset(4,y),size,color)
   l.TextXAlignment=Enum.TextXAlignment.Center;l.Font=Enum.Font.GothamBold
  end
  line(heading,6,16,small and 11 or 12,accent)
  line(style.name,22,small and 32 or 24,small and 13 or 18,white)
  local strip=bar(pane,"Preview",.5,short and .55 or .54,.88,short and 37 or 60,tint,1)
  illustrate(strip,style.level,tint,scale,gradients,pixels,movers)
 end
 local active=selected==current.level
 panel(current,true,(active and "LOOK" or compare and "PREVIOUS" or "UNLOCKED").."  /  LV "..current.level,active and amber or ice)
 if nextStyle then
  local picked=selected==nextStyle.level
  panel(nextStyle,false,(picked and "LOOK" or compare and "UNLOCKED" or "UNLOCK").."  /  LV "..nextStyle.level,picked and amber or ice)
  bar(root,"Rule",.5,.4,0,1,ice,.74).Size=UDim2.fromOffset(1,height*.58)
 end
 local rail=bar(root,"Track",.5,1-14/height,1,5,Color3.fromRGB(53,73,93))
 rail.Size=UDim2.new(1,-32,0,5)
 local fraction=not compare and nextStyle and (level%10)/10 or 1
 bar(rail,"Progress",fraction*.5,.5,fraction,5,amber)
 local remaining=nextStyle and nextStyle.level-level
 local caption=remaining and (remaining==1 and "1 level to go" or remaining.." levels to go") or "All beams unlocked"
 if compare then caption="Look only  •  This visit"
 elseif short then caption..="   •   Sounds below" end
 local note=label(root,caption,UDim2.new(1,-12,0,16),UDim2.new(0,6,1,-36),12,ice)
 note.TextXAlignment=Enum.TextXAlignment.Center
 return {gradients=gradients,start=os.clock(),compare=compare,movers=movers}
end

function Collection.Step(preview,still)
 local t=still and 1 or math.min(1,(os.clock()-preview.start)/3)
 local progress=t<1 and (t*3)%1 or t
 for _,gradient in preview.gradients do gradient.Offset=Vector2.new(progress*1.3-.65,0) end
 if preview.movers then
  -- Play both silhouettes at the same tempo. The starter holds its collar,
  -- Echo Pop sends a widening wave down the core, later tiers shed sparks.
  for _,item in preview.movers do
   local spec=item.style
   local phase=(t*3+item.phase)%1
   local wave=math.sin(phase*math.pi)
   if t>=1 then
    item.part.Position=item.home
    item.part.Rotation=item.emitter and 45 or item.size and 14 or 45
    if item.size then item.part.Size=item.size end
   elseif item.emitter then
    item.part.Rotation=45+spec.motif.sweep*32*wave
   elseif item.size then
    local x=spec.tier==0 and .28 or .16+phase*.67
    item.part.Position=UDim2.fromScale(x,.5)
    item.part.Rotation=14+spec.motif.sweep*20*math.sin(phase*math.pi*2)
    item.part.Size=UDim2.fromOffset(item.size.X.Offset,item.size.Y.Offset*(.75+wave*.34*spec.motif.radial))
   else
    local spread=(item.home.Y.Scale-.5)*wave
    item.part.Position=UDim2.fromScale(.15+.68*phase,.5+spread)
    item.part.Rotation=45+phase*90
   end
  end
 end
 if t<1 then return preview end
end
return Collection
