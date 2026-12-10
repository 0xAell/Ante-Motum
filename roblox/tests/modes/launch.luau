task.wait(3)
local answer=game:GetService("StudioTestService"):ExecutePlayModeAsync("AnteMotum")
print("AM_RESULT",answer)
if answer==nil then task.wait(110) end
