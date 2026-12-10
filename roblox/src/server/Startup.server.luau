local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local arena = require(script.Parent.World).build()
local RoomVariations = require(script.Parent.RoomVariations)
local Sentinels = require(script.Parent.Sentinels)

local WAVES = {
	{"Arc", "Arc", "Arc"},
	{"Arc", "Lens", "Arc", "Lens"},
	{"Lens", "Arc", "Choirmaster", "Arc", "Lens"},
}
local MODE_SHIELDS = { Campaign = 3, Fracture = 1, Continuum = 3 }
local CHARGE_CAPACITY = 3
local FIRE_DELAY = 0.36
local PARRY_DELAY = 1.35
local WALK_SPEED = 18
local REST_CLOCK = 0
local function now()
	return Workspace:GetServerTimeNow()
end

local session = Instance.new("Folder")
session.Name = "AnteMotumSession"
local pulse = Instance.new("RemoteEvent")
pulse.Name = "AimPulse"
pulse.Parent = session
local parry = Instance.new("RemoteEvent")
parry.Name = "Parry"
parry.Parent = session
local selectMode = Instance.new("RemoteEvent")
selectMode.Name = "SelectMode"
selectMode.Parent = session
local feedback = Instance.new("RemoteEvent")
feedback.Name = "Feedback"
feedback.Parent = session
local encounter = Sentinels.new(arena, function(position, kind)
	feedback:FireAllClients("Disperse", position, kind)
end)

local phase = "Waiting"
local phaseEnds = 0
local wave = 0
local score = 0
local clock = REST_CLOCK
local impulseUntil = 0
local parrySurgeUntil = 0
local roster = {}
local joinSequence = 0
local leader
local mode = "Campaign"

session:SetAttribute("Mode", mode)
session:SetAttribute("ModeSelector", 0)
session:SetAttribute("CanChooseMode", false)
session:SetAttribute("Phase", phase)
session:SetAttribute("PhaseEndsAt", phaseEnds)
session:SetAttribute("Wave", wave)
session:SetAttribute("TotalWaves", #WAVES)
session:SetAttribute("Enemies", 0)
session:SetAttribute("Clock", clock)
session:SetAttribute("Score", score)

local function setPhase(value, duration)
	phase = value
	phaseEnds = if duration then now() + duration else 0
	session:SetAttribute("PhaseEndsAt", phaseEnds)
	session:SetAttribute("CanChooseMode", (value == "Briefing" and wave == 1) or value == "Defeat" or value == "Victory")
	session:SetAttribute("Phase", value)
end

local function activeBody(player)
	local character = player.Character
	if not character then return end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then return character, root, humanoid end
end

local function placePlayer(player, state)
	local character, root, humanoid = activeBody(player)
	if not character then return end
	local spawn = arena.playerSpawns[(state.joinOrder - 1) % #arena.playerSpawns + 1]
	if state.shield == 0 then spawn += Vector3.yAxis * 15 end
	local facing = Vector3.new(arena.center.X, spawn.Y, arena.center.Z)
	if (spawn - facing).Magnitude < 0.1 then facing = spawn - Vector3.zAxis end
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	character:PivotTo(CFrame.lookAt(spawn, facing))
	root.Anchored = state.shield == 0
	humanoid.WalkSpeed = WALK_SPEED
	state.lastPosition = root.Position
	state.speed = 0
	state.lastMotion = 0
end

local function shield(player, state, value)
	state.shield = value
	player:SetAttribute("Shield", value)
end

local function attachCharacter(player, state, character)
	local root = character:WaitForChild("HumanoidRootPart", 12)
	local humanoid = character:WaitForChild("Humanoid", 12)
	if not root or not humanoid or player.Character ~= character or roster[player] ~= state then return end
	placePlayer(player, state)
	state.safeUntil = now() + 1.1
	humanoid.Died:Once(function()
		if roster[player] == state and player.Character == character and (phase == "Active" or phase == "Transit") then
			shield(player, state, 0)
		end
	end)
end

local function addPlayer(player)
	if roster[player] then return end
	joinSequence += 1
	local capacity = MODE_SHIELDS[mode]
	local state = {
		shield = capacity, charges = 0, points = 0, nextPulse = 0, nextParry = 0,
		nextRequest = 0, nextSelection = 0, joinOrder = joinSequence, safeUntil = 0,
	}
	roster[player] = state
	if not leader then
		leader = player
		session:SetAttribute("ModeSelector", leader.UserId)
	end
	player:SetAttribute("Shield", capacity)
	player:SetAttribute("MaxShield", capacity)
	player:SetAttribute("Charges", 0)
	player:SetAttribute("Points", 0)
	player:SetAttribute("NextPulseAt", 0)
	player:SetAttribute("NextParryAt", 0)
	player.CharacterAdded:Connect(function(character) attachCharacter(player, state, character) end)
	if player.Character then task.spawn(attachCharacter, player, state, player.Character) end
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player)
	roster[player] = nil
	if player ~= leader then return end
	leader = nil
	local earliest = math.huge
	for candidate, state in roster do
		if state.joinOrder < earliest then
			leader = candidate
			earliest = state.joinOrder
		end
	end
	session:SetAttribute("ModeSelector", if leader then leader.UserId else 0)
end)
for _, player in Players:GetPlayers() do addPlayer(player) end

local function damage(player, position)
	local state = roster[player]
	local t = now()
	if not state or phase ~= "Active" or state.shield == 0 or t < state.safeUntil then return end
	state.safeUntil = t + 0.9
	shield(player, state, state.shield - 1)
	feedback:FireClient(player, "Hurt", position, state.shield)
	if state.shield == 0 then placePlayer(player, state) end
end

local function acceptAction(player, direction, cooldownField)
	local state = roster[player]
	local t = now()
	if not state or phase ~= "Active" or state.shield == 0 or t < state.nextRequest then return end
	state.nextRequest = t + 0.06
	if t < state[cooldownField] or typeof(direction) ~= "Vector3" then return end
	local length = direction.Magnitude
	if not (length >= 0.99 and length <= 1.01) then return end
	local character, root = activeBody(player)
	if not root then return end
	local offset = root.Position - arena.center
	if math.max(math.abs(offset.X), math.abs(offset.Z)) > arena.radius + 8 or math.abs(offset.Y) > 45 then return end
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then return end
	return state, head.Position, t
end

local function award(player, state, points)
	if points == 0 then return end
	state.points += points
	score += points
	player:SetAttribute("Points", state.points)
	session:SetAttribute("Score", score)
	session:SetAttribute("Enemies", #encounter.units)
end

pulse.OnServerEvent:Connect(function(player, direction)
	local state, origin, t = acceptAction(player, direction, "nextPulse")
	if not state then return end
	state.nextPulse = t + FIRE_DELAY
	player:SetAttribute("NextPulseAt", state.nextPulse)
	impulseUntil = t + 0.20
	local empowered = state.charges > 0
	if empowered then
		state.charges -= 1
		player:SetAttribute("Charges", state.charges)
	end
	local kind, endpoint, points = encounter:pulse(origin, direction.Unit, empowered)
	feedback:FireClient(player, "Pulse", endpoint, 0)
	if kind ~= "Pulse" then feedback:FireClient(player, kind, endpoint, points) end
	award(player, state, points)
end)

parry.OnServerEvent:Connect(function(player, direction)
	local state, origin, t = acceptAction(player, direction, "nextParry")
	if not state then return end
	state.nextParry = t + PARRY_DELAY
	player:SetAttribute("NextParryAt", state.nextParry)
	parrySurgeUntil = t + 0.42
	local interruptions, points = encounter:parry(origin, direction.Unit)
	feedback:FireClient(player, "Parry", origin + direction * 4, interruptions)
	award(player, state, points)
end)

local function clearEncounter()
	encounter:clear()
	session:SetAttribute("Enemies", 0)
	clock = REST_CLOCK
	impulseUntil = 0
	parrySurgeUntil = 0
	session:SetAttribute("Clock", clock)
end

local function brief(nextWave, duration)
	clearEncounter()
	wave = nextWave
	session:SetAttribute("Mission", RoomVariations.apply(arena, wave))
	session:SetAttribute("Wave", wave)
	if wave == 1 then
		score = 0
		session:SetAttribute("Score", score)
	end
	for player, state in roster do
		player:SetAttribute("MaxShield", MODE_SHIELDS[mode])
		shield(player, state, MODE_SHIELDS[mode])
		if wave == 1 then
			state.points = 0
			state.charges = 0
			player:SetAttribute("Charges", 0)
			player:SetAttribute("Points", 0)
		end
		state.nextPulse = 0
		state.nextParry = 0
		player:SetAttribute("NextParryAt", 0)
		player:SetAttribute("NextPulseAt", 0)
		placePlayer(player, state)
	end
	setPhase("Briefing", duration or (if wave == 1 then 12 else 4))
end

selectMode.OnServerEvent:Connect(function(player, chosen)
	if player ~= leader or typeof(chosen) ~= "string" or not MODE_SHIELDS[chosen] then return end
	if not session:GetAttribute("CanChooseMode") then return end
	local state = roster[player]
	local t = now()
	if not state or t < state.nextSelection or t >= phaseEnds then return end
	state.nextSelection = t + 0.25
	mode = chosen
	session:SetAttribute("Mode", mode)
	session:SetAttribute("TotalWaves", if mode == "Continuum" then 0 else #WAVES)
	if phase ~= "Briefing" then
		brief(1, 3)
		return
	end
	for member, fighter in roster do
		member:SetAttribute("MaxShield", MODE_SHIELDS[mode])
		shield(member, fighter, MODE_SHIELDS[mode])
	end
	setPhase("Briefing", math.min(3, phaseEnds - t))
end)

local function formation()
	if wave <= #WAVES then return WAVES[wave] end
	-- Continue escalating the rhythm while keeping the late-wave scene bounded.
	local count = math.min(8, #arena.enemySpawns, 5 + math.floor((wave - 2) / 2))
	local units = table.create(count, "Arc")
	for index = 1, count do
		if (index + wave) % 3 == 0 then units[index] = "Lens" end
	end
	units[count] = "Choirmaster"
	if wave >= 8 and wave % 2 == 0 then units[1] = "Choirmaster" end
	return units
end

local function beginWave()
	local slots = arena.enemySpawns
	local tempo = if mode == "Continuum" then math.min(1.65, 1 + math.max(0, wave - 3) * 0.065) else 1
	for index, kind in formation() do
		local spawn = slots[((index - 1 + wave - 1) % #slots) + 1]
		encounter:spawn(kind, spawn, tempo)
	end
	session:SetAttribute("Enemies", #encounter.units)
	setPhase("Active")
end

local function collectCharge(player, position)
	local state = roster[player]
	if not state or state.shield == 0 or state.charges >= CHARGE_CAPACITY then return false end
	state.charges = CHARGE_CAPACITY
	player:SetAttribute("Charges", state.charges)
	feedback:FireClient(player, "Charge", position, state.charges)
	return true
end

local function targetsAndSpeed(dt)
	local targets = {}
	local speed = 0
	local t = now()
	for player, state in roster do
		local character, root = activeBody(player)
		if not character or state.shield == 0 then continue end
		local pos = root.Position
		local offset = pos - arena.center
		if offset.Y < -12 or math.max(math.abs(offset.X), math.abs(offset.Z)) > arena.radius + 12 then
			damage(player, pos)
			if state.shield > 0 then placePlayer(player, state) end
			continue
		end
		if state.lastPosition then
			local movement = pos - state.lastPosition
			-- Network updates can arrive in batches, so smooth the observed speed.
			local measured = math.min(movement.Magnitude / dt, WALK_SPEED * 2)
			if measured > 0.85 then state.lastMotion = t end
			if t - (state.lastMotion or 0) > 0.10 then
				state.speed = 0
			else
				state.speed = (state.speed or 0) + (measured - (state.speed or 0)) * (1 - math.exp(-12 * dt))
			end
			speed = math.max(speed, state.speed)
		end
		state.lastPosition = pos
		table.insert(targets, {player = player, character = character, root = root})
	end
	return targets, speed
end

local function step(dt)
	local t = now()
	if next(roster) == nil then
		if phase ~= "Waiting" then
			clearEncounter()
			mode = "Campaign"
			session:SetAttribute("Mode", mode)
			session:SetAttribute("TotalWaves", #WAVES)
			wave = 0
			session:SetAttribute("Wave", wave)
			setPhase("Waiting")
		end
		return
	end
	if phase == "Waiting" then
		for player in roster do
			if activeBody(player) then brief(1) break end
		end
		return
	elseif phase == "Briefing" then
		if t >= phaseEnds then beginWave() end
		return
	elseif phase == "Victory" or phase == "Defeat" then
		if t >= phaseEnds then brief(1) end
		return
	end

	local targets, speed = targetsAndSpeed(dt)
	if #targets == 0 then
		for _, state in roster do
			-- A player may still be loading their character immediately after joining.
			if state.shield > 0 then return end
		end
		clearEncounter()
		setPhase("Defeat", 6)
		return
	end
	encounter:collect(targets, collectCharge)
	if phase == "Transit" then
		for _, target in targets do
			local delta = target.root.Position - arena.exitPosition
			if delta.X * delta.X + delta.Z * delta.Z < 49 and math.abs(delta.Y) < 10 then
				brief(wave + 1)
				break
			end
		end
		return
	end
	if #encounter.units == 0 then
		if mode == "Continuum" then
			brief(wave + 1)
		elseif wave < #WAVES then
			encounter:clearBolts()
			RoomVariations.openExit(arena)
			clock = 0
			session:SetAttribute("Clock", 0)
			setPhase("Transit")
		else
			clearEncounter()
			setPhase("Victory", 8)
		end
		return
	end
	local desired = math.clamp((speed - 0.45) / (WALK_SPEED * 0.88), REST_CLOCK, 1)
	if t < impulseUntil then desired = math.max(desired, 0.5) end
	if t < parrySurgeUntil then desired = 1 end
	clock = if desired == 0 then 0 else clock + (desired - clock) * (1 - math.exp(-9 * dt))
	local display = math.round(clock * 50) / 50
	if display ~= session:GetAttribute("Clock") then session:SetAttribute("Clock", display) end
	encounter:step(dt * clock, targets, damage)
end

local accumulated = 0
RunService.Heartbeat:Connect(function(dt)
	accumulated += dt
	if accumulated < 1 / 30 then return end
	local elapsed = math.min(accumulated, 0.15)
	accumulated = 0
	step(elapsed)
end)

session.Parent = ReplicatedStorage
print("Ante Motum server ready")
