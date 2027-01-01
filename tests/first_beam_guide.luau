local Guide = require("../src/ReplicatedStorage/Shared/FirstBeamGuide")
local beginner = {level=1, achievements={}}
local cases = {
    {Guide.Text(beginner,false,0,false,false), "Press E", "Rookie Training sign"},
    {Guide.Text(beginner,false,0,false,true), "Tap BEAMS", "Rookie Training sign"},
    {Guide.Text(beginner,true,0,false,false), "Go quiet, then speak", "Rookie trainer"},
    {Guide.Text(beginner,true,5,false,false), "cooldown", "Rookie trainer"},
    {Guide.Text(beginner,true,0,true,false), "Go quiet to stop", "Rookie trainer"},
}
for _, case in ipairs(cases) do
    local copy, instruction, destination = case[1], case[2], case[3]
    assert(copy, "Missing first-beam guidance for " .. instruction)
    assert(not string.find(copy, "MIC PRACTICE", 1, true), "Retired practice lane appears in first-beam guidance")
    assert(string.find(copy, instruction, 1, true), "Missing first-beam instruction: " .. instruction)
    assert(string.find(copy, destination, 1, true), "Missing Rookie direction for " .. instruction)
end
assert(Guide.Text({level=2},true,0,false,false)==nil, "Guide appeared above level 1")
assert(Guide.Text({level=1,activeQuest="arena"},true,0,false,false)==nil, "Guide appeared during an active quest")
assert(Guide.Text({level=1,achievements={FirstBeam=true}},true,0,false,false)==nil, "Guide appeared after the first Beam hit")
print("PASS first-beam Rookie guidance for keyboard/touch, cooldown, active attack and completed/returning players")
