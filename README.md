**Play in your browser** · [https://0xaell.github.io/Ante-Motum/](https://0xaell.github.io/Ante-Motum/)

# Ante Motum — The First Machine

You work the night shift for Nacre Industries in 2026. A printer in Receiving spits out a drawing of a left hand, signed by Heir and dated 2189. Across the room, someone has already started building it. Nacre fits you with a wrist-mounted timepiece and sends you 163 years forward to destroy the AI that placed the order.

[![An unfinished mechanical hand with a clock in its palm hangs over the printer that received its blueprint.](public/art/first-machine.webp)](https://0xaell.github.io/Ante-Motum/)

## The mission

**I · Receiving, 2026.** Walk the drawing office, inspect the incoming sheet, pick up the timepiece at the instrument bench and step into the transfer ring. Take a look at what’s on the assembly bed before you leave.

**II · Dead Air, 2189.** Pirate-radio operator Iona guides you across the rooftops of Vesper to two aerial spools. Each carries a different part of Heir’s body to your factory. Clear the sentries, couple your watch and wind each sheet back by hand. The factory docket on your HUD changes as you withdraw the orders. Cross the pressure viaduct by riding the wall, taking the service catwalk or rewinding the collapsed centre span until it locks. Three optional cipher spools hold a receipt, a petition and a handwritten note.

**III · The First Machine, 2189.** Take the lift below Spindle Nine. Move to draw a gold pulse from Heir. Release movement to hold it in the air, then move with rewind held to send it back. Return three pulses and fire through the open clock.

**IV · Carbon Copy, 2026.** Go back to the room where you started. Look inside the assembly bed, find the last sheet in the printer and read what your employer put on file.

## Using the timepiece

Hold a movement key to advance time and gravity. Release WASD to stop at your exact position, even halfway through a fall. You can look around, aim and fire while suspended. Enemy pulses, launched rockets, machinery and rain resume when you move again. Hold rewind as you move to return a pulse, wind a coupled drawing spool or raise the fallen span.

Press Space a second time in the air for another upward push. Landing restores the air jump. Double-tap the same movement key within 260 milliseconds while airborne to charge up to 4.5 metres in that direction, relative to where you are looking. A charge stops at solid cover and preserves your vertical momentum.

The induction railgun fires through aligned sentries until it hits solid cover. One shot takes out a standard patrol, and the rails cycle for 2.4 seconds. An intercepted red pulse overcharges the next shot. Press E to launch two homing rockets. They acquire visible enemies within 42 metres in any direction and reload in four seconds.

Press Q for a 100 ms parry that cancels all incoming damage, including Heir’s 650-damage overload. Keep Q down and the shield absorbs up to 500 damage. Overflow hits your 300 HP. Holding costs no charge on its own. Release Q to recover 100 shield points per second. A quick tap still gives the full parry window.

The railgun, rockets, shield, pulse catch and rewind share a one-second global cooldown. Weapon cooldowns, shield recharge and the 100 ms parry window run on the courier’s own clock, even when the world is stopped. Holding a shield or rewind continues the original activation. The HUD shows the shared lockout, weapon timers and shield charge.

| Action | Keyboard and mouse |
| --- | --- |
| Move / look | WASD and mouse, or arrow keys to look. Drag to look if the cursor stays free. |
| Use a machine or transfer ring | G near the instrument |
| Rewind | Hold T and move. Release T to recharge. |
| Jump / vault / double jump | Space while moving. Press Space again in the air. |
| Air charge | Double-tap W, A, S or D in midair |
| Wall ride | Jump beside the lit wall and hold forward. Jump again to kick away. |
| Slide / crouch | Shift or C |
| Fire railgun / catch a red pulse | Left click or F to fire. Right click to catch. |
| Homing rockets | E |
| Shield / timed parry | Hold Q to guard. Tap just before impact to parry. |
| Pause / retry checkpoint | Esc or P to pause, R to reconnect |

On touchscreens, centre the movement stick to freeze time. Tap Jump again for a double jump or flick the stick twice in the same direction for an air charge. Drag to look and use the Railgun, Rockets and Shield buttons for combat. The field manual holds recovered cipher spools. Options include subtitles, reduced camera motion, volume and look sensitivity. The game requires WebGL 2.

The game saves reached checkpoints on this device. Choose **Continue mission** after a refresh to return to the last checkpoint. Finishing closes the work order and records your best complete campaign time.

## Soundtrack

**Before the Ink Dries** is an original five-movement score composed and synthesized by Codex for Ante Motum. The night-shift piano introduces five notes, D–A–B♭–F–E. A reed synth takes up the phrase on the rooftops. Heir plays the notes backwards in 7/8. When the courier returns to 2026, B natural and F sharp turn the phrase into a waltz. [Listen to the complete suite (2:53)](https://0xaell.github.io/Ante-Motum/music/before-the-ink-dries.mp3)

| Start | Movement | In the game |
| --- | --- | --- |
| 0:00 | Night Shift | Nacre’s drawing office |
| 0:36 | Pirate Current | Vesper’s rooftops. Movement brings up a separate, beat-matched percussion track. |
| 1:29 | A Clock With Fingers | Heir’s chamber |
| 2:09 | Carbon in Daylight | The return to Receiving |
| 2:39 | Clock Out | The last sheet |

Rewind softens the high frequencies. The music dips beneath the radio and freezes with the pause menu. Options has a separate music fader. The [written pitches and arrangements](music/before_the_ink_dries.py) and [instrument synthesis](music/synth.py) are editable. To regenerate the recordings, install NumPy and FFmpeg, then run `python3 music/before_the_ink_dries.py`.

## Local development

Use Node.js 24 and npm.

```sh
npm ci
npm run dev
```

Run `npm test` to play the simulated campaign along all three viaduct routes and check rewind, combat, checkpoints, collision and packaged assets. Run `npm run build` to produce the static game in `dist/`. GitHub Pages tests and builds each push to `main` before publishing.

## Art and audio

The original title painting was generated with OpenAI ImageGen. The office, clock chamber, articulated hand, engineering sheets, city and patrol sentries are original in-engine artwork. Meshy generated the receiver study and its textured housing. The game fits the housing to the courier’s glove and drives the gauge, quartz and emitter during play.

PixelLab generated Iona’s portrait and the transmitter poster. ElevenLabs supplied Iona’s radio voice and sampled effects. Local eSpeak NG voices portray Heir and Nacre over mechanical relay sounds. The score and watch effects play through Web Audio. Generation credits, the cover prompt and asset fingerprints are in the [media provenance](media-provenance.json).

Three.js, Barlow Condensed and IBM Plex Mono ship with their [license notices](public/licenses/).
