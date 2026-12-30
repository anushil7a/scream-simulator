"""Name boss markers and guide to the shared expedition crystal approaches."""
from pathlib import Path
from shutil import copyfile

from build import replace_once

def apply(shared):
    copyfile(Path(__file__).with_name("SurveySites.luau"), shared / "SurveySites.luau")
    path = shared / "NavigationCatalog.luau"
    replace_once(path, "local function eligible(q,data)", """local surveys = require(script.Parent:WaitForChild("SurveySites"))
local districts = {}
-- This overlay is installed alongside the Overworld's water hazard only.
Catalog.AvoidWater = true
-- Static map pins describe destinations. Only the local guide walks the
-- player to the chain first. A discovered crystal still uses the server dial.
local layout = Config.CityLayout
local shrine
if layout.ShrineStart and layout.ShrineEnd then
    local home = layout.BossHomes.conductor
    shrine = {start=layout.ShrineStart, finish=layout.ShrineEnd,
        center=Vector3.new(home.x,home.y,home.z), radius=68}
end
for index, site in ipairs(surveys.Entries) do
    if site.boss then districts[site.boss] = site.name end
    table.insert(Catalog.Places, {
        id=site.id, label=site.name.." crystal",
        survey={site=site, index=index},
        position=site.origin+surveys.CrystalOffset+surveys.ApproachOffset,
        arrivalDistance=surveys.ArrivalDistance,
        shrine=site.boss=="conductor" and shrine or nil,
    })
end
table.insert(Catalog.Places,{id="timber_spur",label="Timber pier spur",position=Vector3.new(106,3,621),survey={landmark=true}})
local function eligible(q,data)""")
    replace_once(path, "    if place.position then return target(place.position,place.label) end", """    if place.position then
     return {position=place.position,label=place.label,arrivalDistance=place.arrivalDistance,shrine=place.shrine}
    end""")
    replace_once(path, 'label=boss.name.." · Lv "', 'label=(districts[boss.id] and districts[boss.id].." / " or "")..boss.name.." · Lv "')
    replace_once(path, "minimumLevel=boss.level,", 'minimumLevel=boss.level,shrine=id=="conductor" and shrine or nil,')
