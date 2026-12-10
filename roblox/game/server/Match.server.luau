local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local net = game:GetService("ReplicatedStorage"):WaitForChild("Ante")
local Stages = require(script.Parent.Stages)
local Fight = require(script.Parent.Fight)
local Squad = require(script.Parent.Squad)
local Collection = require(script.Parent.Collection)

local records, seats = {}, {}
local modes = {Story = true, Professional = true, Endless = true, Daily = true}
local mode, phase, room, serial, run = "Story", "Menu", 1, 0, 0
local stage, fight, leader, daily, openingKills
local dailyGoals = {
	{title="Catch two airborne weapons", count=2, event="Catch"},
	{title="Shatter three with a slide", count=3, event="Shatter", cause="SlideHit"},
	{title="Disarm three attackers", count=3, event="Disarm"},
	{title="Shoot down three incoming rounds", count=3, event="Intercept"},
}
local dailyGoal, dailyProgress, entryProgress
local actionUntil, simSpeed, lastScale = 0, 0, -1
local offsets = {Vector3.zero, Vector3.new(-2.6,0,1.6), Vector3.new(2.6,0,1.6), Vector3.new(0,0,3.2)}
local function set(key, value) workspace:SetAttribute(key, value) end
local stopSlide
local function state(nextPhase)
	phase = nextPhase
	set("Phase", phase)
	if phase == "Victory" or phase == "Defeat" then
		for player in records do
			stopSlide(player)
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root then root.Anchored = true end
		end
	end
end
local function events(kind, position, player, detail)
	if kind == "Shatter" and player and records[player] then
		player:SetAttribute("Kills", (player:GetAttribute("Kills") or 0) + 1)
	end
	if mode == "Daily" and phase == "Playing" and player and kind == dailyGoal.event
		and (not dailyGoal.cause or detail == dailyGoal.cause) and dailyProgress < dailyGoal.count then
		dailyProgress += 1
		set("DailyProgress", dailyProgress)
	end
	net.Feedback:FireAllClients(kind, position, detail, player)
end
local function rig(player)
	local char = player.Character
	if not char then return end
	return char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
end
local function live(player)
	return records[player] ~= nil and records[player].seat ~= nil and player:GetAttribute("Alive") == true
end

stopSlide = function(player)
	local r = records[player]
	if not r or not r.slide then return end
	r.slide = nil
	player:SetAttribute("Sliding", false)
	local root, humanoid = rig(player)
	if root and humanoid then
		if not root.Anchored then
			root.AssemblyLinearVelocity = Vector3.new(0,root.AssemblyLinearVelocity.Y,0)
			if root:CanSetNetworkOwnership() then root:SetNetworkOwnershipAuto() end
		end
		humanoid.AutoRotate = true
	end
end
local function down(player)
	if phase ~= "Playing" or not live(player) then return end
	local r = records[player]
	stopSlide(player)
	r.awaitRoom = serial
	player:SetAttribute("Alive", false)
	local root, humanoid = rig(player)
	if root then
		root.Anchored = true
		if humanoid then humanoid.WalkSpeed = 0 end
		events("Down", root.Position, player)
		if player.Character then
			-- Move the spectator body clear of combat. Clients can follow a survivor.
			player.Character:PivotTo(CFrame.new(stage.spawn.Position + Vector3.new(0,30,14)) * stage.spawn.Rotation)
		end
	end
	r.last = nil
	for member in records do if live(member) then return end end
	state("Defeat")
end

local function targets()
	local result = {}
	for player in records do
		local root = rig(player)
		if live(player) and root then
			table.insert(result, {player = player, position = root.Position - Vector3.new(0, if records[player].slide then 1.5 else 0, 0)})
		end
	end
	return result
end
local callbacks = {
	targets = targets, hitPlayer = down, event = events,
	inventory = function(player, weapon, ammo)
		player:SetAttribute("Weapon", weapon)
		player:SetAttribute("Ammo", ammo)
	end,
}
local function moveToStart(player)
	local r = records[player]
	local root, humanoid = rig(player)
	if not r or not root or not humanoid or not stage then return end
	stopSlide(player)
	local playing = r.seat ~= nil and r.awaitRoom ~= serial and (phase == "Playing" or phase == "Exit")
	root.Anchored = true
	local dest = if r.seat and (playing or phase == "Menu") then stage.spawn * CFrame.new(offsets[r.seat]) else stage.spawn * CFrame.new(0,24,12)
	player.Character:PivotTo(dest)
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	humanoid.WalkSpeed = if playing then 16 else 0
	humanoid.AutoRotate = true
	humanoid.UseJumpPower = true
	humanoid.JumpPower = if playing then 41 else 0
	root.Anchored = not playing
	r.last, r.spawnPosition, r.movedAt, r.lastSlide = root.Position, root.Position, -2, -2
	player:SetAttribute("Alive", playing)
	player:SetAttribute("Sliding", false)
	if fight and playing then
		local kit = player:GetAttribute("Kit")
		r.kit = kit
		if kit == "Porter" then fight:equip(player,"Prop")
		elseif kit == "Operator" then fight:equip(player,"Pistol",1)
		else fight:equip(player,"Fists") end
	end
end

local function release()
	if fight then fight:destroy() end
	fight = nil
	if stage then stage.model:Destroy() end
	stage = nil
end
local preview = workspace:FindFirstChild("First Room Preview")
if preview then preview:Destroy() end

local function dailyRoute(day)
	local rng, ids = Random.new(day), {}
	for index = 1, Stages.count do table.insert(ids, index) end
	for i = #ids, 2, -1 do
		local j = rng:NextInteger(1,i)
		ids[i], ids[j] = ids[j], ids[i]
	end
	return {ids[1], ids[2], ids[3]}
end

local function loadRoom(lobby)
	release()
	serial += 1
	actionUntil, simSpeed, lastScale = 0, 0, 0
	local layout = if lobby then 1 elseif mode == "Daily" then daily[room] else (room-1)%Stages.count+1
	stage = Stages.build(layout, if lobby then "Story" else mode, if lobby then 1 else room)
	stage.exit.Transparency = 1
	set("EntryLook", stage.spawn.LookVector)
	set("ExitPosition", stage.exit.Position)
	set("StageTitle", stage.title)
	set("Brief", stage.brief)
	set("StageIndex", room)
	set("StageCount", if mode == "Daily" then 3 else Stages.count)
	set("Wave", room)
	set("TimeScale", 0)
	if not lobby then fight = Fight.new(stage, callbacks) end
	set("Remaining", if fight then fight:remaining() else 0)
	state(if lobby then "Menu" else "Playing")
	for player in records do moveToStart(player) end
	set("RoomSerial", serial)
end
local function start(selected)
	mode, room = selected, 1
	run += 1
	local day = math.floor(os.time()/86400)
	daily = dailyRoute(day)
	dailyGoal = dailyGoals[day % #dailyGoals + 1]
	dailyProgress, entryProgress = 0, 0
	set("DailyGoal", dailyGoal.title)
	set("DailyTarget", dailyGoal.count)
	set("DailyProgress", 0)
	openingKills = {}
	for player in records do player:SetAttribute("Kills", 0) end
	set("RunId", run)
	set("Mode", mode)
	loadRoom(false)
end
local function chooseLeader()
	if leader and records[leader] and records[leader].seat then return end
	leader = nil
	for index = 1, 4 do
		if seats[index] then leader = seats[index]; break end
	end
	set("LeaderId", if leader then leader.UserId else 0)
end
local function joined(player)
	if records[player] then return end
	local seat
	for i = 1, 4 do if not seats[i] then seats[i] = player; seat = i; break end end
	records[player] = {seat=seat, lastRequest=-1, movedAt=-2, lastSlide=-2}
	for key, value in {Alive=false, Sliding=false, Weapon="Fists", Ammo=0, Kills=0, Best=0} do player:SetAttribute(key,value) end
	player:SetAttribute("SquadSeat", seat or 0)
	Collection.join(player)
	chooseLeader()
	local function character(char)
		local h = char:WaitForChild("Humanoid",12)
		local root = char:WaitForChild("HumanoidRootPart",12)
		if not h or not root or player.Character ~= char or not records[player] then return end
		Squad.dress(char, player:GetAttribute("FinishColor"))
		moveToStart(player)
		h.Died:Connect(function() if player.Character == char then down(player) end end)
	end
	player.CharacterRemoving:Connect(function()
		if live(player) and phase == "Playing" then
			records[player].awaitRoom = serial
			down(player)
		end
	end)
	player.CharacterAdded:Connect(character)
	if player.Character then task.spawn(character, player.Character) end
end
Players.PlayerRemoving:Connect(function(player)
	local r = records[player]
	if not r then return end
	if r.seat then seats[r.seat] = nil end
	stopSlide(player)
	if fight then fight:removePlayer(player) end
	Collection.leave(player)
	records[player] = nil
	if openingKills then openingKills[player] = nil end
	for member, waiting in records do
		if not waiting.seat and r.seat then
			waiting.seat, seats[r.seat] = r.seat, member
			member:SetAttribute("SquadSeat", r.seat)
			moveToStart(member)
			break
		end
	end
	chooseLeader()
	if not next(records) then
		mode, room = "Story", 1
		set("Mode", mode)
		loadRoom(true)
	elseif phase == "Playing" and #targets() == 0 then state("Defeat") end
end)

local function geometry()
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = {stage.model}
	p.RespectCanCollide = true
	return p
end
local function slide(player, direction)
	local root, humanoid = rig(player)
	local r = records[player]
	local now = os.clock()
	if not root or not humanoid or r.slide or now-r.lastSlide < (if r.kit == "Skater" then 0.65 else 0.95) then return end
	local cast = geometry()
	if not workspace:Raycast(root.Position, Vector3.new(0,-4.6,0),cast) then return end
	local heading = Vector3.new(direction.X,0,direction.Z)
	if heading.Magnitude < 0.15 then
		local look = root.CFrame.LookVector
		heading = Vector3.new(look.X,0,look.Z)
	end
	if heading.Magnitude < 0.01 or not root:CanSetNetworkOwnership() then return end
	r.slide = {dir=heading.Unit, progress=0, cast=cast, hit=false}
	r.lastSlide = now
	root:SetNetworkOwner(nil)
	humanoid.AutoRotate = false
	player:SetAttribute("Sliding", true)
	events("Slide", root.Position, player)
end
local function stepSlide(player, dt)
	local r = records[player]
	local root = rig(player)
	local s = r.slide
	if not s or not root or not live(player) then stopSlide(player); return end
	local age = s.progress
	s.progress = math.min(age + dt, 0.37)
	local function distance(t) return 46*t - 32*t*t end
	local travel = (distance(s.progress) - distance(age)) * (if r.kit == "Skater" then 1.2 else 1)
	local cast = workspace:Blockcast(CFrame.new(root.Position),Vector3.new(1.8,1.85,1.8),s.dir*(travel+0.22),s.cast)
	local step = if cast then math.max(0, cast.Distance-0.22) else travel
	local dest = root.Position + s.dir*step
	if not workspace:Raycast(dest,Vector3.new(0,-5.2,0),s.cast) then stopSlide(player); return end
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame += s.dir*step
	if phase == "Playing" and not s.hit then
		s.hit = fight:act(player,"SlideHit",root.Position,s.dir) == true
	end
	if cast or s.progress >= 0.37 then stopSlide(player) end
end

net.Input.OnServerEvent:Connect(function(player, action, arg)
	local r = records[player]
	if not r or type(action) ~= "string" then return end
	local now = os.clock()
	if now-r.lastRequest < 0.028 then return end
	r.lastRequest = now
	if action == "Select" or action == "Retry" or action == "Menu" then
		if player ~= leader then return end
		if action == "Select" and phase == "Menu" and type(arg) == "string" and modes[arg] then
			start(arg)
		elseif (phase == "Defeat" or phase == "Victory") and action == "Menu" then
			mode, room = "Story", 1
			set("Mode", mode)
			loadRoom(true)
		elseif action == "Retry" and (phase == "Defeat" or phase == "Victory") then
			if phase == "Defeat" and (mode == "Story" or mode == "Daily") then
				dailyProgress = entryProgress
				set("DailyProgress", dailyProgress)
				for member in records do member:SetAttribute("Kills", openingKills[member] or 0) end
				loadRoom(false)
			else start(mode) end
		end
		return
	end
	if not live(player) or (phase ~= "Playing" and phase ~= "Exit") then return end
	if typeof(arg) ~= "Vector3" or not (arg.Magnitude >= 0.001 and arg.Magnitude <= 2) then return end
	local root, hum = rig(player)
	if not root or not hum then return end
	if action == "Slide" then slide(player,arg.Unit); return end
	if phase ~= "Playing" or (action ~= "Primary" and action ~= "Grab" and action ~= "Throw") then return end
	local head = player.Character:FindFirstChild("Head")
	local origin = if head then head.Position else root.Position + Vector3.yAxis*1.5
	if r.slide then origin -= Vector3.yAxis*1.25 end
	if fight:act(player,action,origin,arg.Unit) then
		actionUntil = math.max(actionUntil, now + (if action == "Grab" then 0.09 else 0.16))
	end
end)
local function cleared()
	state("Exit")
	set("TimeScale",0)
	lastScale, simSpeed = 0, 0
	stage.exit.Color = Color3.fromRGB(81, 242, 205)
	stage.exit.Material = Enum.Material.Neon
	stage.exit.Transparency = 0.45
	events("Clear", stage.exit.Position)
	for member, r in records do
		if r.seat then
			Collection.reward(member, if mode == "Professional" then 3 else 1)
			if mode == "Endless" then member:SetAttribute("Best",math.max(member:GetAttribute("Best") or 0,room)) end
		end
	end
end
local function exitReached()
	for _, target in targets() do
		local offset = stage.exit.CFrame:PointToObjectSpace(target.position)
		if math.abs(offset.X) <= stage.exit.Size.X/2+0.7 and math.abs(offset.Y) <= stage.exit.Size.Y/2+0.7 and math.abs(offset.Z) < 4 then return true end
	end
	return false
end
RunService.Heartbeat:Connect(function(dt)
	if phase ~= "Playing" and phase ~= "Exit" then
		if lastScale ~= 0 then lastScale, simSpeed = 0, 0; set("TimeScale",0) end
		return
	end
	local now, moving = os.clock(), false
	for player, r in records do
		if not live(player) then continue end
		if r.slide then stepSlide(player,math.min(dt,0.08)) end
		local root = rig(player)
		if not root then continue end
		if root.Position.Y < stage.spawn.Y - 14 then
			if phase == "Playing" then down(player) else moveToStart(player) end
			continue
		end
		local delta = root.Position - (r.last or root.Position)
		local velocity = root.AssemblyLinearVelocity
		local planar = Vector3.new(velocity.X,0,velocity.Z).Magnitude
		-- Settling onto the floor after teleporting must not start the room.
		if r.spawnPosition then
			local drift = root.Position - r.spawnPosition
			local stepped = Vector3.new(drift.X,0,drift.Z).Magnitude > 0.22
			if r.slide or stepped or velocity.Y > 8 then
				r.spawnPosition = nil
			else
				r.last = root.Position
				continue
			end
		end
		if r.slide or planar > 1.25 or math.abs(velocity.Y) > 3 or
			Vector3.new(delta.X,0,delta.Z).Magnitude > math.max(0.018,dt*0.8) then
			r.movedAt = now
		end
		r.last = root.Position
		if now - r.movedAt <= 0.075 then moving = true end
	end
	if phase == "Exit" then
		if exitReached() then
			if mode ~= "Endless" and room >= (if mode == "Daily" then 3 else Stages.count) then
				for member, r in records do
					if r.seat then
						local bonus = if mode == "Daily" and dailyProgress >= dailyGoal.count then 3 else 0
						Collection.reward(member, (if mode == "Daily" then 4 else 2) + bonus)
					end
				end
				state("Victory")
			else
				room += 1
				entryProgress = dailyProgress
				for member in records do openingKills[member] = member:GetAttribute("Kills") or 0 end
				loadRoom(false)
			end
		end
		return
	end
	if phase ~= "Playing" then return end
	local drive = moving or now < actionUntil
	simSpeed = if drive then math.min(1,simSpeed+dt*16) else math.max(0,simSpeed-dt*22)
	local level = math.floor(simSpeed*10+0.5)/10
	if level ~= lastScale then set("TimeScale",level); lastScale = level end
	if simSpeed > 0 then
		local pressure = if mode == "Professional" then 1.2 elseif mode == "Endless" then 1+math.min(0.45,(room-1)*0.035) else 1
		local gameDt = math.min(dt,0.10)*simSpeed*pressure
		-- Short substeps keep narrow cover and moving shots accurate on slow frames.
		local steps = math.max(1,math.ceil(gameDt*60))
		for _ = 1, steps do
			if phase ~= "Playing" then break end
			fight:step(gameDt/steps)
		end
	end
	local left = fight:remaining()
	if workspace:GetAttribute("Remaining") ~= left then set("Remaining",left) end
	if left == 0 and phase == "Playing" then cleared() end
end)

Players.RespawnTime = 1
set("Mode",mode)
set("RunId",run)
set("LeaderId",0)
loadRoom(true)
Players.PlayerAdded:Connect(joined)
for _, player in Players:GetPlayers() do joined(player) end
