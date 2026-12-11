-- Offline inspection only. Never require or execute any embedded code.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local args = require("@lune/process").args
local path = assert(args[1], "Provide a local Roblox model or place")
local bytes = fs.readFile(path)
local roots
if path:lower():match("%.rbxlx?$") then
    roots = {rb.deserializePlace(bytes)}
else
    assert(path:lower():match("%.rbxmx?$"), "Unsupported input")
    roots = rb.deserializeModel(bytes)
end
local count, scripts = 0, 0
local function check(item)
    count += 1
    if item.ClassName == "Script" or item.ClassName == "ModuleScript" or item.ClassName == "LocalScript" then
        scripts += 1
        if scripts <= 20 then print(item.ClassName, item:GetFullName()) end
    end
end
for _, root in roots do
    check(root)
    for _, item in root:GetDescendants() do check(item) end
end
print(count, "instances,", scripts, "scripts")
assert(scripts == 0, "Hold import for manual source review")
