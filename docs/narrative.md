# The returns window

At 17:59, Mara Vale tries to clock out. On the other side of the lift, a second clerk clocks her straight back in.

![The returns counter, its red operator, a child's drawing and the clock in the lift](relief.jpg)

*Four frames from an offline rendering of the packaged client. Story spoilers follow.*

## Try the first minute

Press **N** on the title screen. Walk up to the blue line and stop just short of it. Find the coat and the number on the card. Tap **Space** once, then take your hands off the controls.

Listen for the second machine. Watch the **Vacant** sign change to **Relief**. See whether the two cards agree.

When Mara replies, press **Q** once. Look between the two windows. When she asks which job, keep your eyes on the coat. To catch anything you missed, wait for the original clue to return, then ring again. The badge stays on the coat for the rest of the visit.

Walk through the lift when you're ready. On future runs, you can cross the blue line to punch automatically or tap **R** once to start in Payroll.

After the third floor, come back on the platform side. Check the chair. Read the paper pinned behind Mara. The new information is in the room even if you've already read the conversation.

Before you leave, look left. The bus is due at 18:02. Mara's desk number, 014, is printed on the glass beside her seat. After her fifth floor, look for that number again when you meet Ivo. Someone else playing in the same server might have got him a seat already.

## What the office wants

The Office of Hours always has a volunteer for the next shift. Every time someone leaves, the office makes a carbon copy of their signature. A red replacement takes the vacant post. The employees first notice this outside work. A driver remembers a passenger he never picked up. A key turns in an empty flat. A child draws her mother twice.

The player carries the evidence between desks. Rina learns that a sheet between the copies spoils the impression. Tom follows a wire. Emi opens the line to a desk missing from the directory. Nia finds the clerk on an old reel. Lev gets a name added to the count.

Ada Pike at desk zero has worked out what the office needs next. If someone signs the last slip, she can go home and the next clerk inherits the job. **Void** is the usual punch with the signature left blank. This time the second machine stays silent. The player still has two floors left before the office lets Ada go.

At 18:01 both windows are empty. The chime has a third note. The clock across the viaduct has moved, too.

The player takes the train. The staff have their own way home. When the last of eight desk numbers lights up, the doors on the 18:02 slide shut. The lift still works if you want to stay and watch it go. In Overtime the clock stays in the minute after six, the staff are off duty and the Boardroom meeting has finally adjourned.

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

## Who answers the bell

![The eight night clerks during their exchanges at the window](cast.jpg)

*From left to right in each row, Mara and Ivo, Rina and Tom, Emi and Nia, Lev and Ada. Offline frames from the packaged client.*

**At the window**, the red clerks pick up familiar gestures 280 ms late. Once someone rings, the copies can disagree. **At dispatch**, the light over the lift points to a colleague in another part of the office. The names above the captions distinguish the clerk, the numbered copy and the caller. At the last stop, ring the bell under an empty window.

| Clerk | What to watch | What to catch in the exchange |
| --- | --- | --- |
| Mara Vale | She checks her watch. Both palms come up. Her eyes follow the new staff pass down to the coat. | Payroll has found someone more punctual. Ivo later gives up his seat for the new hire. |
| Ivo Chen | He straightens his glasses and chances a small wave. | His sister knows which one of them spilled coffee. She waved to both. |
| Rina Okafor | She reaches towards the cake. Her copy draws a hand to her chest. | Someone remembered who did the icing. Later, Tom takes great care cutting round a drawing. |
| Tom Rios | He tests the counter twice, then tips his head to listen. | Tom thinks he solved a leak with a mug. Give his copy the last word. |
| Emi Tan | She keeps one hand on her headset and raises the other for quiet. | Lev apologises. Two little crinkles on the open line give him away. |
| Nia Reed | She uses both hands to find a frame. | Her copy has a professional objection to the security footage. Nia leaves the cinema lights on for Ada. |
| Lev Ivic | He covers both ears to avoid hearing the score, then leans back into the conversation. | It takes one pause for his resolve to crumble. |
| Ada Pike | Her hands are folded. When the copy offers a palm, Ada makes a smaller version of the gesture. | The copy finally asks if Ada wants company. Let the question hang. |

At 18:01, Ivo tries the line about Mara’s coat again. This time she’s keeping the seat for him. Both windows are empty.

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

Conversations use elapsed time while focused. On arrival, pressing the button sounds the stamp at 98 ms. The right latch answers at 378 ms, the blind starts lifting at 418 ms and the next caption appears at 942 ms. Walking up to the desk stamps the card automatically and gives the speaker time to finish the greeting before the reply. The lift stays open and the voice fades as you cross the threshold. A second press or the skip command works immediately. On the platform the other clerk withdraws and the blind falls. On the return trip to desk zero the blind is already down.

The optional lines share a clock with the faces, hands, lamps and sound cues. One ring starts a complete exchange. Each line stays up for at least 1.83 seconds and leaves at least 220 ms after the voice finishes, even with sound off. The final line gets another 1.62 seconds before the clue returns. **Next** advances one turn even on the frame of an automatic change. **Back** restores the clue silently. The usual lift and skip controls work throughout.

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

### A second look at the actors

These are short picture and sound reviews from the same recording. The scene times are approximate. Each observation led to an original exchange or acting choice in the office.

| Walkthrough time | What makes the moment work | What we tried |
| --- | --- | --- |
| 00:04:23–00:04:37 | A door closes. A tiny personal debt gives away a relationship before the formal introduction. | Let a coat get someone into trouble in the first minute. Bring the bus seat back long after the player has forgotten it. |
| 00:05:01–00:05:17 | Two friends disagree over logistics while there is still a problem to solve. | Tom operates the lift on request. The person answering the phone immediately needs him to stop. |
| 00:13:00–00:13:32 | Delight at an arrival interrupts somebody else's absorbing little problem. | Meet the clerk in the middle of a habit. Watch the hands change direction when the bell rings. |
| 00:14:05–00:14:21 | A worried question gets funnier the second time because the others keep working. | Emi waits for quiet on the line. The second rustle is Lev trying to be quiet. |
| 00:14:54–00:15:09 | A confident explanation unravels as something else in the room does the opposite. A bystander ducks. | The badge actually falls onto the coat. Stay with the person getting the bad news. |
| 01:46:20–01:46:38 | A third person makes space for a reunion. The listening faces carry the change in mood. | Let Rina’s copy react while Rina is still talking. Keep both windows visible from the center. |
| 01:55:31–01:57:52 | A laugh in the yard gives the following alarm someone to interrupt. | Give the clerks a shared life before the last decision at desk zero. |
| 05:25:52 | Big news gives way to worry about a family member. | Ivo asks to see the film again because he thinks he saw his sister. |

No walkthrough footage, dialogue, sound or extracted assets are required to build or run the place.

## Playtest questions

* Ring once, turn away from the speaker and watch the listener. Could you tell when the news landed?
* On the platform, did you notice who was on the other end of the line before reading their name?
* Without reading the second caption, where did the extra click come from?
* On the return trip, what changed for the person behind the window?
* After Ada sends the slip, what sound did you expect that you never heard?
* Can a player who already knows the story reach the next room without a forced wait?

[Back to the game guide](../README.md) · [Environment notes](environment.md)
