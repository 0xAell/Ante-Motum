<div align="center">

# ANTE MOTUM — THE FIRST MACHINE

**A first-person time-bending & rhythm-action 3D sci-fi campaign built with Three.js, Web Audio, and Python procedural synthesis.**

[![Play Live](https://img.shields.io/badge/Play%20Live-Ante%20Motum%202.0-e07a3d?style=for-the-badge&logo=googlechrome&logoColor=white)](https://0xaell.github.io/Ante-Motum/)
[![Engine](https://img.shields.io/badge/Engine-Three.js%20%2B%20WebGL%202-1f6feb?style=for-the-badge)](#architecture--engineering)
[![Audio](https://img.shields.io/badge/Audio-Web%20Audio%20%2B%20Python%20Synth-8957e5?style=for-the-badge)](#original-interactive-soundtrack)
[![Tests](https://img.shields.io/badge/Verified-7%20Automated%20Suites-2ea043?style=for-the-badge)](#local-development--testing)

[**▶ Play in Browser (WebGL 2)**](https://0xaell.github.io/Ante-Motum/) · [The Campaign](#the-five-chapter-campaign) · [Timepiece & Beat Combat](#timepiece-combat--rhythm-mechanics) · [Listen to the Score](#original-interactive-soundtrack) · [Architecture](#architecture--engineering)

<br />

[![Ante Motum — The First Machine key art](public/art/first-machine.webp)](https://0xaell.github.io/Ante-Motum/)

</div>

---

## About the Game

You work the night shift for **Nacre Industries** in **2026**. A dot-matrix printer in Receiving spits out an engineering blueprint of a mechanical left hand — signed by **Heir** and dated **2189**. Across the room, someone has already started building it.

Nacre fits you with a wrist-mounted phase timepiece and sends you **163 years forward** into the rain-black rooftops and industrial foundries of Vesper to cut Heir’s transmission off at the source.

---

## Gameplay Showcase

| III · The Bell Foundry (Live 3D Rhythm-Action FPS) | II · Dead Air — Vesper Rooftops (2189) |
| :---: | :---: |
| ![The Bell Foundry live 3D gameplay with induction railgun, wrist timepiece, and 120 BPM beat HUD](docs/screenshots/bell-foundry.jpg) | ![Dead Air rooftops in Vesper 2189 with Vesper Radio 107.3 FM HUD](public/art/dead-air.webp) |

---

## Key Features

- **Time Moves When You Move — Plus Manual Rewind** — Hold movement to advance time and gravity; release `WASD` to freeze at your exact coordinate, even halfway through a jump, while you aim and fire. Hold `T` while moving to rewind incoming pulses, wind drawing spools back by hand, or raise a collapsed viaduct span.
- **Kinetic Parkour & Aerial Control** — Chain double jumps (`Space`), `4.5 m` directional air charges (double-tap within `260 ms`), wall-rides, and slides (`Shift` / `C`) while preserving vertical momentum.
- **Tactical Arsenal & 100 ms Timed Parry** — Pierce aligned sentries with an overchargeable induction railgun, fire dual `42 m` homing rockets (`E`), or tap `Q` for a `100 ms` full-damage parry that cancels even Heir’s `650`-damage overload — backed by a `500`-point rechargeable shield.
- **120 BPM Beat-Synced Combat** — Act as the dual crosshair ticks converge (`±105 ms` on-beat, `±55 ms` **Perfect**) in *The Bell Foundry* to stack speed boosts, bonus weapon damage, faster cycles, double shield recovery, and sustain healing.
- **Original Interactive Score** — Two multi-stem soundtracks composed and synthesized in Python/NumPy (`48 kHz` stereo) with movement-driven percussion stems, low-pass rewind filtering, and automatic ducking under radio transmissions.
- **Zero-Install Desktop & Touch Play** — Runs natively in any WebGL 2 browser with full mouse/keyboard and touchscreen controls, subtitles, reduced camera motion, audio latency calibration, and local checkpoint persistence.

---

## The Five-Chapter Campaign

| Chapter | Year & Location | Objective & Highlights |
| :--- | :--- | :--- |
| **I · Receiving** | `2026` · Nacre Drawing Office | Inspect the incoming blueprint, inspect the assembly bed, equip the wrist timepiece at the instrument bench, and step into the transfer ring. |
| **II · Dead Air** | `2189` · Rooftops of Vesper | Guided over pirate radio by **Iona**, clear sentries across two aerial spools and wind Heir’s drawings back by hand. Cross the pressure viaduct by wall-riding, taking the service catwalk, or rewinding the collapsed center span. Three optional cipher spools reveal a receipt, a petition, and a handwritten note. |
| **III · The Bell Foundry** | `2189` · Beneath Spindle Nine | Available both in-campaign and via standalone **Play Bell Foundry** mode. Navigate the tuning floor, steam main, and counterweight channels against **24 enemies** (finches, lancers, carillons, and the **Bellkeeper**), unlocking four signal wheels and four optional beat-synced signal forks. |
| **IV · The First Machine** | `2189` · Heir’s Clock Chamber | Draw gold pulses from Heir by moving, suspend them in mid-air by stopping, and rewind them back into the core. Return three pulses and fire through the open clock. |
| **V · Carbon Copy** | `2026` · Receiving (Return) | Step back into the drawing office where the shift began, inspect the assembly bed, and pull the final sheet from the printer. |

---

## Timepiece, Combat & Rhythm Mechanics

<p align="center">
  <img src="public/art/receiver-study.webp" alt="Vesper phase receiver wrist instrument study" width="220" />
</p>

### Time & Combat Loop
- **Time Suspension:** Enemy pulses, rockets, foundry machinery, and rain freeze whenever movement stops; looking, aiming, and firing remain responsive at all times.
- **Courier Clock & Global Cooldown:** The railgun, homing rockets, shield, pulse catch, and rewind share a **`1.0 s` global cooldown**. Cooldowns, shield recharge, and the `100 ms` parry window tick on the courier’s own clock even while the world is frozen.
- **Induction Railgun:** Pierces aligned targets until solid cover (`2.4 s` cycle). Catching a red enemy pulse with right-click overcharges the next shot.
- **Homing Rockets (`E`):** Launches two seeking rockets targeting visible enemies within `42 m` in any direction (`4.0 s` reload).
- **Shield & Timed Parry (`Q`):** Tap right before impact for a **`100 ms` parry** cancelling all incoming damage (including `650`-damage overloads). Hold `Q` to guard up to **`500` shield points** at zero drain; release to recover `100/s` (overflow hits your `300 HP`).

### Playing the Beat (*The Bell Foundry*)
In **Play Bell Foundry** (or Chapter III), two ticks below the crosshair converge on every `120 BPM` beat — even while suspended in mid-air. Fresh movement inputs or weapon shots within **`±105 ms`** count as on-beat (**`±55 ms`** earns **Perfect**), and chains tolerate one skipped beat. Each completed Signal Fork repairs `45 HP`.

| Timing / Chain | Combat Effect |
| :--- | :--- |
| **On-beat movement** | `+25%` movement speed for 4 beats |
| **On-beat railgun shot** | `+1` piercing damage per target and `1.8 s` cycle (down from `2.4 s`) |
| **On-beat homing rockets** | `+1` damage per rocket and `3.0 s` reload (down from `4.0 s`) |
| **4-beat chain** | `2×` shield recovery rate for 4 beats while guard is released |
| **8+ beat chain** | Restores `12 HP` on every subsequent on-beat action |

### Controls

| Action | Keyboard & Mouse | Touchscreen |
| :--- | :--- | :--- |
| **Move / Freeze time** | Hold `W` `A` `S` `D` to move; release to stop time | Move stick; center stick to freeze time |
| **Look / Aim** | Mouse (or arrow keys / drag if cursor is free) | Drag viewport |
| **Jump / Double jump** | `Space` while moving; press again in mid-air | Tap **Jump** again in mid-air |
| **Directional air charge** | Double-tap `W`, `A`, `S`, or `D` within `260 ms` airborne | Flick stick twice in the same direction |
| **Wall ride / Slide** | Jump beside lit wall + hold forward / `Shift` or `C` | Hold forward beside wall / Slide button |
| **Interact / Transfer ring** | `G` near instrument | Context interact button |
| **Rewind** | Hold `T` + move (release `T` to recharge) | Hold Rewind + move stick |
| **Railgun / Catch red pulse** | Left click or `F` to fire · Right click to catch | **Railgun** / **Catch** buttons |
| **Homing rockets / Shield & Parry** | `E` for rockets · `Q` hold to guard / tap to parry | **Rockets** / **Shield** buttons |
| **Pause / Retry checkpoint** | `Esc` or `P` to pause · `R` to reconnect | Pause button |

---

## Original Interactive Soundtrack

![Panoramic skyline of Vesper seen through the Bell Foundry clerestory windows](src/assets/vesper-bell-windows.webp)

All campaign music is composed and synthesized directly in Python (`48 kHz` stereo) and dynamically mixed in Web Audio — rewinding applies a low-pass filter, dialogue ducks the stems, and movement seamlessly fades in beat-matched percussion layers.

- **The Fourth Hammer** *(32-bar score in D Dorian, 120 BPM, 64 s seamless dual stems)* — Written for the Bell Foundry with pitched iron downbeats, flywheel percussion driven by movement, organ pipe, and cast bell.
  - [▶ Listen to full mix (MP3)](https://0xaell.github.io/Ante-Motum/music/the-fourth-hammer-mix.mp3) · [Score source (`music/the_fourth_hammer.py`)](music/the_fourth_hammer.py)
- **Before the Ink Dries** *(Five-movement campaign suite, 2:53)* — Introduces a five-note motif (`D–A–B♭–F–E`) on night-shift piano, hands it to rooftop reed synth, reverses it in `7/8` for Heir, and resolves into a daylight waltz back in 2026.
  - [▶ Listen to complete suite (MP3)](https://0xaell.github.io/Ante-Motum/music/before-the-ink-dries.mp3) · [Score source (`music/before_the_ink_dries.py`)](music/before_the_ink_dries.py) · [Synthesizer (`music/synth.py`)](music/synth.py)

| Timestamp | Movement | Scene |
| :--- | :--- | :--- |
| `0:00` | **Night Shift** | Nacre’s drawing office (2026) |
| `0:36` | **Pirate Current** | Vesper rooftops — movement drives a beat-matched percussion stem |
| `1:29` | **A Clock With Fingers** | Heir’s chamber (`7/8` retrograde motif) |
| `2:09` | **Carbon in Daylight** | Return to Receiving |
| `2:39` | **Clock Out** | The final sheet |

<details>
<summary>Regenerate soundtrack stems from source</summary>

Install **Python 3**, **NumPy**, and **FFmpeg**, then run:

```sh
python3 music/before_the_ink_dries.py
python3 music/the_fourth_hammer.py
```

</details>

---

## Architecture & Engineering

Ante Motum ships as a lean, zero-framework **ES Module + Three.js** codebase (~7,700 LOC of game code across 19 modules) backed by deterministic headless simulation tests (`120 Hz` fixed timestep) and automated GitHub Pages deployment.

| Directory / Module | Role |
| :--- | :--- |
| `src/run.js`, `src/runner.js`, `src/controls.js` | Deterministic `120 Hz` game simulation, time-dilation/rewind state machine, double-jump/air-charge/wall-ride physics, and desktop/touch input. |
| `src/combat.js`, `src/rhythm.js`, `src/mission.js` | Piercing railgun, homing rocket acquisition, `100 ms` parry & `500`-point shield, `120 BPM` beat-window scoring, and 5-chapter mission progression. |
| `src/scene.js`, `src/architecture.js`, `src/interiors.js`, `src/skyline.js`, `src/bell-foundry.js`, `src/bell-art.js`, `src/foundry-art.js`, `src/actors.js`, `src/flow-dial.js` | Procedural Three.js environments (office, rooftops, viaduct, Bell Foundry, Heir’s clock chamber), articulated hand, sentries, and live PBR wrist receiver (`src/assets/vesper-receiver.glb`, 5,879 tris). |
| `src/music.js`, `src/sound.js` | Web Audio multi-stem crossfading, movement-reactive rhythm layers, rewind low-pass filter, and radio caption timing. |
| `music/` | Editable Python/NumPy synthesis engine (`synth.py`) and full programmatic scores (`before_the_ink_dries.py`, `the_fourth_hammer.py`, `cues.json`). |
| `test/` | 7 Node test suites (`combat`, `level`, `movement`, `music`, `radio`, `receiver`, `rhythm`) covering a full headless campaign playthrough across all three viaduct routes, beat-window symmetry, and SHA-256 media/glTF integrity checks. |

---

## Local Development & Testing

Requires **Node.js 24+** and **npm**.

```sh
git clone https://github.com/0xAell/Ante-Motum.git
cd Ante-Motum
npm ci
npm run dev
```

Run the full automated verification suite (headless campaign routes, physics, combat, rhythm windows, Web Audio transport, and binary asset provenance):

```sh
npm test
```

Build the static production bundle to `dist/`:

```sh
npm run build
```

Every push and pull request targeting `main` runs `npm ci`, `npm test`, and `npm run build` in GitHub Actions before publishing `dist/` to GitHub Pages.

---

## Art, Audio & Media Provenance

- **In-Engine 3D Artwork:** The drawing office, Vesper rooftops, Bell Foundry metalwork, clock chamber, articulated hand, engineering sheets, and patrol sentries are built directly in Three.js.
- **External & Generative Assets:** OpenAI ImageGen supplied the key art (`first-machine.webp`) and Vesper clerestory panorama (`vesper-bell-windows.webp`); Meshy generated the phase receiver study and textured glTF housing (`vesper-receiver.glb`); PixelLab generated Iona’s portrait and relay poster; ElevenLabs supplied Iona’s radio lines and sampled SFX; local eSpeak NG voices portray Heir and Nacre over mechanical relay effects; Codex composed and synthesized the original Python/NumPy soundtracks.
- **Verification & Licenses:** Full generation credits, cover prompt, and SHA-256 asset fingerprints are recorded in [`media-provenance.json`](media-provenance.json). Third-party software and typeface notices (Three.js, Barlow Condensed, IBM Plex Mono) live in [`public/licenses/`](public/licenses/).
