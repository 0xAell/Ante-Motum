# Ante Motum

A first-person action game for one to four players. You start the story empty-handed in a laundromat. Punch the nearest attacker, catch the pistol as it leaves their hand, then turn and aim while the room stands still. Your bullets, incoming rounds, thrown objects, enemies and glass fragments all run on the same clock. Walking, jumping, sliding or attacking gives the room time to act. Looking around is free.

![First-person Studio gameplay in Spin Cycle, with a held pistol and a suspended shot](media/spin-cycle.png)

## Play

Download [the playable Studio file](build/Ante-Motum.rbxl), open it in Roblox Studio, press **F5**, and select **Story**. The first player in a server chooses the run for the squad. One hit takes you down. A surviving teammate can reach the exit and bring you back in the next room.

| Action | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move and look | WASD and mouse | Left and right sticks | Thumbstick and drag |
| Punch, strike with a prop, or fire | Left click, hold for Auto | Right trigger | Primary action |
| Pick up, swap, or catch | E | X | Take |
| Throw the held item | Q or right click | Left trigger | Throw |
| Slide in your movement direction | C or Left Control | B | Slide |

Weapons have finite ammunition. A thrown empty gun can knock another gun loose. A second punch finishes a staggered enemy. Look for a dark weapon against the floor or in the air. A red tracer shows where a hostile shot is going. You can shoot an incoming round out of the air. Reach the lit exit after the room is clear.

## Runs

| Mode | Rooms and rules |
| --- | --- |
| Story | Spin Cycle, Carbon Copy, Slip Cast, Manifest, then Contact Sheet. A wipe restarts the current room. |
| Professional | Five remixed rooms with different cover, enemy placement, supplies and exits. The clock advances faster. A wipe restarts the route. |
| Endless | The five rooms cycle with additional enemies, alternate layouts and rising speed. Your best cleared wave is tracked for the server session. |
| Daily | A seeded selection of three distinct rooms changes at midnight UTC. All teams get the same route and optional squad objective. Completing the objective pays three extra credits at the final exit. |

Clear rooms to earn credits. The locker also offers a three-credit reward once per UTC day. In the locker you can buy a particular finish, spend three credits on a case containing an unowned finish, or unlock a different starting kit. Striker begins unarmed, Skater slides farther and more often, Porter starts with a throwable weight, and Operator gets a pistol with one round. Finishes tint gear and glove detailing. Local Studio runs keep credits and unlocks in memory. Published servers use Roblox DataStore for the locker.

## Build and sync

The source, character models, equipment, room geometry, encounter layouts and interface for this place are in this folder. The first room is also included as an editable model so you can see it before pressing Play.

Use Rojo 7.7.1. From this directory:

```sh
rokit install
rojo build -o Ante-Motum.rbxl
rojo serve
```

Open the built file and connect the Rojo Studio plugin to `localhost:34872`. Rojo sends local source changes into the edit session. Commit and push the source to track them on GitHub. The **Roblox place** GitHub Actions job builds a downloadable **Ante-Motum-Studio** artifact on pull requests and after changes reach main. [Rojo documentation](https://rojo.space/docs/v7/)

Run the Studio integration checks from this directory with `python3 tools/test-session.py` for solo or `python3 tools/test-session.py --players 4` for squad play. Each check builds a separate temporary place and drives actions through the live remotes. To regenerate the editor preview from the first room, run `python3 tools/bake-stage-preview.py`.

For isolated combat regression checks, run Studio with `--background --task RunScript --localPlaceFile /absolute/path/to/Ante-Motum.rbxl --runScriptFile /absolute/path/to/roblox/tests/fight.luau --quitAfterExecution`. A passing run prints `ANTE_MOTUM_FIGHT_PASS`.

The archived mode and locker fixtures are in `tests/modes` and `tests/locker`. Run each `prepare.py` from an empty temporary directory to generate its disposable Rojo project. The stage clearance and reachability probe is `tests/layouts.luau`.

The shared-clock, disarm-and-catch, throw, slide, squad and room-clear mechanics follow the publicly described gameplay of [ZERO HOUR](https://www.roblox.com/games/136742199756950/ZERO-HOUR). All encounter layouts in this project are original.
