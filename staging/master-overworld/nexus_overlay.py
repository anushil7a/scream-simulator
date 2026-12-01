"""Install the Nexus arrival signs and kiosk actions in the disposable stage."""
from pathlib import Path

from build import replace_once

ANCHOR = "local function toggle()"
HOOK = """connectClient(game:GetService("ProximityPromptService").PromptTriggered,function(prompt,actor)
 if actor~=p or modal.Visible or GuiService.MenuIsOpen or not render then return end
 local tab=prompt:GetAttribute("NexusTab")
 if tab~="Shop" and tab~="Style" and tab~="Quests" then return end
 local world=workspace:FindFirstChild("ScreamSimulatorWorld")
 local stage=world and world:FindFirstChild("MasterOverworld")
 local nexus=stage and stage:FindFirstChild("NexusCity")
 if nexus and prompt:IsDescendantOf(nexus) then toggleTab(tab,true) end
end)
"""


def apply(server: Path, client: Path):
    geometry = server / "Map10FinishGeometry.luau"
    # Lower the boards against the fountain silhouette while keeping the post bases at y=31.8.
    replace_once(
        geometry,
        '{"NorthAcademyMarquee",Vector3.new(-286,44.68,-277),Vector3.new(10.6,1.42,0.3),Color3.fromRGB(34,57,60),Vector3.new(0,180,0),"Metal","Block"},',
        '{"NorthAcademyMarquee",Vector3.new(-282,38.85,-277),Vector3.new(8,1.05,0.3),Color3.fromRGB(34,57,60),Vector3.new(0,180,0),"Metal","Block"},',
    )
    replace_once(
        geometry,
        '{"NorthRookieDirection",Vector3.new(-286,46.7,-277),Vector3.new(12.8,2.06,0.34),Color3.fromRGB(35,91,94),Vector3.new(0,180,0),"Metal","Block"},',
        '{"NorthRookieDirection",Vector3.new(-282,40.2,-277),Vector3.new(9.6,1.55,0.34),Color3.fromRGB(35,91,94),Vector3.new(0,180,0),"Metal","Block"},',
    )
    # The boards face +Z after the 180-degree turn, so recess their posts toward -Z.
    for side, old_x, new_x in (("L", -291.05, -285.6), ("R", -280.95, -278.4)):
        replace_once(
            geometry,
            f'{{"NorthAcademyMarqueePost{side}",Vector3.new({old_x},39,-277),Vector3.new(0.8,14.4,0.8),Color3.fromRGB(154,119,73),Vector3.new(0,0,0),"Metal","Block",true}},',
            f'{{"NorthAcademyMarqueePost{side}",Vector3.new({new_x},36,-277.36),Vector3.new(0.6,8.4,0.6),Color3.fromRGB(154,119,73),Vector3.new(0,0,0),"Metal","Block",true}},',
        )
    replace_once(server / "Map10Finish.luau", 'NorthAcademyMarquee="ACADEMY PLAZA",', 'NorthAcademyMarquee="NEXUS CITY",')

    path = client / "Client.client.luau"
    source = path.read_text(encoding="utf-8")
    if source.count(ANCHOR) != 1 or HOOK in source:
        raise ValueError("Expected the original client menu controller")
    path.write_text(source.replace(ANCHOR, HOOK + ANCHOR), encoding="utf-8")
