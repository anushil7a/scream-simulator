-- Server preferences with a changing, in-memory entitlement cache.
local Kit=require("../src/ReplicatedStorage/Shared/StyleKit")
local owned={}
local function owns(key) return owned[key] end
local data={coins=42,customColor="aE3c77",useCustomColor=true}
local n=0
local function check(ok,message)
    assert(ok,message)
    n+=1
end
local function apply(field,value,expected)
    local before=data.styleKit
    local ok,msg=Kit.Apply(data,{field=field,value=value},owns)
    check(ok==expected and type(msg)=="string" and msg~="",tostring(field).." rejected or accepted incorrectly")
    if not ok then check(data.styleKit==before,"Denied request changed preferences") end
end
local fresh=Kit.Normalize(nil)
check(fresh.vip and fresh.style==0 and not next(fresh.slots),"Bad legacy defaults")
check(not Kit.Active(data,owns).vip,"Free profile received VIP")
for field,key in {pattern="Spectrum",style="PremiumBeam",aura="AuraCollection",dodge="Afterimage",finisher="Finishers"} do
    apply(field,1,false)
    owned[key]="true"
    apply(field,1,false)
    owned[key]=true
    for _,bad in {-1,.5,3,0/0,math.huge,true,{},"2"} do apply(field,bad,false) end
    for value=0,2 do
        apply(field,value,true)
        check(Kit.Active(data,owns)[field]==value,"Selected option missing")
    end
    owned[key]=false
    check(Kit.Active(data,owns)[field]==0 and data.styleKit[field]==2,"Revoked style active or preference erased")
    apply(field,0,true)
    owned[key]=true
    apply(field,2,true)
end
apply("vip",true,false)
owned.Encore=true
apply("vip",1,false)
apply("vip",false,true)
for _,action in {"save","load","delete"} do apply(action,4,false) end
owned.Loadouts=true
for _,action in {"save","load","delete"} do
    for _,bad in {0,5,1.1,0/0,"4",true,{}} do apply(action,bad,false) end
end
apply("owned",true,false)
apply("customColor","000000",false)
apply("load",4,false)
apply("delete",4,false)
for i=4,1,-1 do apply("save",i,true) end
local preview=Kit.Active(data,owns)
check(preview.slots["4"].customColor=="AE3C77" and preview.slots["4"].useCustomColor,"Color not captured")
preview.slots["4"].style=0
check(data.styleKit.slots["4"].style==2,"UI mutated original preset")
apply("delete",3,true)
check(data.styleKit.slots["4"] and not data.styleKit.slots["3"],"Deleting a preset moved other slots")
apply("vip",true,true)
apply("style",1,true)
data.customColor="000000";data.useCustomColor=false
apply("load",4,true)
check(not data.styleKit.vip and data.styleKit.style==2 and data.customColor=="AE3C77" and data.useCustomColor,"Load did not restore style and color")
owned.Spectrum=false;owned.PremiumBeam=false
data.customColor="123456";data.useCustomColor=false
local masked=Kit.Active(data,owns).slots["4"]
check(masked.style==0 and masked.pattern==0 and not masked.customColor and not masked.useCustomColor,"UI exposed locked content")
apply("load",4,true)
check(data.styleKit.style==0 and data.styleKit.pattern==0 and data.styleKit.aura==2,"Loading equipped an unowned option")
check(data.customColor=="123456" and not data.useCustomColor,"Loading modified a locked color")
check(data.styleKit.slots["4"].style==2,"Loading while locked destroyed a saved preference")
apply("save",3,true)
check(not data.styleKit.slots["3"].customColor,"Stored unowned custom color")
owned.Loadouts=false
check(not next(Kit.Active(data,owns).slots),"Locked presets exposed")
apply("load",4,false)
local loop={pattern=2,owned=true,customColor="bad"};loop.slots={["1"]=loop}
local bounded=Kit.Normalize(loop)
check(bounded.slots["1"].slots==nil and not bounded.owned and not bounded.slots["1"].customColor,"Recursive data or ownership survived")
check(data.coins==42 and not data.owned,"Preferences changed economic data")
print("PASS",n,"style, entitlement and loadout assertions (offline cache)")
