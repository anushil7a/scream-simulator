"""Install the tide-pool sparring encounter and regional quest receipts in staging."""
from build import replace_once

def apply(server):
    replace_once(server / "World.luau", "    if layout.traffic~=false then", """    local tideTier=table.clone(TrainingRules.Tiers[1])
    tideTier.name="Tidekeeper apprentice"
    tideTier.x,tideTier.y,tideTier.z=162,0,637
    local tideBot=makeBot(parent,#World.Bots+1,162,637,"Fighter",nil,tideTier)
    tideBot.trainingSurfaceY=.12
    if layout.traffic~=false then""")
    replace_once(server / "Bootstrap.server.luau", '   state(p,spec.name.." defeated · "..reward,nil,false,receipt)', """   local trail={metronome=1,golem=2,ignis=3,leviathan=4,conductor=5}
   local id=trail[spec.id]
   if id and p:GetAttribute("SurveyedRegion"..id) and not p:GetAttribute("ClearedSurvey"..id) then
    p:SetAttribute("ClearedSurvey"..id,true)
    reward=reward.." · Regional survey completed"
   end
   state(p,spec.name.." defeated · "..reward,nil,false,receipt)""")
