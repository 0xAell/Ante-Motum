-- When a sentinel loses its tuning, its brass escapement comes apart in the
-- same simulated seconds as the encounter. A stopped clock holds every piece.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local session = ReplicatedStorage:WaitForChild("AnteMotumSession")
local feedback = session:WaitForChild("Feedback")
local pieces = {}
local random = Random.new()
local tints = {Arc = Color3.fromRGB(255,117,128), Lens = Color3.fromRGB(255,186,99), Choirmaster = Color3.fromRGB(219,155,255)}
local folder = Instance.new("Folder")
folder.Name = "LocalClockwork"
folder.Parent = workspace

local function removeAt(i)
	pieces[i].part:Destroy()
	pieces[i] = pieces[#pieces]
	pieces[#pieces] = nil
end

feedback.OnClientEvent:Connect(function(action, point, kind)
	if action ~= "Disperse" or typeof(point) ~= "Vector3" then return end
	local tint = tints[kind] or tints.Arc
	local count = if kind == "Choirmaster" then 22 else 13
	for i=1,count do
		if #pieces >= 100 then removeAt(1) end
		local angle = (i / count) * math.pi * 2 + random:NextNumber(-0.18,0.18)
		local radial = Vector3.new(math.cos(angle),0,math.sin(angle))
		local fragment = Instance.new(if i % 3 == 0 then "WedgePart" else "Part")
		fragment.Name = "Escapement tooth"
		fragment.Size = Vector3.new(random:NextNumber(0.18,0.5),random:NextNumber(0.3,1),random:NextNumber(0.16,0.36))
		fragment.Anchored, fragment.CanTouch, fragment.CanCollide, fragment.CanQuery = true, false, false, false
		fragment.CastShadow = false
		fragment.Material = if i%3 == 0 then Enum.Material.Neon else Enum.Material.Metal
		fragment.Color = if i%3 == 0 then tint else Color3.fromRGB(182,133,78)
		local p = point + radial * random:NextNumber(0.25,1.1)
		fragment.CFrame = CFrame.new(p) * CFrame.Angles(angle,angle,0)
		fragment.Parent = folder
		table.insert(pieces,{part=fragment, pos=p, vel=radial*random:NextNumber(8,20)+Vector3.yAxis*random:NextNumber(5,18),
			axis=(radial+Vector3.yAxis*0.7).Unit, angle=angle, spin=random:NextNumber(-8,8), age=0, life=random:NextNumber(1.0,2.0)})
	end
end)

session:GetAttributeChangedSignal("Phase"):Connect(function()
	if session:GetAttribute("Phase") == "Briefing" then
		for i = #pieces,1,-1 do removeAt(i) end
	end
end)

RunService.Heartbeat:Connect(function(delta)
	if #pieces == 0 then return end
	local clock = if session:GetAttribute("Phase") == "Active" then session:GetAttribute("Clock") or 0 else 1
	local dt = math.min(delta,0.1) * clock
	if dt == 0 then return end
	for i=#pieces,1,-1 do
		local piece = pieces[i]
		piece.age += dt
		if piece.age >= piece.life then
			removeAt(i)
			continue
		end
		piece.vel -= Vector3.yAxis * 34 * dt
		piece.pos += piece.vel * dt
		if piece.pos.Y < 0.3 then
			piece.pos = Vector3.new(piece.pos.X,0.3,piece.pos.Z)
			piece.vel = Vector3.new(piece.vel.X*0.7,math.abs(piece.vel.Y)*0.28,piece.vel.Z*0.7)
		end
		piece.angle += piece.spin * dt
		piece.part.CFrame = CFrame.new(piece.pos) * CFrame.fromAxisAngle(piece.axis,piece.angle)
		piece.part.Transparency = math.clamp((piece.age/piece.life-0.65)/0.35,0,1)
	end
end)
