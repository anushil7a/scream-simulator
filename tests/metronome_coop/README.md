# Metronome co-op Studio fixture

From the repository root, run `python tests/metronome_coop/build.py`. This packages committed production and staging sources with two disposable test scripts. Open `build/metronome-coop-qa/MetronomeCoopFixture.rbxl` locally without publishing it.

In Studio's Edit command bar, run these commands to start the guarded two-client test and print its JSON result.

```lua
local result = game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "MetronomeCoopQA")
print(result)
```

Both clients use the real Chronos shard prompt and normal sustained beam actions with scripted aim, focus, and microphone power. The test uses temporary level-30 profiles. It observes authoritative damage and reward calls, then compares each player's credited XP and coins with the received reward and survey message. It checks one victory and does not exercise repeat rewards, human input, microphone transport, notification rendering, or live saves.

Run `python tests/metronome_coop/check_result.py path/to/native-result.json` to verify a saved result offline. With no path, it checks `tests/evidence/metronome-coop-2026-12-01.json`. The archived run records one matching packet per player during the observation window.
