<div align="center">

<img src="docs/banner.svg" alt="Ante Motum — Time-coupled first-person tactical shooter for Roblox" width="100%" />

<br />

[![Build and test](https://github.com/0xAell/Ante-Motum/actions/workflows/check.yml/badge.svg)](https://github.com/0xAell/Ante-Motum/actions/workflows/check.yml)
![Luau 0.749](https://img.shields.io/badge/Luau-0.749-00A2FF?logo=lua&logoColor=white)
![Rojo 7.7.1](https://img.shields.io/badge/Rojo-7.7.1-E13835)
![Lune 0.11.2](https://img.shields.io/badge/Lune-0.11.2-18181B)
![Simulation 120 Hz](https://img.shields.io/badge/Simulation-120%20Hz%20Deterministic-DF0B1B)
![Input Keyboard · Gamepad · Touch](https://img.shields.io/badge/Input-Keyboard%20%C2%B7%20Gamepad%20%C2%B7%20Touch-52525B)

**[Quick Start](#quick-start)** · **[Arsenal](#arsenal--mastery)** · **[Combat Systems](#combat-systems)** · **[Modes & Arenas](#game-modes--arenas)** · **[Controls](#controls-reference)** · **[Architecture](#engine-architecture)** · **[Verification](#build--verification)**

</div>

---

**Ante Motum** is a single-player, time-coupled first-person shooter for Roblox set across an industrial printworks. Movement drives the world clock: stop moving and crimson Sentinels, shattering glass panes, and incoming volleys hang suspended in midair while you line up your next angle. Tap to advance the room a fraction of a second, sustain fire to push through a formation, or hold **Flow** (`Space` / `A`) to advance time deliberately without shooting.

Every weapon silhouette, articulated enemy rig, optical reticle, radial glass fracture, and spatial audio reflection is synthesized procedurally in pure Luau—requiring **zero external Roblox model or animation asset IDs** and verified headlessly across **20–240 Hz** display rates.

---

## Core Pillars

- **Time-Coupled Tactical Combat** — Stand still to freeze active threats, midair projectiles, and falling shards. Chain bank rebounds, halo-piercing precision shots, multi-ray **Corona** volleys, and midair **Interceptions** before time resumes.
- **Dual-Clock 120 Hz Responsiveness** — Decouples the **120 Hz room simulation clock** from an independent **120 Hz first-person hand & optic clock**, allowing sights to focus, weapons to swap or inspect, and depleted power cells to recharge smoothly while the encounter is frozen.
- **Zero-Asset-ID Procedural Geometry** — Builds detailed meshes on demand through Roblox's [`EditableMesh`](https://create.roblox.com/docs/reference/engine/classes/EditableMesh) API from checked-in geometry tables, falling back instantaneously to solid-part silhouettes when mesh APIs are disabled or device memory budgets fill.
- **Playable Rewinds & Replay Cinema** — Rewind a fatal hit by a fraction of a second into a live **Retake**, or scrub 2,700-sample deterministic replays with **Best Shot**, **Clash**, and **Last Hit** camera tracking.

---

## Quick Start

### Play in Roblox Studio

1. **From CI Artifact:** Download the **Ante-Motum** artifact from the latest passing [**Build and test**](https://github.com/0xAell/Ante-Motum/actions/workflows/check.yml) workflow run, extract `Ante-Motum.rbxl`, open it in **Roblox Studio**, and press **Play**.
2. **Build Locally:** Run the self-contained verification and packaging script from the repository root (requires Python 3; automatically fetches and SHA-256-verifies pinned Luau, Rojo, and Lune binaries):
   ```sh
   python3 tools/check.py
   ```
   Open the generated `dist/Ante-Motum.rbxl` in Roblox Studio, or run `rojo serve` at the root for live Studio syncing.

> [!TIP]
> **First 60 Seconds in Counterproof**
> - Click **Enter** on **Counterproof**. You carry two primaries from the start: **Origin** (`1`, matte-black assault rifle) and **Meridian** (`2` or mouse wheel, precision pistol), plus **Noon** (`V`, heavy reserve pistol).
> - Hold **Right Mouse** (`LB` / `Aim`) to focus your optic. Raise the dot just above the first Sentinel's mask until it reads **CROWN** on the small diamond inside its halo, then tap fire to shatter the halo, eliminate the figure, and refund `1` energy cell.
> - Switch to **Meridian** (`2`), stand still to freeze the room while lining up the second mask on the left, tap fire, and hold **Space** (**Flow**) to watch both shots complete a **Duet** and prime a piercing **Overprint**.
> - Press **H** (or **Gear ▸ HUD**) at any time to toggle between the **Minimal** lower-left combat counter and the **Full** telemetry HUD. While time is stopped, press **T** (`D-pad Up` / tap ammo count) to inspect your active firearm.

---

## Arsenal & Mastery

![The Origin assault rifle, Meridian pistol, and Noon heavy pistol rendered offline from GunShapes.luau](docs/loadout.png)

Every **Pulse** and **Night Shift** run equips both primary firearms alongside **Noon**. Press **G** (`View / Select` / `Gear`) on the title screen to inspect the 3D models (`R` to rotate) and choose which primary draws first. Each firearm tracks its own cell reserve, firing pattern, and recharge progress—continuing to recharge even while stowed or while room time is stopped.

### Weapon Specifications

| Slot & Firearm | Role | Fire Rate | Base Cells | Optic (`Raise` / `Lower`) | Empty / Partial Refill | Signature Capability |
| --- | --- | :---: | :---: | :---: | :---: | --- |
| **1 · Origin** | Assault Rifle | `8 / s` | `8` | `1.52×` (`200` / `150 ms`) | `0.58 s` / `0.74 s` | Rapid tracking stream (`217 ms` draw); fast sight recovery for chaining consecutive hits into **Overprint**. |
| **2 · Meridian** | Precision Pistol | `4 / s` | `7` | `2.59×` (`217` / `183 ms`) | `0.44 s` / `0.56 s` | Precision hits pierce protective halos for `300` damage; holding focus tightens the **Prism** fan (`267 ms` draw). |
| **V · Noon** | Heavy Sidearm | Manual | `2` (`max 3`) | `1.70×` (`150` / `117 ms`) | Earned in combat | Instant free-time draw. Precision hits pierce halos (`300` dmg) and detonate an `11`-stud **Sunburst** wave (`200` dmg, shatters glass, refunds `2` primary cells per finish). |

- **Duet:** Score a precision finish with each primary across a single weapon switch within `1.0 s` on the room clock (standing still to aim does not burn room time). Primes an immediate **Overprint** and awards `250` base points in Night Shift.
- **Active Cell Recharge & Input Buffer:** An amber counter and higher mechanical click warn at `2` cells remaining. At `0` cells (or after leaving a partial magazine idle), your support hand swaps the dark power cell along a three-note rising cue—even while the room is frozen. Tapping fire within the final `100 ms` buffers an instant shot along your live aim the moment the cell seats.
- **Noon Charge Economy:** Rooms open with `2` Noon charges (three white rear shutters indicate remaining reserve, up to `3`). Earn `+1` charge via any primary precision finish, **Bank** rebound finish, or midair **Interception**. Emptying Noon automatically returns your previous primary.

### Automatic Mastery & Cloud Persistence

Clearing a room awards the exit gate's displayed primary **1–3 mastery marks** (`Amber` risk doors award at least `2`; chapter finales award `3`). Claim the exit by walking through or by shooting the gate's diamond once the room is clear. Performing skillful plays—breaking a **Crown**, landing `2+` precision hits, collecting an hourglass seal, scoring a **Duet**, **Chorus**, `2+` ray Prism kill, `2+` figure track sweep, or finishing via rebound, countershot, or **Sunburst**—simultaneously awards bonus marks (up to `3`) to your **other** primary.

| Grade | Threshold | Permanent Upgrade |
| --- | :---: | --- |
| **Rare** | `0` marks | Baseline factory specification. |
| **Epic** | `12` marks | **`+1` maximum energy cell** (`9` on Origin, `8` on Meridian). |
| **Solar** | `36` marks | **`+1` energy cell** and **`18%` faster empty & partial recharges**. |

> [!NOTE]
> **Monotonic Save Records (`Vault.luau` & `Session.server.luau`)**
> Studio and unpublished places store progress per session. Published experiences persist starter selection and mastery totals in a private per-player [Roblox DataStore](https://create.roblox.com/docs/cloud-services/data-stores) using a compact 13-character `D2` record. Failed reads preserve existing data, concurrent sessions merge monotonically by keeping the highest mark count per weapon, and legacy 29/35/38-character collection records migrate automatically without losing prior grades.

---

## Combat Systems

### Firing Patterns

Both primaries share their cell reserve across three switchable firing patterns. Switch patterns mid-burst to alter the very next round, or press the active pattern key again to return to **Pulse**.

| Pattern | Binding | Energy Cost | Ballistics & Tactical Behavior |
| --- | :---: | :---: | --- |
| **Pulse** | Default | `1` cell | Automatic single-ray stream. Builds hit streaks and expends stored **Overprint** or **Counter** charges. |
| **Prism** | `E` / `X` | `1` cell | Horizontal three-ray fan sharing a single cell. Holding focus with **Meridian** narrows the spread for concentrated multi-Crown or mid-range volleys. |
| **Bank** | `Q` / `LT` | `1` cell | Single wall/floor ricochet previewed by an amber guide line (turns **cyan** when aligned with a figure). **Rebounded** hits bypass gold halos and refund `2` cells on a kill. |

### Sight Readout & Threat Telegraphy

The live optical sight evaluates current geometry—penetrating intact glass panes and stopping at solid cover:

| Reticle / Cue | Meaning |
| --- | --- |
| **Red Dot** | Center ray intersects an exposed Sentinel body. |
| **Gold Dot** | Center ray is aligned for a high-damage precision hit. |
| **Cyan Dot** | Target is shielded by a **gold halo** (absorbs `1` standard hit; bypassed by rebounds, Meridian/Noon precision hits, Overprint, Corona, and Triptych). |
| **White Dot + `CROWN`** | Ray intersects the small diamond suspended inside a halo (`300` damage, shatters halo + figure, refunds `1` cell). |
| **Inward Blue Chevrons** | Shot will collide with an incoming red projectile within `0.26 s` on the room clock (**Interception**). Outer Prism diamonds also turn blue when aligned. |
| **`2 IN FAN` / `3 IN FAN` / `3 IN LINE`** | Multi-target alignment readout for **Prism**, **Corona**, and **Overprint** piercing shots. |
| **Enemy Silhouettes** | **Single horizontal slit:** standard shooter · **Three cyan-banded fins:** 3-way Prism shooter · **Jackal ears:** melee runner (shooters out of ammo shift into Jackals and rush) · **Amber glint + chime:** enemy aim locked. |

### Advanced Techniques

- **Hit Streaks & Overprint:** Four ticks beside the ammo counter track consecutive hits (halo breaks and interceptions count; misses reset). Every **4th consecutive hit**—or any midair **Interception**—refills your primary and stores **Overprint**. Your next **Pulse** pierces halos, glass, figures, and enemy projectiles (`600` dmg vs. regular figures, `300` vs. armor; `200 / 300 / 400+` escalating Night Shift line points).
- **Corona:** Scoring finishes on **two different rays of a single Prism fan** stores **CORONA READY**. Your next **Prism** spends `1` cell to fire three violet piercing rays through halos, glass, and figures (`+180` Night Shift points on the 2nd ray, `+360` on the 3rd, plus bonus mastery marks).
- **Interception & Close Call:** Shooting an incoming red round in midair refills your primary immediately and arms **Overprint**. Letting a round approach until its threat brackets turn **gold**, then ducking, jumping, or sidestepping just outside your silhouette triggers a **Close Call**—adding `1` Power segment and upgrading your next Pulse into a gold-and-mint **Counter** piercing shot (`275` base points + `100` per extra figure + bonus marks).
- **Triptych & Zenith (`X` / `L3`):** Direct finishes charge `1` of `4` Power bars; precision finishes, rebound finishes, and interceptions charge `2` (Close Calls add `1`). At `MAX` (`4/4`), press **X** to freeze the room instantly:
  - **Triptych:** Aim and tap Fire in **three directions** (press `X` before the 3rd tap to cancel free). The 3rd tap unleashes all three halo-piercing rays simultaneously at zero cell cost.
  - **Zenith:** Press **V** immediately after **X** (before marking a direction) to wind six lights (`3` pairs) into **Noon** while frozen. Alternating **Gold** (precision Sunburst) and **Blue** (halo-piercing Sunburst even on body hits) rounds fire at up to `5 / s` without touching Noon's normal reserve.
- **Cantor & Chorus:** The armored **Cantor** wears three pairs of wings (`200` armor per pair; `1` Origin precision hit or `2` body hits tears off a pair). Each broken pair interrupts the Cantor and releases a rising gold chime—shoot **1 chime** (`+1` Noon charge), **2 chimes** (arms Overprint), or **all 3 chimes** to activate **Chorus**: unlimited `∞` Pulse energy and accelerated fire rates (`10 / s` Origin, `5 / s` Meridian) for the remainder of the room, plus guaranteed extra mastery marks.
- **Glass Breaching & Aerial Hang:** Panes fracture radially from impact points on the room clock before collapsing; sprint or slide (`W` + `C`) straight through windows while firing freely. Jumping from a standstill runs the clock to the apex and suspends you midair until you shoot, steer, or hold **Flow** to land.
- **Retake & Replay Cinema:** After taking a hit, press **F** (`D-pad Down` / `Retake`) to rewind the final fraction of a second—restoring glass, cells, and hand springs while halting time with a blue chevron marking the lethal projectile (`1` per Pulse attempt; costs `1` Fold in Night Shift; disabled in one-hit Classic). On clear or loss, scrub color-coded timeline diamonds (**White** hits, **Mint** Overprints, **Violet** simultaneous multi-hits, **Amber** Close Calls/counters/rebounds/halos, **Blue** Folds/interceptions) or toggle **Best Shot**, **Clash**, and **Last Hit** dynamic cameras at `0.25×` / `Auto` / `1×`.

<details>
<summary><strong>Interactive Room Drills & Tactical Walkthroughs</strong></summary>

<br />

- **Corona & Triple-Crown Drill (*Totality*):** From Counterproof, press Right `3×` to select **Totality**, enter, and equip **Meridian** (`2`).
  1. Press `E` (**Prism**) unfocused so the fan stays wide. Align the outer diamonds on the two exposed flankers and the cyan dot on the center halo (`2 IN FAN`), tap fire, and hold `Space`.
  2. Switch back to `Pulse` (`E`) to finish the unshielded center figure as the entrance crescents glow violet (**CORONA READY**) and advance into Wave 2.
  3. Toggle `Prism` (`E`), hold focus (`Right Mouse`) from the doorway until the sight reads `3 IN FAN` across the three gold halos (or raise slightly until it reads **`3 CROWNS`**), tap once, pause to admire the three violet trails above the glass, then hold `Space` to pierce the entire formation in a single chord.
- **Three-in-Line Overprint (*Skyline*):** From the title press Left `2×` to enter **Skyline** (which opens with Overprint primed). Step right onto the brass diamond, turn left until all three opening figures align (`3 IN LINE`), tap fire once through two glass panes, freeze after the first shatter, then hold **Flow** and inspect the side-tracking camera in **Best Shot**.
- **Dual-Track Light Sweep (*Whiteout*):** From the title press Left `1×` to enter **Whiteout**. Shoot the suspended gold diamond signal on the left, advance time briefly (`Space`), and freeze as the moving light front shatters glass, sweeps incoming red rounds (`+1` cell each), deals `200` damage along the track, and primes Overprint.
- **Interception, Close Call & Retake (*Lightwell*):**
  - *Intercept:* Hold `Space` for `~1.2 s` from spawn until the center figure fires, release `Space`, click at **Fire to Intercept**, and tap `Space` to suspend the shattered red shell inside the blue ring.
  - *Close Call & Retake:* Let the opening shot hit you, press `F` (**Retake**), then at **Time Held** hold `C` (Duck) and tap `Space`—turning the fatal round into an overhead **Close Call** and priming a **Counter** shot.

</details>

---

## Game Modes & Arenas

### Modes

1. **Pulse (Standard Arenas):** Pick any of the seven individual rooms, clear three waves with your full two-gun + Noon loadout, and claim the illuminated exit by walking through or shooting its floating diamond. Best room-clock clear times persist for the session.
2. **Night Shift (`N` on Title):** Endless 5-room chapters drawn from all eight architectural spaces (opening in **Loom**).
   - **Spatial Fold (`F`):** Press `F` to place a floor mark, push out to fire or grab a spinning gold **hourglass seal** (`+1` Fold; `3` seals in a chapter unlock a 3rd perk choice), and press `F` again to snap back to your mark while projectiles stay in motion (pressing `F` on the mark cancels free; an enemy standing on the mark blocks return).
   - **Route Gates & Remote Gate Shots:** Once the floor is clear and the last enemy round is gone, a diamond appears over each exit door. Walk through either door—or release Fire, aim at a gate's diamond (penetrates glass; blocked by solid cover or an active gold chime in front), and press Fire again to claim that route at **zero cell cost** without disturbing precision streaks or stored pattern charges. On floors `1–4` of a chapter, hitting the **small mint center** of a gate's diamond carries **`+1` Power segment** into the next room (preserved across retries; resets on the next chapter). Step through or shoot either the **Blue Door** (swift relief, standard scoring) or the **Amber Door** (scarab relief, **`2×` room points**, higher mastery payouts, and extra **Cantor** encounters in rooms 2 or 4):

     | Blue Door (Standard) | Amber Door (`2×` Points · High Risk) |
     | --- | --- |
     | **Relay** — Standard encounter rules. | **Halo** — Every figure spawns with a protective gold ring. |
     | **Tempo** — Shorter intervals between enemy volleys. | **Prisms** — Every ranged Sentinel fires a three-way spread. |
     | **Glass** — Additional breakable glass screens divide the floor. | **Overlap** — Next wave deploys while one figure remains standing. |

   - **Scoring, Bosses & Chapter Codes:** Chain kills within `1.65 s` of room time to build up to a **`×5` multiplier** (halos, interceptions, and seals sustain the timer; standing still never decays it). Every 3rd room features the **Cantor**; every 5th room is a 4-wave chapter finale guarded by the **Curator** (`600` armor, `6` orbiting facets, phase-two `5`-ray fans at half armor) followed by a chapter perk draft (*Two Folds per room*, *2.8 s chain window*, *+4 energy cells*, or *+1 cell per shooting kill*).
   - **Shareable 10-Digit & Daily UTC Codes (`V` on Title):** Copy the 10-digit checksummed chapter ticket from the menu, enter any route code (e.g., `0001522509` for *Loom → Roller Room* via the Amber gate), or select **Get Daily Code** for a seeded opening that rotates at `00:00 UTC`.
3. **Classic (`Z` on Title):** Switches the seven individual rooms to traditional empty-handed Superhot-style rules—disarm figures with melee strikes, snatch airborne weapons, throw empties to stagger threats, and clear in one hit without Retake. Best times are tracked separately.

### Arena Directory

| Arena | Architectural Space | Signature Tactical Opening |
| --- | --- | --- |
| **Loom** *(Night Shift)* | Weaving hall with lateral lanes & low tension beds | Drop a **Fold** mark (`F`), breach the center glass, leap for the hourglass seal, and snap back. |
| **Counterproof** | Print gallery with folio stacks & stone plinths | Break the opening **Crown** diamond, pivot left for a **Duet** or **Sunburst** double catch. |
| **Roller Room** | Long press hall between printing cylinders | Shatter the **Cantor's** three wing pairs and ring all three gold chimes to unlock `∞` **Chorus**. |
| **Lightwell** | Exposed central crossing with screened perimeter | Duck an incoming gold-bracket round for a **Close Call** countershot or clash rounds midair. |
| **Totality** | Broken ring of obelisks beneath a moving orrery | Fire a wide **Prism** across the outer flankers to bank **Corona** for Wave 2's triple-halo formation. |
| **Flyleaf** | Bindery hall spanned by two long shortcut tables | Sprint, jump, and freeze at the apex above the binding table to clear panes from midair. |
| **Whiteout** | Dual-lane alpine express corridor with rail signals | Shoot the suspended gold track diamond to sweep glass, enemy shots, and figures on the room clock. |
| **Skyline** | Exterior freight lift ascending the printworks | Step onto the right brass diamond and thread one **Overprint** through two windows and three figures. |

---

## Controls Reference

### Core Combat & Movement

| Action | Keyboard & Mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move / Look | `WASD` / `Mouse` | `Left Stick` / `Right Stick` | Drag left / right screen half |
| Fire (tap or automatic hold) | `Left Click` | `RT` | `Fire` |
| Hold Focus (optic zoom) | `Right Mouse` | `LB` | `Aim` |
| Flow (advance time without firing) | Hold `Space` | Hold `A` | Hold `Flow` |
| Jump (freeze at apex when still) | `Left Shift` | `RB` | `Jump` |
| Duck / Slide while sprinting | Hold `C` | Hold `R3` | Hold `Duck` |
| Equip Origin / Meridian | `1` / `2` or `Mouse Wheel` | `D-pad Left` | Tap spare gun |
| Draw or stow Noon | `V` | `D-pad Right` | `Noon` / stored pattern |
| Toggle Prism / Bank pattern | `E` / `Q` | `X` / `LT` | `Prism` / `Bank` |
| Arm or cancel Triptych (`MAX` Power) | `X` | `L3` | `Power` / `Cancel` |
| Wind Zenith into Noon (`MAX` Power) | `X`, then `V` | `L3`, then `D-pad Right` | `Power`, then `Zenith` |
| Mark, cancel, or return Fold / Retake | `F` | `D-pad Down` | `Mark` / `Fold` / `Retake` |
| Classic attack / grab / throw | `Click` / `E` / `Q` | `RT` / `X` / `LT` | `Attack` / `Grab` / `Throw` |

<details>
<summary><strong>Menu, Loadout, HUD, Telemetry & Replay Controls</strong></summary>

<br />

| Action | Keyboard & Mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Start or resume Night Shift | `N` | `D-pad Up` | `Night Shift` / `Resume` |
| Toggle Pulse / Classic on title | `Z` | `L3` | Tap mode name |
| Select room or chapter perk | `Left` / `Right Arrows` | `D-pad Left` / `Right` | Tap arrows |
| Enter room, skip replay, or continue | `Left Click` | `RT` | Tap |
| Open / close Loadout (`Vault`) | `G` | `View / Select` | `Gear` / `Back` |
| Choose starter / Rotate 3D preview | `Arrows` + `Enter` / `R` | `D-pad` + `A` / `Y` | `Gun` + `Start with` / Tap model |
| Inspect weapon while time is stopped | `T` | `D-pad Up` | Tap ammo count |
| Toggle Minimal / Full HUD | `H` | `X` in Gear | `HUD` in Gear |
| Toggle live frame-budget profiler | `P` | — | — |
| Open Night Shift code keypad / Load | `V` / `0–9`, `Backspace`, `Enter` | `LB` / `D-pad`, `A`, `X`, `LB` | `Code` / Keypad / `Load` |
| Restart room / Return to title | `R` / `M` | `Y` / `B` | `Retry` / `Menu` |
| Review Last Hit or full Replay | `V` | `LB` | `Last Hit` / `Replay` |
| Toggle Best Shot / Return to Full replay | `E` | `X` | `Best Shot` / `Full` |
| Pause / Step impacts / Speed (`0.25×`·`Auto`·`1×`) | `Space` / `Left`·`Right` / `V` | `A` / `D-pad Left`·`Right` / `LB` | `Pause` / `Prev`·`Next` / `Speed` |

</details>

---

## Engine Architecture

```mermaid
flowchart LR
  subgraph Shared["src/shared · Deterministic 120 Hz Core"]
    Director["Director · Levels · Gate<br/>8 Arenas · NightShift Codes"]
    Combat["Combat · Navigation · Trace<br/>120 Hz Kinematics · Crossing"]
    TimeTape["Replay & Retake<br/>2,700-Sample Ring · 16 Snapshots"]
    Handling["Handling · Holster · Lens<br/>Optic Curves · Vault Records"]
  end

  subgraph Client["src/client · Procedural Presentation & 120 Hz Hand Clock"]
    Input["Controls & Main<br/>KBM · Gamepad · Touch"]
    Viewmodel["Viewmodel · Shoulder · Discharge<br/>GunShapes · EditableMesh · Optic"]
    World["Room · Art · Gait · Sentinel<br/>Glass · Fragments · GateLight"]
    UX["Minimal & Full HUD · Angle<br/>Spatial Wall-Reflection Audio"]
  end

  subgraph Server["src/server · Persistence"]
    Session["Session.server.luau<br/>DataStore Monotonic Merge"]
  end

  Input --> Director
  Director --> Combat
  Combat --> TimeTape
  Handling --> Combat
  Combat --> World
  Handling --> Viewmodel
  TimeTape --> UX
  TimeTape --> World
  Director <-->|"AnteMotumVault RemoteEvent"| Session
```

### Procedural Meshes, Kinematics & Audio

- **First-Person Silhouette & `EditableMesh` Pipeline (`GunShapes.luau`, `EmitterShell.luau`, `Foreground.luau`):** Renders solid-part silhouettes immediately, then builds high-detail procedural meshes on demand (`9,880` triangles across 2 meshes for **Origin**, `5,640` across 3 for **Meridian**, `5,692` across 2 for **Noon`). Partial failures release cleanly back to solid geometry. Near walls or figures, `Foreground.luau` seamlessly transfers hands, spent cells, and sight marks into a synchronized transparent viewport so barrels never clip into geometry while keeping hitscan rays true to the simulation.
- **Independent Wrist, Shoulder & Optic Solvers (`Handling.luau`, `Shoulder.luau`, `Discharge.luau`, `Lens.luau`):** Separate 120 Hz springs govern wrist recoil, shoulder follow-through, stride cadence, sleeve cuff roll (`Sleeve.luau`), and physical cell reloads (`Cell.luau`). Reversing focus mid-lift preserves incoming wrist and lens velocity and blends back onto the optical curve within `75 ms` without shifting firing deadlines. At 720p, a `0.32 rad × 0.168 rad` turn over `200 ms` keeps sight-housing drift consistent (`~8.5 px`) across simulated `20, 30, 60, 120, and 240 Hz` frame rates.
- **Articulated Crimson Sentinel & Fracture Pool (`SentinelData.luau`, `Gait.luau`, `Fall.luau`, `Glass.luau`, `Fragments.luau`):**
  - Retargets walk/run locomotion onto a **16-section articulated rig** simplified from `774,548` down to `3,452` triangles (shared across all active figures using an 8-color vertex palette plus 24-face shatter shells).
  - An optional second pass (`OrnamentData.luau`, `3,558` triangles across 5 shared templates) adds fracturing **Prism** and **Jackal** crests, sand-pouring **Hourglass** seals, and animated **Swift** and **Scarab** gate reliefs.
  - `Glass.luau` slices panes radially from the exact impact point into up to `52` spinning triangular shards (`32` in light mode), sharing a priority-recycled `320`-wedge pool (`Fragments.luau`) with shattering Sentinels and `Sunburst.luau` / `Interception.luau` shock rings.
- **Spatial Wall-Reflection Audio (`Audio.luau`):** Synthesizes distinct weapon voices, pitch-varied impacts, six-voice early reflections measured against nearby walls, and Doppler pitch falloff on the nearest incoming projectile within `12` studs—suspending cleanly on time-stop and silencing on replay seeks.
- **Adaptive Frame-Budget Governor (`Meter.luau`, `P` Key):** Samples 1-second frame windows (`FPS`, `P95` frame interval, client callback ms, active quality tier). Two sustained slow windows automatically scale new effects to light mode (`184` max fragments, `2` flash lights); five smooth `60 Hz` (`16.7 ms`) windows restore full budgets (`320` fragments, `6` lights) without altering the 120 Hz simulation or hit registration.

<details>
<summary><strong>Offline Blender 5.3.1 Asset Regeneration & SHA-256 Source Checksums</strong></summary>

<br />

Normal builds require neither Blender nor external `.glb` files—all geometry is checked into `src/client/SentinelData.luau` and `src/client/OrnamentData.luau`. For published Roblox experiences, enable **Mesh / Image APIs** in Experience Settings to activate `EditableMesh` detail (otherwise the solid-primitive fallback rig runs automatically).

To regenerate the checked-in Luau geometry tables from the original Meshy `.glb` sources using **Blender 5.3.1**:

```sh
# Regenerate src/client/SentinelData.luau
blender -b --factory-startup --python-exit-code 1 -P tools/sentinel.py -- "/path/to/Meshy_AI_Crimson_Sentinel_20261212_texture.glb"

# Regenerate src/client/OrnamentData.luau (folder containing prism.glb, jackal.glb, hourglass.glb, swift.glb, scarab.glb)
blender -b --factory-startup --python-exit-code 1 -P tools/ornaments.py -- "/path/to/Ante-Motum-Meshy"
```

| Source Asset | Pinned SHA-256 Digest Enforced by Build Script |
| --- | --- |
| `Meshy_AI_Crimson_Sentinel_20261212_texture.glb` | `6de6f24d57458aa4c628768bfcbc2acce2f42a8dfb718bbb080b7bb95ba1832c` |
| `prism.glb` | `5a068cdd1eccce544e943ba645bf6a9e61ab24016935ac13ccfff9206b5fb1c4` |
| `jackal.glb` | `3f876c6f4fb795ef8174151878134b0c90d65c114bfaece016eaee4cee2a80c0` |
| `hourglass.glb` | `699c69bde4aebbf383350d3da03339e85bfa3ec2034289ea1417ad300af84f00` |
| `swift.glb` | `3c9a3e5bfaf2fcbd0a83cdc942a157076081effe5e0e1a123295da868bd5d588` |
| `scarab.glb` | `56ca135eb15095fefcde52ee0d62b428b9974ff23a17059e11ec3b99b0b2a005` |

</details>

### Repository Layout

| Path | Responsibility |
| --- | --- |
| `default.project.json` | Rojo project tree mapping `ReplicatedStorage.AnteMotum`, `ServerScriptService.Session`, and `StarterPlayerScripts.AnteMotum`. |
| `src/shared/` | Pure simulation & rules (`Combat`, `Navigation`, `Gate`, `Levels`, `NightShift`, `Director`, `Trace`, `Crossing`, `Flight`, `Handling`, `Holster`, `Lens`, `Replay`, `Retake`, `Vault`, `Meter`). |
| `src/client/` | Procedural arenas, `EditableMesh` & solid weapons/Sentinels, 120 Hz viewmodel springs, `GateLight` exit targets, Minimal/Full HUD, replay cameras, and spatial audio (`40` modules). |
| `src/server/` | `Session.server.luau` — characterless solo setup and coalesced, monotonic `DataStoreService` persistence. |
| `tests/` | `40` deterministic Luau simulation suites (`5–240 Hz`), `19` Lune packaged-client integration suites (`tests/client/`), and autonomous pilots (`tests/support/`). |
| `tools/` | `check.py` reproducible SHA-256-pinned build/test harness, plus `sentinel.py` and `ornaments.py` offline Blender bakers. |

---

## Build & Verification

`python3 tools/check.py` executes the full deterministic verification pipeline on macOS, Linux (`x86_64`), and Windows:

1. **Pinned Toolchain Fetch:** Downloads and SHA-256-verifies **Luau `0.749`**, **Rojo `7.7.1`**, and **Lune `0.11.2`** (or uses local `LUAU_BIN_DIR`, `ROJO`, and `LUNE` environment overrides for offline builds).
2. **Bytecode Compilation & Static Analysis:** Compiles all Luau sources and tests with `luau-compile` and runs `luau-analyze` across shared simulation modules and test suites.
3. **Multi-Rate Simulation Suites (`5–240 Hz`):** Runs all `40` standalone Luau suites—clearing all seven arenas in both **Classic** and **Pulse** with each primary across `30, 60, and 144 Hz`, verifying `225` sight-vs-flight interception contacts, remote gate diamond exits & Power carryover, mid-lift optical reversals, glass breaches, Crown/Corona/Overprint scoring, Retake branching, and Vault save migrations.
4. **Place Packaging & Source Integrity:** Builds `inspect.rbxlx` and `dist/Ante-Motum.rbxl` via Rojo, asserting that every packaged `LocalScript`, `Script`, and `ModuleScript` matches `src/` byte-for-byte (`56` scripts).
5. **Simulated Client Playthroughs (`Lune`):** Executes `tests/client/smoke.luau` (`19` client suites) directly against the built `dist/Ante-Motum.rbxl` place—exercising keyboard/mouse, gamepad, and touch across six viewports (`568×320` to `1024×768`), closed-edge mesh winding, partial `EditableMesh` allocation fallbacks, wrist/cuff kinematics, and full replay seeking.

### Targeted Test Commands

```sh
# Full build, static analysis, 59 test suites, and dist/Ante-Motum.rbxl packaging
python3 tools/check.py

# Run the packaged-place Lune client integration suite standalone
lune run tests/client/smoke.luau

# 100-room Night Shift autonomous runs (Duet switching / remote gate shots / Noon paired reserve)
luau tests/shift.luau -a duet
luau tests/shift.luau -a gates
luau tests/shift.luau -a paired

# 61+ simulation-minute Night Shift endurance soak (routes, retries, perks & 10-digit chapter codes)
luau tests/shift.luau -a endurance
```
