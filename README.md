# Ante Motum

A first-person, single-player Roblox game. In **Counterproof**, nine red figures occupy a pale print gallery. Step forward and they move. Let go and their bullets hang in the air. You can turn, aim, disarm a figure, or catch a pistol while the room is frozen. Clear three waves and reach the exit under the gallery sign.

## Get a test place

Download **Ante-Motum** from a successful [Build and test run](https://github.com/0xAell/Ante-Motum/actions/workflows/check.yml). The archive contains `Ante-Motum.rbxl`. When you're ready for an engine playtest, open that file in Roblox Studio and press **Play**.

To build from source, run the following command from the repository root with Python 3.

```sh
python3 tools/check.py
```

The command downloads checksum-verified Luau and Rojo tools, compiles all scripts, checks the shared simulation and tests, plays through Counterproof at 30, 60, and 144 Hz, and verifies the packaged script sources. It writes `dist/Ante-Motum.rbxl`. For an offline build, point `LUAU_BIN_DIR` at the Luau 0.749 binaries and `ROJO` at the Rojo 7.7.1 executable.

## Play

| Action | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Enter | Click or Space | RT | Tap |
| Move / look | WASD / mouse | Left / right stick | Drag on the left / right |
| Punch or shoot | Click | RT | Attack |
| Grab a pistol | E | X | Grab |
| Throw a pistol | Q | LT | Throw |
| Restart | R | Y | Retry |

The first figure is within punching distance. Strike to knock its pistol loose, catch it, and step sideways to watch your next shot travel. Empty pistols still stagger enemies when thrown. One enemy hit ends the run.

## Work on the game

- `src/shared/Level.luau` defines the room, cover, spawns, and exit. `Combat.luau` runs movement, enemy decisions, and projectile collision at 120 simulation steps per second.
- `src/client/` builds the gallery, articulated figures, first-person hands, and sidearm from Roblox primitives. It also handles input, recoil, the HUD, and spatial sound cues shaped from three engine-supplied samples.
- `tests/` exercises combat rules and clears the shipped room through normal player actions. The local client owns each encounter and responds to input immediately.

For live source editing during a later playtest, run `rojo serve` from the root and connect Studio's Rojo plugin to the server.
