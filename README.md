**Play in your browser** · [https://0xaell.github.io/Ante-Motum/](https://0xaell.github.io/Ante-Motum/)

# Ante Motum — The First Machine

You work the night shift for Nacre Industries in 2026. A printer in Receiving spits out a drawing of a left hand, signed by Heir and dated 2189. Across the room, someone has already started building it. Nacre fits you with a wrist-mounted timepiece and sends you 163 years forward to destroy the AI that placed the order.

[![An unfinished mechanical hand with a clock in its palm hangs over the printer that received its blueprint.](public/art/first-machine.webp)](https://0xaell.github.io/Ante-Motum/)

## The mission

**I · Receiving, 2026.** Walk the drawing office, inspect the incoming sheet, pick up the timepiece at the instrument bench and step into the transfer ring. Take a look at what’s on the assembly bed before you leave.

**II · Dead Air, 2189.** Pirate-radio operator Iona guides you across the rooftops of Vesper to two aerial spools. Each carries a different part of Heir’s body to your factory. Clear the sentries, couple your watch and wind each sheet back by hand. The factory docket on your HUD changes as you withdraw the orders. Cross the pressure viaduct by riding the wall, taking the service catwalk or rewinding the collapsed centre span until it locks. Three optional cipher spools hold a receipt, a petition and a handwritten note.

**III · The Bell Foundry, 2189.** Beneath Spindle Nine, Heir stamps its blueprints into a carrier bound for 2026. Cross the tuning floor, duck the hammer gallery’s steam main, jump the counterweight channels and enter the casting nave. Each of the four signal wheels opens after its guards fall. The 24 enemies include finches, lancers with fast projectiles, carillons with spreading volleys and the Bellkeeper. At half health the Bellkeeper locks its core. Land two separate on-beat weapon hits or rewind one of its own pulses to open it. The next volley can carry a 650-damage overload.

**IV · The First Machine, 2189.** Descend past the casting line. Move to draw a gold pulse from Heir. Release movement to hold it in the air, then move with rewind held to send it back. Return three pulses and fire through the open clock.

**V · Carbon Copy, 2026.** Go back to the room where you started. Look inside the assembly bed, find the last sheet in the printer and read what your employer put on file.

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

## Playing the beat

Choose **Play Bell Foundry** for the standalone chapter. Its checkpoint is separate from the campaign. Each shutter restores integrity and saves the next hall. Four optional signal forks reward steps, shots, perfect timing and alternating actions. Each completed fork repairs 45 HP. The last screen records the forks, on-beat actions, longest chain and reconnects.

The two ticks below the crosshair meet on the music’s pulse, even in midair with the world frozen. Press a fresh movement direction or flick the stick, or fire the railgun or rockets within 105 ms of a beat. The inner 55 ms earns **Perfect**. Holding movement counts once. A blocked step or an unavailable weapon earns no credit. Options includes a beat offset for audio devices with latency.

| Timing | Effect |
| --- | --- |
| On-beat movement | 25% faster movement for four beats |
| On-beat rail shot | +1 damage on each target pierced and a 1.8 s cycle |
| On-beat rockets | +1 damage per rocket and a 3 s reload |
| Four-beat chain | Double shield recovery for four beats while the shield is released |
| Eight-beat chain and higher | 12 HP restored on each new successful beat |

A step and a shot can both earn their effects on the same beat. The chain advances once per beat and allows one skipped beat. The shared one-second spell cooldown still applies.

## Soundtrack

**The Fourth Hammer** is an original 32-bar score in D Dorian for the Bell Foundry. A pitched iron strike marks each downbeat, the kick marks every quarter, and movement brings in a separate layer of flywheel percussion and staccato keys. The bridge hands the lead to organ pipe and cast bell. The final phrase brings the reed melody and tines together. Both 48 kHz stereo stems loop exactly every 64 seconds at 120 BPM. [Hear the full mix](https://0xaell.github.io/Ante-Motum/music/the-fourth-hammer-mix.mp3) · [Written notes, percussion and instrument design](music/the_fourth_hammer.py)

**Before the Ink Dries** is an original five-movement score composed and synthesized by Codex for Ante Motum. The night-shift piano introduces five notes, D–A–B♭–F–E. A reed synth takes up the phrase on the rooftops. Heir plays the notes backwards in 7/8. When the courier returns to 2026, B natural and F sharp turn the phrase into a waltz. [Listen to the complete suite (2:53)](https://0xaell.github.io/Ante-Motum/music/before-the-ink-dries.mp3)

| Start | Movement | In the game |
| --- | --- | --- |
| 0:00 | Night Shift | Nacre’s drawing office |
| 0:36 | Pirate Current | Vesper’s rooftops. Movement brings up a separate, beat-matched percussion track. |
| 1:29 | A Clock With Fingers | Heir’s chamber |
| 2:09 | Carbon in Daylight | The return to Receiving |
| 2:39 | Clock Out | The last sheet |

Rewind softens the high frequencies. The music dips beneath the radio and freezes with the pause menu. Options has a separate music fader. The [written pitches and arrangements](music/before_the_ink_dries.py) and [instrument synthesis](music/synth.py) are editable. To regenerate the recordings, install NumPy and FFmpeg, then run `python3 music/before_the_ink_dries.py` for the suite and `python3 music/the_fourth_hammer.py` for the foundry.

## Local development

Use Node.js 24 and npm.

```sh
npm ci
npm run dev
```

Run `npm test` to play the simulated campaign along all three viaduct routes and check rewind, combat, checkpoints, collision and packaged assets. Run `npm run build` to produce the static game in `dist/`. GitHub Pages tests and builds each push to `main` before publishing.

## Art and audio

OpenAI ImageGen supplied the original title painting and the Vesper panorama that spans the Bell Foundry windows. The office, clock chamber, articulated hand, engineering sheets, city and patrol sentries are original in-engine artwork. Meshy generated the receiver study and its textured housing. The game fits the housing to the courier’s glove and drives the gauge, quartz and emitter during play.

PixelLab generated Iona’s portrait and the transmitter poster. ElevenLabs supplied Iona’s radio voice and sampled effects. Local eSpeak NG voices portray Heir and Nacre over mechanical relay sounds. The score and watch effects play through Web Audio. Generation credits, the cover prompt and asset fingerprints are in the [media provenance](media-provenance.json).

Three.js, Barlow Condensed and IBM Plex Mono ship with their [license notices](public/licenses/).
