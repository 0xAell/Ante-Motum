# First playtest

**Can someone clock in, stop time deliberately and leave Payroll without help?** Start with five people who have never seen the game. Use two phones, two keyboard and mouse sessions including an M5 MacBook Air, and one controller. Use the same build throughout.

## Preflight

- Start from a clean collection in an isolated test experience. Confirm the intended accounts can join using Roblox’s [publishing and access guide](https://create.roblox.com/docs/production/publishing/publish-games-and-places). Check the [asset credits](credits.md) first.
- For the detailed Sentinel, check the publishing account’s eligibility and **Experience Settings → Security → Allow Mesh & Image APIs** against Roblox’s [EditableMesh requirements](https://create.roblox.com/docs/reference/engine/classes/EditableMesh). With a keyboard connected, press **P** after the first room loads. Record **MESH** or **PARTS**. Check both paths for recognizable silhouettes, readable armor and a clear view of the next figure during a break.
- Check saves separately with a published test account. Earn a card, pin it, change the starting weapon, wait for save confirmation and rejoin. Verify all three changes. Studio sessions do not write cloud data.

## Freeze a replay

1. Clear Records in Practice. Open Replay, wait for a break and choose Freeze. Look for a gap between the first loose red plates. Hide the controls.
2. Orbit toward a cabinet. Check for clipping, a sudden jump or glass blocking the entire view. With the room stopped, highlights can change but the pieces should stay put.
3. Wind back through contact and forward again. Listen for a quiet room with no repeated impact. Resume and check that playback continues from the chosen angle. Verify the reward once you return to results.
4. Repeat with Steady, then on a phone in portrait and landscape. Check that a drag never skips the replay and that tapping the scene brings the controls back.

## One server, two clocks

1. Use two accounts in the same published test server. Start Mara and Ivo with the [case codes](narrative.md#eight-ways-back-in). Leave one room frozen while the other player moves. Verify that the stopped clock, enemies and score stay still.
2. Clock out for Mara. Look for 014 on both departure boards and in the left window. Confirm the other account gained no card or marks. Replaying the clip or finishing Mara again must leave the count unchanged.
3. Join that server late. Check the occupied seats before playing. Complete the other cases in any order. At eight seats, watch the doors shut, leave for the menu and return. The bus should continue its trip once. Check the lift still opens.
4. Rejoin a fresh server after the collection saves. Check for an empty bus and the first missing case, including a saved card with zero stamps. With all eight filed, check for Overtime at 18:01.

## First five minutes

Say only **“See if you can help Mara get home.”** Leave the menus and camera alone. Start the timer at the title. Let players decide when to stop. If someone asks for help, record their words and the time before helping. Mark the rest of that run as assisted.

| Session | Device / input | Clock in | First hit | Intentional freeze | First exit | First stall or help | Chose another room |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Phone | | | | | | |
| 2 | Phone | | | | | | |
| 3 | MacBook Air | | | | | | |
| 4 | Keyboard | | | | | | |
| 5 | Controller | | | | | | |

Record elapsed seconds, leaving a dash for unseen events. Use session numbers only. Afterwards ask what changed when they stopped, how they could tell a figure was armored, and what they expected the two doors to do. If two players stall at the same step, revise that interaction first and test with fresh players.

## First dodge and retry

1. Hold the confirm button as the lift opens. Payroll should stay at 17:59:00. Release and press it again to advance time. Repeat after a loss and check that a held movement key cannot start the retry.
2. Miss the first figure on purpose. Stop with only an incoming red shot in the air. Read the prompt, turn a quarter turn and check that the keyboard directions change. Try the same situation on a portrait phone while focused.
3. In Records, watch a red flight pass the counter and lift the forms. Turn while time is stopped. The paper should hold its pose. With Steady enabled the reflected streak should be absent.
4. Keep walking through a normal route door. Check that the next floor accepts the held movement. On a phone, try Retry without lifting either thumb, then drag to move again.

## Sound and motion

Let Mara finish her first sentence before punching the card. Ring the bell and listen for her copy. Check that only the speaking face moves its mouth, the music dips under each line and the last word clears before the next turn. Try **Next** mid-sentence, **Back**, a pause and a quick exit into the lift. Listen for stray syllables. At the end of the case, compare the narration with the text. Turn **Voices** off in Gear and repeat. Captions, music and the two clicks should remain. A regular build with no voice ID should show **Captions Only**.

For the [recorded mix](audio.md), compare the local audition with a permissioned regular build. At the counter, listen for the reply after the second click. Keep moving, stop in Payroll and then move again. The bass and percussion should recede and return without a pitch change. Listen across the 96-second loop and retry twice. Check the close and distant glass, a rapid sequence, a paused tape and the **Off** setting. Try headphones and the laptop speakers at the same comfortable setting. Note any clicks, missing notes, dropouts or masked cues.

After the first unassisted run, ask players to choose a comfortable listening level. Keep that level fixed for both mixes. Try the same room once with **On** and once with **Soft**. Alternate the order between players. Ask which cue they heard after several hits, whether they noticed an incoming shot, and which mix they would keep. Check that Off also mutes the desk, wind and replay.

Hold still under the office clock. Check that the register reads **STILL** and the digits, fraction line, paper and figures stop together. Take a single step shorter than one second. The line should advance even if the digits stay put. Watch a full second in **FLOW** and then check that the hand on the wall stops at the same point as the register. Open Gear, switch back, and listen for the same musical phrase. In Boardroom, line up a hit behind breaking glass. Check that the red body remains readable and that nearby streaks and separate lanes are still visible in the replay.

Compare **Full** and **Steady** while turning, moving into a slide and reviewing a hit. Check that focus still works, the red body stays visible through a burst and changing the setting leaves the shot path alone. Ask about glare, unwanted movement or tiring sounds. Stop the comparison if a player feels uncomfortable.

## Second pass

1. Try Carbon in Reception. Stamp one direction, turn, fire and replay. Ask the player to explain the second break. Check that solid cover blocks the stamped path.
2. Watch the Cantor. Each lost pair of wings should sound a note while the player keeps the same figure in view. Check that the final note changes Pulse.
3. On the Mac, capture **P** readings during a quiet room, a crowded break and replay. Record resolution, graphics level, FPS, P95 frame interval, Lua time and FULL or LIGHT. Repeat after ten minutes. On phones, record heat, stutter, accidental input and whether either thumb hides the next figure. The meter keeps data on the device.

[Controls](handbook.md#controls) · [Offline checks](engineering.md) · [Back to Ante Motum](../README.md)
