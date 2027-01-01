"""Assemble actual source for disposable-place MCP checks when script insertion is unavailable.
Only dependency resolution changes. This does not verify normal Script loading or live voice.
Run the server/client outputs once per fresh Studio play session; Stop cleans connections.
"""
from pathlib import Path
import re
ROOT=Path(__file__).resolve().parents[1]
shared=ROOT/'src/ReplicatedStorage/Shared'
server=ROOT/'src/ServerScriptService'
client=ROOT/'src/StarterPlayer/StarterPlayerScripts'

# Resolve only repository-owned, literal module paths. Unknown forms fail closed.
MODULES={}
for directory in (shared,server,client):
    for path in directory.glob('*.luau'):
        if path.name.endswith(('.server.luau','.client.luau')):
            continue
        if path.stem in MODULES:
            raise RuntimeError(f"Ambiguous harness module: {path.stem}")
        MODULES[path.stem]=path
REQUIRE=re.compile(r'require\((?:script\.Parent|RS|ReplicatedStorage|game\.ReplicatedStorage|game:GetService\("ReplicatedStorage"\))(?:(?:\.[A-Za-z0-9_]+)|(?::WaitForChild\("[A-Za-z0-9_]+"\)))+\)')

def inline(path):
    def replace(match):
        names=re.findall(r'\.([A-Za-z0-9_]+)|:WaitForChild\("([A-Za-z0-9_]+)"\)',match[0])
        name=next(value for value in names[-1] if value)
        if name not in MODULES:
            raise RuntimeError(f"Unknown dependency {name} in {path}")
        return 'modules.'+name
    text=path.read_text()
    if path.resolve()==(client/'GameplayAudio.luau').resolve():
        binding='local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")'
        if text.count(binding)!=1:
            raise RuntimeError('Unrecognized GameplayAudio Shared binding')
        text=text.replace(binding,'',1)
        for name in ('GameplayAudioConfig','SoundBank'):
            source=f'require(Shared:WaitForChild("{name}"))'
            if text.count(source)!=1 or MODULES[name].parent!=shared:
                raise RuntimeError('Unrecognized gameplay audio dependency')
            text=text.replace(source,'modules.'+name,1)
    if path.resolve()==(client/'BeamAccents.luau').resolve():
        binding=(' local shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")\n'
                 ' local module=shared:WaitForChild("SoundBank",5)\n'
                 ' if module then bank=require(module) end')
        if text.count(binding)!=1 or MODULES['SoundBank'].parent!=shared:
            raise RuntimeError('Unrecognized BeamAccents bank binding')
        text=text.replace(binding,' bank=modules.SoundBank',1)
    if 'require(travelModule)' in text and path.resolve() == (server/'Bootstrap.server.luau').resolve():
        # The standalone harness has no paired-place modules or travel settings.
        binding = (' local travelModule=script.Parent:FindFirstChild("TravelGate")\n'
                   ' if travelModule then\n  local travel=require(travelModule)')
        if text.count(binding) != 1 or "TravelGate" in MODULES:
            raise RuntimeError("Review the standalone harness travel binding")
        text = text.replace(binding, " local travel=nil\n if travel then", 1)
    if 'require(source)' in text and path.resolve() == (server/'Journey.luau').resolve():
        # No routing information or event submissions in the stand-alone harness.
        binding = ('    local source = script.Parent:FindFirstChild("TravelSettings")\n'
                   '    if not source then return end\n    local pair = require(source)')
        if text.count(binding) != 1 or "TravelSettings" in MODULES:
            raise RuntimeError("Review the standalone journey binding")
        text = text.replace(binding, "    local pair = nil\n    if not pair then return end", 1)
    # Accept the audited startup alias chain and bind it to bundled modules.
    if path.resolve()==(client/'Residents.client.luau').resolve() and 'require(configModule)' in text:
        binding='\n'.join([
            'local shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")',
            'if destroyed then return end',
            'local configModule=shared:WaitForChild("Config")',
            'if destroyed then return end',
            'local Config=require(configModule)',
            'if destroyed then return end',
            'if Config.ResonanceLayout then return end',
            'local trainingModule=shared:WaitForChild("TrainingRules")',
            'if destroyed then return end',
            'local TrainingRules=require(trainingModule)',
            'if destroyed then return end',
            'local beamStyle=shared and shared.FindFirstChild and shared:FindFirstChild("BeamStyle")',
        ])
        if text.count(binding)!=1 or not {'Config','TrainingRules','BeamStyle'}.issubset(MODULES):
            raise RuntimeError(f"Unsupported Residents dependency binding in {path}")
        text=text.replace(binding,
                          'local Config=modules.Config\nif destroyed then return end\n'
                          'if Config.ResonanceLayout then return end\n'
                          'local TrainingRules=modules.TrainingRules\nif destroyed then return end\n'
                          'local beamStyle=modules.BeamStyle',1)
        text=text.replace('local style=require(beamStyle)','local style=beamStyle',1)
    if path.resolve()==(client/'BossVisuals.client.luau').resolve():
        binding='\n'.join([
            'local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")',
            'if stopped then return end',
            'local configModule=Shared:WaitForChild("Config")',
            'if stopped then return end',
            'local Config=require(configModule)',
        ])
        if text.count(binding)!=1:
            raise RuntimeError(f"Unsupported BossVisuals dependency binding in {path}")
        text=text.replace(binding,'local Config=modules.Config',1)
        for name in ('BossCatalog','BossPose'):
            text=text.replace(f'require(Shared:WaitForChild("{name}"))',f'modules.{name}',1)
    if path.resolve()==(client/'RunAnimation.client.luau').resolve() and 'require(configModule)' in text:
        binding='\n'.join([
            'local replicated=game:GetService("ReplicatedStorage")',
            'local shared=replicated:WaitForChild("Shared");if destroyed then return end',
            'local configModule=shared:WaitForChild("Config");if destroyed then return end',
            'local Config=require(configModule);if destroyed then return end',
        ])
        if text.count(binding)!=1 or 'Config' not in MODULES:
            raise RuntimeError(f"Unsupported RunAnimation Config binding in {path}")
        text=text.replace(binding,'local Config=modules.Config\nif destroyed then return end',1)
    if path.resolve()==(client/'Client.client.luau').resolve():
        # Exact audited startup loader only; standalone bundles own these modules.
        binding='\n'.join([
            'local function loadClientDependency(parent,name,direct)',
            ' if not clientCheckpoint() then return end',
            ' local dependency',
            ' if direct then dependency=parent[name] else dependency=parent:WaitForChild(name) end',
            ' if not clientCheckpoint() then return end',
            ' local value=require(dependency)',
            ' if not clientCheckpoint() then return end',
            ' return value',
            'end',
        ])
        if text.count(binding)!=1:
            raise RuntimeError('Unsupported Client startup dependency loader')
        text=text.replace(binding,'',1)
        def client_dependency(match):
            name=match.group(2)
            expected=client if match.group(1)=='script.Parent' else shared
            if bool(match.group(3)) != (name in ('AttackAudioConfig','GameplayAudioConfig')):
                raise RuntimeError('Changed Client direct dependency semantics '+name)
            if name not in MODULES or MODULES[name].parent!=expected:
                raise RuntimeError('Unknown/mis-scoped Client dependency '+name)
            return 'modules.'+name
        text=re.sub(r'loadClientDependency\((script\.Parent|RS\.Shared|shared),"([A-Za-z0-9_]+)"(,true)?\)',client_dependency,text)
        if 'loadClientDependency' in text:
            raise RuntimeError('Unsupported Client dependency call')
        shared_binding='local shared=RS:WaitForChild("Shared");if not clientCheckpoint() then return end'
        if text.count(shared_binding)!=1:
            raise RuntimeError('Unsupported Client Shared startup binding')
        text=text.replace(shared_binding,'if not clientCheckpoint() then return end',1)
    text=REQUIRE.sub(replace,text)
    if re.search(r'\brequire\s*\(',text):
        raise RuntimeError(f"Unsupported require expression in {path}")
    return text

def bundle(paths,entry):
    chunks=['assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0,"Disposable local Studio place required")','local modules={}']
    visited=set();visiting=set()
    def dependencies(text):
        for name in dict.fromkeys(re.findall(r'\bmodules\.([A-Za-z0-9_]+)',text)):
            visit(MODULES[name])
    def visit(path):
        if path in visited: return
        if path in visiting: raise RuntimeError(f"Circular harness dependency: {path}")
        visiting.add(path)
        text=inline(path);dependencies(text)
        chunks.append('modules.'+path.stem+'=(function()\n'+text+'\nend)()')
        visiting.remove(path);visited.add(path)
    for path in paths: visit(path)
    text=inline(entry);dependencies(text);chunks.append(text)
    return '\n'.join(chunks)

out=ROOT/'build';out.mkdir(exist_ok=True)
common=[shared/'VoiceCombat.luau',shared/'Progression.luau',shared/'Config.luau']
server_order=common+[shared/'ProfileLease.luau',shared/'DestructionRules.luau',shared/'QuestLifecycle.luau']+[server/(n+'.luau') for n in ['City','World','CombatRules','Profiles','DeveloperAccess','Entitlements','Equipment','SoccerChallenge','Destruction']]
(out/'StudioServerHarness.luau').write_text(bundle(server_order,server/'Bootstrap.server.luau'))
(out/'StudioClientHarness.luau').write_text(bundle(common+[shared/'MicPower.luau',client/'Microphone.luau',client/'ScreamEffects.luau'],client/'Client.client.luau'))
(out/'StudioAnimationsHarness.luau').write_text(
    bundle(common+[shared/'TrainingRules.luau',shared/'BeamStyle.luau'],client/'RunAnimation.client.luau')+'\n'+inline(client/'Residents.client.luau'))
(out/'StudioBossVisualHarness.luau').write_text(bundle([],client/'BossVisuals.client.luau'))
print('Assembled server, client, boss visual and animation harnesses from current source')

world_source=bundle(common+[server/'City.luau'],server/'World.luau')
head,tail=world_source.rsplit('return World',1)
(out/'StudioWorldHarness.luau').write_text(head+'return World.Build()'+tail)

# Isolated actual-service collection/cleanup audit with fake player records.
soccer_source=bundle(common+[server/'CombatRules.luau'],server/'SoccerChallenge.luau')
audit_source=(ROOT/'tests/StudioSoccerAudit.luau').read_text()
(out/'StudioSoccerHarness.luau').write_text('assert(game.PlaceId==0);local world=workspace:FindFirstChild("ScreamSimulatorWorld");local owned=not world;if not world then world=Instance.new("Model");world.Name="ScreamSimulatorWorld";world.Parent=workspace end\nlocal Soccer=(function()\n'+soccer_source+'\nend)()\nlocal audit=(function()\n'+audit_source+'\nend)()\nlocal result=audit(Soccer);if owned then world:Destroy() end;return result')
