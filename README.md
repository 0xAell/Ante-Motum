# Ante Motum

[**Build for Roblox Studio**](#build-and-test) · [Field guide](docs/handbook.md) · [Freeze a replay](#freeze-a-replay) · [Inside the code](docs/engineering.md)

**17:59. Nobody at the Office of Hours has clocked out.** Mara Vale has left her coat on a chair. She has three minutes to catch her bus. You punch one card and hear two clicks.

![Ante Motum title screen with the Crimson Sentinel in Reception](docs/clock-in.jpg)

Eight clerks need to catch the last bus. Each player has a clock of their own. Stop moving and the office freezes around you. A red figure hangs halfway through the glass. Another has already fired. While you line up your shot, a window on the bus lights up. Someone else made it out.

## Your first shift

1. Choose **Clock In** or press **Space** or **A**. Walk up to Mara, then into the lift. Two more taps work too.
2. In Payroll, hold fire on the red figure. Release and stand still to freeze the room. Turn freely. If a red shot is coming your way, follow the dodge cue. A close pass powers up your next Pulse.
3. Clear the floor. Compare the next rooms, their rewards and their optional stamps. Each door shows where its marks will put you. **EPIC 11/12** leaves one mark to go. **EPIC +1 CELL** means this door gives you the upgrade. Take the blue door for a safer route or amber for double points.
4. Meet Mara again after floor three. On floor five, try her card once for free if you haven't pinned one. Three stamps give you an extra perk to choose from. No stamps are needed to get her home.
5. Watch a short highlight or skip to clock-out. Take a perk into Ivo’s case. **Replay** still plays the whole recording.

![Clocking in, Payroll, a Carbon pair and the last moments of a break](docs/suspended.jpg)

*Offline renders from the packaged game. Some screens show earlier menu wording. Roblox lighting and performance vary by device.*

## The 18:02

![The Office of Hours bus with eight lit windows numbered for the clerks](docs/last-bus.jpg)

Look left at the returns window. The seat marked **014** belongs to Mara. Each clerk who clocks out lights a different window for everyone in the server. Fill all eight and the doors close. You can do it alone, or follow different cases with friends. Everyone keeps their own pace, cards and rewards.

Only the [seat lights](docs/engineering.md#last-bus) are shared. The bus starts empty on each new server. Your collection travels with you when cloud saves are available. After it loads, **Clock In** takes you to the first missing clerk. File all eight cards and the next shift opens in **Overtime** at 18:01.

## Freeze a replay

![A red Sentinel breaking apart in front of the filing cabinets in Records](docs/records-still.jpg)

*A frame from an offline render of the packaged game with the replay controls hidden.*

Clear **Records** in **Practice**. Press **F** on the results screen or open **Replay** and tap **Freeze**. Move around the fragments with **A/D**. Step through the break with **W/S**. Hide the controls with **H** and press **Space** to keep watching from that angle.

[The replay recorder](src/shared/Replay.luau) keeps poses in a circular buffer. A player can spend as long as they like lining up a shot without growing the recording indefinitely. During playback you can move the camera around the same instant without running the fight again.

[Touch and controller shortcuts](docs/handbook.md#freeze-a-replay) · [How the camera works](docs/engineering.md)

## Controls

| Action | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move and look | WASD and mouse | Sticks | Drag left and right halves |
| Fire or focus | Left or right mouse | RT or LB | Fire or Aim |
| Let time run | Hold Space | Hold A | Hold Flow |
| Switch primary | Wheel or 1 and 2 | D-pad left | Spare gun |
| Restart or return to title | R or M | Y or B | Retry or Menu |

Open **Gear** with **G**, the controller’s **View** button or a tap. Choose **Steady** to keep the camera level and disable full-screen flashes. **Soft** lowers the volume and takes the sharp edge off repeated sounds. You can also turn sound off.

**Practice** lets you choose a department. Press **Z** or tap the mode name to try **Carbon**. Face one red figure and press **F** to stamp that direction. Turn to another and fire once. Break both with the same press to earn the shot back.

[Full controls and replay](docs/handbook.md#controls) · [The eight cases](docs/narrative.md) · [The building](docs/environment.md)

## Office of Hours

[Hear the night clerks (68 seconds)](audio/listen/night-clerks.mp3) · [Meet the cast](docs/audio.md#night-clerks)

Eight clerks share the night shift with their red copies. Listen for the faint second voice under each copy's reply. A ninth voice reads the last line of each case. The English cast is synthetic. All 86 lines of dialogue and eight closing lines have captions.

[Eight rooms at 17:59](audio/listen/eight-rooms.mp3) · [Listen to a short scene](audio/listen/in-game-mix.mp3) · [Two Punches, One Minute](audio/listen/two-punches.mp3) · [The Other Window](audio/listen/other-window.mp3) · [Effects alone](audio/listen/effects.mp3)

The two clerks play the same five notes in opposite directions. Each department answers in its own way. Stop in Records to hear the piano and the paper, or let time run on the Shuttle to bring the train rhythm to the front.

**Still** and **Flow** on the register follow the office clock. The thin line under the digits shows the fraction of a second that has passed. The hands can breathe while the room stays still. **Steady** turns that movement off.

The regular build starts with a live arrangement and captions. The [audio guide](docs/audio.md) covers both offline players, the embedded Studio audition and all nine audio imports. You can enable the voices with a single Roblox audio ID.

## Build and test

From the repository root, run the [build script](tools/check.py) with Python 3. It downloads pinned tools, checks their hashes, runs the Luau tests and builds the place. [Offline setup](docs/engineering.md#building-the-place)

```sh
python3 tools/check.py
```

Open `dist/Ante-Motum.rbxl` in Roblox Studio and press **Play**. Studio keeps your collection for the session. Cloud saves require a published test.

If you’re signed in to GitHub, you can also download the **Ante-Motum** artifact from a [successful build](https://github.com/0xAell/Ante-Motum/actions/workflows/check.yml) while it’s available. Builds expire after one day.

[Engineering and asset builds](docs/engineering.md) · [First playtest](docs/playtest.md) · [Asset credits and rights](docs/credits.md)

Crimson Sentinel and room ornaments created with [Meshy](https://www.meshy.ai/). Original project work is reserved to its owners. Third-party materials retain their own terms.
