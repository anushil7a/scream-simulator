-- Shared authored geometry for the local expedition and its map destinations.
local point, color = Vector3.new, Color3.fromRGB
return {
    CrystalOffset = point(0,2.4,0),
    ApproachOffset = point(0,0,5),
    ArrivalDistance = 3,
    Entries = {
        {id="district_metronome", boss="metronome", name="Chronos District", dial="CHRONOS", origin=point(-415,32,-328), color=color(87,161,203)},
        {id="district_golem", boss="golem", name="Titan Stadium", dial="TITAN", origin=point(-392,0,342), color=color(166,111,215)},
        {id="district_ignis", boss="ignis", name="Inferno Caldera", dial="INFERNO", origin=point(302,32,-118), color=color(245,128,67)},
        {id="district_leviathan", boss="leviathan", name="Stormbreak Coast", dial="COAST", origin=point(370,0,446), color=color(82,179,174)},
        {id="district_conductor", boss="conductor", name="Astral Sanctuary", dial="ASTRAL", origin=point(414,64,-420), color=color(158,145,245)},
        {id="tideglass_crystal", name="Tideglass Grotto", dial="TIDEGLASS", origin=point(106,0,649), color=color(122,220,205)},
    },
}
