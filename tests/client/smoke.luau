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
roblox.implementMethod("Workspace", "BulkMoveTo", function(_, parts, frames)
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
roblox.implementMethod("TweenService", "Create", function(_, part, _, goal)
	return { Play = function() part.CFrame = goal.CFrame end, Cancel = noop }
end)
roblox.implementMethod("Sound", "Play", noop)
roblox.implementMethod("Sound", "Stop", noop)

local active, keys, pad, mouse = device.Keyboard, {}, {}, V2.zero
local input = { TouchEnabled = false }
for _, name in {"InputBegan", "LastInputTypeChanged", "WindowFocusReleased", "WindowFocused", "TouchEnded", "TouchMoved"} do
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
	GuiService = { MenuIsOpen = false, MenuOpened = signal() },
}
local modules = {}
local function loadModule(module)
	if modules[module] then return modules[module] end
	local env = table.clone(roblox)
	env.game = { GetService = function(_, name) return services[name] or game:GetService(name) end }
	env.workspace, env.script, env.require = workspace, module, loadModule
	env.task = { defer = function(fn) fn() end }
	env.TweenInfo = { new = noop }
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

loadModule(scripts.Main)
tick()
assert(hud("Cover").Visible)
tap("right")
assert(hud("Type").Room.Text == "ROLLER ROOM")
tap("left")
assert(hud("Type").Room.Text == "COUNTERPROOF")
tap("primary")
tick()
assert(input.MouseBehavior == Enum.MouseBehavior.LockCenter)
assert(hud("Binding").Text == "CLICK  DISARM")
local origin = camera.CFrame.Position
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
local paused = camera.CFrame.Position
tick(20)
assert(paused == camera.CFrame.Position and input.MouseBehavior == Enum.MouseBehavior.Default)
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
assert(workspace:FindFirstChild("Round", true))
keys[key.Space] = true
tick(9)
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
local baseline, splinter
for _ = 1, 6 do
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
	tick(10)
	assert(figures() == 1 and #scene.Fragments:GetChildren() > 15)
	splinter = splinter or scene.Fragments:FindFirstChild("Splinter")
	assert(splinter and splinter.Parent == scene.Fragments)
end
print("Six repeated impacts reused the same fragments and restored the initial scene size")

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
for _, item in scene.Counterproof:GetChildren() do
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
		assert(item.Position.Y > 0, "piece emitted below the floor")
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
signalFor(overlay.grab):fire({ UserInputType = active })
tick(10)
assert(hud("Held").Text == "PISTOL")
local flow = { UserInputType = active }
local low = { UserInputType = active }
signalFor(overlay.duck):fire(low)
signalFor(overlay.flow):fire(flow)
tick(13)
assert(math.abs(camera.CFrame.Position.Y - 1.55) < 0.001)
assert(hud("Tempo").Size.X.Scale == 1)
input.TouchEnded:fire(flow)
tick()
assert(hud("Tempo").Size.X.Scale == 0)
input.TouchEnded:fire(low)
tick(15)
assert(math.abs(camera.CFrame.Position.Y - 3.35) < 0.001)
print("Keyboard and stick slides, paused height, retry and touch Duck alongside Flow passed")
print("Touch portrait help, dual drags, retry, pickup and release passed")

-- Lightwell. The frontal return window and a second attack from the left overlap.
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
tick(140)
assert(hud("Playback").Visible)
for _ = 1, 160 do
	if not hud("Playback").Visible then break end
	tick()
end
assert(hud("Cover").Visible and hud("watch").Visible)
tap("watch")
touch(300, 100)
tick()
assert(hud("Cover").Visible and not hud("Playback").Visible)
print("Failed take review and skip passed")
signalFor(scripts.Main):fire()
assert(not run.callback and #gui:GetChildren() == 0 and not workspace:FindFirstChild("AnteMotumScene"))
print("Frontal return, simultaneous flank warning and client cleanup passed")

-- Drive the actual packed figure along a straight path. At full stride the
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
local support, last = {}, {}
for i = 0, 160 do
	local distance = i / 25
	actor:pose(0, -distance, 0, distance, 0, 0, "fists", 0, 0, 1)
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
assert(support[heels[1]] > 70 and support[heels[2]] > 70)
actor:destroy()
print("Both feet plant without slipping and knees stay connected across two full strides")
