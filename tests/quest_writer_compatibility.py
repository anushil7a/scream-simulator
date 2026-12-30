"""Offline actual Profiles acquisition/claim compatibility; fake store, not a deployment guard."""
from pathlib import Path
import argparse,hashlib,json,subprocess,tempfile
import combat_quests as fixture
ROOT=Path(__file__).resolve().parents[1]
PIN=ROOT/'tests/fixtures/quest-writer-7a0b044'

def build(mutation=None):
    meta=json.loads((PIN/'provenance.json').read_text())
    for name,item in meta['files'].items():
        assert hashlib.sha256((PIN/name).read_bytes()).hexdigest()==item['sha256'], 'Historical fixture hash mismatch: '+name
    old_profile=(PIN/'Profiles.luau').read_text()
    old_lease=(PIN/'ProfileLease.luau').read_text()
    old_catalog=(PIN/'QuestCatalog.luau').read_text()
    code=fixture.build()
    code=code[:-len(fixture.CHECKS)]
    if mutation=='candidate_drops_claims':
        code=code.replace('local old=raw.quests[q.id]', 'local old=(q.id~="practice_beams" and q.id~="arena_assist") and raw.quests[q.id]')
    if mutation=='claim_replay':
        code=code.replace('if v and not v.claimed and v.progress>=q.goal then', 'if v and v.progress>=q.goal then')
    historical="local oldConfig=table.clone(Config)\ndo local Config=oldConfig\n"+old_catalog+"\nend\n"
    historical+="function oldConfig.GetQuest(id) for _,q in ipairs(oldConfig.Quests) do if q.id==id then return q end end end\n"
    historical+="local oldLease=(function()\n"+old_lease+"\nend)()\n"
    historical+="local function oldProfileFactory() local outerRequire=require;local require=function(name) if name=='Config' then return oldConfig elseif name=='Lease' then return oldLease else return outerRequire(name) end end\n"+old_profile+"\nend\n"
    if mutation=='old_knows_new':
        historical+="table.insert(oldConfig.Quests,Config.GetQuest('practice_beams'));table.insert(oldConfig.Quests,Config.GetQuest('arena_assist'))\n"
    return code+historical+CHECKS

CHECKS=r"""
local n=0;local function check(ok,message)assert(ok,message);n+=1 end
-- Verify catalog parity independently of the current additive entries.
local ids={nick=true,garden=true,beach=true,delivery=true,crowd=true,sprint=true,dodge=true,arena=true}
local legacyCount=0
for _,q in ipairs(oldConfig.Quests)do
 if ids[q.id] then
  local current=Config.GetQuest(q.id)
  check(current.goal==q.goal and current.event==q.event,'Legacy quest progress semantics changed')
  if q.id=='beach' then
   check(q.goal==6 and q.xp==100 and q.coins==50 and current.xp==130 and current.coins==60,
    'Unexpected change to historic or current bottle payout')
  else
   check(current.xp==q.xp and current.coins==q.coins,'Legacy reward/catalog parity changed')
  end
  legacyCount+=1
 end
end
check(legacyCount==8,'Historical catalog lost original IDs')
local function moduleFor(old) return old and oldProfileFactory() or loadProfiles() end
local function acquire(module)
 now+=10;clock+=10;local d,ok=module.Load(7);check(ok,'Fake acquisition failed');return d
end
local function release(module,data)check(module.Save(7,data,true),'Fake release failed')end
local function attach(data) local s={data=data,collected={}};sessions[p]=s;return s end
local function completeAndClaim(data,id)
 local s=attach(data);local q=Config.GetQuest(id);accept(p,s,id)
 -- Retired reward was completed before retirement, not newly completable.
 if q.retired then data.quests[id]={progress=q.goal,claimed=false} else for i=1,q.goal do questProgress(p,q.event)end end
 claim(p,s,id);return s
end
for _,id in ipairs({'practice_beams','arena_assist'})do
 local q=Config.GetQuest(id)
 -- Old initial profile -> new legitimate claim -> compatible current rejoin.
 durable=P.Default();durable.quests.garden={progress=3,claimed=true};durable.availableQuests.garden=true
 earned=0
 local original=moduleFor(true);local originalData=acquire(original);release(original,originalData)
 local candidate=moduleFor(false);local data=acquire(candidate);completeAndClaim(data,id)
 check(data.coins==q.coins and earned==q.xp and data.quests[id].claimed,'First candidate reward failed')
 release(candidate,data)
 local compatible=moduleFor(false);local compatibleData=acquire(compatible)
 check(compatibleData.quests[id] and compatibleData.quests[id].claimed,'Current-current lost claim')
 local currentSession=attach(compatibleData);claim(p,currentSession,id);claim(p,currentSession,id)
 check(compatibleData.coins==q.coins and earned==q.xp,'Current-current replayed claim')
 check(compatibleData.quests.garden.claimed,'Current writer lost old claim');release(compatible,compatibleData)
 -- Historical acquisition alone commits destructive sanitization, before Save.
 local old=moduleFor(true);local oldData=acquire(old)
 check(durable.quests[id]==nil and oldData.quests[id]==nil,'Historical acquisition did not erase additive claim')
 check(durable.coins==q.coins and oldData.coins==q.coins,'Historical writer discarded earned coins')
 check(durable.quests.garden.claimed and oldData.quests.garden.claimed,'Historical writer lost known claim')
 release(old,oldData)
 local nextCandidate=moduleFor(false);local nextData=acquire(nextCandidate)
 if q.retired then
  local ss=attach(nextData);accept(p,ss,id);claim(p,ss,id)
  check(nextData.quests[id]==nil and nextData.coins==q.coins and earned==q.xp,'Retired erased record recreated or repaid')
  release(nextCandidate,nextData)
  print('REPRO',id,'historical writer still loses tombstone; retired objective cannot earn again')
  continue
 end
 completeAndClaim(nextData,id)
 check(nextData.coins==2*q.coins and earned==2*q.xp and nextData.quests[id].claimed,'Mixed writer duplicate reward not reproduced')
 release(nextCandidate,nextData)
 check(durable.coins==2*q.coins and durable.quests.garden.claimed,'Mixed writer replay not durably demonstrated')
 print('REPRO',id,'historical acquisition erases claim; coins',q.coins,'->',durable.coins,'XP callback total',earned)
end
-- A prior writer may have already settled the former price. Preserve it
-- without a second payout. Only an outstanding claim gets today's amount.
for _,settled in {false,true} do
 durable=P.Default();durable.availableQuests.beach=true
 durable.quests.beach={progress=6,claimed=settled}
 durable.coins=settled and 50 or 0
 earned=0
 local old=moduleFor(true);release(old,acquire(old))
 local current=moduleFor(false);local data=acquire(current)
 local session=attach(data);claim(p,session,'beach');claim(p,session,'beach')
 check(data.coins==(settled and 50 or 60) and earned==(settled and 0 or 130) and data.quests.beach.claimed,
  'Repricing replayed or lost the bottle quest')
 release(current,data)
 old=moduleFor(true);release(old,acquire(old))
 check(durable.quests.beach.claimed and durable.coins==data.coins,'Prior writer forgot the settled bottle claim')
end
print('PASS',n,'writer compatibility assertions; exact pinned historical persistence/catalog, fake store and reward callbacks; not full historical server or deployment safety')
"""

def writer_probe_source(profiles_source, lease_source, quest_catalog_source, gear_source=None):
    """Assemble mocked writer modules from caller-verified repository source.

    quest_catalog_source is executable exact Config.Quests assignment/additions,
    not an entire Config module. Caller owns extraction and provenance checks.
    This is necessary compatibility evidence, not a full writer-safety proof.
    """
    code=fixture.build();code=code[:-len(fixture.CHECKS)]
    code+="local probeConfig=table.clone(Config)\ndo local Config=probeConfig\n"+quest_catalog_source+"\nend\n"
    if gear_source is not None:
        code+="probeConfig.Gear=(function()\n"+gear_source+"\nend)()\n"
    code+="local probeLease=(function()\n"+lease_source+"\nend)()\n"
    code+="local probe=(function() local outerRequire=require;local require=function(name) if name=='Config' then return probeConfig elseif name=='Lease' then return probeLease else return outerRequire(name) end end\n"+profiles_source+"\nend)()\n"
    return code

def _probe_writer(config_source, profiles_source, lease_source, timeout, gear_source):
    """Offline full writer acquire/release -> candidate reload retention probe.

    Exact writer catalog and Profiles/Lease; unrelated Config methods deliberately
    use current fixture implementations. Not complete historical game execution.
    Unsupported catalog boundaries fail closed. No Git/network dependency here.
    """
    start='Config.Quests={'
    end='local questGivers='
    if config_source.count(start)!=1 or config_source.count(end)!=1:
        return False,'Unsupported writer quest catalog boundaries'
    a=config_source.index(start);b=config_source.index(end,a)
    catalog=config_source[a:b]
    if 'function Profiles.Load(' not in profiles_source or 'function Profiles.Save(' not in profiles_source:
        return False,'Unsupported writer profile lifecycle'
    code=writer_probe_source(profiles_source,lease_source,catalog,gear_source)
    code+=r"""
local function independentCopy(value)
 if type(value)~='table' then return value end
 local result={};for key,item in pairs(value) do result[key]=independentCopy(item) end;return result
end
local function verify(data,seed,stage)
 for id in pairs(seed.availableQuests) do
  local wanted=seed.quests[id];local v=data.quests[id]
  if wanted then
   assert(v and v.progress==wanted.progress and v.claimed==wanted.claimed,'Writer altered quest '..id..' at '..stage)
  else assert(v==nil,'Writer invented quest progress '..id..' at '..stage) end
  assert(data.availableQuests[id]==true,'Writer lost discovery '..id..' at '..stage)
 end
 assert(data.coins==seed.coins and data.level==seed.level and data.xp==seed.xp,'Writer changed unrelated economy')
 assert(data.megaphoneOwned==seed.megaphoneOwned,'Writer lost earned Megaphone at '..stage)
 assert(type(data.gearOwned)=="table" and data.gearOwned.MosaicMic==seed.gearOwned.MosaicMic,
  'Writer lost earned Mosaic Studio Mic at '..stage)
 assert(data.gearEquipped==seed.gearEquipped,'Writer changed equipped gear at '..stage)
 assert(data.schemaVersion==6 and data.legacyProgress and data.legacyProgress.level==215,'Writer changed migration state at '..stage)
 for key,value in pairs(seed.records) do
  assert(data.records and data.records[key]==value,'Writer lost personal record '..key..' at '..stage)
 end
 local book=data.bossMastery
 assert(book and book.medals.typhon and book.weekly.typhon and book.week==42 and book.crowns==7,'Writer lost mastery at '..stage)
 local marks=data.journey
 assert(marks and marks.entry and marks.route=='Voice' and marks.success and marks.hall,'Writer lost journey at '..stage)
end
for _,kind in ipairs({'partial','completed-unclaimed','claimed','discovered-only'}) do
 local seed=P.Default();seed.coins=577;seed.level=20;seed.xp=7
 seed.legacyProgress={level=215,xp=8,sound='TinyAah'}
 seed.bossMastery={medals={typhon=true},weekly={typhon=true},week=42,crowns=7}
 seed.journey={entry=true,route='Voice',success=true,hall=true}
 seed.records={casts=13,connects=8,damage=92.25,best=13.75,dodges=7,bossWins=4,trainerWins=3,pvpWins=2,assists=1,
  duels=5,duelWins=3,duelDraws=1,dashStandard=18430,dashBoosted=10985,precision=1,chain=3,tempo=2}
 assert(Config.Gear.Act(seed,"Megaphone","buy"))
 assert(Config.Gear.Act(seed,"MosaicMic","buy"))
 assert(seed.coins==177 and seed.megaphoneOwned and seed.gearOwned.MosaicMic and seed.gearEquipped=="MosaicMic")
 for _,q in ipairs(Config.Quests) do
  if kind~='discovered-only' then
   seed.quests[q.id]={progress=kind=='partial' and math.max(0,q.goal-1) or q.goal,claimed=kind=='claimed'}
  end
  seed.availableQuests[q.id]=true
 end
 local expected=independentCopy(seed)
 durable=seed;now+=10;clock+=10
 local loaded,allowed=probe.Load(7);assert(allowed,'Writer acquisition failed')
 verify(loaded,expected,'writer load');verify(durable,expected,'writer acquisition storage')
 assert(probe.Save(7,loaded,true),'Writer release failed');verify(durable,expected,'writer release')
 now+=10;clock+=10
 local current=loadProfiles();local reloaded,writable=current.Load(7);assert(writable,'Candidate rejoin failed')
 verify(reloaded,expected,'candidate reload');assert(current.Save(7,reloaded,true),'Candidate release failed');verify(durable,expected,'candidate release')
end
print('PASS current quest states and earned gear through writer acquisition/release and candidate reload; mocked noncatalog configuration')
"""
    path=None
    try:
        with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=ROOT/'tests',encoding='utf-8',delete=False) as f:
            path=Path(f.name);f.write(code)
        result=subprocess.run(['luau',str(path)],cwd=ROOT,text=True,capture_output=True,encoding='utf-8',timeout=timeout)
        return result.returncode==0,result.stdout+result.stderr
    finally:
        if path is not None:path.unlink(missing_ok=True)

def probe_writer(config_source, profiles_source, lease_source, *, timeout=10, gear_source=None):
    """Fail closed on unsupported source, setup/runtime failure or bounded process timeout."""
    try:
        if not 0<timeout<=10:return False,'Invalid probe timeout'
        return _probe_writer(config_source,profiles_source,lease_source,timeout,gear_source)
    except subprocess.TimeoutExpired:
        return False,f'Writer probe timeout after {timeout} seconds'
    except Exception as error:
        return False,f'Writer probe setup/runtime failure: {type(error).__name__}: {error}'


def main():
    parser=argparse.ArgumentParser();parser.add_argument('--negative-controls',action='store_true');args=parser.parse_args()
    result=fixture.run(build());print(result.stdout+result.stderr,end='');assert result.returncode==0
    current_config=(ROOT/'src/ReplicatedStorage/Shared/Config.luau').read_text()
    current_profiles=(ROOT/'src/ServerScriptService/Profiles.luau').read_text()
    current_lease=(ROOT/'src/ReplicatedStorage/Shared/ProfileLease.luau').read_text()
    current_gear=(ROOT/'src/ReplicatedStorage/Shared/GearCatalog.luau').read_text()
    ok,output=probe_writer(current_config,current_profiles,current_lease,gear_source=current_gear);assert ok,output
    print('PASS current writer lifecycle probe (all current IDs, four explicit states)')
    old_config=(PIN/'QuestCatalog.luau').read_text()+'local questGivers={}'
    ok,output=probe_writer(old_config,(PIN/'Profiles.luau').read_text(),(PIN/'ProfileLease.luau').read_text())
    assert not ok and 'Writer altered quest' in output and 'at writer load' in output,output
    print('PASS historical writer lifecycle probe rejects claim/progress loss')
    review_builder=(ROOT/'tests/build_sustained_review.py').read_text()
    hall_catalog='\n'.join(line for line in review_builder.splitlines()
                           if line.startswith(('Config.ProfileQuestCatalog=', 'Config.Quests=')))
    quest_lookup, = (line for line in current_config.splitlines() if line.startswith('function Config.GetQuest('))
    hall_checks=r"""
assert(#probeConfig.Quests==0 and probeConfig.GetQuest("garden")==nil,"Hall offered a City quest")
local seed=P.Default();seed.coins=177;seed.level=20;seed.xp=7
seed.bossMastery={medals={golem=true},weekly={golem=true},week=47,crowns=4}
seed.journey={entry=true,route='Hold',boss=true}
seed.records={dashBoosted=10530,duels=3,duelWins=1,duelDraws=1,damage=67.25,best=8.75}
local partial,completed,claimed,sprint="garden","beach","arena_assist","sprint"
local states={partial,completed,claimed,sprint}
for _,id in ipairs(states) do seed.availableQuests[id]=true end
local goal=Config.GetQuest(completed).goal
seed.quests[partial]={progress=1,claimed=false}
seed.quests[completed]={progress=goal,claimed=false}
seed.quests[claimed]={progress=1,claimed=true}
local function verify(profile)
 for _,id in ipairs(states) do
  assert(profile.availableQuests[id]==true,"Hall lost City quest discovery: "..id)
 end
 local quests=profile.quests
 assert(quests[partial] and quests[partial].progress==1 and not quests[partial].claimed,"Hall changed partial City progress")
 assert(quests[completed] and quests[completed].progress==goal and not quests[completed].claimed,"Hall changed an unclaimed City reward")
 assert(quests[claimed] and quests[claimed].progress==1 and quests[claimed].claimed,"Hall changed a claimed City reward")
 assert(quests[sprint]==nil,"Hall started a discovery-only City quest")
 assert(profile.coins==177 and profile.level==20 and profile.xp==7,"Hall changed unrelated economy")
 assert(profile.schemaVersion==6 and not profile.legacyProgress,"Hall changed archive or schema")
 assert(profile.records.dashBoosted==10530 and profile.records.duelWins==1 and profile.records.duelDraws==1
  and profile.records.damage==67.25 and profile.records.best==8.75,"Hall lost personal records")
 assert(profile.bossMastery.medals.golem and profile.bossMastery.weekly.golem and profile.bossMastery.crowns==4,"Hall lost mastery")
 assert(profile.journey.route=="Hold" and profile.journey.boss,"Hall lost journey")
end
durable=seed;now+=10;clock+=10
local hall,allowed=probe.Load(7);assert(allowed,"Hall simulation did not acquire its fake lease")
verify(hall);verify(durable)
assert(probe.Save(7,hall,true),"Hall simulation did not release its fake lease");verify(durable)
local reloaded,writable=loadProfiles().Load(7);assert(writable,"City simulation did not reacquire its fake lease")
verify(reloaded);verify(durable)
print("PASS Hall round trip preserves four City quest states and economy while the active Hall quest catalog stays empty")
"""
    def hall_probe(catalog):
        return fixture.run(writer_probe_source(current_profiles,current_lease,catalog+'\n'+quest_lookup)+hall_checks)
    result=hall_probe(hall_catalog);print(result.stdout+result.stderr,end='');assert result.returncode==0
    if args.negative_controls:
        removed=hall_probe('Config.Quests={}')
        assert removed.returncode and 'Hall lost City quest discovery' in removed.stderr,removed.stdout+removed.stderr
        print('PASS negative control: missing Hall profile catalog erased City quest state')
        availability='for _,q in ipairs(questCatalog) do if raw.availableQuests[q.id]==true then data.availableQuests[q.id]=true end end'
        assert current_profiles.count(availability)==1
        changed=current_profiles.replace(availability,'-- intentionally omit discovered-only preservation')
        ok,output=probe_writer(current_config,changed,current_lease)
        assert not ok and 'Writer lost discovery' in output,output
        print('PASS negative control: discovered_only_loss')
        progress='progress=wholeNumber(old.progress,0,0,q.goal)'
        assert current_profiles.count(progress)==1
        changed=current_profiles.replace(progress,'progress=(old.claimed~=true and old.progress==q.goal) and 0 or wholeNumber(old.progress,0,0,q.goal)')
        ok,output=probe_writer(current_config,changed,current_lease)
        assert not ok and 'Writer altered quest' in output,output
        print('PASS negative control: completed_unclaimed_loss')
        destructive=current_profiles.replace('function Profiles.Sanitize(raw)', 'function Profiles.Sanitize(raw) if type(raw)=="table" and type(raw.quests)=="table" then for _,v in pairs(raw.quests) do if type(v)=="table" then v.progress=0;v.claimed=false end end end')
        assert destructive!=current_profiles
        ok,output=probe_writer(current_config,destructive,current_lease)
        assert not ok and 'Writer altered quest' in output,output
        print('PASS negative control: in_place_raw_mutation')
        hanging=current_profiles.replace('function Profiles.Load(userId, fromOtherPlace)','function Profiles.Load(userId, fromOtherPlace) while true do end')
        assert hanging!=current_profiles
        ok,output=probe_writer(current_config,hanging,current_lease,timeout=.2)
        assert not ok and 'timeout' in output,output
        print('PASS negative control: hung_writer_timeout')
        ok,output=probe_writer('local questGivers={} Config.Quests={}',current_profiles,current_lease)
        assert not ok and 'setup/runtime failure' in output,output
        print('PASS negative control: reversed_catalog_setup')
        for name,old,new in [('probe_claim_loss','claimed=old.claimed==true','claimed=false'),('probe_partial_loss','wholeNumber(old.progress,0,0,q.goal)','0')]:
            changed=current_profiles.replace(old,new);assert changed!=current_profiles
            ok,output=probe_writer(current_config,changed,current_lease)
            assert not ok and 'Writer altered quest' in output,output
            print('PASS negative control:',name)
        for old,new,reason in (
            ('copyRecords(data.records,raw.records)','data.records={}','Writer lost personal record'),
            ('data.bossMastery=book','data.bossMastery=nil','Writer lost mastery'),
            ('data.journey=marks','data.journey=nil','Writer lost journey'),
            ('data.megaphoneOwned=raw.megaphoneOwned==true','data.megaphoneOwned=false','Writer lost earned Megaphone'),
            ('Config.Gear.Sanitize(data,raw)','data.gearOwned={};data.gearEquipped=raw.gearEquipped','Writer lost earned Mosaic Studio Mic'),
            ('Config.Gear.Sanitize(data,raw)','Config.Gear.Sanitize(data,raw);data.gearEquipped=nil','Writer changed equipped gear'),
        ):
            assert current_profiles.count(old)==1
            ok,output=probe_writer(current_config,current_profiles.replace(old,new),current_lease)
            assert not ok and reason in output,output
            print('PASS negative control:',reason)
        gear_mutant=current_gear.replace('data.gearOwned[item.id]=true','data.gearOwned[item.id]=item.id~="MosaicMic"')
        assert gear_mutant!=current_gear
        ok,output=probe_writer(current_config,current_profiles,current_lease,gear_source=gear_mutant)
        assert not ok and 'Writer lost earned Mosaic Studio Mic' in output,output
        print('PASS negative control: declared writer gear catalog dropped an owned item')
        ok,output=probe_writer('unsupported',current_profiles,current_lease)
        assert not ok and 'Unsupported' in output
        print('PASS negative control: unsupported_catalog')
        for mutation,message in [('candidate_drops_claims','Current-current lost claim'),('claim_replay','Current-current replayed claim'),('old_knows_new','Historical acquisition did not erase additive claim')]:
            result=fixture.run(build(mutation));output=result.stdout+result.stderr
            assert result.returncode and message in output,output
            print('PASS negative control:',mutation)
if __name__=='__main__':main()
