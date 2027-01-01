-- Isolated shop illustrations. Nothing in this module owns or equips a perk.
local Run=game:GetService("RunService")
local Gui=game:GetService("GuiService")
local Preview={}
local rgb=Color3.fromRGB
local cream,sky,mint,ink,soft=rgb(255,218,125),rgb(99,217,255),rgb(131,246,204),rgb(12,23,44),rgb(183,204,234)
local white=rgb(245,250,255)
local entries={
 Spectrum={"Beam customization","Pulse","Helix","Pick a color in Style and a pattern here. Your damage and reach stay the same."},
 PremiumBeam={"Premium beam styles","Serrated","Twin Comet","Local energy strokes and sound accents. Your core still follows your level."},
 Encore={"VIP","Gold crest","Gold crest","VIP title and gold accents. Earn 10% extra base XP and coins."},
 DoubleXP={"2× experience","Base XP","Base XP","100 base XP becomes 200. No extra coins or direct damage. Timed XP does not stack."},
 Loadouts={"Extra loadouts","Four presets","Four presets","Save and recall four cosmetic combinations. Each effect still requires its own pass."},
 AuraCollection={"Aura collection","Solar","Frost","Choose an aura in either world. Only you see it. City Glow owners have access."},
 Afterimage={"Afterimage trails","Lightning","Ember","Sprint to see your trail. Nearby players see it when you dodge. Cosmetic only."},
 Finishers={"Finisher effects","Starfall","Rift","A brief flourish and sound on confirmed victories. Only you see and hear it."},
}
local function box(parent,name,x,y,w,h,col)
 local item=Instance.new("Frame")
 item.Name=name;item.BorderSizePixel=0;item.BackgroundColor3=col
 item.Position=UDim2.fromOffset(x,y);item.Size=UDim2.fromOffset(w,h);item.Parent=parent
 return item
end
local function round(item,r)
 local curve=Instance.new("UICorner");curve.CornerRadius=UDim.new(0,r);curve.Parent=item
end
local function label(parent,name,text,size,col)
 local o=Instance.new("TextLabel")
 o.Name=name;o.BackgroundTransparency=1;o.Text=text;o.TextColor3=col;o.TextSize=size
 o.TextWrapped=true;o.Font=Enum.Font.GothamBold;o.Parent=parent
 return o
end
local function badge(p,text,x,y,w,h,color)
 local l=label(p,"Legend",text,15,color);l.Size=UDim2.fromOffset(w,h);l.Position=UDim2.fromOffset(x,y)
 return l
end
local function button(parent,name,caption)
 local b=Instance.new("TextButton")
 b.Name=name;b.Text=caption;b.TextSize=15;b.Font=Enum.Font.GothamBold
 b.TextColor3=ink;b.BackgroundColor3=cream;b.BorderSizePixel=0;b.Parent=parent
 round(b,9)
 return b
end
function Preview.Show(gui,modal,key,variant,data)
 local def=entries[key]
 if not def or not modal.Visible then return end
 local existing=gui:FindFirstChild("PassPreview")
 if existing then existing:Destroy() end
 local origin=Gui.SelectedObject
 local layer=box(gui,"PassPreview",0,0,0,0,ink)
 layer.BackgroundTransparency=.12;layer.Size=UDim2.fromScale(1,1);layer.Active=true;layer.ZIndex=300
 layer.SelectionGroup=true
 for _,d in {"Up","Down","Left","Right"} do layer["SelectionBehavior"..d]=Enum.SelectionBehavior.Stop end
 local panel=box(layer,"Stage",0,0,0,0,rgb(23,41,74))
 panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.5)
 panel.Size=UDim2.new(1,-18,1,-16);round(panel,15)
 local cap=Instance.new("UISizeConstraint");cap.MaxSize=Vector2.new(620,464);cap.Parent=panel
 local header=label(panel,"Title",def[1],20,white)
 header.TextXAlignment=Enum.TextXAlignment.Left;header.Position=UDim2.fromOffset(17,4);header.Size=UDim2.new(1,-112,0,46)
 local close=button(panel,"ClosePreview","BACK")
 close.Size=UDim2.fromOffset(82,44);close.Position=UDim2.new(1,-90,0,6)
 local stage=box(panel,"Illustration",0,54,0,0,ink)
 stage.Size=UDim2.new(1,0,1,-185);stage.ClipsDescendants=true
 local gradient=Instance.new("UIGradient");gradient.Rotation=24;gradient.Color=ColorSequence.new(rgb(31,66,105),rgb(7,13,30));stage.BackgroundColor3=Color3.new(1,1,1);gradient.Parent=stage
 local canvas=box(stage,"Artwork",0,0,470,168,ink)
 canvas.BackgroundTransparency=1;canvas.AnchorPoint=Vector2.new(.5,.5);canvas.Position=UDim2.fromScale(.5,.5)
 local scale=Instance.new("UIScale");scale.Parent=canvas
 local function fit()
  scale.Scale=math.max(.01,math.min(stage.AbsoluteSize.X/480,stage.AbsoluteSize.Y/172))
 end
 fit();stage:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
 local line=label(panel,"Description",def[4],14,soft)
 line.Font=Enum.Font.GothamMedium;line.Size=UDim2.new(1,-28,0,62);line.Position=UDim2.new(0,14,1,-128)
 local controls=box(panel,"Controls",10,0,0,44,ink)
 controls.Size=UDim2.new(1,-20,0,44);controls.BackgroundTransparency=1;controls.Position=UDim2.new(0,10,1,-57)
 local choice=if variant==2 then 2 else 1
 local mode=button(controls,"Variant","")
 mode.Size=UDim2.new(.6,-4,1,0)
 local exit=button(controls,"Exit","DONE");exit.Size=UDim2.new(.4,-4,1,0);exit.Position=UDim2.new(.6,4,0,0)
 exit.BackgroundColor3=mint
 local twin=def[2]~=def[3]
 local reduced=data.settings and data.settings.reducedShake or Gui.ReducedMotionEnabled
 local strokes={}
 local count=0
 local function stroke(a,b,c,d,w,color,alpha)
  count+=1
  local o=strokes[count]
  if not o then
   o=box(canvas,"Stroke",0,0,1,1,color);o.AnchorPoint=Vector2.new(.5,.5);strokes[count]=o
  end
  o.Visible=true;o.BackgroundTransparency=alpha or 0;o.BackgroundColor3=color
  o.Size=UDim2.fromOffset(math.max(.1,math.sqrt((a-c)^2+(b-d)^2)),w)
  o.Rotation=math.deg(math.atan2(d-b,c-a));o.Position=UDim2.fromOffset((a+c)/2,(b+d)/2)
 end
 local function ring(x,y,r,n,angle,tint,thickness)
  for i=0,n-1 do
   local a=angle+i*2*math.pi/n;local b=angle+(i+1)*2*math.pi/n
   stroke(x+r*math.cos(a),y+r*math.sin(a),x+r*math.cos(b),y+r*math.sin(b),thickness,tint)
  end
 end
 if key=="DoubleXP" then
  badge(canvas,"BASE",20,28,90,40,soft);badge(canvas,"100 XP",345,28,95,40,white)
  badge(canvas,"PASS",20,90,90,40,cream);badge(canvas,"200 XP",345,90,95,40,cream)
 elseif key=="Loadouts" then
  for i=1,4 do
   local x=22+(i-1)*110;local panelColor=({mint,sky,cream,rgb(231,160,255)})[i]
   local tile=box(canvas,"Slot"..i,x,17,94,134,rgb(41,66,104));round(tile,12)
   badge(tile,"0"..i,0,88,94,34,panelColor)
  end
 end
 local clock=0
 local function draw(t)
  count=0
  local first=choice==1
  local color=first and cream or sky
  local wave=math.sin(t*3)
  if key=="DoubleXP" then
   for row=1,2 do
    local y=48+(row-1)*62
    for i=0,19 do
     local x=121+11*i
     stroke(x,y-12,x-3,y+12,7,i<row*10 and (row==2 and cream or mint) or rgb(41,66,104))
    end
   end
  elseif key=="Loadouts" then
   for i=1,4 do
    local x=69+(i-1)*110;local color=({mint,sky,cream,rgb(231,160,255)})[i]
    ring(x,68,28,3+i,t*.25+i,color,3);ring(x,68,12,4,-t*.7,white,2)
   end
  elseif key=="Encore" then
   ring(235,82,71,12,t*.18,cream,2)
   local a={{185,57},{213,76},{235,38},{257,76},{285,57},{271,110},{199,110},{185,57}}
   for i=1,#a-1 do stroke(a[i][1],a[i][2],a[i+1][1],a[i+1][2],7,cream) end
   stroke(202,122,268,122,5,cream);ring(235,89,10,4,0,mint,5)
  elseif key=="Finishers" or key=="AuraCollection" then
   local aura=key=="AuraCollection"
   if aura then
    ring(235,56,15,8,0,white,6);stroke(235,74,235,110,24,white)
    for _,s in {-1,1} do
     stroke(235+s*15,76,235+s*23,104,9,soft);stroke(235+s*7,108,235+s*12,136,10,white)
    end
   else
    ring(235,84,18+wave*4,first and 5 or 4,t,white,4)
   end
   local n=first and 11 or 6
   for i=1,n do
    local a=math.pi*2*i/n+t*(first and .45 or -.67)
    local radius=(aura and 56 or 30)+wave*4
    local x,y=math.cos(a),math.sin(a)
    local w=aura and 1.22 or 2
    local edge=73+(i%2)*6
    stroke(235+x*radius*w,84+y*radius,235+x*edge*w,84+y*edge,4,color)
    if not first then
     stroke(235+x*edge*w,84+y*edge,235+x*edge*w-y*18,84+y*edge+x*9,3,white)
    end
   end
  elseif key=="Afterimage" then
   for i=1,3 do
    local y=84+(i-2)*36
    for j=0,6 do
     local x=64+40*j
     local offset=first and 11 or 3
     local function point(k)return y+offset*math.sin(k*2.1+t*5+i) end
     stroke(x,point(j),x+36,point(j+1),first and 4 or 7,first and sky or rgb(255,151,74),.68-j*.1)
    end
   end
   stroke(341,46,391,84,13,white);stroke(391,84,336,124,13,white)
  else
   local accent=key=="Spectrum" and (first and mint or rgb(239,145,255)) or cream
   for i=0,15 do
    local f=i/16;local x=37+f*400
    local y=84+math.sin(f*10+t*3)*2
    stroke(x,y,x+26,84+math.sin(f*10+.625+t*3)*2,2+13*math.sin(f*math.pi),accent)
   end
   if key=="Spectrum" then
    if first then
     for i=0,2 do ring(100+((t*84+i*100)%280),84,20+i*6,4,0,white,3) end
    else
     for i=0,19 do
      local x=36+20*i
      stroke(x,84+28*math.sin(i*.65-t*3),x+20,84+28*math.sin((i+1)*.65-t*3),3,white)
     end
    end
   elseif first then
    for i=0,5 do
     local x=88+53*i
     local dy=(i%2==0 and 1 or -1)*(29+wave*9)
     stroke(x,84,x+40,84+dy,5,cream);stroke(x+40,84+dy,x+26,84,3,white)
    end
   else
    for _,side in {-1,1} do
     for i=0,11 do
      local x=43+i*31
      stroke(x,84+side*(31+wave*7)*math.sin(i*.48),x+31,84+side*(31+wave*7)*math.sin((i+1)*.48),3,white)
     end
    end
   end
  end
  for i=count+1,#strokes do strokes[i].Visible=false end
  mode.Text=twin and def[choice+1].."   ›" or def[2]
 end
 local function dismiss()layer:Destroy()end
 close.Activated:Connect(dismiss);exit.Activated:Connect(dismiss)
 if twin then
  mode.Activated:Connect(function()choice=3-choice;draw(reduced and .45 or clock)end)
 else
  mode.Active=false;mode.Selectable=false;mode.AutoButtonColor=false;mode.BackgroundColor3=soft
 end
 draw(.45)
 local elapsed=0
 local pulse=Run.Heartbeat:Connect(function(dt)
  if not modal.Visible then dismiss();return end
  if reduced or Gui.ReducedMotionEnabled or key=="DoubleXP" then return end
  clock+=dt;elapsed+=dt
  if elapsed>=1/24 then elapsed%=1/24;draw(clock) end
 end)
 layer.Destroying:Connect(function()
  pulse:Disconnect()
  if origin and origin.Parent and modal.Visible then Gui.SelectedObject=origin end
 end)
 if origin then Gui.SelectedObject=twin and mode or exit end
 return layer
end
return Preview
