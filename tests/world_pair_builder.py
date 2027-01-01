"""Verify pair membership gates, role settings and all-or-nothing local packaging."""

import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import build_world_pair as builder

CIVIC_ASSETS = ("CivicTrees.rbxm", "CivicShrubs.rbxm", "CivicPlanting.luau", "CoastalPalmCrown.rbxm")


def expect_error(callback, message):
    try:
        callback()
    except ValueError as error:
        assert message in str(error), error
    else:
        raise AssertionError(f"Expected rejection: {message}")


def check_overworld_terrain(server, fixture, *args):
    bootstrap = (server / "Bootstrap.server.luau").read_text(encoding="utf-8")
    launch = "task.spawn(require(script.Parent.Ridgelines))"
    assert launch in bootstrap
    guard = "\n".join(bootstrap.splitlines()[:2])
    cove = (server / "StormbreakCove.luau").read_text(encoding="utf-8")
    ridges = (server / "Ridgelines.luau").read_text(encoding="utf-8")
    fixture.write_text("""
local mode,universe,place=...
local studio=mode=="local" or mode=="wrong-studio"
local game={
    GameId=tonumber(universe),
    PlaceId=tonumber(place),
    GetService=function(_,name)
        assert(name=="RunService")
        return {IsStudio=function() return studio end}
    end,
}
local tag={Air="Air",Water="Water",Rock="Rock",Slate="Slate",Grass="Grass",
    Limestone="Limestone",Basalt="Basalt",Sand="Sand",Sandstone="Sandstone"}
local Enum={Material=tag}
local Color3={fromRGB=function(...) return {...} end}
local vector={}
local function vec(x,y,z) return setmetatable({X=x,Y=y,Z=z},vector) end
vector.__add=function(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
vector.__mul=function(a,b) return vec(a.X*b,a.Y*b,a.Z*b) end
local Vector3={new=vec}
local CFrame={new=vec}
local Region3={new=function(lo,hi) return {lo=lo,hi=hi} end}
local ocean,coves=0,0
local ranges={}
local peaks={0,0,0}
local mixed=0
local skyline={
    {-1112,-516,-640,384}, {-628,-1072,380,-600}, {436,-704,980,240},
}
local terrain={}
function terrain:FillBlock(center,size,material)
    assert(material==tag.Water and center.Y==-10 and size.Y==12)
    ocean+=1
end
function terrain:SetMaterialColor(material)
    assert(material==tag.Sandstone)
end
function terrain:WriteVoxelChannels(region,resolution,channels)
    assert(ocean==1 and resolution==4)
    local lo,hi=region.lo,region.hi
    local width,rows,depth=(hi.X-lo.X)/4,(hi.Y-lo.Y)/4,(hi.Z-lo.Z)/4
    local stone,fill,water=channels.SolidMaterial,channels.SolidOccupancy,channels.LiquidOccupancy
    for _,grid in {stone,fill,water} do
        assert(#grid==width and #grid[1]==rows and #grid[1][1]==depth)
    end
    if lo.Y==-40 then
        assert(coves==4 and width<=24 and depth<=24,"Ridges must follow the shorelines in bounded tiles")
        local id
        for k,r in skyline do
            if lo.X>=r[1] and lo.Z>=r[2] and hi.X<=r[3] and hi.Z<=r[4] then id=k end
        end
        local r=assert(skyline[id],"Offshore terrain escaped its region")
        for x=1,width do
            local wx=lo.X+x*4-2
            for z=1,depth do
                local wz=lo.Z+z*4-2
                local height=lo.Y
                for y=1,rows do
                    local f,w,m=fill[x][y][z],water[x][y][z],stone[x][y][z]
                    local level=lo.Y+4*(y-1)
                    assert(f>=0 and f<=1 and m and (m==tag.Air)==(f==0),"Invalid ridge cell")
                    assert(w==(level>=-16 and level< -4 and 1-f or 0),"Void or spill at the tide")
                    if w>0 and f>0 then mixed+=1 end
                    if f>0 then
                        assert(height==level,"Unattached ridge voxel")
                        height+=4*f
                        ranges[m]=true
                    end
                end
                if height> -4 then
                    assert(math.min(wx-r[1],wz-r[2],r[3]-wx,r[4]-wz)>=40,"Clipped island")
                    assert(math.max(-600-wx,wx-304,-536-wz)>=120,"Ridge entered the map buffer")
                    peaks[id]=math.max(peaks[id],height)
                end
            end
        end
        return
    end
    assert(not next(ranges) and region.lo.Y==-16)
    if coves==0 then
        assert(region.lo.X==188 and region.hi.X==288 and region.hi.Y==4
            and region.lo.Z==344 and region.hi.Z==384, "Stormbreak bounds")
    elseif coves==1 then
        assert(region.lo.X==-592 and region.hi.X==-492 and region.hi.Y==20
            and region.lo.Z==-444 and region.hi.Z==272, "Nexus shore bounds")
    elseif coves==2 then
        assert(region.lo.X==-252 and region.hi.X==188 and region.hi.Y==16
            and region.lo.Z==312 and region.hi.Z==424, "Pier beach bounds")
    else
        assert(coves==3 and lo.X==272 and hi.X==328 and lo.Z==-256 and hi.Z==344 and hi.Y==4,
            "East beach overlaps the cove or headland")
        local dry,wet,materials=0,0,{}
        for x=1,width do for z=1,depth do
            local surface=lo.Y
            for y=1,rows do
                local f=fill[x][y][z]
                assert(water[x][y][z]==(y<=3 and 1-f or 0),"Eastern tide changed")
                surface+=4*f
                if f>0 then materials[stone[x][y][z]]=true end
            end
            assert(surface<=-3,"Eastern beach lost its native terrain meshing margin")
            if x==width then assert(surface< -6,"East shore clips the ocean") end
            if x>=3 and surface> -4 then dry+=1 end
            if x>=3 and surface< -4 then wet+=1 end
        end end
        assert(dry>350 and wet>550 and materials.Rock and materials.Sandstone and materials.Sand,
            "Missing the wet/dry east beach transition")
    end
    coves+=1
end
local workspace={Terrain=terrain}
local task={spawn=function(callback) callback() end,wait=function() end}
local script={Parent={StormbreakCove="StormbreakCove",Ridgelines="Ridgelines"}}
function script.Parent:FindFirstChild(name) assert(name=="CivicTrees");return nil end
local modules={}
local function require(name) return assert(modules[name],name) end
""" + f"modules.StormbreakCove=(function()\n{cove}\nend)()\n"
        + f"modules.Ridgelines=(function()\n{ridges}\nend)()\n"
        + f"local function start()\n{guard}\n{launch}\nend\n" + """
start()
if mode=="live" or mode=="local" then
    assert(ocean==1 and coves==4 and ranges.Rock and ranges.Limestone and ranges.Basalt and ranges.Grass,
        "Missing ocean, shoreline or a distant ridgeline")
    assert(mixed>100 and math.min(table.unpack(peaks))>112 and math.max(table.unpack(peaks))<196,
        "Missing water under the ridges or skyline out of range")
else
    assert(ocean==0 and coves==0 and not next(ranges), "Wrong target ran Overworld terrain")
end
""", encoding="utf-8")
    subprocess.run(["luau", str(fixture), "-a", *map(str, args)], check=True)

with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    membership = root / "verification.json"
    hall, child = builder.HALL_ID, 90000000000001
    valid = {"universeId": builder.UNIVERSE_ID, "rootPlaceId": hall, "placeIds": [hall, child]}
    for record, message in (
        ({**valid, "universeId": 1}, "approved private universe"),
        ({**valid, "rootPlaceId": child}, "Hall root place"),
        ({**valid, "placeIds": [hall]}, "both places"),
        ({**valid, "placeIds": [hall, str(child)]}, "both places"),
    ):
        membership.write_text(json.dumps(record))
        expect_error(lambda: builder.build_pair(root / "invalid", child, membership), message)
    membership.write_text(json.dumps(valid))
    expect_error(lambda: builder.build_pair(root / "invalid", child), "saved universe verification")
    for place_id in (0, hall, 2**53, *builder.ARCHIVED_PLACE_IDS):
        expect_error(lambda: builder.build_pair(root / "invalid", place_id, membership), "distinct child")
    assert not (root / "invalid").exists(), "Rejected builds left artifacts"
    assert builder.confirmed_overworld(child, membership) == child

    for role, source, destination in (("Hall", hall, child), ("Overworld", child, hall)):
        work = root / role
        shutil.copytree(ROOT / "src", work / "src")
        project = builder.prepare_world(work, role, builder.UNIVERSE_ID, source, destination, hall=role == "Hall")
        server = work / "src/ServerScriptService"
        client = work / "src/StarterPlayer/StarterPlayerScripts"
        prefix = ('if game:GetService("RunService"):IsStudio()~=false\n'
                  f' or game.GameId~={builder.UNIVERSE_ID} or game.PlaceId~={source} then return end\n')
        bootstrap = (server / "Bootstrap.server.luau").read_text()
        assert bootstrap.startswith(prefix)
        assert (client / "Client.client.luau").read_text().startswith(prefix)
        assert f"source={source},destination={destination}" in (server / "TravelSettings.luau").read_text()
        assert "rehearsal=false" in (server / "TravelSettings.luau").read_text()
        assert "persistent=true" in (server / "TravelSettings.luau").read_text()
        assert "LocalSustainedPrototype" not in project["tree"]["Workspace"].get("$attributes", {})
        assert project["tree"]["VoiceChatService"]["$properties"] == {"UseAudioApi": "Enabled", "EnableDefaultVoice": True}
        for module in ("Profiles.luau", "Commerce.luau"):
            assert (server / module).read_bytes() == (ROOT / "src/ServerScriptService" / module).read_bytes()
        if role == "Hall":
            for asset in CIVIC_ASSETS:
                assert not (server / asset).exists(), f"Overworld planting leaked into the PvP place: {asset}"
            config = (work / "src/ReplicatedStorage/Shared/Config.luau").read_text()
            assert "Config.ProfileQuestCatalog=Config.Quests\nConfig.Quests={}" in config
            assert "Config.ResonanceLayout.IsSafeApron(p)" in config
            assert "BeachVolley.Start(workspace.ScreamSimulatorWorld)" not in bootstrap
        else:
            staged_layout = (work / "src/ReplicatedStorage/Shared/CompactLayout.luau").read_text()
            original_layout = (ROOT / "src/ReplicatedStorage/Shared/CompactLayout.luau").read_text()
            sea = ('{id="Sea",', '{id="SeaHorizon')
            original_tiles = [line for line in original_layout.splitlines() if line.startswith(sea)]
            staged_tiles = [line for line in staged_layout.splitlines() if line.startswith(sea)]
            assert len(staged_tiles) == 9 and all("color=Color3.fromRGB(100,148,171)" in tile for tile in staged_tiles)
            for original_tile, staged_tile in zip(original_tiles, staged_tiles, strict=True):
                expected = original_tile.replace("Color3.fromRGB(39,162,181)", "Color3.fromRGB(100,148,171)")
                if original_tile.startswith('{id="SeaHorizon'):
                    # Preserve the top at -101.5 and the entire X/Z footprint of each tile.
                    position, size = expected.split(",size=Vector3.new(", 1)
                    assert ",-104," in position and ",5," in size
                    expected = position.replace(",-104,", ",-101.55,") + ",size=Vector3.new(" + size.replace(",5,", ",0.1,", 1)
                assert staged_tile == expected, "Unexpected distant-water surface or collision change"
            for asset in CIVIC_ASSETS:
                assert (server / asset).read_bytes() == (builder.STAGE / asset).read_bytes(), asset
            assert "require(script.Parent.CityPortal)" in bootstrap and "MasterOverworld" in bootstrap
            assert "local coins" not in bootstrap
            check_overworld_terrain(server, root / "private-terrain.luau", "live", builder.UNIVERSE_ID, child)
            check_overworld_terrain(server, root / "private-terrain.luau", "wrong-place", builder.UNIVERSE_ID, hall)
            check_overworld_terrain(server, root / "private-terrain.luau", "wrong-universe", 1, child)
            check_overworld_terrain(server, root / "private-terrain.luau", "wrong-studio", builder.UNIVERSE_ID, child)

    work = root / "LocalOverworld"
    shutil.copytree(ROOT / "src", work / "src")
    builder.prepare_world(work, "Overworld", 0, 0, 0, hall=False)
    check_overworld_terrain(work / "src/ServerScriptService", root / "local-terrain.luau", "local", 0, 0)

    def mock_tool(command, **options):
        if command[0] == "rojo":
            artifact = Path(command[-1])
            source = Path(command[2]).parent / "src/ServerScriptService"
            settings = (source / "TravelSettings.luau").read_text()
            assert "rehearsal=true,universe=0,source=0,destination=0" in settings and "persistent=false" in settings
            assert json.loads(Path(command[2]).read_text())["tree"]["Workspace"]["$attributes"]["LocalSustainedPrototype"]
            artifact.write_text("staged bytes")
            if fail and artifact.name.startswith("MasterOverworld"):
                raise subprocess.CalledProcessError(1, command)

    fail = True
    output = root / "output"
    with patch.object(builder.subprocess, "run", side_effect=mock_tool):
        try:
            builder.build_pair(output)
        except subprocess.CalledProcessError:
            assert not list(output.iterdir()), "A failed Overworld build exposed half of the pair"
        else:
            raise AssertionError("Expected a failed second artifact")
        fail = False
        built = builder.build_pair(output)
        assert built == builder.build_pair(output)
        manifest = json.loads((built / "pair.json").read_text())
        assert manifest["universeId"] == 0 and manifest["persistentProfiles"] is False
        assert [value["role"] for value in manifest["places"]] == ["Hall", "Overworld"]
        for value in manifest["places"]:
            assert builder.file_digest(built / value["file"]) == value["sha256"]

        manifest_path = built / "pair.json"
        for key, wrong in (("mode", "private-release"), ("universeId", 123),
                           ("rootPlaceId", False), ("persistentProfiles", 0),
                           ("persistentProfiles", True)):
            modified = {**manifest, key: wrong}
            manifest_path.write_text(json.dumps(modified))
            expect_error(lambda: builder.build_pair(output), "pair metadata differs")
            assert json.loads(manifest_path.read_text()) == modified, "Rejected manifest was overwritten"
        del modified["persistentProfiles"]
        manifest_path.write_text(json.dumps(modified))
        expect_error(lambda: builder.build_pair(output), "pair metadata differs")
        bad_places = [{**manifest["places"][0], "placeId": False}, manifest["places"][1]]
        manifest_path.write_text(json.dumps({**manifest, "places": bad_places}))
        expect_error(lambda: builder.build_pair(output), "pair evidence differs")
        manifest_path.write_text(json.dumps(manifest))
        assert builder.build_pair(output) == built

print("PASS verified universe guards, reciprocal release settings and atomic local pair packaging")
# Invented IDs exercise packaging only; a membership file is supplied evidence, not an API lookup.
with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    universe, hall, world = 99100000001, 99100000002, 99100000003
    record = {"universeId": universe, "rootPlaceId": hall, "placeIds": [hall, world]}
    verification = root / "places.json"
    output = root / "output"

    def build(child=world):
        return builder.build_pair(output, child, verification, isolated=True)

    for key, value, reason in (
        ("universeId", True, "positive integer"), ("universeId", float(universe), "positive integer"),
        ("rootPlaceId", 0, "positive integer"), ("rootPlaceId", world, "distinct Hall"),
        ("placeIds", [hall], "distinct Hall"), ("placeIds", [hall, world, universe], "distinct Hall"),
        ("placeIds", [hall, world, False], "positive integer"), ("placeIds", [hall, float(world)], "positive integer"),
        ("placeIds", [str(hall), world], "positive integer"),
    ):
        verification.write_text(json.dumps({**record, key: value}))
        expect_error(build, reason)
    for protected in builder.PROTECTED_IDS:
        for key, value in (("universeId", protected), ("rootPlaceId", protected), ("placeIds", [world, hall, protected])):
            verification.write_text(json.dumps({**record, key: value}))
            expect_error(build, "protected")
    verification.write_text(json.dumps(record))
    for child in (True, float(world), -1, 2**53):
        expect_error(lambda: build(child), "positive integer")
    expect_error(lambda: build(hall), "distinct Hall")
    expect_error(lambda: builder.build_pair(output, isolated=True), "requires")
    assert not output.exists()

    checked = []
    def inspect_isolated(command, **options):
        if command[0] == "luau":
            return real_run(command, **options)
        if command[0] != "rojo":
            return
        project_path = Path(command[2])
        project = json.loads(project_path.read_text())
        src = project_path.parent / "src"
        server = src / "ServerScriptService"
        shared = src / "ReplicatedStorage/Shared"
        role = "Hall" if (server / "Arena.server.luau").exists() else "Overworld"
        source, destination = (hall, world) if role == "Hall" else (world, hall)
        settings = (server / "TravelSettings.luau").read_text()
        assert settings.strip() == (f"return {{rehearsal=false,universe={universe},source={source},destination={destination},"
                                    "clientTest=true,combat=true,persistent=true}")
        assert "LocalSustainedPrototype" not in project["tree"]["Workspace"].get("$attributes", {})
        assert (server / "DeveloperAccess.luau").read_bytes() == (ROOT / "src/ServerScriptService/DeveloperAccess.luau").read_bytes()
        prefix = ('if game:GetService("RunService"):IsStudio()~=false\n'
                  f' or game.GameId~={universe} or game.PlaceId~={source} then return end\n')
        scripts = [p for p in src.rglob("*.luau") if p.name.endswith((".server.luau", ".client.luau"))]
        assert all(p.read_text().startswith(prefix) for p in scripts)
        config = (shared / "Config.luau").read_text()
        movement = config[config.index("Config.MovementPassId = "):config.index("Config.Gear=")]
        fixture = """
local studio=false
local promptCalls=0
local marketplace={PromptGamePassPurchase=function()promptCalls+=1 end,PromptProductPurchase=function()promptCalls+=1 end}
local player={UserId=7, Parent=true}
local dbCalls=0
local services={MarketplaceService=marketplace,RunService={IsStudio=function()return studio end},
 Players={PlayerRemoving={Connect=function()end},GetPlayerByUserId=function()return player end},
 ReplicatedStorage={Shared={Config={},ProfileLease={}}},HttpService={GenerateGUID=function()return "fake" end},
 DataStoreService={GetDataStore=function(_,name)dbCalls+=1;assert(name=="ScreamSimulator_IsolatedQA_v1");return {} end}}
local game={JobId="fake",GetService=function(_,name)return assert(services[name],name)end}
game.ReplicatedStorage=services.ReplicatedStorage
local script={Parent={Entitlements={}}}
local Config=game.ReplicatedStorage.Shared.Config
local Enum={ProductPurchaseDecision={NotProcessedYet="retry"}}
local require=function(ref)return ref end
local function guarded()
""" + prefix + """return true
end
"""
        fixture += f"""
game.GameId={universe};game.PlaceId={source};assert(guarded())
studio=true;assert(not guarded());studio=false
game.PlaceId={destination};assert(not guarded());game.PlaceId={source}
game.GameId=10776634121;assert(not guarded());game.GameId={universe}
"""
        fixture += movement
        for variable, path in (("profiles", server / "Profiles.luau"), ("catalog", shared / "ShopCatalog.luau"),
                               ("ledger", shared / "BoostLedger.luau"), ("commerce", server / "Commerce.luau")):
            if variable == "commerce":
                fixture += "game.ReplicatedStorage.Shared.ShopCatalog=catalog;game.ReplicatedStorage.Shared.BoostLedger=ledger\n"
            fixture += f"local {variable}=(function()\n{path.read_text(encoding='utf-8')}\nend)()\n"
        fixture += """
assert(dbCalls==1 and type(profiles.Load)=="function" and type(profiles.Save)=="function")
assert(Config.MovementPassId==0)
for _,item in catalog.Items do assert(item.id==0 and not catalog.OfferId(item,Config.MovementPassId)) end
-- Even accidental positive product metadata must not open the ledger or grant a receipt.
catalog.Get("XP").id=4711
local notices=0
commerce.Start(function()return true end,function()notices+=1 end)
commerce.Load(player);commerce.Activate(player,"xp");commerce.Prompt(player,"XP")
assert(notices==1 and marketplace.ProcessReceipt({PlayerId=7,ProductId=4711})=="retry")
local status=commerce.Status(player)
assert(not status.ready and status.inventory.coins==0 and status.ends.xp==0 and commerce.Multiplier(player,"xp")==1)
commerce.BeginShutdown(100)
assert(not commerce.Busy(player) and not commerce.HasTransactions() and dbCalls==1 and promptCalls==0)
"""
        path = root / f"{role}.luau"
        path.write_text(fixture, encoding="utf-8")
        real_run(["luau", str(path)], check=True)
        if role == "Overworld":
            check_overworld_terrain(server, root / "isolated-terrain.luau", "live", universe, source)
        checked.append(role)
        Path(command[-1]).write_bytes(role.encode())

    real_run = subprocess.run
    with patch.object(builder.subprocess, "run", side_effect=inspect_isolated):
        pair = build()
    result = json.loads((pair / "pair.json").read_text())
    assert checked == ["Hall", "Overworld"] and result["mode"] == "isolated-test" and result["persistentProfiles"] is True
    assert [p["file"] for p in result["places"]] == ["ResonanceHall-IsolatedTest.rbxl", "MasterOverworld-IsolatedTest.rbxl"]
    assert result["rootPlaceId"] == hall and result["universeId"] == universe
    assert [(p["placeId"], p["destinationPlaceId"]) for p in result["places"]] == [(hall, world), (world, hall)]
print("PASS isolated target rejection, both role guards, QA profile store and inert marketplace")

# Dec 14 retains its actual root ID. The executable guards and portal peers
# must be generated for the new roles, not swapped after packaging.
with tempfile.TemporaryDirectory() as directory:
    destination = Path(directory)
    membership = destination / "dec14.json"
    start_id, child_id = 113152333117169, 140676738075387
    membership.write_text(json.dumps({"universeId":10787608691, "rootPlaceId":start_id,
                                      "placeIds":[child_id, start_id]}))
    seen = set()
    def inspect_entry(command, **options):
        if command[0] != "rojo":
            return
        src = Path(command[2]).parent / "src"
        server = src / "ServerScriptService"
        hall_build = (server / "Arena.server.luau").exists()
        here, peer = (child_id, start_id) if hall_build else (start_id, child_id)
        assert (server / "CityPortal.luau").exists() != hall_build
        assert f"source={here},destination={peer}" in (server / "TravelSettings.luau").read_text(), "Wrong Dec 14 portal"
        assert builder.QA_STORE in (server / "Profiles.luau").read_text()
        assert "allowed=function() return false end" in (server / "Commerce.luau").read_text()
        scripts = [s for s in src.rglob("*.luau") if s.name.endswith((".server.luau",".client.luau"))]
        assert scripts and all(f"game.GameId~=10787608691 or game.PlaceId~={here} then return end" in
                               s.read_text(encoding="utf-8").splitlines()[1] for s in scripts)
        seen.add(here)
        Path(command[-1]).write_bytes(str(here).encode())
    with patch.object(builder.subprocess, "run", side_effect=inspect_entry):
        folder = builder.build_pair(destination, child_id, membership, isolated=True)
    record = json.loads((folder / "pair.json").read_text())
    assert seen == {start_id, child_id}
    assert record["startRole"] == "Overworld" and record["rootPlaceId"] == start_id
    assert {p["role"]:p["placeId"] for p in record["places"]} == {"Overworld":start_id,"Hall":child_id}
    # Candidate must explicitly prove owner and exact membership, and cannot
    # reuse an isolated build or accidentally include an early-tester panel.
    def candidate(**options):
        return builder.build_pair(destination, child_id, membership, public=True, **options)
    expect_error(candidate, "exact Dec 14")
    public_record = {**json.loads(membership.read_text()), "creatorTargetId":218290636, "creatorType":"User"}
    for drift in ({"creatorTargetId":1}, {"creatorType":"Group"}, {"placeIds":[start_id,child_id,3]}):
        membership.write_text(json.dumps({**public_record, **drift}))
        expect_error(candidate, "exact Dec 14")
    membership.write_text(json.dumps(public_record))
    expect_error(lambda: candidate(isolated=True), "forbids QA")
    expect_error(lambda: candidate(tester_code_file=membership), "forbids QA")
    seen.clear()
    def inspect_public(command, **options):
        if command[0] != "rojo":
            return
        src = Path(command[2]).parent / "src"
        server = src / "ServerScriptService"
        here = child_id if (server / "Arena.server.luau").exists() else start_id
        def read(name):
            return (server / name).read_text(encoding="utf-8")
        assert read("DeveloperAccess.luau")==builder.PUBLIC_ACCESS
        assert "function Entitlements.CanTestPasses() return false end" in read("Entitlements.luau")
        assert 'or "ScreamSimulator_v1"' in read("Profiles.luau") and builder.QA_STORE not in read("Profiles.luau")
        assert 'remotes:SetAttribute("DailySignalMode", "Public")' in read("Bootstrap.server.luau")
        assert 'allowed=function() return false end' in read("Commerce.luau")
        assert "EarlyTesterCode" not in Path(command[2]).read_text(encoding="utf-8")
        seen.add(here)
        Path(command[-1]).write_bytes(str(here).encode())
    with patch.object(builder.subprocess, "run", side_effect=inspect_public):
        public_dir = candidate()
    assert public_dir!=folder and seen=={start_id,child_id}
    assert json.loads((public_dir/"pair.json").read_text())["mode"]=="public-candidate"
    membership.write_text(json.dumps({"universeId":10787608691, "rootPlaceId":child_id,
                                      "placeIds":[child_id, start_id]}))
    expect_error(lambda: builder.build_pair(destination, start_id, membership, isolated=True), "Dec 14")
    membership.write_text(json.dumps({"universeId":99100001, "rootPlaceId":99100002,
                                      "placeIds":[99100002,99100003,child_id]}))
    expect_error(lambda: builder.isolated_targets(99100003, membership), "Dec 14")
    membership.write_text(json.dumps({"universeId":builder.UNIVERSE_ID,"rootPlaceId":builder.HALL_ID,
                                      "placeIds":[builder.HALL_ID,child_id]}))
    expect_error(lambda: builder.confirmed_overworld(child_id, membership), "distinct child")
print("PASS Dec 14 Overworld start, Hall child, all executable guards, checkout isolation and reciprocal travel")

# A role overlay can change the final policy even when the source checkout passes.
with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    prepare = builder.prepare_world
    drift_role = None

    def prepare_with_review_note(work, *args, **kwargs):
        project = prepare(work, *args, **kwargs)
        role = "Hall" if kwargs["hall"] else "Overworld"
        if role == drift_role:
            with (work / "src/ServerScriptService/DeveloperAccess.luau").open("a", encoding="utf-8") as handle:
                handle.write("\n-- Harmless unreviewed fixture note.\n")
        return project

    def compile_stub(command, **options):
        if command[0] == "rojo":
            Path(command[-1]).write_bytes(b"packaging fixture")

    for isolated, universe, hall, world in (
        (False, builder.UNIVERSE_ID, builder.HALL_ID, 115277690549844),
        (True, 99100000001, 99100000002, 99100000003),
    ):
        membership = root / "places.json"
        membership.write_text(json.dumps({"universeId": universe, "rootPlaceId": hall, "placeIds": [hall, world]}))
        output = root / ("isolated" if isolated else "private")
        with patch.object(builder, "prepare_world", prepare_with_review_note):
            drift_role = None
            with patch.object(builder.subprocess, "run", side_effect=compile_stub):
                pair = builder.build_pair(output, world, membership, isolated=isolated)
            before = {p.name: p.read_bytes() for p in pair.iterdir()}
            digest = json.loads(before["pair.json"])["sourceSha256"]
            with patch.object(builder.subprocess, "run", side_effect=AssertionError("Unexpected compilation")):
                assert builder.build_pair(output, world, membership, isolated=isolated) == pair
                for drift_role in ("Hall", "Overworld"):
                    # Force the approved cache key, so bypassing the gate would silently return it.
                    with patch.object(builder, "source_digest", return_value=digest):
                        expect_error(lambda: builder.build_pair(output, world, membership, isolated=isolated),
                                     f"{drift_role} DeveloperAccess gate blocked")
                    assert list(output.iterdir()) == [pair]
                    assert {p.name: p.read_bytes() for p in pair.iterdir()} == before
    with patch.object(builder, "prepare_world", prepare_with_review_note), patch.object(
        builder.subprocess, "run", side_effect=compile_stub
    ):
        drift_role = "Overworld"
        local = builder.build_pair(root / "rehearsal")
        assert json.loads((local / "pair.json").read_text())["mode"] == "local-rehearsal"
    secret = root / "input.txt"
    secret.write_text("sample77")
    expect_error(lambda: builder.build_pair(root, tester_code_file=secret), "reviewed Hall")
    expect_error(lambda: builder.build_pair(root, world, membership, isolated=True, tester_code_file=secret), "reviewed Hall")
    inspected = []
    def check_code(command, **options):
        if command[0] == "rojo":
            project = json.loads(Path(command[2]).read_text())
            storage = project["tree"].pop("ServerStorage")
            assert storage["$attributes"]["EarlyTesterCode"] == "sample77"
            assert "sample77" not in json.dumps(project)
            inspected.append(project["name"])
            compile_stub(command)
    with patch.object(builder.subprocess, "run", side_effect=check_code):
        panel = builder.build_pair(root, 115277690549844, ROOT/"tools/private-world-places.json", tester_code_file=secret)
        manifest = (panel/"pair.json").read_text()
        assert len(inspected)==2 and "sample77" not in manifest and json.loads(manifest)["mode"]=="private-release-tester-panel"
        secret.write_text("")
        expect_error(lambda: builder.build_pair(root, 115277690549844, ROOT/"tools/private-world-places.json", tester_code_file=secret), "ASCII letters")
print("PASS explicit tester packaging, server-only attribute, default-off and wrong-target guards")
print("PASS both staged role policies checked before private and isolated pair reuse; disposable rehearsal preserved")
