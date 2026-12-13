# Building the place

Run `python3 tools/check.py` from the repository root. The [checker](../tools/check.py) downloads temporary copies of pinned tools and Roblox type definitions, verifies their SHA-256 digests and writes `dist/Ante-Motum.rbxl`. No editor or account is required.

To run offline, point `LUAU_BIN_DIR` at the folder containing Luau, luau-compile and luau-analyze. Set `ROJO`, `LUNE`, `LUAU_LSP` and `ROBLOX_TYPES` to the individual executables and the Roblox declaration file. These overrides trust your local files.

## What the check covers

1. Compile all scripts and tests. Run luau-analyze on the shared modules, test helpers and simulation suites. Generate a Rojo sourcemap and run luau-lsp against the full game, including both entry points. Flight, Handling, Lens, Meter, Timecard and Trace currently use strict mode.
2. Run every simulation suite. The [body tests](../tests/body.luau) compare the sight, collision and replay at several frame rates. The [return tests](../tests/returning.luau) cover gaps in the collection, daily routes, loans, live conversations and the final train.
3. Build an XML place and match each script to source by name, class and content. Build the binary place. Run the [Lune harness](../tests/client/smoke.luau) against that file. The client tests cover controls, layouts, animation, replay, rendering budgets and save recovery. The harness substitutes engine services. [Real device checks](playtest.md) are separate.

The [comfort checks](../tests/client/comfort.luau) exercise the mix, overlapping cues and camera at different frame rates. The [session preferences](../src/client/Comfort.luau) own one [SoundGroup](https://create.roblox.com/docs/reference/engine/classes/SoundGroup) for the entire client. [Audio](../src/client/Audio.luau) attenuates closely spaced layers when their notes start. A paused frame leaves pending notes untouched. The harness checks routing, timings and gains. It cannot reproduce speaker response or Roblox’s final mix.

The checker reads the Vorbis headers and last page of each of the [nine audio files](audio.md#connect-an-experience). It checks channel count, sample rate, final sample and end marker. The [music tests](../tests/client/music.luau) exercise the conductor with and without all layers loaded, the effects reel and the local stereo output. The [dialogue tests](../tests/dialogue.luau) match captions with recordings. The [speech tests](../tests/client/speech.luau) use a stand-in for a loaded Roblox sound to check interruptions, mouth movement, late loading, silence and narration.

[RoomClock](../src/client/RoomClock.luau) uses the same seconds and clock-out sweep as the physical office clock. [Shoulder](../src/client/Shoulder.luau) offsets both wrists at rest and suppresses the offset when aiming or using Steady. Release starts from the last displayed pose at every refresh rate. [Sparks](../src/client/Sparks.luau) retains at most twelve recent contact positions in room time. The client reduces secondary flashes and particles near the same line of sight while preserving each figure's full fracture pose. A replay seek rebuilds this history in event order.

### Starting a room

[Controls](../src/client/Controls.luau) remembers held buttons when a fresh attempt begins. A release and another press can arrive between frames. The release clears that button immediately. Walking through an ordinary floor exit keeps continuous movement. The [input tests](../tests/client/handoff.luau) hold a confirmation through a loss, move a resting thumb after Retry and cross from the counter into Payroll.

[Threats](../src/client/Threats.luau) checks the actual field of view before choosing a visible shot for the brackets. The arrow can point toward another threat outside the screen. The first-shift lesson uses the earliest projected contact. [The opening test](../tests/client/threats.luau) misses the first figure, turns on a stopped clock and earns a counter by dodging.

[Paper](../src/shared/Paper.luau) stores four paths per stack and at most one additional lift per page. Replay and Retake share those immutable values. [Looseleaf](../src/client/Looseleaf.luau) samples both sides of each fold in room time. [Reflections](../src/client/Reflections.luau) reuses four thin layers for the nearest flight and checks both paths to the reflecting surface. Steady and the reduced rendering budget disable this lighting.

### Replay timing

[Replay](../src/shared/Replay.luau) finds the first opening in a break using room time. A bounded search on the recording keeps a long freeze from pushing the camera beyond the shot. Silent seeks reconstruct the visible events at the destination, including contacts on the oldest retained frame. Orbiting reuses the paused frame. Turning changes the light on exposed glass without advancing the pieces.

[Still](../src/shared/Still.luau) keeps the player’s angle and fractional input separate from the recording. On the short clock-out highlight it adds a smoothstep to elapsed display time around contact. Inverting that increasing function gives the next tape position even when one render step crosses the whole transition. The full tape and the live room keep their original clocks.

[Timing tests](../tests/still.luau) cover the ramp, ring wrap and reverse seeks. [The packed client test](../tests/client/still.luau) clears Records before exercising all three input paths and checking the camera, fragments, sound and saved rewards.

### Longer runs

Use a local Luau executable for these optional runs. The pilot feeds inputs into the same director as the client and continues across chapter boundaries.

```sh
luau tests/shift.luau -a endurance
luau tests/shift.luau -a paired
luau tests/shift.luau -a duet
luau tests/shift.luau -a gates
```

## Where things live

| Area | Start here |
| --- | --- |
| Input and flow of time | [Controls](../src/client/Controls.luau), [Director](../src/shared/Director.luau) |
| Sight, hits and scoring | [Trace](../src/shared/Trace.luau), [Flight](../src/shared/Flight.luau), [Combat](../src/shared/Combat.luau) |
| The red figure | [Sentinel](../src/client/Sentinel.luau), [Gait](../src/client/Gait.luau), [Carapace](../src/client/Carapace.luau), [Fragments](../src/client/Fragments.luau) |
| Office, routes and records | [Environment](environment.md), [Night Shift](../src/shared/NightShift.luau), [Timecard](../src/shared/Timecard.luau) |
| Collection and persistence | [Vault](../src/shared/Vault.luau), [server session](../src/server/Session.server.luau) |

The client owns a solo encounter. Its collection is personal and cannot be traded. The server validates and merges updates for the sending player. Studio and unpublished sessions keep changes in memory. After a failed cloud read, one worker waits 2, 6, 15 and then 45 seconds between attempts, repeating the last delay. The server withholds writes until it has a valid base record. Malformed or incompatible saves stay protected.

### Last Bus

[DeparturesClient](../src/client/DeparturesClient.luau) observes new clock-out receipts. A hosted client sends one clerk number at a time. [Departures](../src/server/Departures.server.luau) accepts at most one report per player per second and replicates the eight occupied seats as the `Seats` attribute on `AnteMotumDepartures`. The roster lasts for one server. Local sessions use just their own receipts.

The server checks the type and range of the clerk number. A client can still claim a seat it hasn't earned. Keep this display cosmetic. No reward, progression check or save reads the shared roster. Each player sees [the departure](../src/client/LastBus.luau) once on their own visit clock, even across menu visits. The [replication tests](../tests/client/departures.luau) use simulated clients and a delayed remote. The [vehicle tests](../tests/client/lastBus.luau) check motion, pauses, reentry and the part budget.

## Rebuilding the art

Use the checked-in mesh tables for ordinary builds. Only regenerate them when working on the [credited source assets](credits.md). The Blender scripts verify the original GLBs before conversion. Keep the inputs outside the repository. The game reuses 16 Sentinel pieces and three room ornaments, totaling 5,314 triangles across the templates. A parts fallback covers devices where mesh creation fails.

```sh
# Regenerate src/client/SentinelData.luau
blender -b --factory-startup --python-exit-code 1 -P tools/sentinel.py -- "/path/to/Meshy_AI_Crimson_Sentinel_20261212_texture.glb"

# Regenerate src/client/OrnamentData.luau (folder containing hourglass.glb, swift.glb, scarab.glb)
blender -b --factory-startup --python-exit-code 1 -P tools/ornaments.py -- "/path/to/Ante-Motum-Meshy"
```

| Source Asset | Pinned SHA-256 Digest Enforced by Build Script |
| --- | --- |
| `Meshy_AI_Crimson_Sentinel_20261212_texture.glb` | `6de6f24d57458aa4c628768bfcbc2acce2f42a8dfb718bbb080b7bb95ba1832c` |
| `hourglass.glb` | `699c69bde4aebbf383350d3da03339e85bfa3ec2034289ea1417ad300af84f00` |
| `swift.glb` | `3c9a3e5bfaf2fcbd0a83cdc942a157076081effe5e0e1a123295da868bd5d588` |
| `scarab.glb` | `56ca135eb15095fefcde52ee0d62b428b9974ff23a17059e11ec3b99b0b2a005` |

[Back to Ante Motum](../README.md)
