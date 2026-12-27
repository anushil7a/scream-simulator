-- Local presentation only. The owner controls visibility and the fixed 24 px
-- center anchor. These static marks do not influence camera or beam direction.
local AimFeedback={}
AimFeedback.__index=AimFeedback

local ink=Color3.fromRGB(8,18,33)
local white=Color3.fromRGB(244,251,255)
local gold=Color3.fromRGB(255,213,113)
-- Top-left x/y and width/height in the existing crosshair. Shapes also
-- distinguish states without color. Keep the exact aiming point unobstructed.
local social={color=white,opacity=.64,
 {2,2,6,2},{2,4,2,4}, {16,2,6,2},{20,4,2,4},
 {2,20,6,2},{2,16,2,4}, {16,20,6,2},{20,16,2,4},
}
local ready={color=gold,opacity=1,
 {2,11,7,2},{11,2,2,7}, {15,11,7,2},{11,15,2,7},
 {2,10,2,4},{10,2,4,2}, {20,10,2,4},{10,20,4,2},
}
local cooling={color=white,opacity=.86,
 {1,11,3,2},{6,11,3,2}, {15,11,3,2},{20,11,3,2},
}
-- A clipped beam against a wall, or a split path around an evading target.
local cover={color=gold,opacity=1,
 {3,11,6,2},{15,4,3,16},{18,4,3,2},{18,18,3,2},
}
local evade={color=white,opacity=1,
 {3,10,4,4},{5,7,4,3},{5,14,4,3},{8,5,6,2},{8,17,6,2},{17,5,4,2},{17,17,4,2},
}

local function mark(parent,name,z)
 local f=Instance.new("Frame")
 f.Name=name
 f.BorderSizePixel=0
 f.BackgroundColor3=ink
 f.ZIndex=z
 f.Visible=false
 f.Active=false
 f.Selectable=false
 f.Interactable=false
 f.Parent=parent
 return f
end

function AimFeedback.new(reticle)
 local self=setmetatable({root=reticle,original=reticle.Text,strokes={}},AimFeedback)
 reticle.Text=""
 for i=1,#social do
  self.strokes[i]={back=mark(reticle,"Keyline",reticle.ZIndex+1),face=mark(reticle,"Mark",reticle.ZIndex+2)}
 end
 self:Reset()
 return self
end

-- No pulse, rotation, or tween, including for players with reduced motion.
function AimFeedback:Step(canFire,onCooldown,interruption)
 local shape=interruption=="SustainedCover" and cover or interruption=="SustainedEvaded" and evade
  or onCooldown and cooling or canFire and ready or social
 if not self.root or self.shape==shape then return end
 self.shape=shape
 for i,stroke in ipairs(self.strokes) do
  local box=shape[i]
  local back,face=stroke.back,stroke.face
  if box then
   local x,y,w,h=box[1],box[2],box[3],box[4]
   back.Position=UDim2.fromOffset(x-1,y-1)
   back.Size=UDim2.fromOffset(w+2,h+2)
   back.BackgroundTransparency=1-shape.opacity*.9
   face.Position=UDim2.fromOffset(x,y)
   face.Size=UDim2.fromOffset(w,h)
   face.BackgroundColor3=shape.color
   face.BackgroundTransparency=1-shape.opacity
  end
  back.Visible=box~=nil
  face.Visible=box~=nil
 end
end

-- Only the client's validated SustainedCover branch calls this. Count each
-- cast once, never choose a side or infer a target from hidden geometry.
function AimFeedback:Cover(sequence,now)
 if not self.root or self.done or type(sequence)~="number" or sequence%1~=0 or sequence<=self.last
  or type(now)~="number" or not (now>=0 and now<math.huge) then return false end
 self.last=sequence
 local previous=self.first
 self.first=now
 if previous and now>=previous and now-previous<=30 then
  self.done=true
  return true
 end
 return false
end

function AimFeedback:Hit()
 self.done=true
 self.first=nil
end

function AimFeedback:Reset()
 if not self.root then return end
 self.done=false
 self.last=0
 self.first=nil
 self:Step(false,false)
end

function AimFeedback:Destroy()
 if not self.root then return end
 for _,stroke in ipairs(self.strokes) do
  stroke.back:Destroy()
  stroke.face:Destroy()
 end
 if self.root.Parent and self.root.Text=="" then self.root.Text=self.original end
 self.root=nil
 table.clear(self.strokes)
end

return AimFeedback
