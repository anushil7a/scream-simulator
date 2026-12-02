"""Name boss markers and guide to the shared expedition crystal approaches."""
from pathlib import Path
from shutil import copyfile

from build import replace_once

def apply(shared):
    copyfile(Path(__file__).with_name("SurveySites.luau"), shared / "SurveySites.luau")
    path = shared / "NavigationCatalog.luau"
    replace_once(path, "local function eligible(q,data)", """local surveys = require(script.Parent:WaitForChild("SurveySites"))
local districts = {}
for _, site in ipairs(surveys.Entries) do
    if site.boss then districts[site.boss] = site.name end
    table.insert(Catalog.Places, {
        id=site.id, label=site.name.." crystal",
        position=site.origin+surveys.CrystalOffset+surveys.ApproachOffset,
        arrivalDistance=surveys.ArrivalDistance,
    })
end
table.insert(Catalog.Places,{id="timber_spur",label="Timber pier spur",position=Vector3.new(106,3,621)})
local function eligible(q,data)""")
    replace_once(path, "    if place.position then return target(place.position,place.label) end", """    if place.position then
     return {position=place.position,label=place.label,arrivalDistance=place.arrivalDistance}
    end""")
    replace_once(path, 'label=boss.name.." · Lv "', 'label=(districts[boss.id] and districts[boss.id].." / " or "")..boss.name.." · Lv "')
