"""Install the Nexus arrival signs and kiosk actions in the disposable stage."""
from pathlib import Path
from shutil import copyfile

from build import replace_once

ANCHOR = "local function toggle()"
HOOK = """connectClient(game:GetService("ProximityPromptService").PromptTriggered,function(prompt,actor)
 if actor~=p or modal.Visible or GuiService.MenuIsOpen or not render then return end
 local world=workspace:FindFirstChild("ScreamSimulatorWorld")
 local stage=world and world:FindFirstChild("MasterOverworld")
 local mount=prompt.Parent
 if mount and mount:GetAttribute("SurveyDial") then
  local trail=stage and stage:FindFirstChild("Resonance Trail")
  local key=mount:GetAttribute("SurveyKey")
  local id=mount:GetAttribute("GuidePlaceId")
  if trail and mount.Parent==trail and type(id)=="string" and type(key)=="string" and not p:GetAttribute(key) then
   academy.selectGuide("place",id)
  end
  return
 end
 local tab=prompt:GetAttribute("NexusTab")
 if tab~="Screams" and tab~="Style" and tab~="Quests" then return end
 local nexus=stage and stage:FindFirstChild("NexusCity")
 if nexus and prompt:IsDescendantOf(nexus) then buttonFeedback.play();toggleTab(tab,true) end
end)
"""


def apply(server: Path, client: Path):
    copyfile(Path(__file__).with_name("CivicTrees.rbxm"), server / "CivicTrees.rbxm")
    for name in ("CivicShrubs.rbxm", "CivicPlanting.luau", "CoastalPalmCrown.rbxm"):
        copyfile(Path(__file__).with_name(name), server / name)
    # Draw the minimap from the same rectangles as the promenade paving.
    replace_once(server.parent / "ReplicatedStorage/Shared/CompactLayout.luau", "return Layout", """Layout.NexusWalks={}
Layout.CourtWalks={}
local function path(name,x0,z0,x1,z1,court)
 local road={name=name,x=(x0+x1)/2,z=(z0+z1)/2,width=x1-x0,depth=z1-z0}
 table.insert(court and Layout.CourtWalks or Layout.NexusWalks,road)
 table.insert(Layout.MapRoads,road)
end
path("Record walk",-469,-167,-142,-155)
path("Exchange alley",-345.5,-247,-336.5,-167)
path("Forum alley",-295.5,-247,-286.5,-167)
path("Cascade approach",-347,-155,-335,-100)
path("Flower lane",-417,-155,-405,-125)
path("Beach turn",-509,-125,-405,-113)
path("Beach landing",-509,-113,-497,-102)
path("Garden turn",-154,-177,-142,-167)
path("Garden gallery",-154,-189,-82,-177)
path("Garden landing",-98,-177,-82,-170)
path("Anthem walk",-489,-59,-251,-45,true)
path("East turn",-265,-92,-251,-59,true)
path("West turn",-441,-92,-427,-59,true)
path("Sea walk",-489,-45,-475,62,true)
path("Shore landing",-508,62,-475,76,true)
path("West gate turn",-508,76,-494,107,true)
table.insert(Layout.MapRoads,{name="Cascade terrace",x=-346,z=-86,width=162,depth=28})
table.insert(Layout.MapRoads,{name="Strand walk",x=-528,z=-10,width=12,depth=144})
table.insert(Layout.MapRoads,{name="Sound pier",x=-532,z=69,width=48,depth=14})
table.insert(Layout.MapRoads,{name="Chime deck",x=-569,z=69,width=26,depth=26})
table.insert(Layout.MapRoads,{name="Pier approach",x=-220,z=507,width=32,depth=174})
table.insert(Layout.MapRoads,{name="Pier shelter",x=-258,z=535,width=44,depth=40})
table.insert(Layout.MapRoads,{name="Timber pier",x=-20,z=610,width=430,depth=32})
table.insert(Layout.MapRoads,{name="Pier bell",x=199.5,z=610,width=9,depth=24})
table.insert(Layout.MapRoads,{name="Beach slip",x=158,z=582,width=14,depth=24})
table.insert(Layout.MapRoads,{name="Outer slip",x=74,z=638,width=14,depth=24})
table.insert(Layout.MapRoads,{name="Bell slip",x=216,z=610,width=24,depth=14})
table.insert(Layout.MapRoads,{name="Tideglass approach",x=106,z=632,width=9,depth=12})
table.insert(Layout.MapRoads,{name="Tideglass landing",x=106,z=647,width=29,depth=22})
table.insert(Layout.MapRoads,{name="Sparring deck",x=162,z=642.5,width=47,depth=33})
table.insert(Layout.MapRoads,{name="North gate",x=-330,z=-7.5,width=26,depth=75})
table.insert(Layout.MapRoads,{name="West gate",x=-464,z=120,width=88,depth=26})
-- Read the final staged deck after the island pass has fitted it to both walls.
for _,deck in ipairs(Layout.PartSpecs) do
 if deck.id=="AcademyGarden" then
  table.insert(Layout.MapRoads,{name="Garden descent",x=deck.position.X,z=-120,width=deck.size.X,depth=100})
  break
 end
end
return Layout""")
    geometry = server / "Map10FinishGeometry.luau"
    # The new coping and existing landmark mosaic already cover this trim.
    def old_fountain_trim(line):
        row = line.lstrip()
        return row.startswith(('{"NorthFountainRim', '{"NorthMosaicDiamond',
                               '{"NorthFountainPavingSpoke', '{"NorthFountainCrown",'))

    rows = geometry.read_text(encoding="utf-8").splitlines(keepends=True)
    kept = [line for line in rows if not old_fountain_trim(line)]
    if len(rows) - len(kept) != 29:
        raise ValueError("Expected 29 original decorative fountain pieces")
    geometry.write_text("".join(kept), encoding="utf-8")
    # Keep the city subtitle below the larger direction panel and the posts grounded outside the fountain basin.
    replace_once(
        geometry,
        '{"NorthAcademyMarquee",Vector3.new(-286,44.68,-277),Vector3.new(10.6,1.42,0.3),Color3.fromRGB(34,57,60),Vector3.new(0,180,0),"Metal","Block"},',
        '{"NorthAcademyMarquee",Vector3.new(-282.8,38.85,-283.8),Vector3.new(8,1.05,0.3),Color3.fromRGB(34,57,60),Vector3.new(0,180,0),"Metal","Block"},',
    )
    replace_once(
        geometry,
        '{"NorthRookieDirection",Vector3.new(-286,46.7,-277),Vector3.new(12.8,2.06,0.34),Color3.fromRGB(35,91,94),Vector3.new(0,180,0),"Metal","Block"},',
        '{"NorthRookieDirection",Vector3.new(-282.8,40.72,-283.8),Vector3.new(13.2,2.3,0.34),Color3.fromRGB(27,62,65),Vector3.new(0,180,0),"SmoothPlastic","Block"},',
    )
    # The boards face +Z after the 180-degree turn, so recess their posts toward -Z.
    for side, old_x, new_x in (("L", -291.05, -286.4), ("R", -280.95, -279.2)):
        replace_once(
            geometry,
            f'{{"NorthAcademyMarqueePost{side}",Vector3.new({old_x},39,-277),Vector3.new(0.8,14.4,0.8),Color3.fromRGB(154,119,73),Vector3.new(0,0,0),"Metal","Block",true}},',
            f'{{"NorthAcademyMarqueePost{side}",Vector3.new({new_x},37.75,-284.16),Vector3.new(0.6,11.9,0.6),Color3.fromRGB(154,119,73),Vector3.new(0,0,0),"Metal","Block",true}},',
        )
    finish = server / "Map10Finish.luau"
    mount_anchor = "  if names[id] then mark(p,names[id],nil,encounters[encounterSignIds[id]])"
    replace_once(finish, mount_anchor,
                 '  if id=="NorthAcademyMarqueePostL" then p:SetAttribute("ArenaDirectionOffset",Vector3.new(3.6,5.25,.315)) end\n' + mount_anchor)
    replace_once(finish, '{"AcademyPlateau","Sandstone",Color3.fromRGB(200,174,132)}',
                 '{"AcademyPlateau","Limestone",Color3.fromRGB(187,181,161)}')
    replace_once(finish, 'local Finish={}', 'local Finish={}\nlocal plantShrub=require(script.Parent.CivicPlanting)')
    replace_once(finish, '  local p=Instance.new(shape=="Wedge"',
                 '  if plantShrub(id,district,pos,size) then continue end\n  local p=Instance.new(shape=="Wedge"')
    replace_once(finish, 'NorthAcademyMarquee="ACADEMY PLAZA",', 'NorthAcademyMarquee="NEXUS CITY",')
    replace_once(finish, 'NorthRookieDirection="←  ROOKIE TRAINING",', 'NorthRookieDirection="ROOKIE TRAINING",')
    replace_once(
        finish,
        ' signLine(gui,"LandmarkTitle",title,encounter and .04 or .1,encounter and .45 or .8,Color3.fromRGB(246,222,177))',
        ''' if part.Name=="NorthRookieDirection" then
  signLine(gui,"DirectionArrow","←",.05,.90,Color3.fromRGB(249,201,111))
  gui.DirectionArrow.Position=UDim2.fromScale(.035,.05)
  gui.DirectionArrow.Size=UDim2.fromScale(.18,.90)
  signLine(gui,"LandmarkTitle",title,.08,.84,Color3.fromRGB(254,243,218))
  gui.LandmarkTitle.Position=UDim2.fromScale(.218,.08)
  gui.LandmarkTitle.Size=UDim2.fromScale(.74,.84)
 else
  signLine(gui,"LandmarkTitle",title,encounter and .04 or .1,encounter and .45 or .8,Color3.fromRGB(246,222,177))
 end''',
    )

    path = client / "Client.client.luau"
    source = path.read_text(encoding="utf-8")
    if source.count(ANCHOR) != 1 or HOOK in source:
        raise ValueError("Expected the original client menu controller")
    path.write_text(source.replace(ANCHOR, HOOK + ANCHOR), encoding="utf-8")
    effect = "connectClient(remotes.Effect.OnClientEvent,function(kind,pos,id,aura,direction,length,beamWidth,audioStyleId,attackLevel,audioSequence,sender,identified)"
    replace_once(path, effect, effect + '''
 if kind=="SurveyBossGuide" then
  if type(id)=="string" and not modal.Visible and not GuiService.MenuIsOpen then
   academy.selectGuide("boss",id)
  end
  return
 end''')
