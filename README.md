**Play in your browser** · [https://0xaell.github.io/Ante-Motum/](https://0xaell.github.io/Ante-Motum/)

# Ante Motum — Dead Air

Vesper’s last free radio station is losing its carrier. Iona has the frequency. You have the phase key. Get it across the rooftops and onto the air.

[![The eclipsed skyline of Vesper, a brass patrol sentry, and the Ante Motum title screen](public/art/dead-air.webp)](https://0xaell.github.io/Ante-Motum/)

Dead Air is the first playable level of an original first-person parkour game built in Three.js. The city clock follows your movement. Stand still to read a sentry’s shot hanging in the rain. Catch it, and the quartz in your wrist receiver lights up. Your next shot sends that energy back. The analog needle swings with the city clock as you run and comes to rest when you stop.

## Run the route

Vault out of the radio depot and slide under the steam main. Clear the induction yard and authenticate at its relay to save a checkpoint. Across the viaduct, choose the illuminated wall ride or the lower service catwalk. Take out the exchange sentries and use the aerial at Spindle Nine to broadcast. Three optional cipher spools reward detours. A completed run records your personal best on this device.

| Action | Desktop controls |
| --- | --- |
| Move | W A S D |
| Look | Mouse or arrow keys. Drag to look if the browser keeps the cursor free. |
| Jump or vault | Space while moving |
| Wall ride | Jump beside the lit wall and hold forward. Jump again to kick away. |
| Slide or crouch | Shift or C. Start a slide while moving. |
| Fire the emitter | Left mouse or F |
| Catch a nearby incoming pulse | Right mouse or Q |
| Authenticate or broadcast | E near the terminal |
| Pause or retry the checkpoint | Esc or P to pause, R to reconnect |

Touchscreens have a movement stick, drag-to-look, and five action buttons. Options include subtitles, reduced camera motion, volume, and look sensitivity. A WebGL 2 browser is required.

## Local development

Use Node.js 24 and npm.

```sh
npm ci
npm run dev
```

Run `npm test` to exercise both viaduct routes, checkpoint recovery, pulse capture, cover, and the packaged receiver asset. Run `npm run build` to produce the static game in `dist/`. The Pages workflow tests and builds changes to `main` before publishing.

## Art and audio

Meshy generated the Vesper receiver study and its textured 3D housing. The game fits the model to the courier’s glove and drives the gauge, quartz illumination, and pulse origin during play. The field manual includes the original instrument study.

PixelLab generated Iona’s portrait and the eclipse-transmitter poster. ElevenLabs produced Iona’s five radio calls, the capacitor pulse, sentry break, phase-key chime, uplink, and rooftop ambience. The city, sentries, hand rig, interface, and musical sequencer are original procedural or hand-authored work. All generated assets are served with the game. Generation models and fingerprints are recorded in the [media provenance](media-provenance.json).

Three.js, Barlow Condensed, and IBM Plex Mono are distributed with their [license notices](public/licenses/).
