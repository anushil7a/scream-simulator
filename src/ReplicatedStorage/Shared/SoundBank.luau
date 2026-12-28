-- Original WAVs and checksums live in assets/audio/sound-bank.
-- The stable keys are the local filenames without ".wav". Keep IDs as strings.
local ids = table.freeze({
    aurelia = "98374857158834",
    back = "89678596639220",
    beam001 = "79059671383668",
    beam010 = "121934344122888",
    beam020 = "133910837951243",
    beam030 = "113721496605371",
    beam040 = "82473554509269",
    beam050 = "86615526697380",
    beam060 = "71114033520592",
    beam070 = "91394549389338",
    beam080 = "76407913272659",
    beam090 = "104056875633149",
    beam100 = "138642304562968",
    board = "138622857406301",
    board_off = "76630332844466",
    choose = "109845375657646",
    conductor = "74926093565244",
    daily = "122973974381935",
    dodge = "89687013612179",
    gear = "91062051736037",
    golem = "84500685412725",
    ignis = "92984258096819",
    jump = "133441273936820",
    landing = "125795959415671",
    leviathan = "132662177297577",
    metronome = "114299312355873",
    sprint = "135491805610020",
    typhon = "119950219483406",
})

local function asset(name: string): string?
    local id = ids[name]
    return if id then "rbxassetid://" .. id else nil
end

return table.freeze({asset = asset})
