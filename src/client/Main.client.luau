local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local shared = ReplicatedStorage:WaitForChild("AnteMotum")
local Combat = require(shared:WaitForChild("Combat"))
local Levels = require(shared:WaitForChild("Levels"))
local Director = require(shared:WaitForChild("Director"))
local Replay = require(shared:WaitForChild("Replay"))
local NightShift = require(shared:WaitForChild("NightShift"))
local Vault = require(shared:WaitForChild("Vault"))
local Profile = require(script.Parent:WaitForChild("Profile"))
local DeparturesClient = require(script.Parent:WaitForChild("DeparturesClient"))
local Controls = require(script.Parent:WaitForChild("Controls"))
local Presentation = require(script.Parent:WaitForChild("Presentation"))
local Concourse = require(script.Parent:WaitForChild("Concourse"))

local Music = require(script.Parent:WaitForChild("Music"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Shell = require(script.Parent:WaitForChild("EmitterShell"))
local Sentinel = require(script.Parent:WaitForChild("Sentinel"))
task.defer(Sentinel.prepare)

local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
local run = Director.new(Levels, Combat, Replay, NightShift, os.time())
local meter = require(shared:WaitForChild("Meter")).new()
local vault = Vault.new(run.seed)
run.comfort = Comfort.new()
local music = Music.new(run.comfort)
run:attachVault(vault)
local profile = Profile.new(vault, function() run:applyItem() end)
local bus = DeparturesClient.new()
-- A fresh title defaults to Mara. Picking a room is always explicit,
-- including tapping its button while Night Shift has keyboard focus.
run.frontDesk,run.orientation=true,true
local actions = {}
local view
local function enqueue(action)
	if action=="soundMode" or action=="motionMode" or action=="voiceMode" then
		if vault.open and not vault.file then run.comfort:change(action) end
		return
	end
	if action == "meter" then
		meter:toggle()
		return
	end
	-- One preference across retries, rooms and replay. It never enters the input tape or save.
	if action == "hud" then
		if run.paused and run.still then
			table.insert(actions,"hide")
			return
		end
		run.fullHud = not run.fullHud
		return
	end
	if action=="inspect" then
		if run.mode=="play" and run.level.volley and not vault.open then view.inspectRequested=true end
		return
	end
	if run.mode=="title" and not vault.open and not run.codeInput then
		if action=="left" or action=="right" or action=="style" or action=="primary" then
			run.frontDesk=false
		elseif action=="night" then
			run.frontDesk=true
		end
	end
	if action=="throw" and run.mode=="concourse" then action="bell" end
	table.insert(actions, action)
end
local function cancelInput()
	table.clear(actions)
	run.pending = false
	if view then view.inspectRequested = nil end
end
local controls = Controls.new(gui, function(action)
	if run.mode=="title" and not vault.open and not run.codeInput and run.frontDesk
		and (action=="primary" or action=="start" or action=="load") then
		enqueue("night")
	else
		enqueue(action)
	end
end, cancelInput)
view = Presentation.new(run.level, gui, enqueue, run.comfort)
local stepName = "AnteMotumEncounter"

RunService:BindToRenderStep(stepName, Enum.RenderPriority.Camera.Value + 1, function(delta)
	local started = if meter.visible then os.clock() else 0
	local camera = workspace.CurrentCamera
	if not camera then return end
	camera.CameraType = Enum.CameraType.Scriptable
	run.comfort:update()
	local focused = controls:available()
	local dt = if focused then math.min(delta, 0.20) else 0
	local visiting = run.mode == "concourse"
	local playing = run.mode == "play" and not vault.open
	local move, look, flow, low = controls:sample(dt, playing or visiting, run.level.volley, visiting)
	controls:adjust(run,dt)
	if not focused then cancelInput() end
	local oldLevel = run.level
	local oldTape,walkingThrough=run.tape,run.mode=="turn"
	local composing, noon, item = run.sim.marks, run.sim.weapon == "noon", run.sim.item
	local frozen = vault.open or table.find(actions, "vault") ~= nil
	local simDt = if visiting then 0 else view:simulationDelta(if frozen then 0 else dt)
	local frame, events = run:step(dt, simDt, move.X, move.Y, look.X, look.Y, flow,
		actions, low, controls.trigger ~= nil, controls.aimHold ~= nil)
	profile:sync()
	run.busMask=bus:update(vault)
	run.sharedBus,run.busDeparted=bus.storage~=nil,bus.departed
	controls.inVault = vault.open
	controls:frame(if run.paused then run.still else nil)
	table.clear(actions)
	if item~=run.sim.item or noon ~= (run.sim.weapon=="noon") or composing or run.sim.marks or not playing or run.mode ~= "play" or run.age == 0 and run.sim.worldTime == 0 then controls.trigger = nil end
	-- Input can arrive between frames. Hand it to the new screen immediately.
	local atDesk = run.mode == "concourse"
	local active = (run.mode == "play" or atDesk) and not vault.open
	if visiting~=atDesk then
		-- Release held touches and clicks at both ends of the crossing.
		controls:release()
		controls:configure(run.level.volley,atDesk)
		controls:setActive(active)
	elseif playing~=active and not atDesk then
		controls:setActive(active)
	end
	-- A retry starts a fresh tape even in the same room. Let players
	-- walk through an ordinary floor exit without lifting the stick.
	if run.mode=="play" and (visiting or (oldTape~=run.tape and not walkingThrough)) then
		controls:handoff()
	end
	if oldLevel ~= run.level or visiting~=atDesk then
		view:destroy()
		view = if atDesk then Concourse.new(run.shift.concourse, gui, run.comfort,run.level) else Presentation.new(run.level, gui, enqueue, run.comfort)
	end
	if run.orientation and run.mode=="play" and run.shift and run.shift.number==1 and run.sim.wave>1 then
		run.orientation=false
	end
	run.guided=run.orientation and run.mode=="play" and run.shift~=nil and run.shift.number==1
		and not run.fullHud and not vault.open
		and not run.sim.anchor and run.sim.folds>0 and not run.rescued
	if not atDesk then controls:guidance(run.guided and run.sim.shotsFired==0) end
	if atDesk then
		controls:deskBell(run.shift.concourse.bell)
		view:renderDesk(camera,controls.device,focused,run.busMask,bus)
		music:update(run,frame,view.audio,dt,events)
		return
	end
	view.debris.limit = if meter.lean then 184 else 320
	view.lean = meter.lean
	view:render(frame, camera, frame.yaw or run.yaw, frame.pitch or run.pitch, if vault.open then 0 else dt, events, controls.device, run)
	music:update(run,frame,view.audio,dt,events)
	if focused and not vault.open then meter:sample(delta,started) end
	view.hud:meter(meter,view.detailed,run.paused and run.still and run.still.clean)
end)

task.defer(function()
	for _, element in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Health, Enum.CoreGuiType.Chat } do
		pcall(function() StarterGui:SetCoreGuiEnabled(element, false) end)
	end
end)

script.Destroying:Connect(function()
	RunService:UnbindFromRenderStep(stepName)
	profile:destroy()
	controls:destroy()
	view:destroy()
	music:destroy()
	run.comfort:destroy()
	Shell.clear()
	Sentinel.clear()
end)
