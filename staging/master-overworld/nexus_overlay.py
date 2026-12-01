"""Install the three local kiosk menu actions in a disposable client copy."""
from pathlib import Path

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


def apply(shared: Path, client: Path):
    path = client / "Client.client.luau"
    source = path.read_text(encoding="utf-8")
    if source.count(ANCHOR) != 1 or HOOK in source:
        raise ValueError("Expected the original client menu controller")
    path.write_text(source.replace(ANCHOR, HOOK + ANCHOR), encoding="utf-8")
