-- The split rows at the north and west entrances leave a 26-stud opening.
-- Dress those ends from the court out. Nothing here changes a seat, route,
-- query surface, encounter radius or the height of the playable floor.
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local rgb,M=Color3.fromRGB,Enum.Material
local chalk,pearl=rgb(226,220,204),rgb(240,233,213)
local jade,ink=rgb(37,91,96),rgb(33,53,65)
local bronze,gold=rgb(171,117,62),rgb(229,181,99)

return function(stage)
    local world=stage.Parent
    local court=stage["Anthem court"]
    local center=court["Anthem stage"].Position
    local gates=Instance.new("Folder")
    gates.Name="Anthem gates"
    local function piece(name,frame,size,color,material)
        local p=Instance.new("Part")
        p.Name=name
        p.Anchored=true
        p.CanCollide=false
        p.CanTouch=false
        p.CanQuery=false
        p.CastShadow=math.min(size.X,size.Y,size.Z)>1
        p.Size,p.CFrame=size,frame
        p.Color,p.Material=color,material
        p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
        p.Parent=gates
        return p
    end
    -- Side and back profiles are deliberately solid too. The upper three
    -- spears sit proud of the fan like the prongs of Aurelia's trident.
    local function crest(frame)
        for i=-4,4 do
            local k=math.abs(i)
            local blade=frame*R(0,0,i*math.rad(16))
            local h=10-k*.85
            local reed=piece("Anthem fan",blade*C(0,h/2,-k*.13),V(1.95,h,1.8),
                k%2==0 and bronze or jade,M.Metal)
            reed:SetAttribute("AnthemVoice",k)
        end
        piece("Trident yoke",frame*C(0,1.15,0),V(7.4,1.25,2.15),ink,M.Slate)
        for i=-1,1 do
            local h=i==0 and 11.7 or 9.5
            local stem=frame*C(i*3,0,0)
            piece("Trident",stem*C(0,h/2,0),V(.83,h,2.42),gold,M.Metal)
            piece("Lance",stem*C(0,h,0)*R(0,0,math.pi/4),V(1.55,1.55,2.56),gold,M.Metal)
        end
    end
    local paving=world.GardenArena.Color
    for _,side in {4,6} do
        -- Positive local Z faces the approach. The first seating face is
        -- at 108.5, directly behind each marble pier.
        local axis=C(center.X,0,center.Z)*R(0,side*math.pi/4,0)
        local gate=axis*C(0,0,105.25)
        for _,sign in {-1,1} do
            local pier=gate*C(sign*16.8,0,0)
            piece("Stylobate",pier*C(0,1.1,0),V(7.5,2.2,6.7),ink,M.Slate)
            piece("Gilt shoe",pier*C(0,2.35,0),V(6.95,.4,6.4),gold,M.Metal)
            piece("Pilaster",pier*C(0,9.25,0),V(5.9,13.6,5.8),pearl,M.Marble)
            for i=-1,1 do
                -- Recessed-looking flutes on both long faces of the shaft.
                piece("Fluting",pier*C(i*1.55,9.25,0),V(.41,12.2,5.97),rgb(184,177,157),M.Limestone)
            end
            piece("Abacus",pier*C(0,16.14,0),V(6.55,.65,6.18),bronze,M.Metal)
            piece("Capital",pier*C(0,17.15,0),V(7.55,1.45,6.67),chalk,M.Marble)
            -- Protect the bare end grain of the five banks. Both fillets
            -- terminate at the jamb, well outside the original aisle stripe.
            local wall=axis*C(sign*13,0,126)
            piece("Dado",wall*C(0,1.1,0),V(.38,2.2,35),jade,M.Slate)
            piece("Dado lip",wall*C(0,2.34,0),V(.45,.32,35),gold,M.Metal)
            piece("Brass runner",axis*C(sign*10.92,.139,114),V(.33,.07,82),bronze,M.Metal)
        end
        piece("Architrave",gate*C(0,18.8,0),V(40.9,2.05,5.6),jade,M.Slate)
        piece("String course",gate*C(0,18.1,0),V(41.4,.32,5.95),gold,M.Metal)
        piece("Cornice",gate*C(0,20.25,0),V(42.25,1.05,6.68),pearl,M.Marble)
        crest(gate*C(0,20.52,0))
        -- Fade limestone to a pearl threshold, then back into the court.
        -- Leave joints in the original stone. No two top faces coincide.
        for i=-4,4 do
            local grade=1-math.abs(i)*.21
            piece("Processional slab",gate*C(0,.112,i*8),V(21.1,.065,7.84),
                paving:Lerp(chalk,grade),math.abs(i)<2 and M.Marble or M.Limestone)
        end
        for _,sign in {-1,1} do
            piece("Sill",gate*C(0,.135,sign*3.98),V(21.3,.075,.35),gold,M.Metal)
        end
    end
    -- Carry the threshold palette down the inclined east entrance without
    -- obscuring its original edge line, lower keys or the brass boss ring.
    local ramp=world.GardenArena
    for _,endSign in {-1,1} do
        for i=0,3 do
            local z=endSign*(ramp.Size.Z/2-3-i*5)
            piece("Landing",ramp.CFrame*C(0,ramp.Size.Y/2+.026,z),V(30.4,.085,4.82),
                paving:Lerp(chalk,.79-i*.21),i==0 and M.Marble or M.Limestone)
        end
    end
    gates.Parent=stage
end
