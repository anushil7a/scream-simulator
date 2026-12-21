-- The server fixture supplies the pulses. Keep the real client from cancelling
-- them on a missing device, without generating a second stream of input.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0 and game.GameId==0)
mic:Destroy()
mic.power=0
mic.ready=true
mic.status="Synthetic boss test"
