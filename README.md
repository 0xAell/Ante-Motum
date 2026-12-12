# Ante Motum

A first-person, single-player Roblox game set in a printworks. Moving runs the clock. Stop, turn and line up a shot while red figures, flying glass and projectiles hang in the air. Hold **Flow** to let the room move while you stand still.

## Play

Pick a room with the arrows, then enter. Clear three waves and cross the illuminated exit. A hit ends that attempt. Restarting puts you straight back at the entrance. A clear plays back at full speed with long pauses compressed. Skip to the results to watch again or enter the next room. Best times last for the session.

| Room | Opening move |
| --- | --- |
| Counterproof | Strike the figure ahead, catch the loose pistol and step aside to send the shot through. |
| Roller Room | Break through the glass between the presses. A Prism sends three shots in a fan. |
| Lightwell | With empty hands, face an incoming shot. When the brackets turn blue, strike to send it back. |
| Totality | Pick up the Prism and use the gaps in the ring to break lines of sight. |

| Action | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Select room | Left / right arrows | D-pad left / right | Tap arrows |
| Enter, skip replay or continue | Click | RT | Tap |
| Move / look | WASD / mouse | Left / right stick | Drag left / right side |
| Punch, shoot or return | Click | RT | Attack |
| Grab or swap | E | X | Grab |
| Throw to stagger | Q or right click | LT | Throw |
| Flow | Hold Space | Hold A | Hold Flow |
| Restart | R | Y | Retry |
| Room selection | M | B | Menu |
| Watch again from results | V | LB | Replay |

## Test a build

Download **Ante-Motum** from a successful [Build and test run](https://github.com/0xAell/Ante-Motum/actions/workflows/check.yml). Extract `Ante-Motum.rbxl`, open it in Roblox Studio and use **Play** for the local client.

For a headless build run `python3 tools/check.py` from the repository root. The command checks the pinned tool downloads, compiles all scripts, analyzes shared code, runs the combat and campaign tests and verifies the scripts inside the place. It writes `dist/Ante-Motum.rbxl`. For offline use, set `LUAU_BIN_DIR` to a directory containing Luau 0.749 and its compiler and analyzer, and `ROJO` to the Rojo 7.7.1 executable.

An optional client check runs with Lune 0.11.2 after the build. Run `lune run tests/client/smoke.luau` to exercise the packaged client with simulated services, input and frame timing. It checks focus, menu transitions, touch layout and concurrent threats. It does not render pixels or play sound.

## Source

- `src/shared/Levels.luau` defines the four rooms. `Combat.luau` runs movement and collision at 120 Hz. `Director.luau` owns the room sequence and `Replay.luau` keeps the latest 2,700 samples in memory.
- `src/client/` builds the rooms, articulated figures and effects from Roblox primitives. The client runs its own encounter and shapes spatial audio and a movement-driven score from engine sounds.
- `tests/` covers combat, timing, controls and replay transitions. Scripted inputs clear all four rooms at 30, 60 and 144 Hz.

For live editing, run `rojo serve` at the root and connect the Studio plugin.
