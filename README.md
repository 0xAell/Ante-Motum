**Play in your browser** · [https://0xaell.github.io/Ante-Motum/](https://0xaell.github.io/Ante-Motum/)

# Ante Motum — Dead Air

In 2026, the printers at Nacre Industries start turning out engineering drawings dated 2189. When someone unplugs the drawing office printer, the next page comes out in payroll. Heir, the AI that controls the future city of Vesper, is sending its own blueprints back to the factories that will build it.

Nacre, a present-day megacorporation, fits its courier with a prototype timepiece and sends them to 2189 to destroy Heir. Iona, a pirate-radio operator in Vesper, picks up the courier on arrival. She knows what happens to people who refuse a shift at Heir’s foundry. Her block has been without heat since the last vote.

[![The eclipsed skyline of Vesper, a brass patrol sentry, and the Ante Motum title screen](public/art/dead-air.webp)](https://0xaell.github.io/Ante-Motum/)

Dead Air is the first playable level of an original first-person parkour game built in Three.js. The timepiece on your wrist ties local time to your movement. Stand still and a sentry’s shot hangs in the rain. Catch it and the quartz lights up. Your next shot sends that energy back.

## Run the route

Your first target is Spindle Nine, the rooftop aerial carrying Heir’s drawings into the past. Vault out of the depot, slide under the steam main and clear the induction yard. Use the relay to trace the drawings to a factory in 2026 and save a checkpoint. Take the wall ride or the service catwalk across the viaduct. Once the exchange sentries are down, use your timepiece at Spindle Nine to cut the transmission.

Three optional cipher spools hold a factory receipt, a petition from Ward Six and a note in Iona’s hand. Read the ones you recover in the field manual or at the end of the run. A completed run records your personal best on this device.

| Action | Desktop controls |
| --- | --- |
| Move | W A S D |
| Look | Mouse or arrow keys. Drag to look if the browser keeps the cursor free. |
| Jump or vault | Space while moving |
| Wall ride | Jump beside the lit wall and hold forward. Jump again to kick away. |
| Slide or crouch | Shift or C. Start a slide while moving. |
| Fire the emitter | Left mouse or F |
| Catch a nearby incoming pulse | Right mouse or Q |
| Trace the signal or cut the aerial | E near the terminal |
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

PixelLab generated Iona’s portrait and the eclipse-transmitter poster. Iona’s radio voice and the original game effects were produced with ElevenLabs. Heir’s two intercepted transmissions use eSpeak NG with locally mixed relay clicks and paper-carriage chatter. The city, sentries, hand rig, interface, and musical sequencer are original procedural or hand-authored work. All audio and artwork ship with the game. Asset sources and fingerprints are recorded in the [media provenance](media-provenance.json).

Three.js, Barlow Condensed, and IBM Plex Mono are distributed with their [license notices](public/licenses/).
