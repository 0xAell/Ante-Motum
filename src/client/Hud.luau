local Hud = {}
Hud.__index = Hud

local ink = Color3.fromRGB(27, 29, 29)
local paper = Color3.fromRGB(247, 245, 237)
local muted = Color3.fromRGB(206, 205, 195)
local red = Color3.fromRGB(255, 70, 54)
local darkRed = Color3.fromRGB(184, 35, 26)
local mono = Enum.Font.Code
local bold = Enum.Font.GothamBold
local body = Enum.Font.GothamMedium
local center = Vector2.new(0.5, 0.5)
local fill = UDim2.fromScale(1, 1)
local at = UDim2.fromOffset

local function box(parent, name, color, position, size, opacity)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1 - (opacity or 1)
	frame.Position = position
	frame.Size = size
	frame.Parent = parent
	return frame
end

local function label(parent, name, x, y, width, height, size, font, color)
	local item = Instance.new("TextLabel")
	item.Name = name
	item.BackgroundTransparency = 1
	item.Size = at(width, height)
	item.Position = at(x, y)
	item.Font = font
	item.TextColor3 = color
	item.TextSize = size
	item.Text = ""
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.TextYAlignment = Enum.TextYAlignment.Center
	item.Parent = parent
	return item
end

local function centeredBox(parent, name, color, x, y, w, h)
	local obj = box(parent, name, color, at(x, y), at(w, h))
	obj.AnchorPoint = center
	return obj
end

function Hud.new(level, guiParent)
	local gui = Instance.new("ScreenGui")
	gui.Name = "AnteMotumHUD"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = guiParent
	local self = setmetatable({ gui = gui, level = level }, Hud)

	self.flash = box(gui, "Exposure", paper, at(0, 0), fill, 0)
	self.status = box(gui, "PressRegister", ink, at(24, 60), at(158, 59), 0.94)
	box(self.status, "Rule", red, at(0, 0), at(3, 59))
	self.wave = label(self.status, "Wave", 13, 4, 140, 21, 15, bold, paper)
	label(self.status, "TimeLabel", 13, 24, 60, 19, 12, mono, muted).Text = "TIME"
	self.rate = label(self.status, "Rate", 80, 24, 64, 19, 13, mono, paper)
	self.rate.TextXAlignment = Enum.TextXAlignment.Right
	local track = box(self.status, "Track", Color3.fromRGB(89, 88, 85), at(13, 46), at(131, 3))
	self.gauge = box(track, "Elapsed", red, at(0, 0), fill)

	self.weaponPanel = box(gui, "Equipment", ink, at(0, 0), at(125, 57), 0.94)
	self.weaponPanel.AnchorPoint = Vector2.new(1, 1)
	self.weapon = label(self.weaponPanel, "Equipped", 10, 3, 105, 22, 13, mono, muted)
	self.weapon.TextXAlignment = Enum.TextXAlignment.Right
	self.ammo = label(self.weaponPanel, "Ammo", 10, 23, 105, 28, 20, bold, paper)
	self.ammo.TextXAlignment = Enum.TextXAlignment.Right

	self.legend = box(gui, "Controls", ink, at(0, 0), at(340, 43), 0.90)
	self.legend.AnchorPoint = Vector2.new(0, 1)
	self.controls = label(self.legend, "Bindings", 10, 2, 320, 39, 13, mono, paper)

	self.aim = box(gui, "Sight", ink, UDim2.fromScale(0.5, 0.5), at(0, 0), 0)
	local outline = centeredBox(self.aim, "SightEdge", paper, 0, 0, 6, 6)
	outline.Rotation = 45
	local dot = centeredBox(self.aim, "Point", ink, 0, 0, 3, 3)
	dot.Rotation = 45
	self.hit = box(self.aim, "Hit", ink, at(0, 0), at(0, 0), 0)
	for _, signX in ipairs({ -1, 1 }) do
		for _, signY in ipairs({ -1, 1 }) do
			local stroke = centeredBox(self.hit, "Stroke", darkRed, signX * 8, signY * 8, 8, 3)
			stroke.Rotation = signX * signY * 45
		end
	end
	self.danger = box(gui, "Incoming", ink, at(0, 0), at(20, 14), 0)
	self.danger.AnchorPoint = center
	for _, side in ipairs({ -1, 1 }) do
		local stroke = centeredBox(self.danger, "ArrowEdge", ink, 10 + 4 * side, 6, 13, 5)
		stroke.Rotation = side * 39
		local bright = centeredBox(self.danger, "Arrow", red, 10 + 4 * side, 6, 12, 2)
		bright.Rotation = side * 39
	end

	self.hint = box(gui, "Interaction", ink, UDim2.new(0.5, 0, 0.5, 28), at(174, 27), 0.94)
	self.hint.AnchorPoint = Vector2.new(0.5, 0)
	self.hintText = label(self.hint, "Prompt", 3, 0, 168, 27, 13, mono, paper)
	self.hintText.TextXAlignment = Enum.TextXAlignment.Center

	self.card = box(gui, "Caption", ink, at(0, 0), at(322, 145), 0.97)
	self.card.AnchorPoint = Vector2.new(0, 0.5)
	box(self.card, "RegisterMark", red, at(0, 0), at(48, 4))
	self.kicker = label(self.card, "Level", 17, 12, 280, 19, 13, mono, muted)
	self.headline = label(self.card, "Heading", 16, 32, 290, 43, 34, bold, paper)
	self.detail = label(self.card, "Detail", 17, 78, 284, 31, 14, body, paper)
	self.action = label(self.card, "Action", 17, 113, 284, 22, 13, mono, red)
	return self
end

-- The marker points toward the incoming trajectory, even when the source is behind the lens.
local function incoming(shots, camera, player)
	local bestDistance, closest = 30, nil
	for _, shot in pairs(shots) do
		if shot.hostile then
			local relative = Vector3.new(shot.x, shot.y, shot.z) - player
			local direction = Vector3.new(shot.dx, shot.dy, shot.dz)
			local length = direction.Magnitude
			if length > 0.001 then
				direction /= length
				local approach = -relative:Dot(direction)
				local distance = relative.Magnitude
				if approach > 0 and distance < bestDistance and (relative + direction * approach).Magnitude < 3 then
					bestDistance, closest = distance, relative
				end
			end
		end
	end
	if closest then
		local localDir = camera.CFrame:VectorToObjectSpace(closest)
		-- Near the center the projectile itself already supplies the direction.
		if localDir.Z > -0.5 or math.abs(localDir.X) + math.abs(localDir.Y) > -localDir.Z * 0.45 then
			local dx, dy = localDir.X, -localDir.Y
			if localDir.Z > 0 then
				dy += localDir.Z
			end
			local direction = Vector2.new(dx, dy)
			if direction.Magnitude > 0.001 then
				return direction.Unit
			end
		end
	end
	return nil
end

local enterText = {
	keyboard = "CLICK TO ENTER",
	touch = "TAP TO ENTER",
	gamepad = "RT  /  ENTER",
}
local retryText = { keyboard = "R  /  RESTART", gamepad = "Y  /  RESTART", touch = "" }
local grabText = { keyboard = "[E]  GRAB PISTOL", gamepad = "[X]  GRAB PISTOL", touch = "GRAB PISTOL" }
local throwText = { keyboard = "[Q]  THROW PISTOL", gamepad = "[LT]  THROW PISTOL", touch = "THROW PISTOL" }

function Hud:update(sim, camera, device, started, hit, flash, grabbable)
	local touch = device == "touch"
	local size = camera.ViewportSize
	local margin = if size.X < 760 then 14 else 26
	local short = size.Y < 490
	local top = if short then 51 else 62
	local live = sim.phase == "play" or sim.phase == "exit"
	local active = started and live
	self.flash.BackgroundTransparency = 1 - flash
	self.status.Visible = active
	self.status.Position = at(margin, top)
	self.wave.Text = string.format("WAVE   %02d / %02d", sim.wave, #self.level.waves)
	self.rate.Text = string.format("%d%%", math.floor(math.clamp(sim.clock, 0, 1) * 100 + 0.5))
	self.gauge.Size = UDim2.new(math.clamp(sim.clock, 0, 1), 0, 1, 0)
	self.weaponPanel.Visible = active
	local bottom = if touch then 151 else margin
	self.weaponPanel.Position = UDim2.new(1, -margin, 1, -bottom)
	self.weapon.Text = if sim.weapon == "pistol" then "PISTOL" else "FISTS"
	self.ammo.Text = if sim.weapon == "pistol" then string.format("%02d RDS", sim.ammo) else "MELEE"
	self.ammo.TextColor3 = if sim.weapon == "pistol" and sim.ammo <= 0 then red else paper
	self.legend.Visible = active and not touch and size.X > 550
	self.legend.Position = UDim2.new(0, margin, 1, -margin)
	self.controls.Text = if device == "gamepad" then "L  Move    R  Look    RT  Attack\nX  Grab    LT  Throw    Y  Restart"
		else "WASD  Move    Mouse  Look / Attack\nE  Grab      Q  Throw      R  Restart"
	self.aim.Visible = active
	self.hit.Visible = hit > 0
	local aimDirection = if active then incoming(sim.shots, camera, camera.CFrame.Position) else nil
	self.danger.Visible = aimDirection ~= nil
	if aimDirection then
		local radius = math.clamp(math.min(size.X, size.Y) * 0.20, 51, 118)
		self.danger.Position = UDim2.new(0.5, aimDirection.X * radius, 0.5, aimDirection.Y * radius)
		self.danger.Rotation = math.deg(math.atan2(aimDirection.X, -aimDirection.Y))
	end
	local hint = ""
	if sim.phase == "exit" then
		hint = "EXIT OPEN"
	elseif grabbable then
		hint = grabText[device] or grabText.keyboard
	elseif sim.weapon == "pistol" and sim.ammo <= 0 then
		hint = throwText[device] or throwText.keyboard
	end
	self.hint.Visible = active and hint ~= ""
	self.hintText.Text = hint
	self.card.Visible = not active
	if not active then
		self.card.Position = UDim2.new(0, margin, 0.55, 0)
		self.card.Size = at(math.min(322, size.X - 2 * margin), 145)
		self.kicker.Text = string.upper(self.level.title)
		if sim.phase == "won" then
			self.headline.Text = "Impression complete."
			self.headline.TextSize = 26
			self.detail.Text = string.format("%d targets shattered  /  %.1fs world time", sim.kills, sim.worldTime)
			self.action.Text = retryText[device] or retryText.keyboard
		elseif sim.phase == "dead" then
			self.headline.Text = "Shattered."
			self.headline.TextSize = 34
			self.detail.Text = string.format("Wave %d of %d  /  %d targets shattered", sim.wave, #self.level.waves, sim.kills)
			self.action.Text = retryText[device] or retryText.keyboard
		else
			self.headline.Text = "Ante Motum"
			self.headline.TextSize = 34
			self.detail.Text = "Move to advance time. Stand still to aim."
			self.action.Text = enterText[device] or enterText.keyboard
		end
	end
end

function Hud:destroy()
	self.gui:Destroy()
end

return Hud
