"""Name the existing boss markers and add discoverable destinations in the stage."""
from build import replace_once

def apply(shared):
    path = shared / "NavigationCatalog.luau"
    replace_once(path, "local function eligible(q,data)", """local districts = {
    metronome="Chronos District", golem="Titan Stadium", ignis="Inferno Caldera",
    leviathan="Stormbreak Coast", conductor="Astral Sanctuary",
}
for _, boss in ipairs(BossCatalog.Entries) do
    if districts[boss.id] then
        table.insert(Catalog.Places, {
            id="district_"..boss.id, label=districts[boss.id],
            position=Vector3.new(boss.x,(boss.y or 0)+3,boss.z),
        })
    end
end
table.insert(Catalog.Places,{id="timber_spur",label="Timber pier spur",position=Vector3.new(106,3,621)})
local function eligible(q,data)""")
    replace_once(path, 'label=boss.name.." · Lv "', 'label=(districts[boss.id] and districts[boss.id].." / " or "")..boss.name.." · Lv "')
