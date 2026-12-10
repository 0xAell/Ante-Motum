-- Keeps aiming in camera space on mouse, controller, and touch.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")

local Instrument = require(script.Parent:WaitForChild("Instrument"))
local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local session = ReplicatedStorage:WaitForChild("AnteMotumSession")
local aimPulse = session:WaitForChild("AimPulse")
local feedback = session:WaitForChild("Feedback")
local parry = session:WaitForChild("Parry")
local selectMode = session:WaitForChild("SelectMode")
local slide = session:WaitForChild("Slide")

local ink = Color3.fromRGB(13, 26, 32)
local ivory = Color3.fromRGB(248, 237, 209)
local muted = Color3.fromRGB(181, 204, 201)
local mint = Color3.fromRGB(126, 248, 222)
local brass = Color3.fromRGB(239, 182, 99)
local damage = Color3.fromRGB(255, 141, 111)
local dim = Color3.fromRGB(61, 80, 80)
local code = Enum.Font.Code
local display = Enum.Font.GothamBold

local function layer(name, safe)
	local screen = Instance.new("ScreenGui")
	screen.Name = name
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 8
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.ScreenInsets = if safe then Enum.ScreenInsets.CoreUISafeInsets else Enum.ScreenInsets.None
	screen.ClipToDeviceSafeArea = safe
	screen.Parent = gui
	return screen
end

local function frame(parent, name, size, position, color, transparency)
	local result = Instance.new("Frame")
	result.Name = name
	result.Size = size
	result.Position = position
	result.BorderSizePixel = 0
	result.BackgroundColor3 = color
	result.BackgroundTransparency = transparency or 0
	result.Parent = parent
	return result
end

local function text(parent, name, value, position, size, font, fontSize, color, align)
	local result = Instance.new("TextLabel")
	result.Name = name
	result.BackgroundTransparency = 1
	result.Position = position
	result.Size = size
	result.Font = font
	result.Text = value
	result.TextSize = fontSize
	result.TextColor3 = color
	result.TextXAlignment = align or Enum.TextXAlignment.Left
	result.Parent = parent
	return result
end

local function scaled(item)
	local scale = Instance.new("UIScale")
	scale.Parent = item
	return scale
end

local function stroke(item, color, transparency)
	local outline = Instance.new("UIStroke")
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Color = color
	outline.Transparency = transparency
	outline.Parent = item
end

local function round(item, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = item
end

local ui = layer("MeridianHUD", true)
local optics = layer("MeridianOptics", false)
local left = frame(ui, "Chronometry", UDim2.fromOffset(212, 87), UDim2.fromOffset(14, 9), ink, 0.09)
local right = frame(ui, "Encounter", UDim2.fromOffset(216, 87), UDim2.new(1, -14, 0, 9), ink, 0.09)
right.AnchorPoint = Vector2.new(1, 0)
for _, panel in {left, right} do
	round(panel, 5)
	stroke(panel, muted, 0.66)
end

local function px(x, y) return UDim2.fromOffset(x, y) end
local roomText = text(left, "Arena", "MERIDIAN OBSERVATORY", px(13, 6), px(182, 18), code, 13, brass)
local flowText = text(left, "Flow", "CLOCK DRIFT", px(13, 27), px(185, 25), display, 19, ivory)
local ticks = {}
for index = 1, 14 do
	ticks[index] = frame(left, "Tick" .. index, px(10, 6), px(14 + (index - 1) * 13, 55), dim)
end

local slideStatus = text(left, "SlideStatus", "", px(13, 64), px(185, 18), code, 12, muted)

local waveText = text(right, "Wave", "CYCLE 01 / 03", px(12, 6), px(194, 18), code, 13, brass)
local threatsText = text(right, "Targets", "Calibrating", px(12, 26), px(172, 24), display, 19, ivory)
local scoreText = text(right, "Score", "TEAM  0000", px(12, 58), px(170, 18), code, 14, muted)

local shieldBox = frame(ui, "Shield", px(394, 42), UDim2.new(0.5, 0, 1, -8), ink, 0.18)
shieldBox.AnchorPoint = Vector2.new(0.5, 1)
round(shieldBox, 4)
stroke(shieldBox, muted, 0.74)
text(shieldBox, "Name", "SHIELD", px(12, 8), px(51, 24), code, 13, muted)
local shieldPips = {}
for index = 1, 3 do
	shieldPips[index] = frame(shieldBox, "Cell" .. index, px(17, 9), px(65 + (index - 1) * 22, 17), mint)
end

frame(shieldBox, "Divider", px(1, 19), px(141, 12), dim)
local guardText = text(shieldBox, "ParryStatus", "", px(153, 7), px(141, 27), code, 14, brass)

frame(shieldBox, "ChargeDivider", px(1, 19), px(282, 12), dim)
local chargeText = text(shieldBox, "Charge", "CHARGE 0/3", px(293, 7), px(97, 27), code, 13, muted)

local card = frame(ui, "Radio", px(386, 107), UDim2.new(0.5, 0, 0.24, 0), ink, 0.07)
card.AnchorPoint = Vector2.new(0.5, 0)
round(card, 5)
stroke(card, brass, 0.37)
local cardTitle = text(card, "Heading", "", px(10, 10), px(366, 33), display, 23, ivory, Enum.TextXAlignment.Center)
local cardBody = text(card, "Instruction", "", px(14, 45), px(358, 53), code, 15, muted, Enum.TextXAlignment.Center)
cardBody.TextWrapped = true

local choices = {
	{name = "Campaign", rule = "Three rooms", key = Enum.KeyCode.One, pad = Enum.KeyCode.DPadLeft, glyph = "←"},
	{name = "Fracture", rule = "One shield", key = Enum.KeyCode.Two, pad = Enum.KeyCode.DPadUp, glyph = "↑"},
	{name = "Continuum", rule = "Endless waves", key = Enum.KeyCode.Three, pad = Enum.KeyCode.DPadRight, glyph = "→"},
}
local function canSelect()
	return session:GetAttribute("CanChooseMode") and session:GetAttribute("ModeSelector") == player.UserId
end

local function choose(name)
	if canSelect() and not GuiService.MenuIsOpen and not UserInputService:GetFocusedTextBox() then
		selectMode:FireServer(name)
	end
end

for index, choice in choices do
	local button = Instance.new("TextButton")
	button.Name = choice.name
	button.Position = px(12 + (index - 1) * 122, 103)
	button.Size = px(118, 64)
	button.Font = display
	button.TextSize = 14
	button.TextColor3 = ivory
	button.Text = choice.name
	button.TextYAlignment = Enum.TextYAlignment.Top
	button.BackgroundColor3 = ink
	button.BorderSizePixel = 0
	button.Selectable = false
	button.Visible = false
	button.Parent = card
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 11)
	padding.Parent = button
	round(button, 4)
	stroke(button, muted, 0.5)
	text(button, "Rule", choice.rule, px(0, 16), px(118, 25), code, 13, muted, Enum.TextXAlignment.Center)
	button.Activated:Connect(function() choose(choice.name) end)
	choice.button = button
end

local sight = frame(optics, "Sight", px(0, 0), UDim2.fromScale(0.5, 0.5), ivory, 1)
local pip = frame(sight, "Center", px(4, 4), px(0, 0), ivory)
pip.AnchorPoint = Vector2.new(0.5, 0.5)
round(pip, 2)
stroke(pip, ink, 0.1)
local wings = {}
for index = 1, 4 do
	local horizontal = index <= 2
	local line = frame(sight, "Line" .. index, if horizontal then px(7, 2) else px(2, 7), px(0, 0), ivory)
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	stroke(line, ink, 0.34)
	wings[index] = line
end

local notice = text(optics, "PulseFeedback", "", UDim2.new(0.5, 0, 0.5, 34), px(228, 22), code, 15, mint, Enum.TextXAlignment.Center)
notice.AnchorPoint = Vector2.new(0.5, 0)
notice.TextStrokeColor3 = ink
notice.TextStrokeTransparency = 0.12
local pulseButton = Instance.new("TextButton")
pulseButton.Name = "TouchPulse"
pulseButton.AnchorPoint = Vector2.new(1, 1)
pulseButton.Size = px(85, 55)
pulseButton.Position = UDim2.new(1, -20, 1, -131)
pulseButton.BackgroundColor3 = ink
pulseButton.BackgroundTransparency = 0.12
pulseButton.Font = display
pulseButton.TextSize = 16
pulseButton.TextColor3 = mint
pulseButton.Text = "PULSE"
pulseButton.Parent = ui
round(pulseButton, 13)
stroke(pulseButton, mint, 0.18)

local parryButton = pulseButton:Clone()
parryButton.Name = "TouchParry"
parryButton.Text = "PARRY"
parryButton.Position = UDim2.new(1, -115, 1, -131)
parryButton.Parent = ui
local slideButton = pulseButton:Clone()
slideButton.Name = "TouchSlide"
slideButton.Text = "SLIDE"
slideButton.Parent = ui

local ring = frame(sight, "ParryRing", px(20, 20), px(0, 0), mint, 1)
ring.AnchorPoint = Vector2.new(0.5, 0.5)
round(ring, 100)
stroke(ring, mint, 0.2)
local ringStroke = ring:FindFirstChildOfClass("UIStroke")
ring.Visible = false

local damageEdges = {}
for index, data in {
	{UDim2.new(1, 0, 0, 6), UDim2.fromScale(0, 0)},
	{UDim2.new(1, 0, 0, 6), UDim2.new(0, 0, 1, -6)},
	{UDim2.new(0, 6, 1, 0), UDim2.fromScale(0, 0)},
	{UDim2.new(0, 6, 1, 0), UDim2.new(1, -6, 0, 0)},
} do
	damageEdges[index] = frame(optics, "DamageEdge" .. index, data[1], data[2], damage, 1)
end

local uiScales = {scaled(left), scaled(right), scaled(card), scaled(shieldBox)}
local instrument = Instrument.new()
local introUntil = 0
local noticeUntil = 0
local hurtUntil = 0
local kick = 0
local hit = 0
local nextLocalPulse = 0
local nextLocalParry = 0
local nextLocalSlide = 0
local appliedCamera, baseCameraFrame, slideCameraFrame
local parryUntil = 0
local held = false
local pressSource = nil
local meter = 0
local phase = "Waiting"
local sizeCache = Vector2.zero

player.CameraMode = Enum.CameraMode.LockFirstPerson
UserInputService.MouseIconEnabled = false

local function controlHint()
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then
		return "Drag to aim. PULSE fires, PARRY guards and SLIDE evades."
	elseif input == Enum.PreferredInput.Gamepad then
		return "Right stick aims. RT fires, LT parries and B slides."
	end
	return "WASD moves. Click fires, F parries and C slides."
end

local function cardMessage(title, body)
	card.Visible = true
	cardTitle.Text = title
	cardBody.Text = body
end

local encounterTips = {
	"One pulse discharges a coral Arc. Its iris glows before it fires.",
	"Amber Lenses take two pulses. Break their line of sight behind a pillar.",
	"The violet Choirmaster casts three signals in a fan. Parry the signals that reach you.",
}

local function updatePanel()
	local previousPhase = phase
	phase = session:GetAttribute("Phase") or "Waiting"
	local mode = session:GetAttribute("Mode") or "Campaign"
	roomText.Text = string.upper(session:GetAttribute("Mission") or "Meridian Observatory")
	local wave = session:GetAttribute("Wave") or 0
	local total = session:GetAttribute("TotalWaves") or 3
	local enemies = session:GetAttribute("Enemies") or 0
	local shield = player:GetAttribute("Shield")
	local phasedOut = shield == 0
	local serverTime = workspace:GetServerTimeNow()
	if phase == "Active" and previousPhase ~= phase and wave == 1 then introUntil = os.clock() + 4 end
	local charges = player:GetAttribute("Charges") or 0
	chargeText.Text = string.format("CHARGE %d/3", charges)
	chargeText.TextColor3 = if charges > 0 then mint else muted
	local remaining = math.max(0, (player:GetAttribute("NextParryAt") or 0) - serverTime)
	local input = UserInputService.PreferredInput
	local canSlide = (phase == "Active" or phase == "Transit") and not phasedOut
	local slideWait = math.max(0, (player:GetAttribute("NextSlideAt") or 0) - serverTime)
	local slideKey = if input == Enum.PreferredInput.Gamepad then "B  " elseif input == Enum.PreferredInput.Touch then "" else "C  "
	slideStatus.Text = if not canSlide then "" elseif slideWait > 0 then string.format("SLIDE  %.1fs", slideWait) else slideKey .. "SLIDE READY"
	slideButton.Visible = canSlide and input == Enum.PreferredInput.Touch
	slideButton.TextColor3 = if slideWait > 0 then muted else mint
	local binding = if input == Enum.PreferredInput.Touch then "" elseif input == Enum.PreferredInput.Gamepad then "LT  " else "F  "
	guardText.Text = if remaining > 0 then string.format("PARRY  %.1fs", remaining) else binding .. "PARRY READY"
	guardText.TextColor3 = if remaining > 0 then muted else brass
	parryButton.TextColor3 = if remaining > 0 then muted else brass
	local countdown = math.ceil(math.max(0, (session:GetAttribute("PhaseEndsAt") or 0) - serverTime))
	local cycle = if total == 0 then string.format("WAVE %02d", math.max(wave, 1)) else string.format("%02d / %02d", math.max(wave, 1), total)
	waveText.Text = string.upper(mode) .. "  ·  " .. cycle
	threatsText.Text = if phase == "Active" then string.format("%d %s", enemies, if enemies == 1 then "construct" else "constructs") elseif phase == "Transit" then "Gate open" else "Stand by"
	scoreText.Text = string.format("TEAM  %04d", session:GetAttribute("Score") or 0)
	local frozen = (session:GetAttribute("Clock") or 0) == 0
	flowText.Text = if frozen then "CLOCK FROZEN" elseif meter < 0.16 then "CLOCK DRIFT" elseif meter < 0.65 then "CLOCK RISING" else "CLOCK IN MOTION"
	for index, tick in ticks do
		tick.BackgroundColor3 = if not frozen and index <= math.max(1, math.round(meter * #ticks)) then (if meter > 0.65 then brass else mint) else dim
	end
	for index, cell in shieldPips do
		cell.Visible = index <= (player:GetAttribute("MaxShield") or #shieldPips)
		cell.BackgroundColor3 = if shield and index <= shield then mint else dim
	end
	local showChoices = session:GetAttribute("CanChooseMode") == true and (phase == "Briefing" or phase == "Defeat" or phase == "Victory")
	card.Size = if showChoices then px(386, 178) else px(386, 107)
	for index, choice in choices do
		local button = choice.button
		button.Visible = showChoices
		if showChoices then
			local selectable = canSelect()
			local prefix = if not selectable or input == Enum.PreferredInput.Touch then "" elseif input == Enum.PreferredInput.Gamepad then choice.glyph .. " " else tostring(index) .. " "
			button.Text = prefix .. choice.name
			button.Active = selectable
			button.AutoButtonColor = selectable
			button.BackgroundColor3 = if choice.name == mode then dim else ink
			button.TextColor3 = if choice.name == mode then mint else ivory
		end
	end
	local selectionHint = if not canSelect() then "The team leader chooses the run."
		elseif input == Enum.PreferredInput.Gamepad then "Use the D-pad arrows below to select a run."
		elseif input == Enum.PreferredInput.Touch then "Tap a mode below to select a run."
		else "Press 1, 2 or 3 to select a run."
	if phase == "Defeat" or phase == "Victory" then
		cardMessage(if phase == "Victory" then "Observatory restored" else "Signal lost", string.format("Team score %d  ·  Next run in %ds", session:GetAttribute("Score") or 0, countdown) .. (if showChoices then "\n" .. selectionHint else ""))
	elseif phase == "Active" and phasedOut then
		cardMessage("Shield depleted", "Your team is still in the field. Rejoin on the next cycle.")
	elseif phase == "Transit" then
		cardMessage("Reach the exit gate", "Any surviving player can open the next room. Collect cyan shards on the way for three double-strength pulses.")
	elseif phase == "Briefing" then
		local tip = encounterTips[wave] or "Discharge every construct."
		local roundName = if total == 0 then "Wave" else "Cycle"
		cardMessage(string.format("%s %02d opens in %ds", roundName, math.max(1, wave), countdown), tip .. (if showChoices then "\n" .. selectionHint else ""))
	elseif phase ~= "Active" then
		cardMessage("Calibrating the observatory", "Move to advance time. The clock freezes when the team stands still.")
	elseif os.clock() < introUntil then
		cardMessage("Move to advance time", "Clear the constructs. Stop to aim. " .. controlHint())
	else
		card.Visible = false
	end
	pulseButton.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch and phase == "Active" and not phasedOut
	parryButton.Visible = pulseButton.Visible
	sight.Visible = phase == "Active" and not phasedOut
end

local function aimDirection()
	if session:GetAttribute("Phase") ~= "Active" or (player:GetAttribute("Shield") or 0) <= 0 then return nil end
	if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then return nil end
	local camera = workspace.CurrentCamera
	return if camera then camera.CFrame.LookVector else nil
end

local function fire()
	local now = workspace:GetServerTimeNow()
	if now < nextLocalPulse or now < (player:GetAttribute("NextPulseAt") or 0) then return end
	local direction = aimDirection()
	if direction then
		nextLocalPulse = now + 0.15
		aimPulse:FireServer(direction)
	end
end

local function defend()
	local now = workspace:GetServerTimeNow()
	if now < nextLocalParry or now < (player:GetAttribute("NextParryAt") or 0) then return end
	local direction = aimDirection()
	if direction then
		nextLocalParry = now + 0.2
		parry:FireServer(direction)
	end
end

local function evade()
	local currentPhase = session:GetAttribute("Phase")
	if currentPhase ~= "Active" and currentPhase ~= "Transit" then return end
	if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() or (player:GetAttribute("Shield") or 0) <= 0 then return end
	local now = workspace:GetServerTimeNow()
	if now < nextLocalSlide or now < (player:GetAttribute("NextSlideAt") or 0) then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not humanoid or humanoid.FloorMaterial == Enum.Material.Air then return end
	local move = humanoid.MoveDirection
	local direction = if move.Magnitude > 0.05 then move else root.CFrame.LookVector
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if flat.Magnitude < 0.05 then return end
	nextLocalSlide = now + 0.2
	slide:FireServer(flat.Unit)
end

local function fireControl(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2
end

-- Numeric keys are also used by the default Backpack. Capture them only while
-- this player has authority to select the shared run.
for _, choice in choices do
	ContextActionService:BindActionAtPriority("MeridianSelect" .. choice.name, function(_, inputState)
		if not canSelect() or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then
			return Enum.ContextActionResult.Pass
		end
		if inputState == Enum.UserInputState.Begin then choose(choice.name) end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 1, choice.key, choice.pad)
end

UserInputService.InputBegan:Connect(function(input, consumed)
	if consumed then return end
	if input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.ButtonB then
		evade()
		return
	end
	if input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonL2 then
		defend()
		return
	end
	if not fireControl(input) then return end
	held = true
	pressSource = input
	fire()
end)
UserInputService.InputEnded:Connect(function(input)
	if input == pressSource or fireControl(input) then
		held = false
		pressSource = nil
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	held = false
	pressSource = nil
end)
pulseButton.Activated:Connect(fire)
parryButton.Activated:Connect(defend)
slideButton.Activated:Connect(evade)

feedback.OnClientEvent:Connect(function(kind, _, amount)
	if kind == "Pulse" then
		kick = 1
		instrument:fire()
		return
	end
	if kind == "Charge" then
		notice.Text = "3 DOUBLE-STRENGTH PULSES"
		notice.TextColor3 = mint
		noticeUntil = os.clock() + 1.3
		return
	elseif kind == "Parry" then
		parryUntil = os.clock() + 0.32
		notice.Text = if (amount or 0) > 0 then "PHASE INTERRUPTED" else "PARRY"
		notice.TextColor3 = brass
	elseif kind == "Hurt" then
		hurtUntil = os.clock() + 0.36
		notice.Text = "SHIELD HIT"
		notice.TextColor3 = damage
	elseif kind == "Hit" or kind == "Down" then
		hit = 1
		notice.Text = if kind == "Down" then string.format("DISCHARGED  +%d", amount or 0) else "CONTACT"
		notice.TextColor3 = mint
	elseif kind == "Blocked" then
		notice.Text = "OBSTRUCTED"
		notice.TextColor3 = brass
	else
		return
	end
	noticeUntil = os.clock() + 0.62
end)

-- Restore only our own previous frame before Roblox calculates its next camera.
RunService:BindToRenderStep("MeridianRemoveSlideTilt", Enum.RenderPriority.Camera.Value - 1, function()
	if appliedCamera and appliedCamera == workspace.CurrentCamera and appliedCamera.CFrame == slideCameraFrame then
		appliedCamera.CFrame = baseCameraFrame
	end
	appliedCamera = nil
end)

local elapsed = 0
RunService:BindToRenderStep("MeridianOptics", Enum.RenderPriority.Camera.Value + 1, function(delta)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local size = camera.ViewportSize
	if size ~= sizeCache then
		sizeCache = size
		slideButton.Position = if size.X >= 520 then UDim2.new(1, -210, 1, -131) else UDim2.new(1, -20, 1, -196)
		local scale = math.clamp(math.min(size.X / 620, size.Y / 470), 0.65, 1)
		for _, item in uiScales do item.Scale = scale end
	end
	local now = os.clock()
	local slideTime = (player:GetAttribute("SlideUntil") or 0) - workspace:GetServerTimeNow()
	if slideTime > 0 and camera.CameraType == Enum.CameraType.Custom then
		local dip = math.sin(math.pi * math.clamp(slideTime / 0.36, 0, 1))
		appliedCamera, baseCameraFrame = camera, camera.CFrame
		slideCameraFrame = baseCameraFrame * CFrame.new(0, -0.32 * dip, 0) * CFrame.Angles(0, 0, math.rad(-3) * dip)
		camera.CFrame = slideCameraFrame
	end
	local active = phase == "Active" and (player:GetAttribute("Shield") or 0) > 0
	local flow = session:GetAttribute("Clock") or 0
	meter += (flow - meter) * (1 - math.exp(-delta * 10))
	elapsed += delta
	if elapsed >= 0.09 then
		elapsed = 0
		updatePanel()
		if held then fire() end
	end
	kick *= math.exp(-delta * 14)
	hit *= math.exp(-delta * 7)
	local ready = workspace:GetServerTimeNow() >= (player:GetAttribute("NextPulseAt") or 0)
	local gap = 8 + kick * 7
	local color = if hit > 0.15 then mint elseif ready then ivory else muted
	for index, wing in wings do
		wing.BackgroundColor3 = color
		if index == 1 then wing.Position = px(-gap, 0)
		elseif index == 2 then wing.Position = px(gap, 0)
		elseif index == 3 then wing.Position = px(0, -gap)
		else wing.Position = px(0, gap) end
	end
	pip.BackgroundColor3 = color
	ring.Visible = now < parryUntil
	if ring.Visible then
		local progress = 1 - math.clamp((parryUntil - now) / 0.32, 0, 1)
		local diameter = 20 + progress * 68
		ring.Size = px(diameter, diameter)
		ringStroke.Transparency = 0.25 + progress * 0.75
	end
	notice.Visible = now < noticeUntil
	for _, edge in damageEdges do
		edge.BackgroundTransparency = 1 - math.clamp((hurtUntil - now) / 0.36, 0, 1) * 0.85
	end
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local moving = if humanoid then humanoid.MoveDirection.Magnitude else 0
	instrument:update(camera, delta, meter, moving, active or phase == "Briefing", ready)
end)
updatePanel()
