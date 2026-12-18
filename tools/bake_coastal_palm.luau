-- Offline Studio bake for CoastalPalmCrown. The pivot is the collar on a 12-stud palm.
local storage = game:GetService("ServerStorage")
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0 and game.GameId==0)
assert(not storage:FindFirstChild("CoastalPalmCrown"))
local geometry = game:GetService("GeometryService")
local crown = Instance.new("Model")
crown.Name = "CoastalPalmCrown"
crown.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
local V = Vector3.new

local function layer(index,count,color)
    local parts = {}
    local function piece(class,frame,size)
        local part = Instance.new(class)
        part.Anchored = true
        part.Size,part.CFrame = size,frame
        table.insert(parts,part)
    end
    -- Lay two tapered wings along the vein, broad at the bend.
    local function fan(point,base,lateral,width)
        local along = base-point
        for _,side in {-1,1} do
            local across = lateral*side
            piece("WedgePart",CFrame.fromMatrix((point+base+across*width)/2,
                across:Cross(along).Unit,across,along.Unit),V(.17,width,along.Magnitude))
        end
    end
    for i=1,count do
        local phase = 2*math.pi*(i+(index-1)*.48)/count
        local heading = CFrame.Angles(0,phase+.065*math.sin(4*i),0)
        local upper = index==2
        local width = .89+.1*math.cos(5*i)
        local reach = (upper and 5.1 or 6.15)+.36*math.sin(i*2)
        local height = (upper and 2.22 or 1.12)+.23*math.sin(3.7*i)
        local drop = (upper and 1.45 or 2.54)+.78*math.cos(i*2)
        local right = heading.RightVector
        local start = V(0,-.06,0)
        local bend = heading * V(0,height,-reach*.34)
        local joint = heading * V(0,height-drop*.22,-reach*.69)
        local tip = heading * V(0,height-drop,-reach)
        fan(start,bend,right,width)
        local frame = CFrame.lookAt((bend+joint)/2,joint)
        piece("Part",frame,V(width*2,.17,(joint-bend).Magnitude+.08))
        fan(tip,joint,right,width*.86)
        if upper then continue end
        for _,side in {-1,1} do
            local root = bend:Lerp(joint,.66)+right*side*width*.84
            local endPoint = joint:Lerp(tip,.50)+right*side*width*1.06
            fan(endPoint,root,CFrame.lookAt(root,endPoint).RightVector,.44)
        end
    end
    local first = table.remove(parts)
    local result = geometry:UnionAsync(first,parts,{
        SplitApart=false, RenderFidelity=Enum.RenderFidelity.Precise, CollisionFidelity=Enum.CollisionFidelity.Box,
    })
    first:Destroy()
    for _,part in parts do part:Destroy() end
    assert(#result==1 and result[1]:IsA("UnionOperation"))
    local foliage = result[1]
    foliage.Name = "Foliage"..index
    foliage.Color,foliage.Material,foliage.UsePartColor = color,Enum.Material.SmoothPlastic,true
    foliage.Anchored,foliage.CanCollide,foliage.CanTouch,foliage.CanQuery = true,false,false,false
    foliage.Parent = crown
end
layer(1,7,Color3.fromRGB(54,123,80))
layer(2,5,Color3.fromRGB(107,162,76))
crown.WorldPivot = CFrame.identity
crown.Parent = storage
return crown:GetFullName()
