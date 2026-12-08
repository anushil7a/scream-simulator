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
 if tab~="Shop" and tab~="Style" and tab~="Quests" then return end
 local nexus=stage and stage:FindFirstChild("NexusCity")
 if nexus and prompt:IsDescendantOf(nexus) then buttonFeedback.play();toggleTab(tab,true) end
end)
"""


def apply(server: Path, client: Path):
    copyfile(Path(__file__).with_name("CivicTrees.rbxm"), server / "CivicTrees.rbxm")
    for name in ("CivicShrubs.rbxm", "CivicPlanting.luau", "CoastalPalmCrown.rbxm"):
        copyfile(Path(__file__).with_name(name), server / name)
    geometry = server / "Map10FinishGeometry.luau"
    # Keep the city subtitle below the larger direction panel and both posts on the existing bases.
    replace_once(
        geometry,
        '{"NorthAcademyMarquee",Vector3.new(-286,44.68,-277),Vector3.new(10.6,1.42,0.3),Color3.fromRGB(34,57,60),Vector3.new(0,180,0),"Metal","Block"},',
        '{"NorthAcademyMarquee",Vector3.new(-285.2,38.85,-277),Vector3.new(8,1.05,0.3),Color3.fromRGB(34,57,60),Vector3.new(0,180,0),"Metal","Block"},',
    )
    replace_once(
        geometry,
        '{"NorthRookieDirection",Vector3.new(-286,46.7,-277),Vector3.new(12.8,2.06,0.34),Color3.fromRGB(35,91,94),Vector3.new(0,180,0),"Metal","Block"},',
        '{"NorthRookieDirection",Vector3.new(-285.2,40.72,-277),Vector3.new(13.2,2.3,0.34),Color3.fromRGB(27,62,65),Vector3.new(0,180,0),"SmoothPlastic","Block"},',
    )
    # The boards face +Z after the 180-degree turn, so recess their posts toward -Z.
    for side, old_x, new_x in (("L", -291.05, -288.8), ("R", -280.95, -281.6)):
        replace_once(
            geometry,
            f'{{"NorthAcademyMarqueePost{side}",Vector3.new({old_x},39,-277),Vector3.new(0.8,14.4,0.8),Color3.fromRGB(154,119,73),Vector3.new(0,0,0),"Metal","Block",true}},',
            f'{{"NorthAcademyMarqueePost{side}",Vector3.new({new_x},36.4,-277.36),Vector3.new(0.6,9.2,0.6),Color3.fromRGB(154,119,73),Vector3.new(0,0,0),"Metal","Block",true}},',
        )
    finish = server / "Map10Finish.luau"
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
    effect = "connectClient(remotes.Effect.OnClientEvent,function(kind,pos,id,aura,direction,length,beamWidth,audioStyleId,attackLevel,audioSequence)"
    replace_once(path, effect, effect + '''
 if kind=="SurveyBossGuide" then
  if type(id)=="string" and not modal.Visible and not GuiService.MenuIsOpen then
   academy.selectGuide("boss",id)
  end
  return
 end''')
