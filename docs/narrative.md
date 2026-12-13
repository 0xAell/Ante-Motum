# The returns window

At 17:59, Mara Vale tries to clock out. On the other side of the lift, a second clerk clocks her straight back in.

![The returns counter, its red operator, a child's drawing and the clock in the lift](relief.jpg)

*Four frames from an offline rendering of the packaged client. Story spoilers follow.*

## Try the first minute

Press **N** on the title screen. Walk up to the blue line and stop just short of it. Find the coat and the number on the card. Tap **Space** once, then take your hands off the controls.

Listen for the second machine. Look at the window marked **Vacant**. See whether the two cards agree. Walk through the lift when you're ready. You can also cross the line to punch automatically. In a hurry, tap **R** once and start in Payroll.

After the third floor, come back on the platform side. Check the chair. Read the paper pinned behind Mara. The new information is in the room even if you've already read the conversation.

## What the office wants

The Office of Hours always has a volunteer for the next shift. Every time someone leaves, the office makes a carbon copy of their signature. A red replacement takes the vacant post. The employees first notice this outside work. A driver remembers a passenger he never picked up. A key turns in an empty flat. A child draws her mother twice.

The player carries the evidence between desks. Rina learns that a sheet between the copies spoils the impression. Tom follows a wire. Emi opens the line to a desk missing from the directory. Nia finds the clerk on an old reel. Lev gets a name added to the count.

Ada Pike at desk zero has worked out what the office needs next. If someone signs the last slip, she can go home and the next clerk inherits the job. **Void** is the usual punch with the signature left blank. This time the second machine stays silent. The player still has two floors left before the office lets Ada go.

At 18:01 both windows are empty. The chime has a third note. The clock across the viaduct has moved, too.

## Eight ways back in

Use **V** from the title, enter a code and load it. Each one starts a fresh case with a zero score and replaces the active run. The codes come from `NightShift.revisit`. They don't issue stamps, cards or credit for previous floors.

| Clerk | Starting code | What to find on the platform |
| --- | --- | --- |
| Mara Vale, 014 | `0001522509` | An empty chair and a notice asking the driver to wait for eight |
| Ivo Chen, 028 | `0008895312` | Matching seat numbers on two tickets, a coffee stain on one |
| Rina Okafor, 063 | `0016268119` | A child's drawing of two mothers beside seven candles |
| Tom Rios, 107 | `0023640913` | Three cables meeting at the exchange in the basement |
| Emi Tan, 121 | `0031013710` | An open line from 000 |
| Nia Reed, 203 | `0038386510` | A clerk's name between the sprocket holes |
| Lev Ivic, 314 | `0045759316` | The seventh mark in a different ink |
| Ada Pike, 000 | `0053132114` | An empty signature line and a closed blind |

To test the ending quickly, load Ada's case. Play all five floors and accept a perk under **Last Train**. This opens the last stop even if you missed the stamps. A chapter code for the next case skips straight to Overtime. Overtime keeps the routing and rewards and lets the conversations rest.

## How the timing works

| Point in a case | What changes | Time until each next wave, in room seconds |
| --- | --- | --- |
| Returns | Meet the employee, hear two clicks and see the replacement | Player controlled |
| Floor 1 | Find the desk and learn the first condition | 0.62, 0.50 |
| Floor 2 | Choose a route and build momentum | 0.45, 0.41 |
| Floor 3 | Fastest entrance into the next wave, with the Cantor present | 0.38, 0.40 |
| Dispatch | Return to the same footprint in evening light | Player controlled |
| Floor 4 | Take in the room again | 0.68, 0.55 |
| Floor 5 | Short lead into wave three, then space for the Curator | 0.44, 0.38, 0.63 |

These are base intervals. Overlap keeps its early entrance. An arrival that has to move away from the player keeps its minimum warning time. The player can freeze the room.

Conversations use elapsed time while focused. A stamp sounds at 98 ms, the right latch answers at 378 ms, the blind starts lifting at 418 ms and the next caption appears at 942 ms on arrival. The second line stays up. A second press or the skip command works immediately. On the platform the other clerk withdraws and the blind falls. At desk zero the blind is already down.

The prepared room spends no simulation time, replay entries, points or charges until the crossing. A room retry bypasses its visit. Leaving for the title and resuming during the same session restores a conversation where it stopped. Story progress inside the concourse is transient.

## Notes from the reference screening

These times refer to one supplied *Half-Life 2* walkthrough. They describe how that player experienced a scene. The numbers below come from comparing consecutive 192 × 108 frames. A pixel counts as changed at an absolute luma difference of at least 16 codes. Sound levels are medians of mono frame RMS values. Stillness can mean that a player stopped looking around, that a loading image held, or that a scene gave them a reason to wait.

| Walkthrough time | Observation | Decision in Night Shift |
| --- | --- | --- |
| 00:01:30–00:01:49 | A fellow passenger reaches the train door. The station and its broadcast are revealed as the player follows. | Meet one person with a transport problem. Leave the rules of the institution on the walls. |
| 00:03:56–00:04:25 | A slot frames a face before a whole room becomes accessible. | Put an operator behind a blind that really moves. Leave the camera in the player's hands. |
| 00:10:47.413–00:11:02.028 | The next frame at 00:10:47.447 replaces the entire image with white. You can hear an intervention before a face comes into focus. | Make the duplicate audible before it is visible. Keep the room lit so the player can still look around. |
| 00:13:40–00:20:10 | Median image change rises from 0.83% in the lab to 12.93% in the following passage. Familiarity with the apparatus makes its failure legible. | Repeat the punch in every case. Break the pattern exactly once before the last departure. |
| 01:28:00–01:45:30 | Across the canal sample and the later escorted walk, median image change falls from 7.67% to 2.04%. The sound drops by about 8 dB. | Offer a staffed place of shelter after the third floor. Preserve control of how long it lasts. |
| 03:20:00–03:22:30 and 03:51:00–03:53:15 | On the bridge and the sand, median image change is 16.00% and 14.27%. The second passage is about 12.5 dB quieter. | A player looking from one clue to another needs space to listen. Keep the machine cues short and directional. |
| 05:18:21–05:30:01 | Familiar city materials return with new people and damage. The place tells the player that time has passed. | Keep the two counters in place. Change their occupants, light, dispatch notices and the state of the chair. |
| 07:46:41–07:57:01 | An institutional space contracts to a furnished room and a meeting. Near the end a voice breaks off and the image holds. | Give the office a human motive and let the missing sound carry the payoff. |

No walkthrough footage, dialogue, sound or extracted assets are required to build or run the place.

## Playtest questions

* Without reading the second caption, where did the extra click come from?
* On the return trip, what changed for the person behind the window?
* After Ada sends the slip, what sound did you expect that you never heard?
* Can a player who already knows the story reach the next room without a forced wait?

[Back to the game guide](../README.md) · [Environment notes](environment.md)
