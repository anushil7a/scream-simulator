"""Validate the portable originals and execute their Luau resolver offline."""
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
import wave

repo = Path(__file__).resolve().parents[1]
folder = repo / "assets/audio/sound-bank"
entries = json.loads((folder / "Effects.json").read_text(encoding="utf-8"))
names = {"choose", "back", "gear", "daily", "dodge", "board", "board_off", "sprint", "jump", "landing",
         "metronome", "aurelia", "golem", "typhon", "ignis", "leviathan", "conductor"}
names.update(f"beam{tier:03d}" for tier in (1, *range(10,101,10)))
assert {name + ".wav" for name in names} == set(entries)
assert set(entries) == {f.name for f in (folder / "Sounds").glob("*.wav")}
assert len({v["sha256"] for v in entries.values()}) == 28
for name, entry in entries.items():
    path = folder / "Sounds" / name
    assert hashlib.sha256(path.read_bytes()).hexdigest() == entry["sha256"], name
    with wave.open(str(path), "rb") as source:
        assert (source.getframerate(), source.getnchannels(), source.getsampwidth()) == (48000, 1, 2), name
        assert abs(source.getnframes() / 48 - entry["ms"]) < .02, name

code = """
local bank = require("../src/ReplicatedStorage/Shared/SoundBank")
local seen = {}
for _,key in {%s} do
    local uri = bank.asset(key)
    assert(uri and uri:match("^rbxassetid://[1-9]%%d*$"),key)
    assert(not seen[uri], "Duplicate audio URI for " .. key)
    seen[uri] = true
end
assert(bank.asset("unknown") == nil and bank.asset("beam000") == nil)
assert(table.isfrozen(bank))
""" % ",".join(json.dumps(n) for n in sorted(names))
with tempfile.NamedTemporaryFile(mode="w", suffix=".luau", dir=repo / "tests", delete=False) as tmp:
    tmp.write(code)
try:
    subprocess.run(["luau", tmp.name], check=True)
finally:
    Path(tmp.name).unlink()
print("PASS original 28 mono WAVs and 28 distinct Luau audio mappings. No network or playback.")
