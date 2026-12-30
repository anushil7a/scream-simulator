"""Exercise the live mixer with mocked playback and inspect cut offsets in the source PCM."""
import ast
from pathlib import Path
import struct
import subprocess
import tempfile
import wave

root = Path(__file__).resolve().parents[1]
tests = root / "tests"
adapter = (root / "src/StarterPlayer/StarterPlayerScripts/GameplayAudio.luau").read_text()
fixture = ast.parse((tests / "gameplay_audio.py").read_text())
setup = next(ast.literal_eval(node.value) for node in fixture.body
             if isinstance(node, ast.Assign) and any(getattr(t, "id", "") == "setup" for t in node.targets))

cases = r'''
end)()
settings.Asset=function(kind) return settings.Fallbacks[kind].Asset end
for source,key in settings.BankKeys do bank[key]="rbxassetid://"..tostring(#source*1000+string.byte(source)) end
local mixer=Audio.new()
loadJobs()
local clock=1
for _,spec in {{"Hit","BoardMount",true},{"LevelUp","DailyClaim"},{"EvadeConfirm","Sprint"},
 {"TrainingWarning","GearReceipt"},{"Hurt","BoardStow",true}} do
 local kind,source,vary=table.unpack(spec)
 local key=settings.BankKeys[source]
 local duration=settings.Cues[kind].Lifetime
 local first
 for i=1,2 do
  local count=#nodes
  assert(mixer:Play(kind,clock),kind)
  local h=mixer.entries[1].handle
  local s=h.sound
  assert(h.cached and not h.accent and not h.unlock and #nodes==count,kind.." added a voice")
  assert(s.Name=="Gameplay"..source and s.SoundId==bank[key] and h.shape.Source==source,kind)
  assert(s.Volume>0 and not s.Looped,kind)
  local pitch,plays=s.PlaybackSpeed,s.plays
  if first then assert((pitch~=first)==(vary==true),kind.." variation")
  else first=pitch;print("CUT",key,s.TimePosition) end
  mixer:Step(clock+duration*.6,duration*.6)
  local middle=s.Volume
  assert(middle>0 and (s.PlaybackSpeed>pitch)==(kind=="LevelUp" or kind=="EvadeConfirm"),kind.." contour")
  mixer:Step(clock+duration-.005,duration*.4-.005)
  assert(s.Volume<middle and s.plays==plays,kind.." retriggered or hard stop")
  mixer:Step(clock+duration+.01,.015)
  assert(not s.playing and not h.cached.busy and s.destroys==0,kind.." lease")
  clock+=2
 end
 -- The donor has its original attack again. A simultaneous action must
 -- use its own fallback without seeking or stealing the occupied voice.
 assert(mixer:Play(source,clock))
 local donor=mixer.entries[1].handle.sound
 local plays=donor.plays
 assert(mixer:Play(kind,clock+.01))
 assert(mixer.entries[2].handle.sound.SoundId==settings.Fallbacks[kind].Asset,kind.." busy fallback")
 assert(donor.PlaybackSpeed==1 and donor.TimePosition==0 and donor.plays==plays and donor.playing,kind)
 mixer:Clear()
 clock+=2
end
mixer:Destroy()
'''
with tempfile.NamedTemporaryFile("w", dir=tests, suffix=".luau", delete=False, encoding="utf-8") as tmp:
    path = Path(tmp.name)
    tmp.write(setup + adapter + cases)
try:
    output = subprocess.check_output(["luau", str(path)], cwd=root, text=True)
finally:
    path.unlink()

samples = set()
for line in output.splitlines():
    if not line.startswith("CUT"):
        continue
    _, key, offset = line.split()
    with wave.open(str(root / "assets/audio/sound-bank/Sounds" / (key + ".wav"))) as sound:
        assert sound.getparams()[:3] == (1, 2, 48000)
        sound.setpos(round(float(offset) * sound.getframerate()))
        start = struct.unpack("<h", sound.readframes(1))[0]
        assert abs(start) <= 64, f"{key} starts off a quiet crossing ({start})"
    samples.add(key)
assert samples == {"board", "daily", "sprint", "gear", "board_off"}
print("PASS five offline bank cuts, source PCM onsets, contours, lease cleanup and busy fallbacks")
