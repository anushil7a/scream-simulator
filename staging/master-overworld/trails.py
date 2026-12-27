"""Install the tide-pool sparring encounter and regional quest receipts in staging."""
from build import replace_once

def apply(server):
    replace_once(server / "World.luau", "    if layout.traffic~=false then", """    local tideTier=table.clone(TrainingRules.Tiers[1])
    tideTier.name="Tidekeeper apprentice"
    -- The final layout translates the deck and its map footprint together.
    -- Keep the home 5.5 studs toward the connected pier for patrol clearance.
    local deck
    for _,road in ipairs(Config.CityLayout.MapRoads) do
        if road.name=="Sparring deck" then deck=road;break end
    end
    assert(deck,"Missing Tidekeeper sparring deck")
    tideTier.x,tideTier.y,tideTier.z=deck.x,0,deck.z-5.5
    local tideBot=makeBot(parent,#World.Bots+1,tideTier.x,tideTier.z,"Fighter",nil,tideTier)
    tideBot.trainingSurfaceY=.12
    if layout.traffic~=false then""")
    receipt='   state(p,spec.name.." defeated · "..reward,nil,false,receipt,false,receipt and {id=spec.id,coins=coinCredit,xp=xpCredit})'
    replace_once(server / "Bootstrap.server.luau", receipt, """   local trail={metronome=1,golem=2,ignis=3,leviathan=4,conductor=5}
   local id=trail[spec.id]
   if id and p:GetAttribute("SurveyedRegion"..id) and not p:GetAttribute("ClearedSurvey"..id) then
    p:SetAttribute("ClearedSurvey"..id,true)
    reward=reward.." · Regional survey completed"
   end
""" + receipt)
