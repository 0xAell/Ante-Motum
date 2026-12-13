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

**17:59. Nobody at the Office of Hours has clocked out.** Mara Vale has left her coat on a chair. She has three minutes to catch her bus. You punch one card and hear two clicks.

Press **N** for **Night Shift**. Walk up to the returns window. Watch the blind to the right of the lift. When Mara answers the second click, press **Q** to ring the bell. Watch what happens to her coat. The lift is already open if you’d rather get moving.

![The returns window, the second clerk, the dispatch board and the last train](docs/relief.jpg)

*An offline preview of the new scenes, rendered from the packaged place. [Read the story and pacing notes](docs/narrative.md) for spoilers and a playtest route.*

![Eight departments of the Office of Hours, from Reception to Payroll](docs/office.jpg)

*Offline views of the packaged place with the HUD and first-person model hidden. The top row shows Reception, Copy Room, Atrium and Boardroom. Below are Records, Lift, Shuttle and Payroll.*

Look up in Reception. The clock between the two pylons reads 17:59. You can see it again across the Atrium and from the glass Lift. Outside, the staff train stops on the viaduct when you stop moving. Inside, the light through each open door gives away the next floor. [Explore the light and architecture of the Office of Hours](docs/environment.md).

Ante Motum is a single-player Roblox shooter. Moving runs the clock. Stop to line up a shot while red figures and flying glass hang in the air. A tap advances the room briefly. Hold fire to sustain a burst, then let go and stand still to freeze the action. Hold **Flow** to advance time without shooting.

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

**Start the story with N.** Walk across the line to process the card, then through the lift. You can also tap **Space** twice. The captions stay up while you look around. Press **R** to go straight into the room. For a single fight, choose a department on the title screen.

> [!TIP]
> **First 60 Seconds in Reception**
> - Click **Enter** on **Reception**. You carry two primaries from the start: **Origin** (`1`, matte-black assault rifle) and **Meridian** (`2` or mouse wheel, precision pistol), plus **Noon** (`V`, heavy reserve pistol).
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

Clearing a room awards the exit gate's displayed primary **1–3 mastery marks** (`Amber` risk doors award at least `2`; chapter finales award `3`). Claim the exit by walking through or by shooting the gate's diamond once the room is clear. Performing skillful plays—breaking a **Crown**, landing `2+` precision hits, earning a timecard stamp, scoring a **Duet**, **Chorus**, `2+` ray Prism kill, `2+` figure track sweep, or finishing via rebound, countershot, or **Sunburst**—simultaneously awards bonus marks (up to `3`) to your **other** primary.

| Grade | Threshold | Permanent Upgrade |
| --- | :---: | --- |
| **Rare** | `0` marks | Baseline factory specification. |
| **Epic** | `12` marks | **`+1` maximum energy cell** (`9` on Origin, `8` on Meridian). |
| **Solar** | `36` marks | **`+1` energy cell** and **`18%` faster empty & partial recharges**. |

> [!NOTE]
> **Monotonic Save Records (`Vault.luau` & `Session.server.luau`)**
> Studio and unpublished places keep progress for the current session. A published experience saves your starter, mastery, timecards and pin in a private [Roblox DataStore](https://create.roblox.com/docs/cloud-services/data-stores). The first clock-out upgrades the 13-character `D2` prefix to `D3` with one pin and eight two-digit stamp fields. Earlier collection records stay intact as a suffix. Concurrent saves keep the higher mastery total for each gun and combine stamps by floor. Failed reads leave stored data untouched.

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

### When the room stops

![Sheets above the Records counter, a close pass in the Atrium, and a Boardroom interception followed by a Crown](docs/suspended.jpg)

*Each pair shows a different way to read time. These offline views predate the new office lighting.*

In **Records**, walk up to the first counter and fire through the glass. Tap **Flow** to lift the loose forms, then let go. Look to the side and you can see the bend in each page. A sheet fades when it gets in the way of your aim.

In **Atrium**, hold **Flow** until the first red shot leaves the far doorway. Watch the pale rim and the two arcs around it. The blue marks spread apart as it comes closer. Step aside and turn to watch it pass, or meet it head-on for an **Interception** like the one in **Boardroom**.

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

- **Corona & Triple-Crown Drill (*Boardroom*):** From Reception, press Right `3×` to select **Boardroom**, enter, and equip **Meridian** (`2`).
  1. Press `E` (**Prism**) unfocused so the fan stays wide. Align the outer diamonds on the two exposed flankers and the cyan dot on the center halo (`2 IN FAN`), tap fire, and hold `Space`.
  2. Switch back to `Pulse` (`E`) to finish the unshielded center figure as the entrance crescents glow violet (**CORONA READY**) and advance into Wave 2.
  3. Toggle `Prism` (`E`), hold focus (`Right Mouse`) from the doorway until the sight reads `3 IN FAN` across the three gold halos (or raise slightly until it reads **`3 CROWNS`**), tap once, pause to admire the three violet trails above the glass, then hold `Space` to pierce the entire formation in a single chord.
- **Three-in-Line Overprint (*Lift*):** From the title press Left `2×` to enter **Lift** (which opens with Overprint primed). Step right onto the blue diamond, turn left until all three opening figures align (`3 IN LINE`), tap fire once through two glass panes, freeze after the first shatter, then hold **Flow** and inspect the side-tracking camera in **Best Shot**.
- **Dual-Track Light Sweep (*Shuttle*):** From the title press Left `1×` to enter **Shuttle**. Shoot the suspended gold diamond signal on the left, advance time briefly (`Space`), and freeze as the moving light front shatters glass, sweeps incoming red rounds (`+1` cell each), deals `200` damage along the track, and primes Overprint.
- **Interception, Close Call & Retake (*Atrium*):**
  - *Intercept:* Hold `Space` for `~1.2 s` from spawn until the center figure fires, release `Space`, click at **Fire to Intercept**, and tap `Space` to suspend the shattered red shell inside the blue ring.
  - *Close Call & Retake:* Let the opening shot hit you, press `F` (**Retake**), then at **Time Held** hold `C` (Duck) and tap `Space`—turning the fatal round into an overhead **Close Call** and priming a **Counter** shot.

</details>

---

## Game Modes & Arenas

### Modes

1. **Pulse (Standard Arenas):** Pick any of the seven individual rooms, clear three waves with your full two-gun + Noon loadout, and claim the illuminated exit by walking through or shooting its floating diamond. Best room-clock clear times persist for the session.
2. **Night Shift** (`N`) starts at the returns window. The first case takes you into **Payroll**. The same window opens on the service platform after floor three. Your choice of exit still decides where the lift goes.
   - **Use a Fold.** Press **F** to mark the floor, fire through the glass, step out to the side and press **F** again to return. Only you move back. Everything you set in motion stays in play. A figure standing on the mark blocks the return. Pressing F near the mark cancels it for free.
   - **Choose your next floor.** Each door previews the department, rule, shooting objective and mastery reward. Once the last hostile shot is gone, walk through a door or release Fire and shoot its diamond. A gate shot costs no cells and preserves your streak and pattern charges. It passes through glass. Solid cover and hanging chimes can block it. On floors 1–4, hit the mint center for **+1 Power** on the next floor, including retries. The blue swift offers standard scoring. The amber scarab doubles room points, offers at least two marks and adds a Cantor on floors two and four.

     | Blue Door (Standard) | Amber Door (`2×` Points · High Risk) |
     | --- | --- |
     | **Relay** — Standard encounter rules. | **Halo** — Every figure spawns with a protective gold ring. |
     | **Tempo** — Shorter intervals between enemy volleys. | **Prisms** — Every ranged Sentinel fires a three-way spread. |
     | **Glass** — Additional breakable glass screens divide the floor. | **Overlap** — Next wave deploys while one figure remains standing. |

   - **Scoring and bosses.** Chain finishes within `1.65 s` of room time to build a multiplier up to **×5**. Halos, interceptions and stamps keep the chain alive. Stopping holds the timer. The Cantor appears on floor three. The Curator guards the fourth wave of floor five with `600` armor and six orbiting facets. At half armor it switches to five-ray fans.
   - **Chapter codes.** Return to the title with `M` and press `N` to resume the current floor during the session. Save the ten-digit code displayed on the menu to reload that chapter with its starting perk and a fresh score. `V` opens the keypad. **Get Daily Code** changes at `00:00 UTC`.
3. **Classic (`Z` on Title):** Switches the seven individual rooms to traditional empty-handed Superhot-style rules—disarm figures with melee strikes, snatch airborne weapons, throw empties to stagger threats, and clear in one hit without Retake. Best times are tracked separately.

### The returns window

Two short, playable scenes frame each of eight cases. At the first window, a red copy picks up the clerk’s habits a fraction late. On the platform after floor three, a colleague answers over the intercom. Look for a light above the lift and a new notice behind the clerk. Dialogue is captioned. The counter and lift make spatial sounds. There is no voice track.

**Ring once, then watch.** As soon as the second caption appears, press **Q** or right-click, pull **LT**, or tap **Bell**. The whole exchange plays automatically. Use **Next** to speed it up or **Back** on the last line to restore the clue. Ring again to replay it. All 17 conversations are optional, including one at the last stop. You can enter the lift mid-sentence.

![Mara, Ivo, Rina, Tom, Emi, Nia, Lev and Ada at the returns window](docs/cast.jpg)

*The night staff in case order. These frames come from an offline render of the packaged game. [Meet the clerks and try their case codes](docs/narrative.md#eight-ways-back-in).*

The story clock pauses when focus leaves the game. Returning from the menu with **N** restores your position and the conversation during that session. A retry in the room goes straight back to the fight. Chapter codes restart at the beginning of a case. They do not carry over progress inside a scene.

After the eighth employee’s fifth floor, choose a perk and take the **Last Train**. The office has one more stop. Continue into **Overtime** for further routes, cards and rewards without repeat conversations. Loading a ninth chapter code starts directly in Overtime.

### Timecards

**Clock in.** The first encounter is Payroll. Eight employee files rotate in order. Look for a personal item on a desk behind the glass. After each clear, read the new line above the doors. On floor five the clock finally reaches 18:00, and the results screen tells you what happened to that employee. The next person is still inside.

**Play Mara’s route.** From the title screen press **V**, enter `0001522509` and load. This starts a fresh run and replaces any current shift. From Payroll, take **blue → amber → blue → amber** to visit Atrium, Shuttle, Boardroom and Copy Room. Try landing two precision hits in Payroll, Atrium and Boardroom. At the end, either gate takes you to the perk choice.

**Earn stamps.** The top of the screen shows the current shooting objective. In Payroll, land two precision hits. The time clock punches your card automatically, the hourglass disappears and you gain a Fold and 300 base points. You can finish the floor even if you miss a stamp. Shoot a gate or walk through to bank your rewards. Every floor has a walking route.

| Floor | Stamp objective |
| --- | --- |
| 1 | Two precision hits on a new run. Later files follow the chosen door. |
| 2 and 4 | Blue offers precision hits, a streak or Noon finishes. Amber asks for a Bank finish, two figures in one Prism fan or a Duet. |
| 3 | Break two gold chimes in the Cantor encounter. |
| 5 | Chain four hits, finish twice with Noon or intercept a shot. |

**Three stamps in one chapter** unlock a third perk choice. A gold star marks it on the results screen. The rare option rotates between starting each floor with Overprint, two Power segments or Corona. The two standard choices draw from extra Folds, longer chains, extra cells and restoration on kills. Choose one with the arrows and press **Next Shift**.

#### The files in Personnel

Clocking someone out earns their card, even if you missed every stamp. Press **N** on the results screen to see it, or open **Gear → Timecards** with **G** then **V**. Pin one card. Its perk applies when you start or retry a Night Shift floor. Changing it during a fight leaves that attempt and its Retake intact.

![Mara’s clock-out, her filed card, and Last Bus activating on the next shift](docs/timecards.jpg)

*Mara earned stamps on floors one, two and four. Her card now follows you into Ivo’s shift. These offline views use the earlier office lighting.*

| Employee | Card | What triggers it | What you gain |
| --- | --- | --- | --- |
| Mara Vale | Last Bus | Precision finish | Overprint |
| Ivo Chen | Return Ticket | Bank finish | Corona |
| Rina Okafor | Birthday Wish | Crown hit with either primary | Sunburst |
| Tom Rios | Spare Key | Halo break | One Fold |
| Emi Tan | Second Cup | Interception | Full Power |
| Nia Reed | Double Feature | Duet | Sunburst |
| Lev Ivic | Extra Time | Close Call | Corona |
| Ada Pike | Two Signatures | Two finishes with one Prism fan | Overprint |

The small tab beside your score shows the file number and remaining uses. Each card works **once per floor**. Clock out again with a stamp on a missing floor to fill that space permanently. All five spaces turn the card **gold**, giving you two uses per floor, at most one in each wave. If Overprint, Corona or full Power is already available, you keep the use.

To return to a file, open Timecards from the title, select an issued card and press **R**. Check the code before loading. **Back** keeps your current run. **Load** replaces it with a fresh score at the start of that employee’s shift in Payroll. Your collection stays with you.

### Arena Directory

| Arena | Architectural Space | Signature Tactical Opening |
| --- | --- | --- |
| **Payroll** *(Night Shift)* | Cobalt walls, pale counters and a moving mail sorter | Mark a Fold and land two precision hits through the glass for your first stamp. |
| **Reception** | Sunlit visitor hall, orange fascia and a view of the staff railway | Break the opening **Crown** diamond, then turn left for a **Duet**. |
| **Copy Room** | A lime band above glass partitions, pneumatic tubes and a row of copiers | Break three pairs of wings and shoot the gold chimes to unlock **Chorus**. |
| **Atrium** | Two gold galleries and a high window onto the clock | Earn a **Close Call** or intercept a shot across the central crossing. |
| **Boardroom** | Slanting evening light between walnut cabinets | Fire a wide **Prism** across the outer figures to bank **Corona** for wave two. |
| **Records** | Numbered file bays under a low grid of fluorescent panels | Move around either end of the counter to open a sightline through the glass. |
| **Shuttle** | A blue carriage passing the last lit offices | Hit the gold signal to sweep a lane of glass, incoming shots and figures. |
| **Lift** | A glass elevator rising past steel braces and the clock tower | Step onto the blue diamond and thread one **Overprint** through two windows and three figures. |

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
| Process card, then enter lift | Walk forward or tap `Space` twice | Left stick or tap `A` twice | Left stick or tap `Use` twice |
| Ring after reply / next line / back | `Q` or `Right Click` | `LT` | `Bell` / `Next` / `Back` |
| Skip current conversation | `R` | `Y` | `Skip` |
| Start or resume Night Shift | `N` | `D-pad Up` | `Night Shift` / `Resume` |
| Toggle Pulse / Classic on title | `Z` | `L3` | Tap mode name |
| Select room or chapter perk | `Left` / `Right Arrows` | `D-pad Left` / `Right` | Tap arrows |
| Enter room, skip replay, or continue | `Left Click` | `RT` | Tap |
| Open / close Loadout (`Vault`) | `G` | `View / Select` | `Gear` / `Back` |
| Open a card at clock-out | `N` | `D-pad Up` | Card beside the clock |
| Open Timecards from Gear | `V` | `LB` | `Timecards` |
| Select / pin or unpin | `1–8` or arrows / `Enter` | `D-pad` / `A` | File number / `Pin` or `Unpin` |
| Revisit a filed shift from the title | `R` then `Enter` | `Y` then `LB` | `Revisit` then `Load` |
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
  - An optional second pass (`OrnamentData.luau`, `3,558` triangles across 5 shared templates) adds fracturing **Prism** and **Jackal** crests, a sand-pouring **Hourglass** at the punch station, and animated **Swift** and **Scarab** gate reliefs.
  - `Glass.luau` slices panes radially from the exact impact point into up to `52` spinning triangular shards (`32` in light mode), sharing a priority-recycled `320`-wedge pool (`Fragments.luau`) with shattering Sentinels and `Sunburst.luau` / `Interception.luau` shock rings.
- **Spatial Wall-Reflection Audio (`Audio.luau`):** Synthesizes distinct weapon voices, pitch-varied impacts, six-voice early reflections measured against nearby walls, and Doppler pitch falloff on the nearest incoming projectile within `12` studs—suspending cleanly on time-stop and silencing on replay seeks.
- **Loose forms and flight trails** — `Paper.luau` records one impulse per stack, after checking cover and glass. `Looseleaf.luau` folds each page around a hinge and reconstructs it from the room clock during replay and Retake. `Slipstream.luau` shares up to 28 parts between the two nearest incoming flights. Reduced detail draws two sheets per stack and one seven-piece arc.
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
| `src/shared/` | Pure simulation & rules (`Combat`, `Navigation`, `Gate`, `Levels`, `NightShift`, `Timecard`, `Relief`, `Director`, `Trace`, `Crossing`, `Flight`, `Handling`, `Holster`, `Lens`, `Replay`, `Retake`, `Vault`, `Meter`). |
| `src/client/` | `Concourse`, `Returns`, `Clerk` and `Gestures` stage the conversations. `Archive` draws the eight personnel files. `Office`, `Pavilion`, `Operations` and `Furnishings` build the rooms. `Daylight`, `District` and `Passage` handle light, the skyline and doorways. `Express` and `Skyline` animate the shuttle and lift. The client also handles meshes, first-person motion, `GateLight` targets, HUD, replay cameras and spatial audio. |
| `src/server/` | `Session.server.luau` — characterless solo setup and coalesced, monotonic `DataStoreService` persistence. |
| `tests/` | `43` deterministic Luau simulation suites (`5–240 Hz`), `23` Lune client test files (`tests/client/`), and autonomous pilots (`tests/support/`). |
| `tools/` | `check.py` reproducible SHA-256-pinned build/test harness, plus `sentinel.py` and `ornaments.py` offline Blender bakers. |

---

## Build & Verification

`python3 tools/check.py` executes the full deterministic verification pipeline on macOS, Linux (`x86_64`), and Windows:

1. **Pinned Toolchain Fetch:** Downloads and SHA-256-verifies **Luau `0.749`**, **Rojo `7.7.1`**, and **Lune `0.11.2`** (or uses local `LUAU_BIN_DIR`, `ROJO`, and `LUNE` environment overrides for offline builds).
2. **Bytecode Compilation & Static Analysis:** Compiles all Luau sources and tests with `luau-compile` and runs `luau-analyze` across shared simulation modules and test suites.
3. **Multi-Rate Simulation Suites (`5–240 Hz`):** Runs all `43` standalone Luau suites—clearing all seven arenas in both **Classic** and **Pulse** with each primary across `30, 60, and 144 Hz`, verifying `225` sight-vs-flight interception contacts, remote gate diamond exits & Power carryover, mid-lift optical reversals, glass breaches, Crown/Corona/Overprint scoring, Retake branching, and Vault save migrations.
4. **Place Packaging & Source Integrity:** Builds `inspect.rbxlx` and `dist/Ante-Motum.rbxl` via Rojo, asserting that every packaged `LocalScript`, `Script`, and `ModuleScript` matches `src/` byte-for-byte (`75` scripts).
5. **Simulated Client Playthroughs (`Lune`):** Executes `tests/client/smoke.luau` (`23` client test files) directly against the built `dist/Ante-Motum.rbxl` place—exercising keyboard/mouse, gamepad, and touch across six viewports (`568×320` to `1024×768`), closed-edge mesh winding, partial `EditableMesh` allocation fallbacks, wrist/cuff kinematics, and full replay seeking.

The story tests cover all 16 visits and the last stop. `tests/dialogue.luau` plays all 52 optional lines at six update rates and checks manual advances, interruptions, replay and pauses. The packaged client tests cover the machines, notices, listener reactions, Ivo’s wave, the coat’s staff badge, menu resume and caption placement in portrait and landscape. The chapter tests verify that a code cannot skip to the ending.

The architecture checks build 23 rooms, including both orientations of all eight Night Shift departments. They sample 39 openings at three heights, check the lighting after leaving each room, and run the train and clock forward, backward and through a freeze.

The paper tests cover 10,752 trajectories, including desk and floor landings. The packaged client tests freeze the action, seek backward, switch detail and retry to check that the same pages and trails return without a second sound.

`tests/archive.luau` exercises all eight card perks at 20, 30, 60, 144 and 240 Hz. It checks the one-use limit per wave, replay state, save migration and concurrent stamps. `tests/client/archive.luau` runs a five-floor route through the packaged client and reopens it through the keypad.

`tests/timecard.luau` checks the documented route, 720 generated floors, walking routes to both exits, the promised stamp challenges and all three rare perks. The Night Shift pilots in `tests/shift.luau` complete the run without jumping.

### Targeted Test Commands

```sh
# Full build, static analysis, 66 test files, and dist/Ante-Motum.rbxl packaging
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
