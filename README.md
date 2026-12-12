# Ante Motum

A first-person, single-player Roblox game set in a printworks. Move to run the clock. Stop to line up a shot while red figures, flying glass and projectiles hang in the air. Firing, throwing, returning a shot or landing a strike at rest briefly advances the whole room. Hold **Flow** to keep time moving in place.

## Play

Pick a room with the arrows, then enter. Clear three waves and cross the illuminated exit. Red marks close around the next entrances as time advances. If you rush a marked spot, the figure looks for a clear entrance.

Watch for the **amber glint** and a short chime. The figure has fixed its aim. Step sideways or duck to evade the shot. Another red figure can intercept it. Try holding Flow for about 0.8 seconds in Counterproof, then back up while still holding Flow.

After firing, a figure can step sideways for a new angle. Each attack uses one charge, including the Prism's three-shot fan. When a figure runs out it drops the empty weapon and rushes you. You can still throw the empty weapon to stagger a figure.

**Duck** to get below a shot or behind a low bench. Changing height moves the clock. Stay still once you're low and time stops again. Duck at a run to slide, then keep holding to walk low. The next attack will adjust to your height.

**Jump** to clear low tables or let a shot pass under your feet. Jumping from a standstill runs the clock up to the peak, then leaves you hanging there. Look around, take a shot, move to steer across the room or hold **Flow** to land in place. You can jump again from a tabletop.

Stop just after a hit to see the break spread from the point of contact. Turn to inspect the pieces while they're suspended. Move again to hear them land on the benches and floor.

A hit ends the attempt. Restart immediately or choose **Last Hit** to see the last few seconds again. The camera slows down and turns toward the threat while your hands keep their original aim. A successful run plays back with idle pauses shortened and quick turns smoothed out. Best times use the room clock and last for the session.

During playback, jump between the diamonds on the timeline. White marks show hits, amber marks show crossfire and blue marks show returns and midair interceptions. Each jump starts just before contact. Pause to inspect the scene or switch to quarter speed. **Auto** restores the camera slowdown at the end of Last Hit.

| Room | Opening move |
| --- | --- |
| Counterproof | Strike the figure ahead, catch the loose pistol and fire. A close shot can connect while you stand still. |
| Roller Room | Intercept an incoming shot in midair. The blue flash confirms both rounds broke apart. |
| Lightwell | With empty hands, face an incoming shot. When the brackets turn blue, strike to send it back. |
| Totality | Grab the Prism and fire a three-shot fan through the glass. Use the gaps in the ring to break lines of sight. |
| Flyleaf | Run toward the first chevron and jump. Stop over the table to line up a shot, then move through the pane. Both side aisles are open if you stay on foot. |

| Action | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Select room | Left / right arrows | D-pad left / right | Tap arrows |
| Enter, skip replay or continue | Click | RT | Tap |
| Move / look | WASD / mouse | Left / right stick | Drag left / right side |
| Duck or slide while running | Hold C | Press and hold R3 | Hold Duck |
| Jump | Left Shift | RB | Tap Jump |
| Punch, shoot or return | Click | RT | Attack |
| Grab or swap | E | X | Grab |
| Throw to stagger | Q or right click | LT | Throw |
| Flow | Hold Space | Hold A | Hold Flow |
| Restart | R | Y | Retry |
| Room selection | M | B | Menu |
| Review a loss or replay a clear | V | LB | Last Hit or Replay |
| Pause or resume playback | Space | A | Pause or Play |
| Jump to the previous or next impact | Left / right arrows | D-pad left / right | Prev / Next |
| Toggle quarter speed | V | LB | 0.25x / Auto / 1x |

## Test a build

Download **Ante-Motum** from a successful [Build and test run](https://github.com/0xAell/Ante-Motum/actions/workflows/check.yml). Extract `Ante-Motum.rbxl`, open it in Roblox Studio and use **Play** for the local client.

For a headless build run `python3 tools/check.py` from the repository root. It checks the pinned downloads, compiles the scripts, analyzes shared code, runs the combat and campaign tests and verifies the scripts inside the place.

The check builds `dist/Ante-Motum.rbxl` and runs the client from that file with simulated Roblox services. Scripted keyboard and mouse inputs clear all five rooms and play back each run. Other checks cover touch, gamepad, retries, effects, joints, wave entrances, audio cues and replay controls. Rendering, sound quality and performance still need a Roblox playtest.

For offline builds, set `LUAU_BIN_DIR` to a directory containing Luau 0.749 and its compiler and analyzer. Set `ROJO` and `LUNE` to the Rojo 7.7.1 and Lune 0.11.2 executables. To repeat the client test alone, run `lune run tests/client/smoke.luau`.

## Source

- `src/shared/Levels.luau` defines the five rooms. `Combat.luau` runs movement and collision at 120 Hz. `Director.luau` owns the room sequence and `Replay.luau` keeps the latest 2,700 samples in memory.
- `src/client/` builds the rooms, articulated figures and effects from Roblox primitives. The client runs its own encounter and shapes spatial audio and a movement-driven score from engine sounds.
- `src/shared/Flight.luau` predicts where fragments will land. `src/client/Fragments.luau` reuses up to 320 wedges and samples each flight on the room clock, including during replay.
- `tests/` covers combat, timing, controls and replay transitions. Scripted inputs clear all five rooms at 30, 60 and 144 Hz. Jump tests cover takeoff, suspension, passing shots, standing on cover and landing at 20–240 Hz.

For live editing, run `rojo serve` at the root and connect the Studio plugin.
