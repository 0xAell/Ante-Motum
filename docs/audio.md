# The sound of the Office of Hours

[Eight Rooms at 17:59](../audio/listen/eight-rooms.mp3) · [Hear the 24-second scene](../audio/listen/in-game-mix.mp3) · [Hear the effects alone](../audio/listen/effects.mp3)

An upright piano plays E, A, D, C, A. The clerk on the far side of the glass answers in reverse order. Both lines follow the same changes in D minor, so the answer makes sense even if the player waits a minute before punching the card.

| Piece | What to listen for |
| --- | --- |
| [Two Punches, One Minute](../audio/listen/two-punches.mp3) | A soft hammer attack over cello and viola. The bass starts to move. Two off-center wooden taps mark the clerk and the copy. |
| [The Other Window](../audio/listen/other-window.mp3) | A vibraphone answers the upright across a quiet room. A swell before each return anticipates the person behind the glass. |

Each listening edition resolves with a twelve-second ending. The four main parts and every department share a 32-bar, 80 BPM loop. The music keeps its pitch as the room slows. Motion brings in a bass line and short strings. Percussion comes forward as the waves build. A hit briefly makes space in the music. At the counter, the other clerk's line comes forward as the card registers. Retries leave the music running. Pausing the full recording, losing focus or opening Gear suspends it.

Listen to a pane as the room stops. Loose glass and paper keep their first 24 milliseconds of sound. The rest slows and fades with the room. In **Freeze**, the quiet music continues while you move the camera. Winding through the same impact several times stays silent.

The effects reel holds 41 takes across 17 families. The latch has a second contact. Glass has a short break, a shower of pieces and a later floor sound. The room returns some of each impact from either side. Repeated taps rotate takes and share a gain limit. **Soft** reduces the level and treble. **Off** silences the score, the room and the voices.

## Night clerks

[Listen to the cast with the score and desk sounds](../audio/listen/night-clerks.mp3) · [Voice credits](credits.md)

When Mara's coat gets a job, listen to who tells her. The woman on the other side of the glass has Mara's voice, doubled a fraction late and slightly sharp. A staff call puts the same person on a narrow telephone line. Ada leaves a long beat before she tells you how old she was. The narrator waits for the chime before reading each case's last line.

The [English voice recording](../audio/Voices.ogg) holds 34 lines from 17 visits, 52 optional replies and eight case endings. The eight clerks and narrator each have a custom blend of synthetic voices. The client plays one line at a time and gently lowers the music. The [timing table](../src/shared/Voicebook.luau) gives each caption a region and the speaker's mouth opening every 40 ms, measured from the voice. No speech model runs on the device.

**Next** skips ahead. **Back** restores the clue silently. Turning off **Voices** in Gear preserves the music, desk sounds and captions. If a recording loads late, the player hears the next complete line. The **Captions Only** label stays up until the recording is ready.

## Eight rooms at 17:59

The [tour](../audio/listen/eight-rooms.mp3) runs one full cycle through the client mixer. Each room gets four bars. Still brings the local sound forward, then Flow adds bass and percussion before the room settles again. Each department has a complete 96-second part in play.

| Tour | Department | Music | Listen for |
| --- | --- | --- | --- |
| 0:00 | Records | Carbon Paper | A soft upright figure opening out from the middle of the chord, with a turn of paper in the rest |
| 0:12 | Atrium | A Square of Sky | High notes swelling into the skylight and overlapping violas |
| 0:24 | Boardroom | Closed Session | Low cellos splitting apart over a knock on the desk |
| 0:36 | Copy Room | Second Copy | A second impression arriving three sixteenths late, an octave higher |
| 0:48 | Payroll | Time and a Half | Three short strokes, three more, then two |
| 1:00 | Reception | Platform Bell | A two-note call answered by a quieter piano |
| 1:12 | Lift | Between Floors | A new note entering below the climbing strings |
| 1:24 | Shuttle | Last Local | Pairs of taps as the wheels cross a rail joint |

Each recording carries a low bed of filtered air, machinery or passing traffic. The musician's clock keeps running when the office freezes. The desk and room parts crossfade at the current bar. The ordinary fallback uses an independent filtered air loop under the written notes. Opening Gear or leaving the game window suspends the score, as does pausing a full replay outside **Freeze**. **Off** remains silent.

## How to hear the recordings

- Open **Ante-Motum-Voices.html** locally in Chrome. Pick a case, then play a scene or select an individual line. The player embeds the recording and all 94 captions. It includes the ending.
- Open **Ante-Motum-Listening-Room.html** locally in Chrome and press Play. Pick rooms with the list or keys 1–8. Press **F** to switch between Still and Flow. The office clock only advances in Flow. The slider seeks through the music. All audio and room pictures are embedded. The page auditions the music on its own, with a fixed late-wave mix in Flow.
- The MP3s above work outside Roblox. The brief scene runs the client's real cue scheduler and local mixer against a scripted sequence. It opens at the desk, crosses the floor, stops time and returns to the counter.
- The optional **Ante-Motum-Audition.rbxl** contains the recordings. Use local Play in a compatible Studio version with Team Create off. Roblox restricts [AudioStreamWriter](https://create.roblox.com/docs/reference/engine/classes/AudioStreamWriter) to local Studio use. The embedded mix approximates panning, distance, soft mode and peak control. This large file is only for listening tests. Keep it out of publication and performance measurements.
- **Ante-Motum.rbxl** is the regular build. Until the experience has audio permissions, it plays a live arrangement of the same notes with Roblox's built-in sounds and uses fallback effects. The instrumentation and room sound differ from the recordings.

## Connect an experience

For dialogue and narration alone, import [Voices.ogg](../audio/Voices.ogg) through [Roblox's audio asset workflow](https://create.roblox.com/docs/audio/assets). Keep the leading silence and timing intact. After moderation, grant the experience access, set `Voices` to the numeric asset ID in [Recordings.luau](../src/client/Recordings.luau) and rebuild the regular place. Zero keeps captions alone.

For the complete mix, follow the same steps with the eight other files below. The four backing parts start together once all four are loaded. The two department banks and the two effects files can load independently. A missing department bank leaves its locations on the live arrangement.

| Field and file | Seconds | Channels | Part |
| --- | ---: | ---: | --- |
| [Room](../audio/Room.ogg) | 96 | 2 | Upright, bowed strings, vibraphone |
| [Motion](../audio/Motion.ogg) | 96 | 2 | Low pulse and short strings |
| [Pressure](../audio/Pressure.ogg) | 96 | 2 | Drums, clock punches and brush strokes |
| [Window](../audio/Window.ogg) | 96 | 1 | Reply from the other window |
| [Lobby](../audio/Lobby.ogg) | 384 | 1 | Reception, Copy Room, Atrium, Boardroom |
| [Transit](../audio/Transit.ogg) | 384 | 1 | Records, Lift, Shuttle, Payroll |
| [Materials](../audio/Materials.ogg) | 82 | 1 | Isolated two-second slots with silent edges and [cue offsets](../src/client/Cues.luau) |
| [Air](../audio/Air.ogg) | 12 | 1 | Continuous room air and passing streaks |
| [Voices](../audio/Voices.ogg) | 267 | 1 | All 94 lines with 120 ms between regions |

All nine run at 48 kHz. Each department bank contains four consecutive 96-second loops in the order shown. Matching playback and [loop regions](https://create.roblox.com/docs/reference/engine/classes/Sound#LoopRegion) isolate each part. The client follows the playing position of the main score, including through a room change. The client uses [playback regions](https://create.roblox.com/docs/reference/engine/classes/Sound#PlaybackRegion) to keep a long frame inside the current slot. The optional local build mixes 256-frame blocks and sends two channels of 32-bit floating-point audio. The embedded source pages use 16-bit samples. The ordinary build contains no sample pages.

## Rebuild from source

To build the voice player, run `python3 tools/audio/cast.py` from the repository root with [Lune](https://lune-org.github.io/docs/) on the path. The complete file is `dist/Ante-Motum-Voices.html`. The music player uses the Python standard library. Run `python3 tools/audio/player.py` to create `dist/Ante-Motum-Listening-Room.html`.

Normal builds already have the score and recordings. To make a local audition from the committed files, use Python 3.12, [Lune](https://lune-org.github.io/docs/) 0.11.2 and a fresh regular build. These commands run from the repository root.

```sh
python3 tools/check.py
python3 -m venv dist/audio-env
. dist/audio-env/bin/activate
python -m pip install -r tools/audio/requirements.txt
python tools/audio/audition.py
```

### Direct the voices

To edit the cast, put `kokoro-v1.0.onnx` and `voices-v1.0.bin` from the [v1.0 model release](https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0) in `dist/voices/`. The [renderer](../tools/audio/voices.py) checks both hashes and reads the [actual dialogue](../tools/audio/lines.luau) with Lune. Review the phrasing, pauses and pickup edits for any changed lines before committing the Ogg and timing table together. The last command recreates the mixed excerpt with FFmpeg and libmp3lame. It also works on its own after an audition build.

```sh
python -m pip install -r tools/audio/voice-requirements.txt
python tools/audio/voices.py
python tools/check.py
python tools/audio/audition.py
python tools/audio/cast.py --reel
```

### Edit the score and effects

To edit the music or effects, fetch the individual instrument notes from the [two credited libraries](credits.md). The fetcher verifies each Git blob against the [pinned manifest](../tools/audio/notes.json). The score renderer writes both lossless listening editions under `dist/` and regenerates the [note list](../src/client/Arrangement.luau). The [department renderer](../tools/audio/floors.py) builds both banks and the [matching Luau parts](../src/client/Departments.luau). The material renderer writes the effects reel, air loop and matching cue offsets. Run the checks again after changing any timing. The last command also needs FFmpeg with libmp3lame.

```sh
python tools/audio/fetch.py
python tools/audio/compose.py
python tools/audio/floors.py
python tools/audio/materials.py
python tools/check.py
python tools/audio/audition.py
python tools/audio/player.py
python tools/audio/editions.py
```

The [client tests](../tests/client/music.luau) cover partial loading, the desk transition, loop alignment, cue rotation, region bounds, pausing, muting and stereo block sizes. The [listening test](playtest.md#sound-and-motion) covers the device output.

[Back to Ante Motum](../README.md)
