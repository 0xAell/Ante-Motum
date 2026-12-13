# The sound of the Office of Hours

[Hear the 24-second scene](../audio/listen/in-game-mix.mp3) · [Hear the effects alone](../audio/listen/effects.mp3)

An upright piano plays E, A, D, C, A. The clerk on the far side of the glass answers in reverse order. Both lines follow the same changes in D minor, so the answer makes sense even if the player waits a minute before punching the card.

| Piece | What to listen for |
| --- | --- |
| [Two Punches, One Minute](../audio/listen/two-punches.mp3) | A soft hammer attack over cello and viola. The bass starts to move. Two off-center wooden taps mark the clerk and the copy. |
| [The Other Window](../audio/listen/other-window.mp3) | A vibraphone answers the upright across a quiet room. A swell before each return anticipates the person behind the glass. |

Each listening edition resolves with a twelve-second ending. In play the four parts share a 32-bar, 80 BPM loop. The music keeps its pitch as the room slows. Motion brings in a bass line and short strings. Percussion comes forward as the waves build. A hit briefly makes space in the music. At the counter, the other clerk's line comes forward as the card registers. Retries leave the music running. Pausing the tape, losing focus or opening Gear suspends it.

The reel holds 41 takes across 17 families. The latch has a second contact. Glass has a short break, a shower of pieces and a later floor sound. The room returns some of each impact from either side. Repeated taps rotate takes and share a gain limit. **Soft** reduces the level and treble. **Off** silences both the score and the room.

## How to hear the recordings

- The MP3s above work outside Roblox. The brief scene runs the client's real cue scheduler and local mixer against a scripted sequence. It opens at the desk, crosses the floor, stops time and returns to the counter.
- The optional **Ante-Motum-Audition.rbxl** contains the recordings. Use local Play in a compatible Studio version with Team Create off. Roblox restricts [AudioStreamWriter](https://create.roblox.com/docs/reference/engine/classes/AudioStreamWriter) to local Studio use. The embedded mix approximates panning, distance, soft mode and peak control. This large file is only for listening tests. Keep it out of publication and performance measurements.
- **Ante-Motum.rbxl** is the regular build. Until the experience has audio permissions, it plays a live arrangement of the same notes with Roblox's built-in sounds and uses fallback effects. The instrumentation and room sound differ from the recordings.

## Connect an experience

Import the six Ogg files below through [Roblox's audio asset workflow](https://create.roblox.com/docs/audio/assets). Keep the leading silence, pitch and loop lengths intact. After moderation, grant the experience access, put the numeric IDs in [Recordings.luau](../src/client/Recordings.luau) and rebuild the regular place. IDs of zero keep the fallback active. The four musical parts start together once all four are loaded. The two effects files can load independently.

| Field and file | Seconds | Channels | Part |
| --- | ---: | ---: | --- |
| [Room](../audio/Room.ogg) | 96 | 2 | Upright, bowed strings, vibraphone |
| [Motion](../audio/Motion.ogg) | 96 | 2 | Low pulse and short strings |
| [Pressure](../audio/Pressure.ogg) | 96 | 2 | Drums, clock punches and brush strokes |
| [Window](../audio/Window.ogg) | 96 | 1 | Reply from the other window |
| [Materials](../audio/Materials.ogg) | 82 | 1 | Isolated two-second slots with silent edges and [cue offsets](../src/client/Cues.luau) |
| [Air](../audio/Air.ogg) | 12 | 1 | Continuous room air and passing streaks |

All six run at 48 kHz. The client uses [playback regions](https://create.roblox.com/docs/reference/engine/classes/Sound#PlaybackRegion) to keep a long frame inside the current slot. The optional local build mixes 256-frame blocks and sends two channels of 32-bit floating-point audio. The embedded source pages use 16-bit samples. The ordinary build contains no sample pages.

## Rebuild from source

Normal builds already have the score and recordings. To make a local audition from the committed files, use Python 3.12, [Lune](https://lune-org.github.io/docs/) 0.11.2 and a fresh regular build. These commands run from the repository root.

```sh
python3 tools/check.py
python3 -m venv dist/audio-env
. dist/audio-env/bin/activate
python -m pip install -r tools/audio/requirements.txt
python tools/audio/audition.py
```

To edit the music or effects, fetch the individual instrument notes from the [two credited libraries](credits.md). The fetcher verifies each Git blob against the [pinned manifest](../tools/audio/notes.json). The score renderer writes both lossless listening editions under `dist/` and regenerates the [note list](../src/client/Arrangement.luau). The material renderer writes the effects reel, air loop and matching cue offsets. Run the checks again after changing any timing. The last command also needs FFmpeg with libmp3lame.

```sh
python tools/audio/fetch.py
python tools/audio/compose.py
python tools/audio/materials.py
python tools/check.py
python tools/audio/audition.py
python tools/audio/editions.py
```

The [client tests](../tests/client/music.luau) cover partial loading, the desk transition, loop alignment, cue rotation, region bounds, pausing, muting and stereo block sizes. The [listening test](playtest.md#sound-and-motion) covers the device output.

[Back to Ante Motum](../README.md)
