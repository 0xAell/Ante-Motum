local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DURATION = 0.36
local COOLDOWN = 1.6
local session = ReplicatedStorage:WaitForChild("AnteMotumSession")
local remote = Instance.new("RemoteEvent")
remote.Name = "Slide"
local active = {}
local requestAfter = {}

local function ground(state, position)
	local hit = workspace:Raycast(position, -Vector3.yAxis * (state.footDistance + 0.55), state.cast)
	if hit and hit.Normal.Y >= 0.72 then return hit end
	return nil
end

local function finish(player, state)
	active[player] = nil
	player:SetAttribute("SlideUntil", 0)
	local root, humanoid = state.root, state.humanoid
	if humanoid.Parent and humanoid.WalkSpeed == 0 then humanoid.WalkSpeed = state.walkSpeed end
	if root.Parent and root:CanSetNetworkOwnership() then
		if state.autoOwner then
			root:SetNetworkOwnershipAuto()
		else
			local previous = state.owner
			root:SetNetworkOwner(if previous and previous.Parent == Players then previous else nil)
		end
	end
end

local function advance(player, state, dt)
	local root, humanoid = state.root, state.humanoid
	if player.Character ~= state.character or not root.Parent or root.Anchored or not humanoid.Parent
		or humanoid.Health ~= state.health or humanoid.FloorMaterial == Enum.Material.Air
		or player:GetAttribute("Shield") ~= state.shield or session:GetAttribute("Phase") ~= state.phase
		or (root.Position - state.lastPosition).Magnitude > 4 then
		finish(player, state)
		return
	end

	local remaining = state.endsAt - workspace:GetServerTimeNow()
	if remaining <= 0 then finish(player, state) return end
	local floor = ground(state, root.Position)
	if not floor then finish(player, state) return end
	local speed = 18 + 30 * math.clamp(remaining / DURATION, 0, 1)
	local distance = speed * math.min(dt, remaining, 1 / 15)
	if distance <= 0 then return end

	-- Sweep the upright body from just above the floor, including low cover.
	-- Blockcast alone does not detect walls the hull already overlaps.
	local base = floor.Position.Y + 0.18
	local top = root.Position.Y + state.topOffset
	local hull = Vector3.new(state.width, math.max(0.5, top - base), state.width)
	local center = CFrame.new(root.Position.X, (top + base) / 2, root.Position.Z)
	if #workspace:GetPartBoundsInBox(center, hull, state.overlap) > 0 then
		finish(player, state)
		return
	end
	local wall = workspace:Blockcast(center, hull, state.direction * (distance + 0.12), state.cast)
	if wall then distance = math.max(0, math.min(distance, wall.Distance - 0.12)) end
	local move = state.direction * distance
	local nextFloor = ground(state, root.Position + move)
	if not nextFloor or math.abs(nextFloor.Position.Y - floor.Position.Y) > 0.45 then
		finish(player, state)
		return
	end

	local velocity = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(0, velocity.Y, 0)
	state.character:PivotTo(state.character:GetPivot() + move)
	state.lastPosition = root.Position
	if wall then finish(player, state) end
end

remote.OnServerEvent:Connect(function(player, direction)
	local now = workspace:GetServerTimeNow()
	if now < (requestAfter[player] or 0) then return end
	requestAfter[player] = now + 0.1
	if active[player] or now < (player:GetAttribute("NextSlideAt") or 0) then return end
	local phase = session:GetAttribute("Phase")
	local shield = player:GetAttribute("Shield") or 0
	if (phase ~= "Active" and phase ~= "Transit") or shield <= 0 then return end
	if typeof(direction) ~= "Vector3" or not (math.abs(direction.Y) <= 0.05) then return end
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if not (flat.Magnitude >= 0.95 and flat.Magnitude <= 1.05) then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or humanoid.FloorMaterial == Enum.Material.Air
		or humanoid.Sit or humanoid.WalkSpeed <= 0 or not root or root.Anchored or not root:CanSetNetworkOwnership() then return end

	local cast = RaycastParams.new()
	cast.FilterDescendantsInstances = {character}
	cast.RespectCanCollide = true
	local overlap = OverlapParams.new()
	overlap.FilterDescendantsInstances = {character}
	overlap.RespectCanCollide = true
	overlap.MaxParts = 1
	local leg = if humanoid.RigType == Enum.HumanoidRigType.R6 then character:FindFirstChild("Left Leg") else nil
	local head = character:FindFirstChild("Head")
	local state = {
		character = character, root = root, humanoid = humanoid, direction = flat.Unit, phase = phase,
		endsAt = now + DURATION, lastPosition = root.Position, health = humanoid.Health, shield = shield,
		walkSpeed = humanoid.WalkSpeed, autoOwner = root:GetNetworkOwnershipAuto(), owner = root:GetNetworkOwner(),
		cast = cast, overlap = overlap, width = math.max(root.Size.X, root.Size.Z) + 0.12,
		footDistance = root.Size.Y / 2 + (if leg then leg.Size.Y else humanoid.HipHeight),
		topOffset = if head then math.max(1, head.Position.Y + head.Size.Y / 2 - root.Position.Y) else 2,
	}
	if not ground(state, root.Position) then return end
	root:SetNetworkOwner(nil)
	humanoid.WalkSpeed = 0
	active[player] = state
	player:SetAttribute("SlideUntil", state.endsAt)
	player:SetAttribute("NextSlideAt", now + COOLDOWN)
end)

RunService.Heartbeat:Connect(function(dt)
	for player, state in active do advance(player, state, dt) end
end)
Players.PlayerRemoving:Connect(function(player)
	if active[player] then finish(player, active[player]) end
	requestAfter[player] = nil
end)
remote.Parent = session
