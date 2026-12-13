-- Integration check for a place built from this checkout. Run from the repo root.
-- Lune supplies the real object tree and Roblox data types. The adapter below supplies
-- signals, input and a deterministic render loop. There is no GPU or sound playback.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local game = roblox.deserializePlace(fs.readFile("dist/Ante-Motum.rbxl"))
local Enum, V2, V3 = roblox.Enum, roblox.Vector2, roblox.Vector3
local key, device = Enum.KeyCode, Enum.UserInputType
local workspace = game:GetService("Workspace")
local lighting = game:GetService("Lighting")
local oldFog = {lighting.FogStart,lighting.FogEnd,lighting.FogColor}
local scripts = game:GetService("StarterPlayer").StarterPlayerScripts.AnteMotum
local gui = roblox.Instance.new("PlayerGui")
local camera = roblox.Instance.new("Camera")
camera.Parent = workspace
camera.ViewportSize = V2.new(1366, 768)
workspace.CurrentCamera = camera
game:GetService("Lighting").ClockTime = 12

local function noop() end
local function signal()
	local callbacks = {}
	return {
		Connect = function(_, callback)
			callbacks[callback] = true
			return { Disconnect = function() callbacks[callback] = nil end }
		end,
		fire = function(_, ...)
			for callback in callbacks do callback(...) end
		end,
	}
end

local signals = {}
local function signalFor(object)
	if not signals[object] then signals[object] = signal() end
	return signals[object]
end
roblox.implementProperty("GuiButton", "Activated", signalFor)
roblox.implementProperty("GuiObject", "InputBegan", signalFor)
roblox.implementProperty("Instance", "Destroying", signalFor)
roblox.implementMethod("Instance", "WaitForChild", function(object, name)
	return assert(object:FindFirstChild(name), name)
end)
roblox.implementMethod("Instance", "ClearAllChildren", function(object)
	for _, child in object:GetChildren() do child:Destroy() end
end)
roblox.implementMethod("WorldRoot", "BulkMoveTo", function(_, parts, frames)
	assert(#parts == #frames)
	-- Lune stores Position separately from CFrame.
	for i, part in parts do part.CFrame, part.Position = frames[i], frames[i].Position end
end)
roblox.implementMethod("Model", "PivotTo", function(model, frame)
	local delta = frame * model.WorldPivot:Inverse()
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") then child.CFrame = delta * child.CFrame end
	end
	model.WorldPivot = frame
end)
roblox.implementMethod("Model", "GetPivot", function(model) return model.WorldPivot end)
local playing, paused, serial = {}, {}, 0
roblox.implementMethod("Sound", "Play", function(sound)
	serial += 1
	sound.Playing = true
	playing[sound], paused[sound] = serial, nil
end)
roblox.implementMethod("Sound", "Stop", function(sound)
	sound.Playing = false
	playing[sound], paused[sound] = nil, nil
end)
roblox.implementMethod("Sound", "Pause", function(sound)
	assert(playing[sound])
	sound.Playing = false
	playing[sound], paused[sound] = nil, playing[sound]
end)
roblox.implementMethod("Sound", "Resume", function(sound)
	assert(paused[sound])
	sound.Playing = true
	playing[sound], paused[sound] = paused[sound], nil
end)

local active, keys, pad, mouse = device.Keyboard, {}, {}, V2.zero
local input = { TouchEnabled = false }
for _, name in {"InputBegan", "InputChanged", "InputEnded", "LastInputTypeChanged", "WindowFocusReleased", "WindowFocused", "TextBoxFocused", "TextBoxFocusReleased", "TouchEnded", "TouchMoved"} do
	input[name] = signal()
end
function input:GetLastInputType() return active end
function input:GetFocusedTextBox() return nil end
function input:GetMouseDelta()
	local value = mouse
	mouse = V2.zero
	return value
end
function input:GetGamepadState() return pad end
function input:IsGamepadButtonDown(_, code) return keys[code] end
function input:IsKeyDown(code) return keys[code] end

local run = {}
function run:BindToRenderStep(_, _, callback) self.callback = callback end
function run:UnbindFromRenderStep() self.callback = nil end
local services = {
	Players = { LocalPlayer = { WaitForChild = function() return gui end } },
	UserInputService = input, RunService = run, StarterGui = { SetCoreGuiEnabled = noop },
	GuiService = { MenuIsOpen = false, MenuOpened = signal(), MenuClosed = signal() },
}
local geometry = require("./geometry")
services.AssetService, services.EncodingService = geometry, geometry
local baking, fallbackWarning
local modules = {}
local function loadModule(module)
	if modules[module] then return modules[module] end
	local env = table.clone(roblox)
	env.game = { GetService = function(_, name) return services[name] or game:GetService(name) end }
	env.warn = function(message)
		if geometry.limit then fallbackWarning = message else warn(message) end
	end
	env.Content = { fromObject = function(mesh) return mesh end }
	env.workspace, env.script, env.require = workspace, module, loadModule
	env.task = { wait = noop, defer = function(fn)
		if modules[scripts.Sentinel] and fn == modules[scripts.Sentinel].prepare then
			geometry.pauseAt = 4
			baking = coroutine.create(fn)
			assert(coroutine.resume(baking))
		else
			fn()
		end
	end }
	env.Random = { new = function(seed)
		math.randomseed(seed)
		return {
			NextNumber = function(_, a, b) return a + math.random() * (b - a) end,
			NextInteger = function(_, a, b) return math.random(a, b) end,
		}
	end }
	local result = luau.load(module.Source, { environment = env, debugName = module.Name })()
	modules[module] = result
	return result
end

local function switch(kind)
	active = kind
	input.LastInputTypeChanged:fire(kind)
end
local function press(code)
	input.InputBegan:fire({ UserInputType = active, KeyCode = code }, false)
end
local function hud(name)
	return assert(gui.AnteMotumHUD:FindFirstChild(name, true), name)
end
local function tick(n)
	for _ = 1, n or 1 do run.callback(1 / 60) end
end
local function tap(name)
	signalFor(hud(name)):fire()
	tick()
end

-- Observe the live session so the campaign driver can choose movement.
-- All changes to the session still go through the packed input handlers.
local director = loadModule(game:GetService("ReplicatedStorage").AnteMotum.Director)
local createSession, session = director.new, nil
director.new = function(levels, combat, replay, night)
	session = createSession(levels, combat, replay, night, 845)
	return session
end
loadModule(scripts.Main)
director.new = createSession
tick()
do
	local api = loadModule(scripts.Sentinel)
	local art = loadModule(scripts.Art)
	local scene = workspace.AnteMotumScene
	local fallback = scene.Impression
	assert(baking and not api.ready and fallback:FindFirstChild("Visor") and fallback:FindFirstChild("Red shell") and not fallback:FindFirstChild("Clock card") and not fallback:FindFirstChild("Head"))
	geometry.pauseAt = 18
	assert(coroutine.resume(baking))
	assert(api.ready and not api.decorated and geometry.live == 18)
	tick()
	local base = scene.Impression
	assert(base:FindFirstChild("Head") and not fallback.Parent and session.sim.worldTime == 0)
	assert(coroutine.resume(baking))
	assert(api.ready and api.decorated and geometry.live == 19 and geometry.faces == 5314)
	tick()
	assert(not base.Parent and session.sim.worldTime == 0)
	local visible = scene.Impression
	local mask, sole = visible.Head.CFrame, visible.FootL.CFrame
	tick(90)
	assert(visible.Head.CFrame ~= mask and visible.FootL.CFrame == sole and session.sim.worldTime == 0)
	local other = art.enemy(workspace, "pistol")
	local sections, parts = 0, 0
	for _, part in other.model:GetChildren() do
		parts += 1
		if part:IsA("MeshPart") then
			assert(geometry:shape(visible[part.Name]) == geometry:shape(part))
			assert(other.joints[part.Name] and part.Anchored and not part.CanCollide and not part.CanQuery and not part.CanTouch)
			sections += 1
		end
	end
	assert(sections == 16 and parts <= 60)
	local saved, planted, previous = {}, {}, {}
	local function checkFrame(distance, charge, kick, pitch)
		other:pose(0, -distance, 0, distance, charge, 0, "pistol", kick, pitch, 1)
		local supported = 0
		for _, side in {"L", "R"} do
			local foot = other.model["Foot" .. side]
			local bottom = math.huge
			for _, v in geometry:shape(foot).v do
				bottom = math.min(bottom, foot.CFrame:PointToWorldSpace(v).Y)
			end
			assert(bottom > -0.0002, "sole clips below floor")
			if math.abs(foot.CFrame.UpVector.Z) < 1e-5 then
				assert(bottom < 0.0002)
				if planted[side] then assert((planted[side] - foot.Position).Magnitude < 0.0001) end
				planted[side] = foot.Position
				supported += 1
			else
				planted[side] = nil
			end
		end
		assert(supported > 0)
		for name in other.joints do
			local cf = other.model[name].CFrame
			assert(cf.Position.Magnitude < 15 and math.abs(cf.UpVector.Magnitude - 1) < .0001)
			if previous[name] then
				assert(previous[name].RightVector:Dot(cf.RightVector) > 0.91, "joint flip " .. name)
			end
			previous[name] = cf
		end
	end
	for i = 0, 160 do
		local phase = math.pi * i / 80
		checkFrame(i / 25, (1 - math.cos(phase)) / 2, math.max(0, -math.sin(phase)), .56 * math.sin(phase))
		if i == 60 then saved = table.clone(previous) end
	end
	-- Seeking back to a frame must reproduce all joint transforms from
	-- inputs alone. Fracture sampling must leave the displayed pose untouched.
	local phase = math.pi * 60 / 80
	other:pose(0, -2.4, 0, 2.4, (1 - math.cos(phase)) / 2, 0, "pistol", 0, .56 * math.sin(phase), 1)
	other:pose(1, 0, 1, 0, 0, 1, "fists", 0, 0, 0, true)
	for name, cf in saved do assert(other.model[name].CFrame == cf) end
	other:destroy()
	require("./masks")(art, geometry, workspace)
	print("Crimson Sentinel swapped on a stopped clock,", parts, "pieces per figure, shared templates, soles and replay verified")
end
assert(hud("Cover").Visible)
local comfortCheck=require("./comfort")
comfortCheck.routed(workspace.AnteMotumScene,session.comfort.bus)
comfortCheck.gear(session,camera,services,hud,tap,press,switch,tick)
do
	assert(session.frontDesk and hud("night").Text:find("SPACE"))
	assert(hud("Prompt").Text:find("last bus") and hud("Prompt").Text:find("stop time"))
	-- A detour through Practice must not spend Mara's introduction.
	tap("primary")
	assert(session.mode=="play" and not session.shift and session.orientation)
	press(key.M) tick()
	assert(session.mode=="title" and session.orientation and not session.guided)
	session.savedShift=session.night.load(session.night.revisit(2))
	press(key.N) tick()
	press(key.R) tick()
	assert(session.mode=="play" and session.level.case.id==2 and not session.guided and session.orientation)
	press(key.M) tick()
	session.savedShift=nil
	press(key.N) tick()
	assert(session.mode=="concourse")
	press(key.M) tick()
	assert(session.frontDesk and session.savedShift and hud("night").Text:find("MARA"))
	switch(device.Keyboard)
	press(key.Space) tick(60)
	assert(session.mode=="concourse")
	comfortCheck.routed(workspace.AnteMotumScene,session.comfort.bus)
	press(key.Space) tick(95)
	press(key.Space) tick(15)
	assert(session.guided and session.mode=="play" and session.sim.worldTime==0)
	assert(hud("Office time").Text=="17:59:00" and hud("Room state").Text=="STILL")
	assert(hud("Room clock").Parent==hud("Instruction"))
	for _,e in session.sim.enemies do assert(not e.shell) end
	assert(hud("Controls").Text:find("red figure") and not hud("Night score").Visible)
	switch(device.Touch) tick()
	local touch=gui.AnteMotumControls.TouchControls
	assert(not touch.jump.Visible and not touch.grab.Visible and touch.primary.Visible)
	assert(hud("Controls").Text:find("Hold Fire") and not hud("fold").Visible)
	local size=camera.ViewportSize
	for _,wh in {V2.new(390,844),V2.new(568,320),size} do
		camera.ViewportSize=wh
		tick()
		assert(hud("Instruction").Size.X.Offset<wh.X)
	end
	comfortCheck.routed(workspace.AnteMotumScene,session.comfort.bus)
	assert(session.comfort.steady and session.comfort.sound=="SOFT")
	local fixed=camera.CFrame
	local shell=workspace.AnteMotumScene:FindFirstChild("Origin shell",true)
	local steady=shell.CFrame
	tick(16)
	assert(shell.CFrame==steady and session.sim.worldTime==0)
	switch(device.MouseButton1) press(nil)
	for _=1,16 do
		tick()
		assert(camera.CFrame==fixed and camera.FieldOfView==76 and hud("Exposure").BackgroundTransparency==1)
	end
	input.InputEnded:fire({UserInputType=device.MouseButton1}) tick(14)
	assert(session.sim.kills==1 and session.sim.clock==0 and hud("Controls").Text:find("dodge"))
	assert(touch.jump.Visible and touch.grab.Visible and hud("fold").Visible)
	require("./threats")(session,camera,key,device,keys,input,hud,press,switch,tick,V2,
		function(delta) mouse=delta end,loadModule(scripts.Threats))
	switch(device.Keyboard) press(key.M) tick()
	assert(session.mode=="title" and session.savedShift and session.index==1)
	-- The rest of the fixture starts from a clean unsaved ticket.
	session.savedShift=nil
	session.orientation=false
	press(key.G) tick()
	press(key.J) press(key.K) tick()
	assert(session.comfort.bus.Volume==0)
	press(key.K) tick()
	press(key.G) tick()
	assert(not session.comfort.steady and session.comfort.sound=="ON")
	print("First visit | Clock In, Mara, one cue, touch reveal, red figure and frozen follow-through")
end
-- The first glass pane used to pass through the model during the menu orbit.
tap("right")
for _, viewport in {V2.new(1366, 768), V2.new(390, 844)} do
	camera.ViewportSize = viewport
	tick()
	local pane = session.level.panes[1]
	assert(camera.CFrame.Position.Z < pane.z - .1)
	local mask = workspace.AnteMotumScene.Impression.Head
	for _, v in geometry:shape(mask).v do
		local p = camera.CFrame:PointToObjectSpace(mask.CFrame * v)
		assert(math.abs(p.Y) < -p.Z * math.tan(math.rad(camera.FieldOfView / 2)), "clipped head")
	end
end
camera.ViewportSize = V2.new(1366, 768)
tap("left")
require("./paper")(session,camera,V2,key,device,keys,input,hud,tap,press,switch,tick,
	loadModule(scripts.Presentation),function(delta) mouse=delta end)
require("./minimal")(session,camera,V2,key,device,input,hud,tap,press,switch,tick,workspace.AnteMotumScene)
require("./inspection")(session,camera,V2,key,device,input,hud,tap,press,switch,tick,gui,geometry)
require("./hands")(session,camera,V2,key,device,keys,input,press,switch,tick,run,gui,geometry,
	loadModule(scripts.Presentation),function(delta) mouse=delta end)
require("./retake")(session,camera,V2,key,device,keys,input,hud,tap,press,switch,tick,run,
	loadModule(scripts.Presentation),function(delta) mouse=delta end)
require("./interception")(session,camera,V2,key,device,keys,input,hud,tap,press,switch,tick,run,
	loadModule(scripts.Presentation),function(delta) mouse=delta end,V3,loadModule(scripts.Angle))
require("./handoff")(session,key,device,keys,pad,input,press,switch,tick,gui,signalFor,V3,services.GuiService,run,loadModule(scripts.Presentation))
do
	local vault, before = session.vault, session.vault:pack()
	tap("vault")
	assert(hud("Orbit").Parent==hud("Display") and not gui:FindFirstChild("trial",true))
	assert(not gui:FindFirstChild("slot:1",true) and not gui:FindFirstChild("pair",true))
	tap("slot:2")
	local exhibit, orbit = hud("Exhibit"), hud("Orbit")
	local original = orbit.CFrame
	assert(hud("equip").Text=="START WITH MERIDIAN" and hud("Role").Text=="PISTOL" and exhibit:FindFirstChild("Meridian grip"))
	assert(vault.open and session.mode=="title")
	local shell = assert(exhibit:FindFirstChildWhichIsA("MeshPart"))
	local points = {}
	for i,vertex in geometry:shape(shell).v do points[i] = shell.CFrame*vertex end
	local factor = math.tan(math.rad(orbit.FieldOfView/2))
	for i=1,4 do
		if i==1 then switch(device.Keyboard) press(key.R)
		elseif i==2 then switch(device.Gamepad1) press(key.ButtonY)
		else switch(device.Touch) tap("rotate") end
		for _=1,7 do
			tick(4)
			assert(hud("Exhibit")==exhibit)
			for j=1,#points,5 do
				local p = orbit.CFrame:PointToObjectSpace(points[j])
				assert(math.abs(p.Y)<-p.Z*factor and math.abs(p.X)<-p.Z*factor*346/122,"clipped display")
			end
		end
		if i==2 then assert(orbit.CFrame.LookVector:Dot(original.LookVector)<-.86) end
	end
	assert(orbit.CFrame.LookVector:Dot(original.LookVector)>.999)
	for _,kind in {device.Touch,device.Keyboard,device.Gamepad1} do
		switch(kind)
		camera.ViewportSize = if kind==device.Touch then V2.new(390,844) else V2.new(1366,768)
		tick()
		if kind==device.Touch then tap("equip") elseif kind==device.Keyboard then press(key.Return) else press(key.ButtonA) end
		tick(2)
		assert(not vault.open and session.sim.item.id==2 and session.sim.partner.item.id==0)
		assert(not gui:FindFirstChild("Exhibit",true))
		switch(device.Keyboard)
		press(key.G)
		tick()
		assert(session.mode=="title" and vault.open and vault.cursor==2)
	end
	tap("slot:0")
	tap("equip")
	assert(vault:pack()==before and session.sim.item.id==0)
	assert(not gui:FindFirstChild("Exhibit",true))
	print("Two openers, gear preview, touch, keyboard and gamepad selection verified")
end
do
	-- Sight profiles are HUD projections. Move the housing, leave the
	-- central point stationary, keep wall text out of the aperture and
	-- show hand recovery even after the room has stopped.
	local forms={}
	local frames={[0]=12,7,13,9,11,9,10}
	local power={[0]=1.52,1.43,2.59,1.56,1.78,1.70,1.88}
	for _,id in {0,2,5} do
		switch(device.Keyboard)
		press(key.Space)
		tick()
		if id==2 then press(key.Two) end
		tick(19)
		if id==5 then press(key.V) tick(21) end
		switch(device.MouseButton2)
		press(nil)
		local previous=camera.FieldOfView
		local field=hud("Eye relief")
		assert(not field.Visible and #field:GetChildren()==4)
		local opacity=0
		for i=1,frames[id] do
			tick()
			assert(camera.FieldOfView<previous)
			local darkness=1-field.Shade.BackgroundTransparency
			assert(field.Visible and darkness>opacity and darkness<.27)
			opacity=darkness
			previous=camera.FieldOfView
			local factor=math.tan(math.rad(38))/math.tan(math.rad(camera.FieldOfView/2))
			local u=i/frames[id]
			assert(math.abs(factor-(1+(power[id]-1)*u*u*(3-2*u)))<.0001)
		end
		assert(session.sim.zoom==1 and session.sim.worldTime==0)
		local projection=hud("Projection")
		local title=workspace.AnteMotumScene:FindFirstChild("Department lettering",true):FindFirstChildWhichIsA("TextLabel",true)
		assert(projection.Visible and not title.Visible)
		for _,p in field:GetChildren() do
			local stops=p.UIGradient.Transparency.Keypoints
			assert((p.Size.X.Scale<.5 or p.Size.Y.Scale<.5) and stops[1].Value==0 and stops[#stops].Value==1)
		end
		local count=#projection:GetChildren()
		local signature=""
		for _,p in projection:GetChildren() do
			if p.Name=="Index" and p.Visible then
				assert(math.abs(p.Position.X.Offset)>=7)
				signature..=tostring(p.Rotation).."/"
			end
		end
		assert(#signature>0 and not forms[signature])
		forms[signature]=true
		local light=projection.Index
		local center=light.Position
		local dot=hud("Sight").Dot
		local anchor=dot.Position
		switch(device.MouseButton1) press(nil) tick()
		input.InputEnded:fire({UserInputType=device.MouseButton1})
		assert(session.sim.shotsFired==1)
		assert(math.abs(light.Position.X.Offset)>math.abs(center.X.Offset))
		-- Project a point on the actual look direction through the moving
		-- camera. The center stays on the shot throughout recoil, independent
		-- of the larger motion of the gun.
		local yaw,pitch=session.yaw,session.pitch
		local dir=V3.new(math.sin(yaw)*math.cos(pitch),math.sin(pitch),-math.cos(yaw)*math.cos(pitch))
		local function checkProjection()
			local p=camera.CFrame:VectorToObjectSpace(dir)
			local k=-camera.ViewportSize.Y/(2*math.tan(math.rad(camera.FieldOfView*.5))*p.Z)
			local pos=hud("Sight").Position
			assert(math.abs(pos.X.Offset-k*p.X)<.501 and math.abs(pos.Y.Offset+k*p.Y)<.501)
			assert(yaw==session.yaw and pitch==session.pitch)
			return pos.Y.Offset
		end
		local peak=0
		for i=1,32 do
			tick()
			peak=math.max(peak,checkProjection())
		end
		assert(peak>0 and peak<22 and checkProjection()==0)
		local now=session.sim.worldTime
		tick(3)
		assert(session.sim.worldTime==now and light.Position==center)
		assert(dot.Position==anchor and #projection:GetChildren()==count)
		input.InputEnded:fire({UserInputType=device.MouseButton2})
		tick(11)
		assert(session.sim.zoom==0 and math.abs(camera.FieldOfView-76)<.0001)
		assert(not projection.Visible and not field.Visible and title.Visible)
		if id==2 then
			switch(device.Keyboard)
			press(key.E)
			tick()
			local restore=camera.ViewportSize
			local aim={x=0,y=0,z=-1}
			local ray={}
			local function checkWings()
				local s=session.sim
				for side=-1,1,2 do
					s:fanRay(aim,side,ray)
					local p=camera.CFrame:VectorToObjectSpace(V3.new(ray.x,ray.y,ray.z))
					local k=-camera.ViewportSize.Y/(2*math.tan(math.rad(camera.FieldOfView*.5))*p.Z)
					local center=hud("Sight").Position
					local mark=hud(if side<0 then "Left ray" else "Right ray")
					assert(mark.Visible)
					assert(math.abs(center.X.Offset+mark.Position.X.Offset-k*p.X)<.501)
					assert(math.abs(center.Y.Offset+mark.Position.Y.Offset+k*p.Y)<.501)
				end
			end
			checkWings()
			camera.ViewportSize=V2.new(390,844)
			switch(device.MouseButton2)
			press(nil)
			for _=1,12 do tick() checkWings() end
			switch(device.MouseButton1)
			press(nil)
			tick()
			input.InputEnded:fire({UserInputType=device.MouseButton1})
			for _=1,9 do tick() checkWings() end
			input.InputEnded:fire({UserInputType=device.MouseButton2})
			switch(device.Keyboard)
			press(key.E)
			camera.ViewportSize=restore
			tick()
			assert(not hud("Left ray").Visible and not hud("Right ray").Visible)
		end
		switch(device.Keyboard)
		press(key.M) tick(2)
	end
	print("Origin, Meridian and Noon sights, clear center, projected recoil and frozen return verified")
end
do
	-- Measure sight drift on the packed rig after an identical mouse sweep.
	-- Normalize to a 720-line image so viewport changes do not change this
	-- measurement. Only the housing should follow the turn.
	local function sight()
		local center,n=V3.zero,0
		for _,v in workspace.AnteMotumScene["First person"]:GetChildren() do
			if v.Name=="Sightline" then center+=v.Position n+=1 end
		end
		assert(n==2)
		local p=camera.CFrame:PointToObjectSpace(center/n)
		local k=-360/(math.tan(math.rad(camera.FieldOfView*.5))*p.Z)
		return V2.new(p.X*k,-p.Y*k)
	end
	switch(device.Keyboard)
	local expected
	for _,hz in {20,30,60,120,240} do
		press(key.Space) tick(3)
		local start=sight()
		for _=1,hz/5 do
			mouse=V2.new(1.6/hz/.0027,-.84/hz/.0027)
			run.callback(1/hz)
		end
		local delta=sight()-start
		assert(math.abs(math.abs(delta.X)-8.52)<.09)
		assert(not expected or (delta-expected).Magnitude<.04)
		expected=delta
		assert(session.sim.worldTime==0)
		press(key.M) tick(2)
	end

	-- A shot from a run and a fast turn share one render step. The light
	-- stays on the moving hands, but the trail keeps its release point.
	local client=loadModule(scripts.Presentation)
	local render,view=client.render,nil
	client.render=function(self,...)
		view=self
		render(self,...)
	end
	press(key.Space) tick(3)
	keys[key.W]=true tick(14)
	assert(session.sim.handling.cruise>.55)
	switch(device.MouseButton1)
	press(nil) mouse=V2.new(215,0) tick()
	input.InputEnded:fire({UserInputType=device.MouseButton1})
	keys[key.W]=nil
	client.render=render
	assert(session.sim.shotsFired==1 and #view.releases==0)
	local _,shot=next(view.shots)
	local start=view.hands:muzzle()
	assert((start-shot.start-shot.offset).Magnitude<.0001)
	local function attached()
		local count=0
		for _,flare in view.flares do
			if flare.mount then
				assert((flare.mount-view.hands:muzzle()).Magnitude<.0001)
				count+=1
			end
		end
		return count
	end
	assert(attached()>0)
	tick()
	assert(attached()>0 and (view.hands:muzzle()-start).Magnitude>.1)
	assert((start-shot.start-shot.offset).Magnitude<.0001)
	tick(6)
	assert(attached()==0)
	switch(device.Keyboard)
	press(key.M) tick(2)
	print("Projected turn at 20–240 Hz and a mobile flash with fixed trail origin verified")
end
do
	-- Aim through the actual chest, keeping every other part of the
	-- silhouette eligible for damage. Nothing floats over the head.
	switch(device.Keyboard)
	press(key.Space) tick(6)
	local s=session.sim
	local center
	for _,v in workspace.AnteMotumScene:GetChildren() do
		if v.Name=="Impression" then
			assert(not v:FindFirstChild("Crown") and not v:FindFirstChild("Halo") and not v:FindFirstChild("Diadem"))
			if v["Red shell"].Position.Y>0 and v.Chest.Position.Z>9 then center=v.Chest.Position end
		end
	end
	assert(center and math.abs(center.Y-2.76)<.25)
	local pitch=math.atan2(center.Y-s.eye,s.z-center.Z)
	mouse=V2.new(math.atan2(center.X-s.x,s.z-center.Z)/.0027,-pitch/.0027)
	tick(11)
	assert(not hud("Line").Visible)
	switch(device.MouseButton1) press(nil) tick()
	input.InputEnded:fire({UserInputType=device.MouseButton1}) tick(14)
	assert(s.breaches==1 and s.clock==0 and s.ammo==s.capacity)
	assert(hud("Aligned").Text=="BREACH ×1")
	assert(not hud("Line").Visible and hud("Callout").Text=="BREACH ×1")
	assert(not hud("Drop preview").Visible and not hud("Damage").Visible)
	switch(device.Keyboard)
	press(key.H) tick()
	assert(hud("Line").Visible and hud("Drop preview").Visible and hud("Damage").Visible)
	assert(hud("Drop preview").Text:find("ON CLEAR"))
	press(key.H) tick()
	local tape=session.tape
	tape:begin()
	local take=assert(tape.feature)
	assert(take.breaches==1)
	tape:begin(0)
	local frame,events=tape:sample(0)
	local reset=events[1]
	assert(reset.kind=="reset" and #events==1 and frame.breaches==1)
	local hit=reset.debris[1]
	assert(hit.breach and hit.y>2 and hit.y<3.2)
	local angle=loadModule(scripts.Angle)
	for _,aspect in {16/9,390/844} do
		local plan=assert(angle.plan(s,take,aspect))
		for i=0,60 do
			local view,fov=angle.sample(plan,tape.duration*i/60)
			for _,y in {.19,3.5,4.09} do
				local p=view:PointToObjectSpace(V3.new(hit.pose.x,y,hit.pose.z))
				local scale=-p.Z*math.tan(math.rad(fov*.5))
				assert(math.abs(p.Y)<scale*.8 and math.abs(p.X)<scale*aspect)
			end
		end
	end
	local plates=loadModule(scripts.Carapace)
	local folder=roblox.Instance.new("Folder")
	local debris=loadModule(scripts.Fragments).new(s.level,folder)
	local function pose()
		plates.release(debris,hit)
		debris:render(hit.time+.04,true)
		assert(#debris.active==12 and debris.count<=24)
		return debris.active[1].part.CFrame
	end
	local held=pose()
	debris:render(hit.time+.04,true)
	assert(debris.active[1].part.CFrame==held)
	debris:render(hit.time+.1,true)
	assert(debris.active[1].part.CFrame~=held)
	debris:reset()
	debris.limit=184
	assert(pose()==held and #folder:GetChildren()==17)
	debris:render(hit.time+1.14,true)
	assert(#debris.active==0)
	debris:destroy()
	folder:Destroy()
	switch(device.Keyboard)
	press(key.M) tick(2)
	print("Visible body hit, cell return, silent seek, both debris budgets and two camera aspects verified")
end
do
	-- Warm swaps reuse both rigs. A stopped room must retain the exact
	-- ring, even when an equipment panel interrupts the draw animation.
	switch(device.Keyboard)
	press(key.Space)
	tick(9)
	local sim = session.sim
	local scene = workspace.AnteMotumScene
	local original=scene["First person"]
	assert(not hud("noon").Visible and sim.solar==2 and hud("Reserve key").Text=="V 2")
	press(key.H) tick()
	assert(hud("noon").Visible)
	press(key.H) tick()
	press(key.V)
	tick(1)
	assert(sim.weapon=="noon" and sim.draw>0 and scene["First person"]==original)
	tick(14)
	local now=scene["First person"]
	assert(now~=original)
	assert(hud("Remaining").Text=="02" and hud("Capacity").Text=="/03")
	assert(now["Sun 2"].Material==Enum.Material.Neon and now["Sun 3"].Material~=Enum.Material.Neon)
	assert(sim.draw==0 and sim.worldTime==0 and sim.shotsFired==0)
	switch(device.Gamepad1)
	press(key.DPadRight)
	tick(13)
	assert(sim.weapon=="pulse" and scene["First person"]==original)
	switch(device.Touch)
	camera.ViewportSize=V2.new(390,844)
	tick()
	tap("noon")
	tick(12)
	assert(scene["First person"]==now and hud("Cells").Text=="02/03")
	camera.ViewportSize=V2.new(1366,768)
	switch(device.Keyboard)
	mouse=V2.new(0,.119/.0027)
	tick()
	switch(device.MouseButton1)
	press(nil)
	tick()
	input.InputEnded:fire({UserInputType=device.MouseButton1})
	tick(49)
	assert(sim.kills==1 and sim.criticals==1 and sim.clock==0 and sim.solar==1)
	local sunlight=assert(scene:FindFirstChild("Sunlight"))
	local pose=sunlight.CFrame
	local t=sim.worldTime
	tick(13)
	signalFor(hud("vault")):fire()
	tick(7)
	tap("vault")
	assert(sunlight.CFrame==pose and sim.worldTime==t and sim.kills==1)
	assert(now["Sun 2"].Material~=Enum.Material.Neon and now["Sun 1"].Material==Enum.Material.Neon)
	keys[key.Space]=true
	tick(28)
	keys[key.Space]=nil
	assert(sim.kills==2 and sim.sunKills==1 and not scene:FindFirstChild("Sunlight"))
	switch(device.Keyboard)
	press(key.One)
	tick(12)
	assert(sim.weapon=="pulse" and scene["First person"]==original and sim.ammo==8)
	press(key.V)
	tick(12)
	assert(sim.weapon=="noon")
	switch(device.MouseButton1)
	press(nil)
	tick(54)
	-- Continuing to hold through auto-return must not waste a primary shot.
	assert(sim.weapon=="pulse" and sim.shotsFired==2 and sim.solar==0 and sim.ammo==8)
	input.InputEnded:fire({UserInputType=device.MouseButton1})
	switch(device.Keyboard)
	press(key.V)
	tick()
	assert(sim.weapon=="pulse" and hud("Binding").Text=="PRECISION FOR NOON")
	press(key.M)
	tick()
	assert(session.mode=="title" and session.sim.solar==2)
	print("Noon, return on empty, warm swaps, frozen shock front and mobile charge display verified")
end
do
	switch(device.Keyboard)
	press(key.Right)
	tick(2)
	press(key.Space)
	tick(19)
	local scene,sim=workspace.AnteMotumScene,session.sim
	local wing=assert(scene:FindFirstChild("Cantor wing 1"))
	assert(hud("Wing meter").Visible and hud("Strength").Text=="600")
	local function burst(x,y,z,frames)
		local dx,dz=x-sim.x,z-sim.z
		local pitch=math.atan2(y-sim.eye,math.sqrt(dx*dx+dz*dz))
		local yaw=(math.atan2(dx,-dz)-session.yaw+math.pi)%(2*math.pi)-math.pi
		switch(device.Keyboard)
		mouse=V2.new(yaw/.0027,(session.pitch-pitch)/.0027)
		tick(5)
		switch(device.MouseButton1)
		press(nil)
		tick(frames)
		input.InputEnded:fire({UserInputType=device.MouseButton1})
		tick(8)
	end
	local function advance()
		keys[key.Space]=true
		tick(14)
		keys[key.Space]=nil
		tick(24)
	end
	burst(-3.1,2.65,0,34)
	advance()
	assert(sim.kills==1 and not wing.Parent and not hud("Wing meter").Visible)
	assert(sim.chord==3)
	for count=1,3 do assert(scene:FindFirstChild("Chorus "..count)) end
	assert(not scene:FindFirstChild("Hanging chime") and hud("Trait").Text=="CHORUS")
	assert(hud("Remaining").Text=="∞" and hud("Capacity").Text=="")
	local casing=scene["First person"]:FindFirstChildWhichIsA("MeshPart")
	local trim=scene["Chorus 3"]
	switch(device.Keyboard)
	press(key.E)
	tick(12)
	assert(not scene:FindFirstChild("Chorus 1") and hud("Remaining").Text=="08" and not trim.Parent)
	press(key.E)
	tick(12)
	assert(scene:FindFirstChild("Chorus 3") and hud("Remaining").Text=="∞" and scene["Chorus 3"]==trim and scene["First person"]:FindFirstChildWhichIsA("MeshPart")==casing)
	local previous=sim.shotsFired
	burst(8,2.61,8,15)
	assert(sim.shotsFired==previous+3 and sim.ammo==sim.capacity and sim.kills>=2)
	-- The same full meter can also drive the paired dial. Choose it
	-- with a different input device and pause halfway through the turn.
	assert(sim.charge==4)
	switch(device.Keyboard)
	press(key.X)
	tick(2)
	assert(hud("noon").Visible and hud("Compose").Text:find("Zenith"))
	local frozen=sim.worldTime
	switch(device.Gamepad1)
	press(key.DPadRight)
	tick(48)
	local hands=scene["First person"]
	local dial,glove=hands["Zenith dial"],hands["Winding hand"]
	assert(sim.zenith==6 and sim.charge==0 and sim.worldTime==frozen)
	assert(hud("Held").Text=="ZENITH" and hud("Remaining").Text=="04" and hud("Capacity").Text=="/06")
	assert(hud("compose").Text=="WINDING" and not hud("noon").Visible)
	local cameo,wind=dial["Hour 6"].CFrame,sim.winding
	tap("vault")
	tick(12)
	assert(session.vault.open and sim.winding==wind and dial["Hour 6"].CFrame==cameo)
	tap("vault")
	tick(34)
	assert(not glove.Parent and sim.winding==0 and sim.worldTime==frozen and hud("Remaining").Text=="06")
	switch(device.Touch)
	tap("noon")
	tick(13)
	assert(sim.weapon=="pulse" and hud("noon").Text=="ZEN 6")
	tap("noon")
	tick(13)
	assert(sim.weapon=="noon" and hands["Zenith dial"]==dial and hud("Remaining").Text=="06")
	burst(0,3.4,-15,1)
	assert(sim.zenith==5 and hud("Trait").Text=="SUNBURST" and hud("Remaining").Text=="05")
	assert(dial["Hour 6"].Color~=dial["Hour 4"].Color)
	print("Zenith choice, controller activation, winding, vault pause, touch swap and pair display passed")
	switch(device.Keyboard)
	press(key.R)
	tick(4)
	assert(sim.chord==0 and wing.Parent==scene and not scene:FindFirstChild("Chorus 1"))
	press(key.M)
	tick()
	press(key.Left)
	tick()
	assert(session.mode=="title" and session.index==1)
	print("Cantor flinch, body notes, three pairs on the sight, sustained Chorus and retry passed")
end
-- Pulse is the default. Only a press made after entering may latch fire.
assert(session.level.volley and hud("style").Text:find("PULSE"))
switch(device.MouseButton1)
press(nil)
tick()
local frozen = workspace.AnteMotumScene.Impression.Head.CFrame
tick(11)
assert(workspace.AnteMotumScene.Impression.Head.CFrame == frozen)
assert(session.sim.shotsFired==0 and hud("Held").Text=="ORIGIN")
do
	-- Fit Solar Origin and the four extra Night Shift cells.
	local sim, v = session.sim, session.vault
	local mark,plate=v.marks[0],sim.level.plate
	v.marks[0]=36
	sim.level.plate=3
	sim:equip(v:current(),true,v:second())
	tick(2)
	assert(sim.ammo==13 and hud("Cells").Text=="13/13")
	local rows={}
	for _,part in gui.AnteMotumHUD:GetDescendants() do
		if part.Name=="Cell" and part.Visible then
			local y=part.Position.Y.Offset
			rows[y]=(rows[y] or 0)+1
			assert(part.Position.X.Offset>10 and part.Position.X.Offset<156)
		end
	end
	assert(rows[46]==13)
	assert(hud("Remaining").Text=="13" and hud("Capacity").Text=="/13")
	assert(not hud("Drop preview").Visible)
	switch(device.Touch)
	tick()
	assert(hud("Cells").Visible and not hud("Remaining").Visible)
	switch(device.MouseButton1)
	tick()
	assert(not hud("Cells").Visible and hud("Remaining").Visible)
	v.marks[0],sim.level.plate=mark,plate
	sim:equip(v:current(),true,v:second())
	tick()
end
press(nil)
tick(24)
local firstBurst = session.sim.shotsFired
assert(firstBurst >= 3 and session.sim.shells == 1 and session.sim.kills == 1)
input.InputEnded:fire({UserInputType = active})
tick(61)
assert(session.sim.shotsFired == firstBurst and session.sim.ammo == 8)
switch(device.Keyboard)
press(key.Q)
tick()
assert(hud("Held").Text == "BANK" and workspace.AnteMotumScene:FindFirstChild("Bank guide"))
press(key.E)
tick()
assert(hud("Held").Text == "PRISM" and not workspace.AnteMotumScene:FindFirstChild("Bank guide"))
switch(device.Gamepad1)
press(key.ButtonR2)
tick(25)
local fans = session.sim.shotsFired
assert(fans == firstBurst + 2)
input.InputEnded:fire({UserInputType = active, KeyCode = key.ButtonR2})
tick(25)
assert(session.sim.shotsFired == fans)
press(key.ButtonL2)
tick()
assert(session.sim.weapon == "bank")
press(key.ButtonY)
tick()
switch(device.Touch)
tick()
local buttons = gui.AnteMotumControls.TouchControls
assert(buttons.primary.Text == "FIRE" and buttons.grab.Text == "PRISM" and buttons.throw.Text == "BANK")
local finger = {UserInputType = active}
signalFor(buttons.primary):fire(finger)
tick(23)
input.TouchEnded:fire(finger)
local burst = session.sim.shotsFired
tick(25)
assert(burst >= 3 and session.sim.shotsFired == burst)
signalFor(buttons.throw):fire({UserInputType = active})
tick()
assert(session.sim.weapon == "bank")
signalFor(buttons.primary):fire(finger)
tick(2)
input.WindowFocusReleased:fire()
local before = session.sim.shotsFired
tick(12)
input.WindowFocused:fire()
tick(30)
assert(session.sim.shotsFired == before)
switch(device.Keyboard)
press(key.M)
tick()
-- Let Atrium's first round hang at the gold brackets. The world must
-- wait for the player at both ends of the counter, including after firing.
do
	local angle = loadModule(scripts.Angle)
	local opening = session.index
	for _ = 1, 6 do
		if session.index == 3 then break end
		press(key.Right)
		tick()
	end
	press(key.Space)
	tick(19)
	local s = session.sim
	keys[key.Space] = true
	for _ = 1, 120 do
		tick()
		if hud("Approach").Visible and hud("Light").BackgroundColor3.G > .6 then break end
	end
	keys[key.Space] = nil
	tick(14)
	assert(s.clock == 0 and hud("Binding").Text == "DODGE FOR COUNTER")
	keys[key.C], keys[key.Space] = true, true
	tick(24)
	keys[key.Space] = nil
	tick(7)
	assert(s.counterReady and s.charge == 1 and hud("CloseCall").Visible)
	assert(hud("Ready").Text:find("COUNTER") and hud("Overprint").Visible)
	mouse = V2.new(0, -math.atan2(3.35-s.eye, 18)/.0027)
	tick(14)
	switch(device.MouseButton2)
	press(nil)
	tick(13)
	switch(device.MouseButton1)
	press(nil)
	tick()
	input.InputEnded:fire({UserInputType=device.MouseButton1})
	tick(13)
	input.InputEnded:fire({UserInputType=device.MouseButton2})
	tick(12)
	local trail = assert(workspace.AnteMotumScene:FindFirstChild("Counter trail",true))
	local thread = trail.Filament.CFrame
	local held = s.worldTime
	tick(12)
	assert(s.kills == 0 and s.worldTime == held and s.clock == 0 and thread == trail.Filament.CFrame)
	assert(not s.counterReady and not hud("Overprint").Visible and not hud("CloseCall").Visible)
	keys[key.Space] = true
	tick(10)
	table.clear(keys)
	assert(s.counters == 1 and s.charge == 2 and s.kills == 1)
	-- This impact is between two columns. Check the entire arc, not only
	-- the starting pose. Pausing must return the very same view.
	session.tape:begin()
	local take = assert(session.tape.feature)
	local shot = take.hits[1]
	local target = V3.new(shot.pose.x,2.28,shot.pose.z)
	assert(take.counter and #take.hits == 1)
	for _,aspect in {16/9, 390/844} do
		local plan = assert(angle.plan(s,take,aspect))
		if aspect > 1 then assert(plan.arc and math.abs(plan.arc) > .7) end
		for i = 0,60 do
			local t = take.start + (take.finish-take.start)*i/60
			local view,fov = angle.sample(plan,t)
			assert(view == angle.sample(plan,t) and s:clearView(view.Position,target))
			for _,y in {0,-2,1.22,1.98} do
				local p = view:PointToObjectSpace(target+V3.new(0,y,0))
				local height = -p.Z*math.tan(math.rad(fov*.5))
				assert(math.abs(p.Y)<height*.82 and math.abs(p.X)<height*aspect)
			end
		end
	end
	switch(device.Keyboard)
	press(key.R)
	tick(3)
	assert(not workspace.AnteMotumScene:FindFirstChild("Counter trail",true))
	assert(session.sim.closeCalls == 0 and not session.sim.counterReady)
	press(key.M)
	tick()
	for _ = 1, 6 do
		if session.index == opening then break end
		press(key.Left)
		tick()
	end
	print("Atrium gold brackets, suspended counter, contact and trail cleanup verified")
end
press(key.Z)
tick()
assert(session.carbon and hud("style").Text:find("CARBON"))
do
	tap("primary")
	tick(2)
	assert(session.sim.level.carbon and hud("fold").Visible)
	press(key.F) tick(2)
	local s=session.sim
	assert(s.imprint and s.ammo==2 and s.worldTime==0)
	assert(workspace.AnteMotumScene["First person"]:FindFirstChildWhichIsA("MeshPart"))
	assert(hud("fold").Text:find("RESTAMP") and workspace.AnteMotumScene:FindFirstChild("Carbon line"))
	local mark=s.imprint
	switch(device.Gamepad1) press(key.DPadDown) tick()
	assert(s.imprint~=mark and s.ammo==2)
	switch(device.Touch) tick()
	tap("fold") tick()
	assert(hud("fold").Text=="RESTAMP")
	switch(device.MouseButton1) press(nil) tick()
	input.InputEnded:fire({UserInputType=device.MouseButton1})
	local n=0
	for _,v in s.shots do if v.carbon then n+=1 end end
	assert(n==1 and s.shotsFired==1 and s.ammo==1)
	switch(device.Keyboard) press(key.R) tick(2)
	assert(not s.imprint and s.weapon=="fists")
	for _,p in workspace.AnteMotumScene:GetChildren() do
		if p.Name=="Carbon line" then assert(p.Transparency==1) end
	end
	press(key.M) tick(2)
end
print("Pulse hold and release, pattern selection, guide, recharge and focus loss verified on the packed client")
tap("right")
assert(hud("Type").Room.Text == "02    COPY ROOM")
tap("left")
assert(hud("Type").Room.Text == "01    RECEPTION")
tap("primary")
tick()
assert(input.MouseBehavior == Enum.MouseBehavior.LockCenter)
assert(hud("Binding").Text == "CLICK  DISARM")
local origin = camera.CFrame.Position
local function checkJump(jump, flow, hint)
	jump()
	tick(50)
	local high = camera.CFrame.Position
	assert(math.abs(high.Y - 6.9625) < 0.001 and hud("Binding").Text == hint)
	assert(hud("Tempo").Size.X.Scale == 0 and session.sim.airborne)
	jump()
	tick(6)
	assert(camera.CFrame.Position == high, "extra press moved the airborne player")
	flow(true)
	tick(27)
	assert(not session.sim.airborne and camera.CFrame.Position.Y < 3.35)
	flow(false)
	tick(34)
	assert(math.abs(camera.CFrame.Position.Y - 3.35) < 0.001)
end
checkJump(function() press(key.LeftShift) end, function(held) keys[key.Space] = held end, "HOLD SPACE TO LAND")
press(key.R)
tick()
-- Run backwards into open space. Going forward reaches the first figure mid-slide.
keys[key.S] = true
tick(10)
keys[key.C] = true
tick(12)
assert(math.abs(camera.CFrame.Position.Y - 1.55) < 0.001)
assert(camera.FieldOfView > 77 and math.abs(camera.CFrame.RightVector.Y) > 0.005)
keys[key.C] = nil
keys[key.S] = nil
assert((camera.CFrame.Position - origin).Magnitude > 0.1)
input.WindowFocusReleased:fire()
local pausedCamera = camera.CFrame.Position
tick(20)
assert(pausedCamera == camera.CFrame.Position and input.MouseBehavior == Enum.MouseBehavior.Default)
assert(workspace.AnteMotumScene.ClockWind.Volume == 0)
input.WindowFocused:fire()
press(key.R)
tick()
assert(camera.CFrame.Position == origin and camera.FieldOfView == 76)
press(key.E)
tick(9)
assert(hud("Held").Text == "PISTOL")
assert(hud("Instruction").Visible and hud("Controls").Text:find("Click Shoot"))
switch(device.MouseButton1)
press(nil)
tick()
local first = assert(workspace:FindFirstChild("Round", true))
assert(first.Trace.Transparency < 1 and first.Thread.Transparency == 1)
assert(workspace.AnteMotumScene.Fragments:FindFirstChild("Flare"))
assert(camera.FieldOfView == 76, "kick preceded the flash")
keys[key.Space] = true
tick()
assert(camera.FieldOfView > 76.4 and first.FineTrace.Transparency < 1)
tick(8)
keys[key.Space] = nil
assert(not workspace:FindFirstChild("Round", true))
assert(not hud("Instruction").Visible)
assert(workspace.AnteMotumScene.ClockWind.Volume > 0)
print("Client startup, focus pause, movement, mouse action and Flow passed")

-- Restart under load. Check that no extra figures or fragments accumulate.
local scene = workspace.AnteMotumScene
local function figures()
	local count = 0
	for _, item in scene:GetChildren() do
		if item.Name == "Impression" then count += 1 end
	end
	return count
end
local function pieces()
	local fragments = {}
	for _, item in workspace.AnteMotumScene.Fragments:GetChildren() do
		if item.Name == "Splinter" then table.insert(fragments, item.CFrame) end
	end
	return fragments
end
local function samePieces(a, b)
	assert(#a == #b)
	for i, cf in a do
		assert((cf.Position - b[i].Position).Magnitude < 0.0001)
		assert((cf.UpVector - b[i].UpVector).Magnitude < 0.0001)
	end
end
-- Back away as the second figure approaches from the left. It crosses
-- the path of the first round without the player making an attack.
switch(device.Keyboard)
press(key.R)
tick()
keys[key.Space] = true
tick(48)
keys[key.S] = true
tick(10)
local opened = 0
for _, part in scene:GetDescendants() do
	if part.Name == "Focus" and part.Transparency == 0 then opened += 1 end
end
assert(opened == 4 and figures() == 2)
tick(17)
keys[key.S] = nil
tick(6)
keys[key.Space] = nil
tick(8)
assert(session.sim.crossfires == 1 and session.sim.shotsFired == 0 and figures() == 1)
assert(not hud("Contact").Visible and session.sim.clock == 0)
local caught = pieces()
tick(12)
assert(#caught >= 120)
samePieces(caught, pieces())
print("Backing up in Reception causes a crossfire break with no player hit marker, then freezes the pieces")

local baseline, splinter, frozen
for _, hz in {20, 30, 60, 144, 240, 60} do
	switch(device.Keyboard)
	press(key.R)
	tick()
	baseline = baseline or #scene:GetDescendants()
	assert(#scene:GetDescendants() == baseline and figures() == 2)
	assert(#scene.Fragments:GetChildren() == 0 and not hud("Contact").Visible)
	press(key.E)
	tick(8)
	switch(device.MouseButton1)
	press(nil)
	for _ = 1, math.ceil(hz * 0.3) do run.callback(1 / hz) end
	assert(figures() == 1 and session.sim.clock == 0)
	frozen = frozen or pieces()
	assert(#frozen >= 120 and #frozen <= 160)
	samePieces(frozen, pieces())
	splinter = splinter or scene.Fragments:FindFirstChild("Splinter")
	assert(splinter and splinter.Parent == scene.Fragments)
end
print("A close impact held the same fragments at 20–240 Hz and reused the pool across retries")

-- Finish the second figure and stop the clock between waves.
tick(9)
mouse = V2.new(math.atan2(-9.1, 6.6) / 0.0027, 0)
press(nil)
keys[key.Space] = true
tick(11)
keys[key.Space] = nil
tick(3)
assert(figures() == 0 and hud("Binding").Text == "HOLD SPACE TO ADVANCE")
local marks = {}
for _, item in scene.Reception:GetChildren() do
	if item.Name == "Registration" then
		table.insert(marks, { item.Stroke, item.Stroke.CFrame })
	end
end
assert(#marks == 3)
tick(20)
for _, pair in marks do assert(pair[1].CFrame == pair[2]) end
keys[key.Space] = true
tick(6)
for _, pair in marks do assert(pair[1].CFrame ~= pair[2]) end
tick(22)
keys[key.Space] = nil
assert(figures() == 3 and not scene:FindFirstChild("Registration", true))
print("Next wave marked three entrances, waited for Flow and replaced all marks with figures")

-- Face the ground, fire, then leave the clock stopped. Only the four
-- wedges that form the chipped surface should stay put when time resumes.
switch(device.Keyboard)
press(key.R)
tick()
press(key.E)
tick(8)
mouse = V2.new(0, 375)
tick()
switch(device.MouseButton1)
press(nil)
tick(16)
local chips = {}
for _, item in scene.Fragments:GetChildren() do
	if item.Name == "Splinter" then
		-- A fixed chip gets a direct CFrame write. Lune's separate
		-- Position field may still describe a prior use of this wedge.
		assert(item.CFrame.Position.Y > 0, "piece emitted below the floor")
		chips[item] = item.CFrame
	end
end
assert(#scene.Fragments:GetChildren() == 13)
tick(15)
for item, frame in chips do assert(item.CFrame == frame) end
keys[key.Space] = true
tick(8)
keys[key.Space] = nil
local fixed = 0
for item, frame in chips do
	if item.CFrame == frame then
		assert(frame.RightVector.Y > 0.999)
		fixed += 1
	end
end
assert(fixed == 4)
print("Ground impact froze as a unit, then nine chips separated from the four fixed facets")

-- Meet a frontal shot in the opening lane with a second shot.
switch(device.Keyboard)
press(key.R)
tick()
assert(#scene.Fragments:GetChildren() == 0)
press(key.E)
keys[key.Space] = true
tick(68)
keys[key.Space] = nil
tick()
assert(scene:FindFirstChild("IncomingRound"))
switch(device.MouseButton1)
press(nil)
tick(4)
assert(not scene:FindFirstChild("IncomingRound") and not scene:FindFirstChild("Round"))
assert(figures() == 2 and hud("Contact").Visible and hud("Hit").BackgroundColor3.B > 0.8)
assert(scene.Fragments:FindFirstChildWhichIsA("PointLight", true))
print("Midair collision rendered with both actors intact")

switch(device.Keyboard)
press(key.M)
tick(2)
assert(hud("Cover").Visible)
switch(device.Gamepad1)
press(key.DPadRight)
tick()
press(key.ButtonR2)
tick(3)
assert(not hud("Cover").Visible)
checkJump(function() press(key.ButtonR1) end, function(held) keys[key.ButtonA] = held end, "HOLD A TO LAND")
press(key.ButtonY)
tick()
pad = {
	{KeyCode = key.Thumbstick1, Position = V3.new(1, 0, 0)},
	{KeyCode = key.Thumbstick2, Position = V3.new(0.6, 0, 0)},
}
local start = camera.CFrame
tick(12)
keys[key.ButtonR3] = true
tick(13)
assert(math.abs(camera.CFrame.Position.Y - 1.55) < 0.001)
keys[key.ButtonR3] = nil
pad = {}
assert((start.Position - camera.CFrame.Position).Magnitude > 0.2)
assert((start.LookVector - camera.CFrame.LookVector).Magnitude > 0.02)
press(key.ButtonB)
tick()
print("Gamepad room selection and simultaneous movement and aim passed")

switch(device.Touch)
camera.ViewportSize = V2.new(390, 850)
local function touch(x, y)
	local point = {UserInputType = active, Position = V3.new(x, y, 0)}
	input.InputBegan:fire(point, false)
	return point
end
touch(210, 350)
tick(2)
assert(hud("Instruction").Visible and hud("Instruction").Position.Y.Offset < -210)
camera.ViewportSize = V2.new(850, 390)
local left, right = touch(145, 271), touch(542, 220)
left.Position, right.Position = V3.new(189, 268, 0), V3.new(560, 221, 0)
input.TouchMoved:fire(left)
input.TouchMoved:fire(right)
local before = camera.CFrame
tick(15)
assert((before.Position - camera.CFrame.Position).Magnitude > 0.4)
assert((before.LookVector - camera.CFrame.LookVector).Magnitude > 0.05)
input.TouchEnded:fire(left)
input.TouchEnded:fire(right)
tick(15)
local overlay = gui.AnteMotumControls.TouchControls
assert(overlay.Visible)
signalFor(overlay.retry):fire()
tick()
local flow = { UserInputType = active }
checkJump(function() signalFor(overlay.jump):fire({UserInputType = active}) end, function(held)
	if held then signalFor(overlay.flow):fire(flow) else input.TouchEnded:fire(flow) end
end, "HOLD FLOW TO LAND")
print("Keyboard, gamepad and touch jump, hang, land and settle through the packed client")
signalFor(overlay.retry):fire()
tick()
signalFor(overlay.grab):fire({ UserInputType = active })
tick(10)
assert(hud("Held").Text == "PISTOL")
local low = { UserInputType = active }
signalFor(overlay.duck):fire(low)
signalFor(overlay.flow):fire(flow)
tick(13)
assert(math.abs(camera.CFrame.Position.Y - 1.55) < 0.001)
assert(hud("Tempo").Size.X.Scale == 1)
assert(hud("Room state").Text=="FLOW")
local partialSecond=hud("Fraction").Size.X.Scale
assert(partialSecond>0 and partialSecond<1)
input.TouchEnded:fire(flow)
tick()
assert(hud("Tempo").Size.X.Scale == 0)
assert(hud("Room state").Text=="STILL")
-- The last running picture interpolates the preceding world tick. Sample
-- the settled frame after release, just as the office wall hand does.
local heldSecond=hud("Fraction").Size.X.Scale
assert(heldSecond==math.floor((session.sim.renderTime%1)*64)/64)
assert(heldSecond>=partialSecond and heldSecond-partialSecond<=1/64)
tick(15)
assert(hud("Fraction").Size.X.Scale==heldSecond and hud("Room state").Text=="STILL")
-- Standing up moves the player's eye and correctly spends room time.
input.TouchEnded:fire(low)
tick(6)
assert(hud("Room state").Text=="FLOW" and hud("Fraction").Size.X.Scale~=heldSecond)
tick(9)
assert(hud("Room state").Text=="STILL")
assert(hud("Fraction").Size.X.Scale==math.floor((session.sim.renderTime%1)*64)/64)
assert(math.abs(camera.CFrame.Position.Y - 3.35) < 0.001)
print("Keyboard and stick slides, paused height, retry and touch Duck alongside Flow passed")
print("Touch portrait help, dual drags, retry, pickup and release passed")

-- Atrium. The frontal return window and a second attack from the left overlap.
signalFor(overlay.menu):fire()
tick()
tap("right")
tap("primary")
signalFor(overlay.flow):fire(flow)
tick(90)
input.TouchEnded:fire(flow)
tick()
assert(hud("Approach").Visible and hud("Binding").Text == "ATTACK TO RETURN")
assert(hud("Action").Position.Y.Offset > 0)
local incoming = workspace.AnteMotumScene.IncomingRound
assert(incoming:FindFirstChild("Point") and incoming:FindFirstChild("Edge"))
do
	-- The nearest threat has traveled past the old 7.8 stud fade.
	-- Both joins stay closed, with the thin end fixed just in front
	-- of the original release point even after the source moves.
	local a,b,c=incoming.Trace,incoming.FineTrace,incoming.Thread
	assert(a.Size.X>b.Size.X and b.Size.X>c.Size.X and c.Transparency<.2)
	assert(a.Size.Z+b.Size.Z+c.Size.Z>10)
	local function tip(p,side)
		return p.CFrame.Position+p.CFrame.LookVector*(side*p.Size.Z*.5)
	end
	assert((tip(a,-1)-tip(b,1)).Magnitude<.001)
	assert((tip(b,-1)-tip(c,1)).Magnitude<.001)
	assert((tip(c,-1)-V3.new(0,3.35,-2.54)).Magnitude<.001)
	local line=c.CFrame
	tick(4)
	assert(c.CFrame==line)
end
local nearTip = camera.CFrame:PointToObjectSpace(incoming.Tip.Position)
local pixels = -camera.ViewportSize.Y / (2 * math.tan(math.rad(camera.FieldOfView * 0.5)) * nearTip.Z)
local approach = hud("Approach").Position
assert(math.abs(approach.X.Offset - (camera.ViewportSize.X * 0.5 + pixels * nearTip.X)) < 1)
assert(math.abs(approach.Y.Offset - (camera.ViewportSize.Y * 0.5 - pixels * nearTip.Y)) < 1)
assert(hud("Incoming").Visible and hud("Incoming").Position.X.Offset < 0)
signalFor(overlay.primary):fire({ UserInputType = active })
tick()
assert(workspace:FindFirstChild("Round", true) and not hud("Approach").Visible)
signalFor(overlay.flow):fire(flow)
tick(55)
input.TouchEnded:fire(flow)
assert(hud("Cover").Visible and hud("watch").Text == "LAST HIT")
tap("watch")
assert(hud("Playback").Visible and not overlay.Visible)
assert(#hud("Track"):GetChildren() >= 3)
tick(12)
local wind = workspace.AnteMotumScene.ClockWind
local voice = assert(playing[wind])
local progress = hud("Elapsed").Size.X.Scale
local pose, fov = camera.CFrame, camera.FieldOfView
tap("pause")
assert(paused[wind] == voice and not playing[wind] and hud("pause").Text == "PLAY")
tap("speed")
tick(10)
assert(hud("Elapsed").Size.X.Scale == progress and hud("speed").Text == "AUTO")
assert(camera.CFrame == pose and camera.FieldOfView == fov and paused[wind] == voice)
tap("pause")
assert(playing[wind] == voice and not paused[wind])
tick(3)
assert(math.abs(hud("Elapsed").Size.X.Scale - progress * 13 / 12) < 0.0001)
tap("speed")
tick(108)
assert(hud("Playback").Visible and not hud("Playback").Top.Visible and not hud("Playback").Bottom.Visible)
assert(hud("Show playback").Visible)
tap("Show playback")
assert(hud("Playback").Top.Visible and hud("Playback").Bottom.Visible and not hud("Show playback").Visible)
tap("pause") tick(108)
assert(session.paused and hud("Playback").Top.Visible and hud("Playback").Bottom.Visible)
tap("pause")
tick(15)
assert(hud("Playback").Visible)
for _ = 1, 160 do
	if not hud("Playback").Visible then break end
	tick()
end
assert(hud("Cover").Visible and hud("watch").Visible)
tap("watch")
tap("next")
local seekTime = hud("Elapsed").Size.X.Scale
assert(seekTime > 0 and seekTime < 1 and workspace:FindFirstChild("IncomingRound", true))
tap("next")
assert(hud("Elapsed").Size.X.Scale > seekTime)
tap("previous")
assert(math.abs(hud("Elapsed").Size.X.Scale - seekTime) < 0.001)
switch(device.Gamepad1)
press(key.ButtonA)
tick()
assert(hud("pause").Text == "A  PLAY")
press(key.ButtonL1)
tick()
assert(hud("speed").Text == "LB  AUTO")
press(key.DPadRight)
tick()
assert(hud("pause").Text == "A  PAUSE" and hud("Elapsed").Size.X.Scale > seekTime)
press(key.ButtonR2)
tick()
assert(hud("Cover").Visible)
switch(device.Touch)
tap("watch")
touch(300, 100)
tick()
assert(hud("Cover").Visible and not hud("Playback").Visible)
print("Touch and gamepad replay, pause, audio resume, quarter speed, impact steps and skip passed")

-- Use eight keyboard directions, mouse deltas and real hit pauses. The
-- continuous stick input used in the simulation can miss snags on cover.
local pilot = require("../support/Pilot")
local mouseHeld = false
local function keyboardFrame(x, z, yaw, actions, held)
	local a, b = math.sin(yaw), math.cos(yaw)
	local dx, dz = x * b + z * a, -x * a + z * b
	local threshold = math.sin(math.pi / 8)
	switch(device.Keyboard)
	keys[key.W], keys[key.S] = dz < -threshold, dz > threshold
	keys[key.A], keys[key.D] = dx < -threshold, dx > threshold
	mouse = V2.new(((yaw - session.yaw + math.pi) % (2 * math.pi) - math.pi) / 0.0027, 0)
	for _, action in actions do
		if action == "grab" then press(key.E)
		elseif action == "jump" then press(key.LeftShift)
		elseif action == "throw" then press(key.Q)
		elseif action == "primary" and not held then switch(device.MouseButton1) press(nil) end
	end
	if held and not mouseHeld then
		switch(device.MouseButton1)
		press(nil)
	elseif mouseHeld and not held then
		input.InputEnded:fire({UserInputType = device.MouseButton1})
	end
	mouseHeld = held
	tick()
end
camera.ViewportSize = V2.new(1366, 768)
switch(device.Keyboard)
press(key.M)
tick()
tap("left")
tap("left")
tap("primary")
for index, curve in {4.45, 1, 0, 0, 0, 0.85, 0} do
	assert(session.index == index and session.mode == "play")
	local office=assert(workspace.AnteMotumScene:FindFirstChild(session.level.title))
	local readout=office["Clock display"]:FindFirstChildWhichIsA("TextLabel",true)
	assert(readout.Text=="17:59" and office:FindFirstChild("Clock face"))
	if index == 2 then
		local stage = workspace.AnteMotumScene
		assert(stage:FindFirstChild("Head", true) and not stage:FindFirstChild("JackalMask", true) and not stage:FindFirstChild("PrismMask", true))
	end
	local fold, initial
	if session.level.scene == "bindery" then
		fold = workspace.AnteMotumScene.Records.Unfiled.Timesheet
		initial = fold.CFrame
		press(key.LeftShift)
		tick(40)
		local peak = fold.CFrame
		assert(peak ~= initial and session.sim.airborne)
		tick(8)
		assert(fold.CFrame == peak)
		press(key.R)
		tick()
		assert(fold.CFrame == initial)
	end
	local door = workspace.AnteMotumScene:FindFirstChild("Sliding leaf", true)
	local closed = door.CFrame
	for frame = if index == 3 then 1 else 0, 35 * 60 do
		keyboardFrame(pilot(session, frame, 60, curve))
		if session.mode ~= "play" then break end
	end
	table.clear(keys)
	assert(session.mode == "clear", session.level.title .. " did not reach the exit")
	local open = door.CFrame
	assert(open ~= closed and readout.Text=="18:00")
	tick(28)
	assert(hud("Playback").Visible and door.CFrame == closed)
	for _ = 1, 35 * 60 do
		if session.mode ~= "replay" then break end
		tick()
	end
	assert(session.mode == "results" and door.CFrame == open and hud("SecondLine").Text == "CLEAR")
	if fold then
		require("./still")(session,workspace,camera,key,device,input,keys,pad,hud,press,tap,tick,switch,V2,V3,pieces,samePieces,playing)
		tap("watch")
		assert(fold.CFrame == initial)
		tap("skip")
		print("The loose timesheet freezes and returns to the same pose on retry and replay")
	end
	if index == 1 then
		tap("watch")
		tap("next")
		tap("next")
		local cut = pieces()
		assert(#cut > 0, "the previous break was missing after a jump")
		tap("previous")
		tap("next")
		samePieces(cut, pieces())
		for sound in playing do
			if sound:IsDescendantOf(workspace.AnteMotumScene) then
				assert(sound.Name ~= "glass" and sound.Name ~= "crack" and sound.Name ~= "ring")
			end
		end
		tap("skip")
		assert(session.mode == "results")
		print("Revisiting an impact restores prior debris without repeating the sound")
	end
	print(session.level.title .. " cleared on keyboard, full replay and exit verified")
	tap("primary")
end
assert(session.mode == "title" and session.index == 1 and hud("Cover").Visible)
tap("style")
do
	tap("left")
	tap("primary")
	tick(19)
	local s=session.sim
	local scene=workspace.AnteMotumScene.Shuttle
	local train=assert(scene:FindFirstChild("Glass nose",true))
	local pier=assert(scene:FindFirstChild("Pier",true))
	local lamp=assert(scene:FindFirstChild("Gold signal",true))
	local start=train.CFrame
	local dx,dz=s.signal.x-s.x,s.signal.z-s.z
	local pitch=math.atan2(s.signal.y-s.eye,math.sqrt(dx*dx+dz*dz))
	local yaw=(math.atan2(dx,-dz)-session.yaw+math.pi)%(2*math.pi)-math.pi
	switch(device.Keyboard)
	mouse=V2.new(yaw/.0027,(session.pitch-pitch)/.0027)
	tick(5)
	switch(device.MouseButton1)
	press(nil)
	tick()
	input.InputEnded:fire({UserInputType=device.MouseButton1})
	tick(15)
	assert(s.signal and s.shotsFired==1 and train.CFrame~=start and lamp.Parent.Parent)
	switch(device.Keyboard)
	keys[key.Space]=true
	tick(6)
	keys[key.Space]=nil
	tick(4)
	local crest=assert(scene:FindFirstChild("Rail pulse",true))
	local parked={crest.CFrame,pier.CFrame,train.CFrame}
	assert(not s.signal and not scene:FindFirstChild("Gold signal",true))
	tick(22)
	assert(crest.CFrame==parked[1] and pier.CFrame==parked[2] and train.CFrame==parked[3])
	keys[key.Space]=true
	tick(36)
	keys[key.Space]=nil
	tick(5)
	assert(s.kills==2 and s.overprint and s.bestSweep==2 and train.CFrame~=parked[3])
	press(key.R)
	tick(4)
	assert(train.CFrame==start and scene:FindFirstChild("Gold signal",true))
	assert(not scene:FindFirstChild("Sweep",true))
	press(key.M)
	tick()
	assert(session.mode=="title" and session.index==7)
	print("Shuttle | first shot, suspended front, passing train, rail reset and Overprint verified")
end
do
	-- Meridian narrows the fan while focused. Use the live switch.
	local before=session.vault:pack()
	for _=1,3 do tap("left") end
	tap("primary")
	tap("switch") tick(18)
	local sim=session.sim
	local scene=workspace.AnteMotumScene
	local moon=assert(scene.Boardroom:FindFirstChild("Meeting light"))
	local initial=moon.Color
	local function fire()
		switch(device.MouseButton1)
		press(nil)
		tick()
		input.InputEnded:fire({UserInputType=device.MouseButton1})
		switch(device.Keyboard)
	end
	local function flow(n)
		keys[key.Space]=true
		tick(n)
		keys[key.Space]=nil
	end
	switch(device.Keyboard)
	press(key.E)
	tick(9)
	assert(sim.weapon=="prism" and hud("Aligned").Text=="2 IN FAN")
	fire()
	do
		local counts={body=0,edge=0}
		for sound in playing do
			if counts[sound.Name] and sound:IsDescendantOf(scene) then counts[sound.Name]+=1 end
		end
		assert(counts.body==1 and counts.edge==1,"the three rays must share one release")
	end
	tick(24)
	assert(sim.kills==0 and sim.clock==0 and not sim.corona)
	flow(13)
	tick(3)
	assert(sim.corona and sim.kills==2 and hud("Ready").Text=="CORONA   READY")
	assert(hud("Aligned").Text=="2 RAYS" and moon.Color~=initial)
	local arc=assert(scene:FindFirstChild("Sunlight"))
	local still=arc.CFrame
	press(key.E)
	tick(13)
	assert(sim.weapon=="pulse" and sim.corona and arc.CFrame==still)
	fire()
	tick(11)
	flow(35)
	tick()
	assert(sim.wave==2 and sim.kills==3 and sim.corona)
	press(key.E)
	tick(12)
	switch(device.MouseButton2)
	press(nil)
	tick(13)
	assert(sim.zoom==1 and hud("Aligned").Text=="3 IN FAN")
	fire()
	tick(19)
	assert(not sim.corona and sim.kills==3)
	local count=0
	for _,flight in sim.shots do
		count+=1
		assert(flight.corona)
	end
	assert(count==3)
	flow(29)
	input.InputEnded:fire({UserInputType=device.MouseButton2})
	tick(10)
	assert(sim.bestFan==3 and sim.kills==6 and not sim.corona)
	assert(hud("Aligned").Text=="3 RAYS" and moon.Color~=initial)
	local tape=session.tape
	tape:begin()
	assert(tape.feature.fan and tape.feature.corona and #tape.feature.hits==3)
	local plan=loadModule(scripts.Angle)
	for _,aspect in {16/9,390/844} do
		local shot=assert(plan.plan(sim,tape.feature,aspect))
		for _,time in {shot.take.start,shot.take.finish} do
			local cameraFrame,fov=plan.sample(shot,time)
			for _,hit in shot.take.hits do
				local point=V3.new(hit.pose.x,2.28,hit.pose.z)
				assert(sim:clearView(cameraFrame.Position,point))
				local p=cameraFrame:PointToObjectSpace(point)
				local top=-p.Z*math.tan(math.rad(fov*.5))
				assert(math.abs(p.X)<top*aspect and math.abs(p.Y)<top)
			end
		end
	end
	press(key.R)
	tick(4)
	assert(sim.bestFan==0 and not sim.corona and moon.Color==initial)
	assert(not scene:FindFirstChild("Sunlight"))
	-- A single focused fan can pierce all three armored bodies.
	tap("switch") tick(18)
	assert(sim.item.frame==2)
	press(key.E) tick(9)
	fire() tick(20) flow(13)
	press(key.E) tick(12)
	fire() tick(11) flow(35) tick(6)
	assert(sim.wave==2 and sim.corona)
	press(key.E) tick(12)
	mouse=V2.new(0,-math.atan2(2.68-sim.eye,sim.z+7.5)/.0027)
	tick()
	switch(device.MouseButton2) press(nil) tick(16)
	assert(hud("Aligned").Text=="3 IN FAN")
	fire() tick(19) flow(26)
	input.InputEnded:fire({UserInputType=device.MouseButton2})
	tick(5)
	assert(sim.breaches==3 and sim.bestFan==3 and sim.kills==6 and hud("Aligned").Text=="3 RAYS")
	session.tape:begin()
	assert(session.tape.feature.fan and session.tape.feature.breaches==3)
	press(key.M)
	tick()
	assert(session.mode=="title" and session.vault:pack()==before)
	for _=1,3 do tap("right") end
	print("Boardroom | two exposed rays, retained Corona, three shells and both replay formats passed")
end
-- Take the marked diagonal on the lift with a single tap. Follow with a
-- real keyboard clear so both playback modes see the same recorded shot.
tap("left")
tap("primary")
assert(session.level.scene == "skyline" and session.sim.overprint and hud("Overprint").Visible)
local city = workspace.AnteMotumScene.Lift.City
local girder, minute, leaf = city["Passing girder"], city["Minute hand"], city.Flysheet
local parked = {girder.CFrame, minute.CFrame, leaf.CFrame}
local function checkLift(pose)
	assert(girder.CFrame == pose[1] and minute.CFrame == pose[2] and leaf.CFrame == pose[3])
end
keys[key.D] = true
tick(17)
keys[key.D] = nil
tick(15)
local stillLift = {girder.CFrame, minute.CFrame, leaf.CFrame}
for i, before in parked do assert(before ~= stillLift[i]) end
tick(8)
checkLift(stillLift)
press(key.R)
tick()
checkLift(parked)
keys[key.D] = true
tick(17)
keys[key.D] = nil
tick(15)
mouse = V2.new(math.atan2(-session.sim.x, 9) / 0.0027, 0)
tick()
assert(hud("Line").Visible and hud("Aligned").Text == "3 IN LINE")
switch(device.MouseButton1)
press(nil)
input.InputEnded:fire({UserInputType = active})
tick(25)
local activeShot = workspace.AnteMotumScene.Round
assert(session.sim.kills == 1 and not session.sim.overprint and not hud("Overprint").Visible)
assert(not hud("Action").Visible)
tick(36)
assert(hud("Action").Visible and hud("Binding").Text == "HOLD SPACE TO ADVANCE")
local wake = workspace.AnteMotumScene.Fragments.Afterlight
local stillTrail = wake.CFrame
tick(5)
assert(wake.CFrame == stillTrail)
assert(activeShot.Tip.Color.G > 0.95 and activeShot.Trace.Transparency < 0.1)
switch(device.Keyboard)
keys[key.Space] = true
tick(22)
keys[key.Space] = nil
tick()
assert(hud("Aligned").Text == "3 HITS" and session.sim.shotsFired == 1 and session.sim.kills == 3)
-- Keep large pieces from each figure visible at once when the second
-- glass pane and the last shatter exceed the fragment pool.
local clusters, count = {0, 0, 0}, 0
for _, shard in workspace.AnteMotumScene.Fragments:GetChildren() do
	if shard.Name ~= "Splinter" then continue end
	count += 1
	-- Intact surfaces hide the prepared shards until they detach.
	-- Only the frame is authoritative for a never-moved wedge in Lune.
	if shard.Transparency < .95 and shard.Color.R > 1.6 * shard.Color.G then
		local z = shard.CFrame.Position.Z
		local cluster = if z > 5.5 then 1 elseif z > -3.5 then 2 else 3
		clusters[cluster] += 1
	end
end
assert(count <= 320 and math.min(table.unpack(clusters)) >= 10)
for frame = 1, 30 * 60 do
	keyboardFrame(pilot(session, frame, 60, 1.2))
	if session.mode ~= "play" then break end
end
table.clear(keys)
if mouseHeld then
	input.InputEnded:fire({UserInputType = device.MouseButton1})
	mouseHeld = false
end
assert(session.mode == "clear", "Lift Pulse " .. session.mode .. " after " .. session.sim.kills)
local savedTime = session.sim.worldTime
tick(28)
assert(session.mode == "replay" and hud("highlight").Visible)
switch(device.Keyboard)
press(key.E)
tick()
assert(session.slow and session.feature and #session.feature.hits == 3)
local eye, take = camera.CFrame, session.feature
assert(math.abs(eye.Position.X - session.sim.x) > 0.5 or math.abs(eye.Position.Z - session.sim.z) > 0.5)
for _, hit in take.hits do
	local point = V3.new(hit.pose.x, 2.28, hit.pose.z)
	assert(session.sim:clearView(eye.Position, point))
	local v = eye:PointToObjectSpace(point)
	local height = -v.Z * math.tan(math.rad(camera.FieldOfView / 2))
	assert(math.abs(v.X) < height * 1.77 and math.abs(v.Y) < height)
end
tick(28)
assert(camera.CFrame ~= eye)
tap("pause")
local heldFrame, heldClock = camera.CFrame, minute.CFrame
tick(14)
assert(session.paused and camera.CFrame == heldFrame and minute.CFrame == heldClock)
-- Keep the same paused moment while changing the viewport. On a tall
-- phone a broadside view would cut off both ends of the diagonal.
for _, size in {V2.new(390, 844), V2.new(768, 1024), V2.new(1024, 768), V2.new(1920, 820), V2.new(1366, 768)} do
	camera.ViewportSize = size
	tick()
	assert(session.paused and minute.CFrame == heldClock)
	for _, hit in take.hits do
		for _, height in {0.2, 2.28, 3.4, 4.1} do
			local target = V3.new(hit.pose.x, height, hit.pose.z)
			local v = camera.CFrame:PointToObjectSpace(target)
			local half = -v.Z * math.tan(math.rad(camera.FieldOfView / 2))
			assert(math.abs(v.X) < half * (size.X / size.Y) * 0.92 and math.abs(v.Y) < half * 0.78)
			if height == 2.28 then assert(session.sim:clearView(camera.CFrame.Position, target)) end
		end
	end
end
tap("pause")
do
	local tape = session.tape
	local n = #tape.takes
	assert(n > 1 and tape.takes[take.index] == take)
	-- Lift's Pulse recording guarantees multiple distinct shots. Visit
	-- the next one while paused, then come back to the three-way break.
	switch(device.Gamepad1)
	press(key.ButtonA)
	tick()
	assert(session.paused and session.still)
	local neighbour=tape.takes[take.index % n+1]
	press(key.DPadRight)
	tick()
	assert(session.paused and session.feature==neighbour and tape.time==tape:opening(neighbour))
	press(key.DPadLeft)
	tick()
	assert(session.paused and session.feature==take and tape.time==tape:opening(take))
	press(key.ButtonA)
	tick()
	assert(not session.paused and session.feature==take)
	switch(device.Keyboard)
	for i = 1, n do
		tap("next")
		local selected = tape.takes[(take.index - 1 + i) % n + 1]
		assert(session.feature == selected and tape.feature == take)
		assert(session.slow and not session.paused and tape.time == selected.start)
		if #selected.hits == 1 then
			local actor = selected.hits[1].pose
			for _ = 1, 10 do
				local target = V3.new(actor.x, 2.28, actor.z)
				assert(session.sim:clearView(camera.CFrame.Position, target))
				tick(6)
			end
		end
	end
	assert(session.feature == take)
	tap("previous")
	assert(session.feature ~= take)
	tap("next")
	assert(session.feature == take and session.sim.worldTime == savedTime)
end
switch(device.Gamepad1)
press(key.ButtonX)
tick()
assert(session.mode == "replay" and not session.feature and not session.slow)
press(key.ButtonX)
tick()
assert(session.feature and session.slow)
tap("skip")
assert(session.mode == "results" and hud("BestShot").Visible and session.sim.worldTime == savedTime)
switch(device.Touch)
tap("BestShot")
assert(session.feature and session.slow)
for _ = 1, 320 do
	tick()
	if session.mode == "results" then break end
end
assert(session.mode == "results" and session.sim.worldTime == savedTime and session.best[6] == savedTime)
assert(session.sim.paid and session.vault.recent[1])
assert(hud("Rewards").Visible and hud("cyclePrize").Visible==(#session.vault.recent==2))
tap("primary")
assert(session.mode=="play" and session.level.scene=="express")
assert(not gui.AnteMotumHUD:FindFirstChild("Rewards") or not hud("Rewards").Visible)
tap("menu")
tap("right")
switch(device.Keyboard)
assert(session.mode == "title" and not session.carbon and session.index == 1)
print("Glass lift, three-hit Overprint, Best Shot camera, pause, full replay and touch playback verified")
require("./rewards")(session,camera,V2,key,device,keys,input,hud,tap,press,switch,tick,function(delta) mouse=delta end)
-- The detailed display retains the partner bar and bonus previews.
press(key.H) tick()
require("./pair")(session,camera,V2,V3,key,device,input,hud,tap,press,switch,tick,function(delta) mouse=delta end,
	workspace.AnteMotumScene,function(n) keys[key.Space]=true tick(n) keys[key.Space]=nil end)
press(key.H) tick()
-- The packed place receives the same ten key presses a player would use.
assert(hud("night").Visible and hud("Ticket").Visible)
switch(device.Keyboard)
press(key.N)
tick()
assert(session.shift and session.level.title == "Payroll")
require("./concourse")(session,workspace,gui,camera,V2,key,device,keys,hud,press,switch,tick,input,signalFor)
switch(device.Touch)
require("./layout")(gui,camera,session,tick,V2,switch,device)
switch(device.Keyboard)
tick()
assert(hud("Minimal").Visible and hud("Night score").Visible)
do
	local size=camera.ViewportSize
	camera.ViewportSize=V2.new(820,440)
	tick()
	assert(hud("fold").Position.Y.Scale==0 and hud("Minimal").Position.Y.Scale==1)
	camera.ViewportSize=size
	tick()
end
local ticket = session.shift.code
local loom = workspace.AnteMotumScene.Payroll
local shuttle = loom.Sorter
assert(hud("Timecard").Text:find("MARA VALE") and hud("Register").Room.Text:find("PRECISION HITS"))
assert(loom["Staff name"]:FindFirstChildWhichIsA("TextLabel",true).Text==session.level.case.name)
assert(loom:FindFirstChild("Overcoat") and loom:FindFirstChild("Card position"))
local hand=loom["Second hand"]
local firstHand=hand.CFrame
local startX = shuttle.CFrame.Position.X
local firstGlass = loom.Seal.Hourglass.CFrame
local anchorX, anchorZ = session.sim.x, session.sim.z
press(key.F)
tick()
assert(session.sim.anchor and hud("fold").Text:find("CANCEL"))
keys[key.W] = true
tick(16)
keys[key.W] = nil
tick(10)
assert(shuttle.CFrame.Position.X ~= startX and session.sim.z < anchorZ - 2)
local foldTime, still = session.sim.worldTime, shuttle.CFrame
local turned = loom.Seal.Hourglass.CFrame
assert(turned ~= firstGlass and hand.CFrame~=firstHand)
local heldHand=hand.CFrame
tick(6)
assert(hand.CFrame==heldHand and session.sim.worldTime == foldTime and shuttle.CFrame == still and loom.Seal.Hourglass.CFrame == turned)
press(key.F)
tick()
assert(session.sim.x == anchorX and session.sim.z == anchorZ and session.sim.folds == 0)
assert(camera.FieldOfView > 79 and not hud("fold").Visible)
press(key.M)
tick()
assert(session.mode == "title" and hud("night").Text:find("RESUME"))
switch(device.Gamepad1)
press(key.DPadUp)
tick()
assert(session.shift.code == ticket and session.sim.folds == 1)
press(key.DPadDown)
tick()
assert(session.sim.anchor)
press(key.ButtonB)
tick()
press(key.ButtonL1)
tick()
assert(hud("Keypad").Visible)
press(key.DPadRight)
press(key.ButtonA)
tick()
assert(session.codeInput == "1")
press(key.ButtonX)
tick()
assert(session.codeInput == "")
switch(device.Touch)
assert(hud("load").Text:find("DAILY"))
tap("load")
assert(#session.codeInput == 10 and session.savedShift.code == ticket)
tap("erase")
tap("load")
assert(session.invalid and session.savedShift.code == ticket)
for _ = 1, 9 do tap("erase") end
for digit in ticket:gmatch(".") do tap(digit) end
tap("load")
assert(session.mode=="concourse")
signalFor(gui.AnteMotumControls.TouchControls.retry):fire()
tick()
assert(session.shift and session.shift.code == ticket and session.mode == "play")
tap("fold")
assert(session.sim.anchor)
switch(device.Keyboard)
press(key.R)
tick()
assert(not session.sim.anchor and session.sim.folds == 1)
print("Night Shift title, retry, code entry, Payroll motion and Fold work through keyboard, touch and gamepad")

for frame = 0, 60 * 20 do
	keyboardFrame(pilot(session, frame, 60, 0, 2))
	if session.mode ~= "play" then break end
end
table.clear(keys)
assert(session.mode == "turn" and session.sim.exitChoice == 2 and session.shift.score > 0, session.mode .. " " .. session.sim.phase)
local bank, nextRoom = session.shift.score, session.shift.next.title
tick(16)
assert(session.mode == "play" and session.level.title == nextRoom and session.level.risk)
assert(session.shift.number == 2 and session.shift.score == bank and session.shift.points == 0)
assert(not workspace.AnteMotumScene:FindFirstChild("Payroll") and hud("Chain").Text:find("2X"))
press(key.M)
tick()
press(key.N)
tick()
assert(session.shift.number == 2 and session.shift.score == bank and session.level.title == nextRoom)
print("Both destinations opened and the gold door carried the run into the risk room. Leaving and resuming kept the score")

do
	press(key.P)
	tick()
	assert(hud("Performance").Visible and hud("Performance").Text:find("MESH"))
	press(key.P)
	tick()
	assert(not hud("Performance").Visible)
	local vault=session.vault
	local found=vault.recent[1]
	assert(found.gain>=2 and vault.marks[found.id]>=found.gain and vault.status=="SESSION")
	local sim=session.sim
	local frozen=sim.worldTime
	switch(device.MouseButton2)
	press(nil)
	tick(12)
	assert(sim.zoom==1 and sim.worldTime==frozen and camera.FieldOfView<55)
	assert(not hud("Focus ring").Visible and hud("Projection").Visible)
	local sight = workspace.AnteMotumScene["First person"]:FindFirstChild("Sightline")
	local p = camera.CFrame:PointToObjectSpace(sight.Position)
	assert(math.abs(p.Y)<.001 and p.Z<-.5,"optic did not line up")
	switch(device.Keyboard)
	press(key.G)
	tick()
	assert(hud("Vault").Visible and not gui.AnteMotumControls.TouchControls.Visible and vault.open)
	assert(input.MouseIconEnabled and vault.cursor==vault.selected)
	tap("slot:0")
	switch(device.Gamepad1)
	press(key.DPadRight)
	tick()
	assert(vault.cursor==2 and not gui:FindFirstChild("track",true))
	switch(device.Touch)
	camera.ViewportSize=V2.new(390,844)
	tick()
	assert(hud("Order").Position.Y.Offset>500)
	tap("slot:"..found.id)
	assert(hud("Gun description").Visible and hud("Gun description").Text==found.ability)
	local activeFrame=sim.item.id
	tap("equip")
	assert(hud("compose").Visible and hud("compose").Text:find("POWER"))
	assert(vault.selected==found.id and sim.item.id==activeFrame and not vault.open and sim.ammo==sim.capacity and sim.shotsFired==0)
	assert(gui.AnteMotumControls.TouchControls.Visible and sim.worldTime==frozen)
	local fingers=gui.AnteMotumControls.TouchControls
	local aim = {UserInputType=device.Touch}
	signalFor(fingers.aim):fire(aim)
	tick(13)
	assert(sim.zoom==1 and hud("Projection").Visible)
	input.TouchEnded:fire(aim)
	tick(12)
	assert(sim.zoom==0)
	switch(device.Gamepad1)
	press(key.ButtonL1)
	tick(13)
	assert(sim.zoom==1 and hud("Projection").Visible)
	press(key.ButtonSelect)
	tick()
	assert(vault.open)
	press(key.ButtonB)
	tick()
	assert(not vault.open and session.mode=="play")
	camera.ViewportSize=V2.new(1366,768)
	tick(12)
	assert(sim.zoom==0)
	sim.charge=4
	press(key.ButtonL3)
	tick()
	assert(sim.marks and hud("Triptych").Visible)
	local glow = hud("Afterglow")
	local sparks,stars,arcs = 0,0,0
	for _,part in glow:GetDescendants() do
		if part.Name == "Spark" then sparks+=1 end
		if part.Name == "Star" then stars+=1 end
		if part.Name == "Corona" then arcs+=1 end
	end
	assert(not glow.Visible and sparks == 24 and stars == 3 and arcs == 24)
	press(key.ButtonR2)
	tick(21)
	assert(#sim.marks==1 and sim.shotsFired==0 and sim.worldTime==frozen)
	switch(device.Keyboard)
	press(key.X)
	tick()
	assert(not sim.marks and sim.charge==4)
	press(key.X)
	tick()
	for i=1,3 do
		switch(device.MouseButton1)
		press(nil)
		tick()
		input.InputEnded:fire({UserInputType=active})
	end
	tick(4)
	assert(sim.shotsFired==3 and sim.triptychs==1 and not hud("Triptych").Visible)
	assert(glow.Visible and glow == hud("Afterglow"))
	local arc = hud("Corona")
	local rising = arc.BackgroundTransparency
	tick(4)
	assert(arc.BackgroundTransparency < rising and arc.BackgroundTransparency < .8)
	assert(hud("Star").BackgroundTransparency < .05 and hud("Spark").BackgroundTransparency < .52)
	switch(device.MouseButton2)
	press(nil)
	tick(10)
	input.WindowFocusReleased:fire()
	tick()
	input.WindowFocused:fire()
	tick(12)
	assert(sim.zoom==0 and not glow.Visible)
	print("Gate marks, portrait loadout, focus on all devices, aim release, charged fire and pause input verified")
end

require("./gates")(session,camera,V2,key,device,keys,input,hud,tap,press,switch,tick,gui,signalFor,
	loadModule(scripts.Presentation),function(delta) mouse=delta end,pilot,keyboardFrame)

require("./archive")(session,camera,V2,key,device,keys,hud,tap,press,switch,tick,keyboardFrame,pilot)

local loadedShells = 0
local shells = loadModule(scripts.EmitterShell)
for id = 0, 6 do
	local record=shells.get(id)
	if record then loadedShells+=1+(if record.lower then 1 else 0)+(if record.cell then 1 else 0) end
end
assert(loadedShells==7)
signalFor(scripts.Main):fire()
assert(not game:GetService("SoundService"):FindFirstChild("Office of Hours"),"sound group leak")
comfortCheck.mix(scripts,loadModule)
require("./music")(scripts,loadModule)
require("./speech")(scripts,game:GetService("ReplicatedStorage").AnteMotum,loadModule)
assert(not run.callback and #gui:GetChildren() == 0 and not workspace:FindFirstChild("AnteMotumScene"))
assert(lighting.FogStart == oldFog[1] and lighting.FogEnd == oldFog[2] and lighting.FogColor == oldFog[3])
print("Frontal return, simultaneous flank warning and client cleanup passed")
require("./architecture")(game,scripts,loadModule,roblox)
require("./lastBus")(game,scripts,loadModule,roblox)
require("./progress")(game,signal,scripts,loadModule)
require("./departures")(game,signal,scripts,loadModule)

assert(geometry.live == 0 and geometry.builds == 19 + loadedShells, "geometry cache leaked or rebuilt on room change")
-- Pause the optional pass, fail it, then rebuild in a room already in play.
do
	local sentinel = loadModule(scripts.Sentinel)
	local art = loadModule(scripts.Art)
	local room = loadModule(scripts.Room)
	geometry.limit = 18
	sentinel.prepare()
	assert(sentinel.ready and not sentinel.decorated and geometry.live == 16)
	assert(fallbackWarning:find("simple ornaments"))
	for gun, crest in {prism = "Prism fin", fists = "Jackal ear"} do
		local rig = art.enemy(workspace, gun)
		assert(rig.model:FindFirstChild("Head") and not rig.model:FindFirstChild(crest))
		rig:destroy()
	end
	local env = room.build(session.level, workspace)
	local world = {worldTime = 2.91, panes = {}}
	env:sync(world)
	env:signs(false)
	local seal = env.model.Seal
	assert(seal:FindFirstChild("Seal facet") and not env.model:FindFirstChild("Scarab"))
	sentinel.clear()
	geometry.limit = nil
	geometry.pauseAt = geometry.builds + 18
	local job = coroutine.create(sentinel.prepare)
	assert(coroutine.resume(job))
	assert(sentinel.ready and not sentinel.decorated and geometry.live == 18)
	sentinel.clear()
	assert(geometry.live == 2)
	assert(coroutine.resume(job))
	assert(geometry.live == 0 and not sentinel.ready and not sentinel.decorated)
	sentinel.prepare()
	env:sync(world)
	assert(not seal:FindFirstChild("Seal facet"))
	local glass, swift, scarab = seal.Hourglass, env.model.Swift, env.model.Scarab
	assert(#seal:GetChildren() == 5 and swift.Transparency == 1 and scarab.Transparency == 1)
	env:signs(true)
	assert(swift.Transparency == 0 and scarab.Transparency == 0)
	for _, gate in session.level.gates do
		local part = if gate.risk then scarab else swift
		assert(math.abs(part.CFrame.Position.X - gate.x) < .001)
	end
	local initial, grain, closed = glass.CFrame, seal.Sand.CFrame, scarab.CFrame
	local function printed(part)
		return env.model[part]:FindFirstChildWhichIsA("TextLabel",true).Text
	end
	assert(printed("Clock display")=="17:59" and printed("Identity")=="OFFICE OF HOURS")
	world.sealed = true
	env:sync(world)
	assert(printed("Desk record")=="STAMPED")
	for _, child in seal:GetChildren() do assert(child.CFrame.Position.Y < -20) end
	world.sealed = false
	world.exitTime, world.renderTime = 3, 3.2
	env:sync(world)
	assert(glass.CFrame.Position.Y < -20 and scarab.CFrame ~= closed)
	assert(printed("Clock display")==(if session.level.floor==5 then "18:00" else "17:59"))
	assert(printed("Identity")==session.level.notice)
	local opening = scarab.CFrame
	world.renderTime = 3.7
	env:sync(world)
	assert(scarab.CFrame.Position.Y > opening.Position.Y)
	world.renderTime = 3.2
	env:sync(world)
	assert(scarab.CFrame == opening)
	world.exitTime, world.renderTime = nil, nil
	env:sync(world)
	assert(scarab.CFrame == closed and glass.CFrame == initial and seal.Sand.CFrame == grain)
	assert(printed("Clock display")=="17:59" and printed("Identity")=="OFFICE OF HOURS")
	env:destroy()
	sentinel.clear()
	assert(geometry.live == 0)
	print("Optional budget, cancellation, timecard, staff messages and route seeking passed")
end
-- A denied fourth allocation releases the three successful sections.
geometry.limit = 3
local sentinel = loadModule(scripts.Sentinel)
sentinel.prepare()
assert(not sentinel.ready and geometry.live == 0 and fallbackWarning:find("mesh budget exhausted"))
print("Partial mesh allocation cleaned up and lightweight fallback activated")
geometry.limit = nil
require("./emitters")(workspace, scripts, loadModule, geometry)
require("./sparks")(workspace,scripts,loadModule)
require("./glass")(workspace,scripts,loadModule)
require("./cantor")(workspace,scripts,loadModule)
require("./foreground")(workspace,scripts,loadModule)
require("./fracture")(workspace, scripts, loadModule, geometry)
-- Drive the lightweight figure along a straight path. At full stride the
-- supporting heel stays planted, and both leg segments meet at the knee.
local art = loadModule(scripts.Art)
local actor = art.enemy(workspace, "fists")
local heels, thighs, shins = {}, {}, {}
for _, part in actor.model:GetChildren() do
	if part.Name == "Heel" then table.insert(heels, part) end
	if part.Name == "Thigh" and part.ClassName == "Part" then table.insert(thighs, part) end
	if part.Name == "Shin" and part.ClassName == "Part" then table.insert(shins, part) end
end
assert(#heels == 2 and #thighs == 2 and #shins == 2)
local function plant(support, last)
	local planted = 0
	for j, heel in heels do
		local y = heel.Position.Y - heel.Size.Y / 2
		assert(y >= 0)
		if math.abs(heel.CFrame.UpVector.Z) < 1e-5 then
			assert(y < 0.005)
			planted += 1
			if last[heel] then
				assert((heel.Position - last[heel]).Magnitude < 0.0001, "sliding support foot")
				support[heel] = (support[heel] or 0) + 1
			end
			last[heel] = heel.Position
		else
			last[heel] = nil
		end
		local thigh, shin = thighs[j], shins[j]
		local above = thigh.Position - thigh.CFrame.UpVector * (thigh.Size.Y / 2)
		local below = shin.Position + shin.CFrame.UpVector * (shin.Size.Y / 2)
		assert((above - below).Magnitude < 0.001, "open knee joint")
	end
	assert(planted > 0)
end
local support, last = {}, {}
for i = 0, 160 do
	local distance = i / 25
	actor:pose(0, -distance, 0, distance, 0, 0, "fists", 0, 0, 1)
	plant(support, last)
end
assert(support[heels[1]] > 70 and support[heels[2]] > 70)
print("Both feet plant without slipping and knees stay connected across two full strides")

for side = -1, 1, 2 do
	table.clear(last)
	table.clear(support)
	for i = 0, 120 do
		local t = i / 120
		local shuffle = side * t * t * (3 - 2 * t)
		actor:pose(2.6 * shuffle, 0, 0, 0, 0, 0, "pistol", 0, 0, 0, false, shuffle)
		plant(support, last)
	end
	assert(support[heels[1]] >= 55 and support[heels[2]] >= 55)
end
local function focus(gun, charge, expected)
	actor:pose(0, 0, 0, 0, charge, 0, gun, 0, 0, 0)
	local count = 0
	for _, part in actor.model:GetChildren() do
		if part.Name == "Focus" and part.Transparency == 0 then count += 1 end
	end
	assert(count == expected)
end
focus("pistol", 0.74, 0)
focus("pistol", 0.75, 4)
focus("pistol", 0, 0)
focus("fists", 0.9, 0)
print("Both lateral steps plant in either direction and the glint only opens for a committed shot")

local upper, lower, palms = {}, {}, {}
for _, part in actor.model:GetChildren() do
	if part.ClassName ~= "Part" then continue end
	if part.Name == "Upper arm" then table.insert(upper, part) end
	if part.Name == "Forearm" then table.insert(lower, part) end
	if part.Name == "Palm" then table.insert(palms, part) end
end
assert(#upper == 2 and #lower == 2 and #palms == 2)
local function joints()
	for j, arm in upper do
		local forearm = lower[j]
		local below = arm.Position - arm.CFrame.UpVector * (arm.Size.Y / 2)
		local above = forearm.Position + forearm.CFrame.UpVector * (forearm.Size.Y / 2)
		assert((below - above).Magnitude < 0.001, "open elbow joint")
		local wrist = forearm.Position - forearm.CFrame.UpVector * (forearm.Size.Y / 2)
		assert((wrist - palms[j].Position).Magnitude < 0.001, "open wrist joint")
	end
end
local guard
for i = 0, 120 do
	local t = i / 120
	actor:pose(0, 0, 0, 0, t, 0, "pistol", 0, -0.65, 0)
	joints()
	actor:pose(0, 0, 0, 0, 0, 1.35 * t, "fists", 0, 0, 0)
	joints()
	actor:pose(0, 0, 0, 0, t, 0, "fists", 0, 0, 0)
	joints()
	if i == 60 then guard = palms[2].Position end
end
assert(guard.Z - palms[2].Position.Z > 1 and math.abs(palms[2].Position.X) < 0.2)
actor:destroy()
print("Shoulder turn and hand follow-through keep both elbow and wrist joints connected")

-- Drop a two-piece face on a bench, then jump directly to the same moment.
local fragments = loadModule(scripts.Fragments)
local host = roblox.Instance.new("Folder")
host.Parent = workspace
local taps = 0
local fx = fragments.new({
	bounds = {minX = -10, maxX = 10, minZ = -10, maxZ = 10},
	walls = {{x = 0, z = 0, w = 4, d = 4, h = 2}},
}, host, { land = function() taps += 1 end })
local cf = roblox.CFrame.new(0, 5, 0)
local size, color = V3.new(0.08, 0.5, 0.5), roblox.Color3.new(1, 0, 0)
local function drop()
	fx.born = 0
	local face = fx:add(cf, size, color, V3.zero, V3.new(5, 2, 1), 3)
	fx:join(face, cf * roblox.CFrame.new(0, 0.3, 0), size, color)
	return face
end
local face = drop()
fx:render(0.2)
assert(math.abs((face.mate.Position - face.part.Position).Magnitude - 0.3) < 0.0001)
for i = 13, 84 do fx:render(i / 60) end
local flat = face.part.CFrame
assert(taps == 1 and face.fixed and math.abs(flat.Position.Y - 2.04) < 0.001)
assert(math.abs(flat.RightVector.Y) > 0.999)
fx:reset()
local cut = drop()
fx:render(1.4, true)
assert(taps == 1 and cut.part.CFrame == flat)
for _ = 1, 190 do drop() end
fx:render(0.1)
assert(#host:GetChildren() == 320 and fx.count == 320)
fx.limit=184
drop()
assert(#host:GetChildren()<=184 and fx.count==320)
fx:render(4)
assert(#host:GetChildren() == 0 and #fx.spare == 320)
fx:destroy()
host:Destroy()
print("Faces stay joined, land flat, seek silently and recycle within the fragment budget")
