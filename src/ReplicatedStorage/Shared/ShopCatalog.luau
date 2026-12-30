-- IDs are scoped to their own experiences. Local fixtures stay unconfigured.
-- Stop new checkouts globally with SalesEnabled=false, or set saleDisabled=true
-- on one item. Never remove its ID to stop sales: paid grants still use it.
local Catalog={Duration=30*60,SalesEnabled=true}
Catalog.Items={
 {key="Spectrum",name="SPECTRUM",tag="PERMANENT PASS",description="Choose your beam color.",kind="pass",id=0,suggestedPrice=149},
 {key="XP",name="DOUBLE XP",tag="30-MINUTE BOOST",description="Earn twice the XP from combat and quests.",kind="product",id=0,boost="xp",suggestedPrice=39},
 {key="Coins",name="DOUBLE COINS",tag="30-MINUTE BOOST",description="Earn twice the coins from gameplay rewards.",kind="product",id=0,boost="coins",suggestedPrice=29},
 {key="Movement",name="FREERUNNER",tag="PERMANENT PASS",description="One extra jump per landing and one extra dodge.",kind="pass",id=0,suggestedPrice=99},
 {key="Encore",name="VIP",tag="PERMANENT PASS",description="+10% base XP and coins. VIP title in both worlds.",kind="pass",id=0,suggestedPrice=79},
 {key="Afterimage",name="AFTERIMAGE",tag="PERMANENT PASS",description="Choose sprint and dodge trails in both worlds.",kind="pass",id=0,suggestedPrice=99},
 {key="CityGlow",name="CITY GLOW",tag="PERMANENT PASS",description="Soft gold outline. Only you can see it.",kind="pass",id=0,suggestedPrice=59},
 {key="SignalDeck",name="SIGNAL DECK",tag="PERMANENT PASS",description="Neon instrument-panel theme for your Beam Collection.",kind="pass",id=0,suggestedPrice=69},
 {key="CityCrest",name="CITY CREST",tag="PERMANENT PASS",description="Gold Academy crest and trim for your City map.",kind="pass",id=0,suggestedPrice=49},
 {key="PulseFrame",name="PULSE FRAME",tag="PERMANENT PASS",description="Cosmetic frame for your beam status HUD.",kind="pass",id=0,suggestedPrice=49},
 {key="RouteLights",name="ROUTE LIGHTS",tag="PERMANENT PASS",description="Blue accents on your guide markers, even in PvP.",kind="pass",id=0,suggestedPrice=39},
 {key="HarborBadge",name="HARBOR BADGE",tag="PERMANENT PASS",description="Personal badge above your avatar.",kind="pass",id=0,suggestedPrice=49},
 {key="SprintRibbon",name="SPRINT RIBBON",tag="PERMANENT PASS",description="Short ribbon when you sprint. Only you can see it.",kind="pass",id=0,suggestedPrice=69},
 -- Price suggestions are planning values only. IDs are assigned by experience below.
 {key="PremiumBeam",name="PREMIUM BEAM STYLES",tag="PERMANENT PASS",description="Equip alternate beam looks without changing damage or reach.",kind="pass",id=0,suggestedPrice=299},
 {key="DoubleXP",name="2× EXPERIENCE",tag="PERMANENT PASS",description="Double base XP. Use your timed XP boosts first.",kind="pass",id=0,suggestedPrice=249},
 {key="Loadouts",name="EXTRA LOADOUTS",tag="PERMANENT PASS",description="Save more combinations of your unlocked styles.",kind="pass",id=0,suggestedPrice=99},
 {key="Finishers",name="FINISHER EFFECTS",tag="PERMANENT PASS",description="Choose extra effects for confirmed victories.",kind="pass",id=0,suggestedPrice=249},
 {key="AuraCollection",name="AURA COLLECTION",tag="PERMANENT PASS",description="Choose cosmetic auras. City Glow owners already have access.",kind="pass",id=0,suggestedPrice=199},
 {key="DoubleSpeed",name="2× MOVE SPEED",tag="PERMANENT PASS",description="Permanent 2× walk and sprint in both worlds.",kind="pass",id=0},
 {key="EchoBoard",name="ECHO BOARD",tag="PERMANENT PASS",description="Surf over land in the Overworld. No combat on board.",kind="pass",id=0},
 {key="VoiceMastery",name="VOICE MASTERY",tag="PERMANENT PASS",description="Early full-power Hold for PvP, solo and party PvE, and duels. Includes a signature charge effect and aura.",kind="pass",id=0,saleDisabled=true,suggestedPrice=499},
}
function Catalog.Get(key) for _,item in ipairs(Catalog.Items) do if item.key==key then return item end end end
if game and game.GameId==10776634121 and not game:GetService("RunService"):IsStudio()
 and game:GetService("Workspace"):GetAttribute("LocalSustainedPrototype")~=true then
 local ids={Spectrum=2105957023,Encore=2104061126,Afterimage=2105771067,CityGlow=2104421091,
  SignalDeck=2108344544,CityCrest=2104961025,PulseFrame=2104583069,RouteLights=2108890379,
  HarborBadge=2104433057,SprintRibbon=2108716407}
 for key,id in pairs(ids) do Catalog.Get(key).id=id end
elseif game and game.GameId==10787608691
 and (game.PlaceId==113152333117169 or game.PlaceId==140676738075387)
 and not game:GetService("RunService"):IsStudio()
 and game:GetService("Workspace"):GetAttribute("LocalSustainedPrototype")~=true then
 -- Private Dec 14 recognizes website-owned passes at join. The isolated
 -- Commerce build also denies prompts and receipts. Freerunner uses Config.
 Catalog.SalesEnabled=false
 local ids={Spectrum=2134188927,Encore=2133629421,Afterimage=2133667768,
  PremiumBeam=2133803383,DoubleXP=2134095129,Loadouts=2133809323,
  Finishers=2133757626,AuraCollection=2134095130,DoubleSpeed=2133555812,EchoBoard=2134184989,
  VoiceMastery=2134762111}
 for key,id in pairs(ids) do Catalog.Get(key).id=id end
end
local function effectiveId(item,movementPassId)
 if item.key=="Movement" then return movementPassId end
 return item.id
end
local function uniqueOffer(kind,id,movementPassId)
 if type(id)~="number" or not (id>0 and id<2^53) or id%1~=0 then return end
 local found
 for _,item in ipairs(Catalog.Items) do
  if item.kind==kind and effectiveId(item,movementPassId)==id then
   if found then return end
   found=item
  end
 end
 return found
end
function Catalog.Product(id)
 return uniqueOffer("product",id)
end
function Catalog.Pass(id,movementPassId)
 return uniqueOffer("pass",id,movementPassId)
end
function Catalog.OfferId(item,movementPassId)
 local id=effectiveId(item,movementPassId)
 if uniqueOffer(item.kind,id,movementPassId)==item then return id end
end
-- Ownership refresh must still resolve retired IDs. Checkout is separate.
local retired={CityGlow=true,SignalDeck=true,CityCrest=true,PulseFrame=true,RouteLights=true,HarborBadge=true,SprintRibbon=true}
function Catalog.IsRetired(item)
 return item.kind=="pass" and retired[item.key]==true
end
function Catalog.SaleId(item,movementPassId)
 if Catalog.SalesEnabled==true and item and not item.saleDisabled and not Catalog.IsRetired(item) then
  return Catalog.OfferId(item,movementPassId)
 end
end
function Catalog.Hex(value)
 if type(value)~="string" or #value>7 then return end
 local hex=value:gsub("^#",""):upper()
 if #hex==6 and hex:match("^%x+$") then return hex end
end
return Catalog
