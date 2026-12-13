# One minute left at the Office of Hours

At 17:59 a train crosses the window in Reception. Stand still and it stops on the viaduct. The same white clock appears between the pylons above the Atrium, then fills the windows of the Lift. Downstairs, somebody has left a coat on a chair. At six you can finally send them home.

![Reception, Copy Room, Atrium and Boardroom above Records, Lift, Shuttle and Payroll](office.jpg)

*Offline views of the packaged environments. The camera moves independently of the player. The HUD and first-person model are hidden.*

## How to read a floor

- **Look up for the district.** The clock, elevated railway, rooftop equipment and bands of glazing give the rooms a shared address. An open view above a low counter suggests the size of the city. Play stays at floor level.
- **Look across for the department.** Each floor repeats a color on a large surface and a smaller fixture. Follow the lime wall to the Copy Room tubes, or the yellow gallery fascia to the Atrium banners. Keep the middle of the room pale so red figures remain distinct.
- **Look down for time.** Blue shade under a desk and strips of light between window posts stay still. A loose page, the passing train and the clock hands move together. When all three stop, the room still has a readable sense of depth.

## A close pass in Records

![A red round passes above the counter while loose time sheets rise into the light](records-flight.jpg)

*Offline render of a recorded first-person run. The preview approximates Roblox lighting and type.*

The first pass scatters the stack on the counter. The next one can lift a single sheet again, even after it lands. Pause on a near miss and look at the folded edges. A red reflection on the paper holds still with the shot. On a polished counter the reflection moves with your viewpoint.

In Payroll, the clock hangs in the blue bay on the left. The pale register straight ahead leaves the first figure and the incoming red shot easy to see.

## A door is a view of the next department

![Two open doors in Payroll, then a closer view through the left door to the Atrium](transfers.jpg)

The reward has its own color. The cyan and gold rails describe the route. Past the rails, the walls inside the opening describe the destination. Here the left door leads to the yellow Atrium and the right to the lime Copy Room. The signs spell out both destinations so color alone never carries the choice.

The door panels move aside over 0.38 seconds of room time. As they part, ceiling light reaches farther onto the floor. The brightest surfaces sit on either side of the reward, leaving its silhouette against a darker center. A short recess gives the eye room to travel before the next department loads.

## Visual references

These are viewing notes from the supplied *Mirror’s Edge* walkthrough. The office, railway, props, clock and signs are original to this game. The timestamps identify moments to study in a separate copy of the video. All images here show Ante Motum.

| Time in the walkthrough | What changes in the image | Decision for Ante Motum |
| --- | --- | --- |
| 00:01:30–00:01:50 | In 1,199 frames of a bright rooftop, bright neutrals average 32.9% of the picture and deep shade 22.2%. | Leave large areas of cool shade in the visitor hall. Let the floor carry the sunlight. |
| 00:06:32 | A near facade moves fast against a nearly stationary horizon. | Slide Lift braces and sheets past a fixed clock tower. |
| 00:16:23 | Green stays above the glass as the view swings around a corner. | Continue the lime strip across the Copy Room and overhead. Leave the working surfaces neutral. |
| 00:28:12.374–00:28:12.541 | A sliver of daylight becomes most of the image. Bright neutrals rise from 1.3% to 63.7% in 167 ms. | Reveal the next room’s light early. Limit the spill to the doorway and floor so the whole screen stays steady. |
| 00:54:34 | A diagonal boundary between sky light and shade crosses a regular grid. | Align each band of sunlight with a window bay. Continue the tile joints through both colors. |
| 01:06:59 | A low beam of sunlight picks out one side of a rounded stack. | Warm the lit sides of Boardroom cabinets. Keep the space between them cool. |
| 01:11:35 | A repeating wall pattern and a single handrail stretch a short stair. | Pull the ceiling down in Records. Repeat fluorescent panels until a numbered bay breaks the rhythm. |
| 01:12:54–01:13:14 | The share of vivid blue changes from 0.5% in the opening six seconds to 55.9% in the final seven. | Use deep blue around the edges of Payroll with a pale path below the lamps. |
| 01:30:28 | The second gallery reads through the gap beneath the first. | Offset the Atrium balconies and leave a high opening toward the clock. |
| 01:49:38 | A few lit windows catch the eye along a dark facade. | Keep a handful of late offices visible from the Shuttle. The nearest bridge crosses the view faster than the towers. |

The figures describe the complete image, including overlays, exposure changes and cuts. Each frame was reduced to 192 × 108 for measurement. Luma is expanded to 0–255. Bright neutrals have luma of at least 205 and RGB channel spread at most 36. Deep shade falls below 60. Vivid colors have a peak channel of at least 104 and spread of at least 66. The blue estimate includes cyan. These measurements help compare changes within a sequence. They are sensitive to compression, grading and the size of the source image.

## Working on the rooms

| Module | Owns |
| --- | --- |
| [Office](../src/client/Office.luau) | Department colors, building layout, wall clocks and employee details |
| [Pavilion](../src/client/Pavilion.luau) and [Operations](../src/client/Operations.luau) | Glazing, galleries, file bays, service runs and ceiling fixtures |
| [Daylight](../src/client/Daylight.luau) | Ambient light, haze, color grading and clipped bands of light and shade |
| [District](../src/client/District.luau) | Horizon, skyline, tower clocks and staff train |
| [Skyline](../src/client/Skyline.luau) and [Express](../src/client/Express.luau) | Moving Lift and Shuttle scenery |
| [Passage](../src/client/Passage.luau) | Precise cuts through the lobby wall and cab, door linings and light spill |

Run `python3 tools/check.py` to package the place and exercise the rooms. The [architecture checks](../tests/client/architecture.luau) load seven single floors and sixteen Night Shift variants. They sample 39 openings from three heights, test the clock across the final fraction of a minute, seek through the door animation and check that leaving a room restores the previous lighting. The fixture budgets keep each room below 1,150 parts, 180 shadow casters and 160 transparent parts in this test.

### Live checks still needed

Try both graphics extremes on the same floor. Watch for seams at the corners of the sky, overlapping surfaces along tile joints, and bloom that obscures lettering. Pause next to the Lift glass and check the tower against the clock on the wall. Rewind across a transfer and verify that the light retracts with the panels. Use the in-game performance overlay to check frame times in the Atrium and on the Shuttle. The headless checks exercise the geometry and timing. Rendering, actual frame times and device thermals need a Roblox client.
