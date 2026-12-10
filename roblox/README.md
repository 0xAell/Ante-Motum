# Ante Motum · Meridian Observatory

A first-person, solo or cooperative time-action game. Enter the Receiving Hall, cross the Parallax Vault and retune the Bell Chamber. When the whole team stands still, hostile constructs, incoming signals and flying clockwork fragments freeze. You can look around and choose your route. Moving, firing or parrying gives enemies time to act.

## Play

Open the built place in Roblox Studio and press **F5**. The first player chooses the shared run during the opening countdown. Campaign starts by default.

| Mode | Objective |
| --- | --- |
| Campaign | Clear three chambers with three shield cells. After the first two encounters, reach the illuminated transfer gate to advance the team. |
| Fracture | Clear the same route with one shield cell per player. A surviving teammate can finish the room and bring the group back on the next cycle. |
| Continuum | Survive successive waves. The chambers rotate, formations change, and signals accelerate. The team score lasts until the run ends. |

| Action | Keyboard and mouse | Controller | Touch |
| --- | --- | --- | --- |
| Move and aim | WASD and mouse | Left and right sticks | Movement stick and drag to look |
| Fire a pulse | Left click | Right trigger | Pulse |
| Parry a nearby signal or disrupt a construct | F | Left trigger | Parry |
| Slide along the ground | C or Left Control | B | Slide |
| Choose a run | 1, 2 or 3 | D-pad left, up or right | Tap a mode in the briefing |

A coral Arc breaks with one normal pulse. Amber Lenses take two. Watch the violet Choirmaster's lens as it charges a three-signal spread. Approach a fallen construct's glowing shard to load three double-strength pulses. Cover blocks signals in both directions. Parrying briefly accelerates the shared clock.

## Build and sync

Use Rojo 7.7.1. To install that version with Rokit, run `rokit install` in this directory. Run `rojo plugin install` once, then restart Studio. [Rojo release](https://github.com/rojo-rbx/rojo/releases/tag/v7.7.1)

From this directory:

```sh
rojo build --output Ante-Motum.rbxl
rojo serve --address 127.0.0.1
```

Open `Ante-Motum.rbxl` in Studio. In the Rojo plugin, connect to `localhost:34872`. Edit the Luau files in `src` and use Git commits and pushes to record changes on GitHub. The server owns the clock, targets, shield, impact checks and team score. The client handles controls, the timepiece, visual feedback and a seven-step score using sounds bundled with Roblox. [Roblox remote-event examples on GitHub](https://github.com/Roblox/creator-docs/blob/main/content/en-us/scripting/events/remote.md)

The editable observatory is included in `assets/MeridianObservatory.rbxm`. The three mission layouts appear during play. To regenerate the model after editing `src/server/World.luau`, run `python3 tools/bake-observatory.py`. Layout and spawn checks run against a local build with Studio's RunScript task and `tests/verify-layouts.luau`. To bring supported edits from a saved Studio place back into source, use Rojo Syncback and review the diff. [Studio command-line guide](https://create.roblox.com/docs/studio/cli) · [Rojo Syncback](https://create.roblox.com/docs/projects/rojo/syncback)
