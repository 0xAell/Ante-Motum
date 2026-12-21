-- Only the native module and the repository test driver execute here.
local Combat = require("../../src/shared/Combat")
local level = require("../../src/shared/Levels")[1]
local Scenario = require("../../tests/support/Scenario")

local forward = { x = 0, y = 0, z = -1 }
local actions = {
    { name = "wait", motion = { x = 0, z = 0 } },
    { name = "flow", motion = { x = 0, z = 0, flow = true } },
    { name = "step", motion = { x = 1, z = 0 } },
}

for _, fps in { 30, 60, 120, 240 } do
    for _, milliseconds in { 200, 500, 1000, 2000 } do
        for _, choice in actions do
            local scene = Combat.new(level)
            assert(scene:act("primary", forward))
            local events = scene:drainEvents()
            assert(Scenario.has(events, "stagger") and Scenario.has(events, "punch"))
            Scenario.run(scene, milliseconds / 1000, choice.motion, fps)
            local elapsedUs = math.round(scene.worldTime * 1000000)
            local landed = scene:act("primary", forward) and scene.kills == 1
            if choice.name == "wait" then
                assert(elapsedUs == 50000)
            end
            print(string.format("%d %d %s %d %d", fps, milliseconds, choice.name, elapsedUs, if landed then 1 else 0))
        end
    end
end
