local rs = game:GetService("ReplicatedStorage")
local p = game.Players.LocalPlayer
local qa = rs:WaitForChild("QA")
local hud = p:WaitForChild("PlayerGui"):WaitForChild("Run interface",15)
workspace:GetAttributeChangedSignal("TimeScale"):Connect(function()
	qa:FireServer("report",workspace:GetAttribute("TimeScale"))
end)
qa.OnClientEvent:Connect(function(op,a,b)
	if op=="input" then rs.Ante.Input:FireServer(a,b)
	elseif op=="locker" then rs.Ante.Locker:FireServer(a,b)
	elseif op=="walk" then
		local run = game:GetService("RunService")
		run:UnbindFromRenderStep("Test movement")
		if a then
			run:BindToRenderStep("Test movement",Enum.RenderPriority.Input.Value+2,function()
				local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if h then h:Move(a,false) end
			end)
		elseif p.Character then p.Character.Humanoid:Move(Vector3.zero) end
	elseif op=="report" then qa:FireServer("report",workspace:GetAttribute("TimeScale"))
	elseif op=="ui" then qa:FireServer("ui",hud and hud:FindFirstChild("Run desk",true)~=nil) end
end)
for _ = 1, 8 do
	qa:FireServer("ready",hud~=nil)
	task.wait(.35)
end
