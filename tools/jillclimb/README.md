# Reception freeze timing

The native Luau fixture starts with a stagger in Reception. It tries waiting, flowing and stepping right for four durations at 30, 60, 120 and 240 FPS. All 48 runs must agree across frame rates on simulated time in microseconds and the follow-up result.

A stationary room advances 50 ms in this sequence. At 200 ms of real time the follow-up is still too early. The next three sampled durations are long enough. The fixture runs from source without Roblox Studio, a client session or a packaged place.

## Dialogue desk

At the Returns window the eyes move independently from the head. The first voice sample at or above 6/15 cues attention. The listener responds after the sound, with a slightly longer delay for a copy. An overhead voice lifts both gazes. Each response is sampled from absolute cue time and releases before the next line. No new geometry or audio is needed.

After setup, `node tools/jillclimb/eyes.mjs` runs the Luau sampler against all recorded lines. An independent millisecond calculation in Jillclimb checks the speaker and listener channels on restored branches. It compares horizontal and vertical eye movement and nod angle at ten times per line, including the boundaries. The native test also checks every 20 ms.

Run `node tools/jillclimb/studio.mjs` to verify parity and build `dist/Ante-Motum-dialogue.html`. Its local copy of the voice bank, caption search, slow playback and silent scrubbing work without a server. The simplified diagrams interpolate native samples and exaggerate eye travel. Narration has no visible speaker. The desk is a timing aid. Check final character lighting and the appearance of the spectacle rims in Studio.

## Run the check

Use Node 24 from the repository root. Install the Luau 0.749 CLI version pinned in `tools/check.py`. Place `luau` on `PATH` or set `LUAU_BIN_DIR` to the absolute directory containing the executable.

```sh
node tools/jillclimb/engine.mjs --setup
node tools/jillclimb/replay.mjs
```

Setup verifies the JavaScript wrapper and Wasm from [OpenAI’s Jillclimb demo](https://jillclimb.openai.chatgpt.site/) by SHA-256. Replays use the verified cache offline. Set `JILLCLIMB_DIR` to use a directory containing the exact pinned pair. If either hash changes, stop and review both artifacts. Never commit the binaries or session snapshots.

## Try another decision

The input contains `elapsedMs`, `room` and `opening`. Return `wait`, `flow` or `step`. The baseline flows only for the shortest interval. The example keeps the room moving. Inspect the `selected` outcomes alongside all three alternatives.

Save one JavaScript function expression in a separate file such as `../trial.js`.

```js
x => x.elapsedMs < 1000 ? 'flow' : 'step'
```

Run `node tools/jillclimb/replay.mjs --candidate ../trial.js`. Keep the policy hash and plan hash with the tested Git revision. Changed decisions are reported as differences. A bad action, a mismatched reference result or a resource failure exits nonzero.

Each decision starts from a fresh [Jillclimb](https://github.com/openai/jillclimb) checkpoint. The policy has no host callbacks. Only the trusted adapter and rule sources run in Node. The child process has a 20-second timeout per job and bounded output. The demo reports fuel on return, so the fuel check cannot interrupt a running instruction. Use reviewed local experiments only.
