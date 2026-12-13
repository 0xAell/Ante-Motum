local Input = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Controls = {}
Controls.__index = Controls

local buttons = {
	[Enum.KeyCode.H] = "hud", [Enum.KeyCode.T] = "inspect",
	[Enum.KeyCode.P] = "meter", [Enum.KeyCode.X] = "compose", [Enum.KeyCode.G] = "vault", [Enum.KeyCode.ButtonSelect] = "vault",
	[Enum.KeyCode.E] = "grab", [Enum.KeyCode.Q] = "throw", [Enum.KeyCode.R] = "retry",
	[Enum.KeyCode.ButtonR2] = "primary", [Enum.KeyCode.ButtonX] = "grab",
	[Enum.KeyCode.ButtonL2] = "throw", [Enum.KeyCode.ButtonY] = "retry",
	[Enum.KeyCode.Space] = "start", [Enum.KeyCode.ButtonA] = "start",
	[Enum.KeyCode.LeftShift] = "jump", [Enum.KeyCode.ButtonR1] = "jump",
	[Enum.KeyCode.Left] = "left", [Enum.KeyCode.Right] = "right",
	[Enum.KeyCode.DPadLeft] = "left", [Enum.KeyCode.DPadRight] = "right",
	[Enum.KeyCode.V] = "watch", [Enum.KeyCode.ButtonL1] = "watch",
	[Enum.KeyCode.M] = "menu", [Enum.KeyCode.ButtonB] = "menu",
	[Enum.KeyCode.N] = "night", [Enum.KeyCode.DPadUp] = "night",
	[Enum.KeyCode.F] = "fold", [Enum.KeyCode.DPadDown] = "fold",
	[Enum.KeyCode.Z] = "style", [Enum.KeyCode.ButtonL3] = "style",
	[Enum.KeyCode.Backspace] = "erase", [Enum.KeyCode.Return] = "load",
}
for i, key in {"Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine"} do
	buttons[Enum.KeyCode[key]] = tostring(i - 1)
end

local function deviceFor(inputType, fallback)
	if inputType == Enum.UserInputType.Touch then return "touch" end
	if inputType.Name:match("^Gamepad") then return "gamepad" end
	if inputType == Enum.UserInputType.Keyboard or inputType.Name:match("^Mouse") then return "keyboard" end
	return fallback
end

local function disc(parent, name, text, size, position, interactive)
	local item = Instance.new(if interactive then "TextButton" else "TextLabel")
	item.Name = name
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.Size = UDim2.fromOffset(size, size)
	item.Position = position
	item.BackgroundColor3 = Color3.fromRGB(24, 24, 27)
	item.BackgroundTransparency = 0.32
	item.BorderSizePixel = 0
	item.Text = text
	item.TextColor3 = Color3.fromRGB(249, 247, 241)
	item.Font = Enum.Font.GothamMedium
	item.TextSize = 12
	if interactive then item.Selectable = false end
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = item
	item.Parent = parent
	return item
end

local function clearTouches(self)
	self.drag,self.jog,self.dragTurn,self.dragTime=nil,nil,0,0
	self.trigger, self.aimHold = nil, nil
	self.moveTouch, self.lookTouch, self.flowTouch, self.lowTouch = nil, nil, nil, nil
	self.stick, self.aimDelta = Vector2.zero, Vector2.zero
	self.knob.Position = UDim2.fromScale(0.5, 0.5)
end

-- In a paused shot, a short tap hides the film controls. Lock the drag
-- to the first deliberate axis so a slow orbit never nudges the clock.
local function drag(self,input)
	local d=self.drag
	if not d then return end
	local p=input.Position
	local dx,dy=p.X-d.x,p.Y-d.y
	if not d.axis then
		if math.max(math.abs(dx),math.abs(dy))<6 then return end
		d.axis=if math.abs(dx)>=math.abs(dy) then "turn" else "time"
	end
	if d.axis=="turn" then self.dragTurn+=dx*.0065 else self.dragTime-=dy/430 end
	d.x,d.y=p.X,p.Y
end

function Controls.new(guiParent, onAction, cancelInput)
	local gui = Instance.new("ScreenGui")
	gui.Name = "AnteMotumControls"
	gui.DisplayOrder = 20
	gui.ResetOnSpawn = false
	gui.Parent = guiParent
	local layout = Instance.new("Frame")
	layout.Name = "TouchControls"
	layout.BackgroundTransparency = 1
	layout.Size = UDim2.fromScale(1, 1)
	layout.Parent = gui
	local pad = disc(layout, "Move", "", 94, UDim2.new(0, 72, 1, -75), false)
	local knob = disc(pad, "Thumb", "", 38, UDim2.fromScale(0.5, 0.5), false)
	knob.BackgroundTransparency = 0.48
	knob.BackgroundColor3 = Color3.fromRGB(230, 226, 218)

	local self = setmetatable({
		gui = gui, layout = layout, knob = knob, connections = {}, onAction = onAction,
		device = deviceFor(Input:GetLastInputType(), if Input.TouchEnabled then "touch" else "keyboard"),
		focused = true, captured = false, stick = Vector2.zero, aimDelta = Vector2.zero,
	}, Controls)
	local function bind(signal, callback)
		table.insert(self.connections, signal:Connect(callback))
	end
	for _, spec in {
		{ "primary", "ATTACK", 70, -60, -63 }, { "grab", "GRAB", 50, -132, -62 },
		{ "throw", "THROW", 50, -65, -136 }, { "flow", "FLOW", 46, -125, -124 },
		{ "aim", "AIM", 46, -47, -197 },
		{ "duck", "DUCK", 46, -181, -124 }, { "jump", "JUMP", 46, -190, -62 },
	} do
		local button = disc(layout, spec[1], spec[2], spec[3], UDim2.new(1, spec[4], 1, spec[5]), true)
		bind(button.InputBegan, function(input)
			if input.UserInputType ~= Enum.UserInputType.Touch or not self:available() then return end
			if spec[1] == "primary" then
				if self.trigger then return end
				self.trigger = input
				onAction("primary")
			elseif spec[1] == "aim" then self.aimHold = input
			elseif spec[1] == "flow" then self.flowTouch = input
			elseif spec[1] == "duck" then self.lowTouch = input
			else onAction(spec[1]) end
		end)
	end
	for i, name in { "menu", "retry" } do
		local button = disc(layout, name, string.upper(name), 43, UDim2.new(1, -35 - 54 * (i - 1), 0, 30), true)
		bind(button.Activated, function() if self:available() then onAction(name) end end)
	end
	bind(Input.LastInputTypeChanged, function(kind)
		local device = deviceFor(kind, self.device)
		if self.device ~= device then self.trigger, self.aimHold,self.drag = nil, nil,nil end
		if self.device == "touch" and device ~= "touch" then clearTouches(self) end
		self.device = device
	end)
	-- An interruption can fit entirely between render callbacks. Discard
	-- queued presses immediately, then sample held inputs on return.
	local function interrupt()
		self:release()
		cancelInput()
	end
	local function resume()
		if self:available() then self:handoff() end
	end
	bind(Input.WindowFocusReleased, function()
		self.focused = false
		interrupt()
	end)
	bind(Input.WindowFocused, function()
		self.focused = true
		resume()
	end)
	bind(GuiService.MenuOpened, interrupt)
	bind(GuiService.MenuClosed, resume)
	bind(Input.TextBoxFocused, interrupt)
	bind(Input.TextBoxFocusReleased, resume)
	-- A trackpad can send dozens of changes after one flick. Consume
	-- one gesture and wait for the wheel to settle before accepting more.
	local wheel=-math.huge
	bind(Input.InputChanged,function(input,handled)
		if self.drag and self.drag.mouse and input.UserInputType==Enum.UserInputType.MouseMovement then
			drag(self,input)
		end
		if input.UserInputType~=Enum.UserInputType.MouseWheel then return end
		local now=os.clock()
		local first=now-wheel>.16
		wheel=now
		if first and not handled and self.captured and self.volley and self:available() and input.Position.Z~=0 then
			onAction("switch")
		end
	end)
	bind(Input.InputBegan, function(input, handled)
		if handled or not self:available() then return end
		local kind = input.UserInputType
		if self.framing then
			if kind==Enum.UserInputType.Touch or kind==Enum.UserInputType.MouseButton1 then
				if not self.drag and input.Position then
					self.drag={touch=input,mouse=kind==Enum.UserInputType.MouseButton1,x=input.Position.X,y=input.Position.Y}
				end
				return
			elseif input.KeyCode==Enum.KeyCode.ButtonR3 then
				onAction("hide")
				return
			elseif input.KeyCode==Enum.KeyCode.DPadLeft or input.KeyCode==Enum.KeyCode.DPadRight then
				onAction(if input.KeyCode==Enum.KeyCode.DPadLeft then "previous" else "next")
				return
			elseif input.KeyCode==Enum.KeyCode.W or input.KeyCode==Enum.KeyCode.S then
				local direction=if input.KeyCode==Enum.KeyCode.W then 1 else -1
				self.dragTime+=direction/60
				self.jog={direction=direction,age=0}
				return
			end
		end
		if kind == Enum.UserInputType.Touch then
			if not self.captured then
				if not self.inVault then onAction("primary") end
				return
			end
			local pos = Vector2.new(input.Position.X, input.Position.Y)
			local camera = workspace.CurrentCamera
			if not camera then return end
			if pos.X < camera.ViewportSize.X * 0.44 then
				if not self.moveTouch then
					self.moveTouch, self.moveOrigin = input, pos
				end
			elseif not self.lookTouch then
				self.lookTouch, self.lastLook = input, pos
			end
		elseif kind == Enum.UserInputType.MouseButton1 then
			if self.inVault then return end
			if self.captured then self.trigger = input end
			onAction("primary")
		elseif kind == Enum.UserInputType.MouseButton2 then
			if self.captured and self.volley then self.aimHold = input else onAction("throw") end
		elseif self.captured and self.volley and input.KeyCode == Enum.KeyCode.ButtonL1 then
			self.aimHold = input
		elseif self.captured and self.volley and input.KeyCode == Enum.KeyCode.DPadUp then
			onAction("inspect")
		elseif self.captured and self.volley and input.KeyCode == Enum.KeyCode.DPadLeft then
			onAction("switch")
		elseif self.captured and self.volley and input.KeyCode == Enum.KeyCode.ButtonL3 then
			onAction("compose")
		elseif self.captured and self.volley and (input.KeyCode == Enum.KeyCode.V or input.KeyCode == Enum.KeyCode.DPadRight) then
			onAction("noon")
		elseif self.inVault and (input.KeyCode == Enum.KeyCode.J or input.KeyCode == Enum.KeyCode.ButtonR1) then
			onAction("motionMode")
		elseif self.inVault and (input.KeyCode == Enum.KeyCode.K or input.KeyCode == Enum.KeyCode.ButtonL2) then
			onAction("soundMode")
		elseif self.inVault and (input.KeyCode == Enum.KeyCode.L or input.KeyCode == Enum.KeyCode.ButtonR3) then
			onAction("voiceMode")
		elseif self.inVault and input.KeyCode == Enum.KeyCode.ButtonX then
			onAction("hud")
		elseif self.inVault and (input.KeyCode == Enum.KeyCode.Up or input.KeyCode == Enum.KeyCode.Down) then
			onAction(if input.KeyCode == Enum.KeyCode.Up then "night" else "fold")
		elseif buttons[input.KeyCode] then
			if self.captured and input.KeyCode == Enum.KeyCode.ButtonR2 then self.trigger = input end
			onAction(buttons[input.KeyCode])
		end
	end)
	bind(Input.InputEnded, function(input)
		-- A release and a second press can both arrive between render ticks.
		if self.carried and input.KeyCode then self.carried[input.KeyCode]=nil end
		local d=self.drag
		if d and (input==d.touch or (d.mouse and input.UserInputType==Enum.UserInputType.MouseButton1)) then
			if not d.axis and self:available() then onAction("hide") end
			self.drag=nil
		end
		if self.aimHold and (self.aimHold == input or input.UserInputType == Enum.UserInputType.MouseButton2
			or input.KeyCode == Enum.KeyCode.ButtonL1) then self.aimHold = nil end
		local held = self.trigger
		if not held then return end
		if held == input or (held.UserInputType == input.UserInputType
			and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2)) then
			self.trigger = nil
		end
	end)
	bind(Input.TouchMoved, function(input)
		if self.drag and input==self.drag.touch then
			drag(self,input)
			return
		end
		local pos = Vector2.new(input.Position.X, input.Position.Y)
		if input == self.moveTouch then
			local offset = pos - self.moveOrigin
			local radius = offset.Magnitude
			self.stick = if radius <= 4 then Vector2.zero else offset.Unit * math.min(1, (radius - 4) / 38)
			knob.Position = UDim2.new(0.5, self.stick.X * 27, 0.5, self.stick.Y * 27)
		elseif input == self.lookTouch then
			self.aimDelta += pos - self.lastLook
			self.lastLook = pos
		end
	end)
	bind(Input.TouchEnded, function(input)
		if self.drag and input==self.drag.touch then
			if not self.drag.axis and self:available() then onAction("hide") end
			self.drag=nil
		end
		if input == self.trigger then self.trigger = nil end
		if input == self.aimHold then self.aimHold = nil end
		if input == self.flowTouch then
			self.flowTouch = nil
		elseif input == self.lowTouch then
			self.lowTouch = nil
		elseif input == self.moveTouch then
			self.moveTouch, self.stick = nil, Vector2.zero
			knob.Position = UDim2.fromScale(0.5, 0.5)
		elseif input == self.lookTouch then
			self.lookTouch = nil
		end
	end)
	-- The first tap anywhere starts the encounter before the touch overlay appears.
	layout.Visible = false
	return self
end

function Controls:available()
	return self.focused and not GuiService.MenuIsOpen and Input:GetFocusedTextBox() == nil
end

function Controls:release()
	clearTouches(self)
	if self.captured then
		Input.MouseBehavior = Enum.MouseBehavior.Default
		Input.MouseIconEnabled = true
	end
	self.captured = false
end

local function stickValue(pos)
	local radius = pos.Magnitude
	if radius < 0.15 then return Vector2.zero end
	return pos.Unit * math.clamp((radius - 0.15) / 0.85, 0, 1)
end

local function controller()
	local pad=Input:GetLastInputType()
	return if pad.Name:match("^Gamepad") then pad else Enum.UserInputType.Gamepad1
end

local function sticks(pad,dt)
	local move,look=Vector2.zero,Vector2.zero
	for _,input in Input:GetGamepadState(pad) do
		local pos=Vector2.new(input.Position.X,-input.Position.Y)
		if input.KeyCode==Enum.KeyCode.Thumbstick1 then
			move=stickValue(pos)
		elseif input.KeyCode==Enum.KeyCode.Thumbstick2 then
			local axis=stickValue(pos)
			look=axis*axis.Magnitude*math.min(dt,.1)*3.5
		end
	end
	return move,look
end

-- A held confirm doubles as Flow. Capture only inputs already down at
-- the handoff so the first new press can move time without a grace timer.
function Controls:handoff()
	local move,look=self.moveTouch,self.lookTouch
	clearTouches(self)
	-- On a live touch retry, re-center a resting thumb where it is.
	if move then self.moveTouch,self.moveOrigin=move,Vector2.new(move.Position.X,move.Position.Y) end
	if look then self.lookTouch,self.lastLook=look,Vector2.new(look.Position.X,look.Position.Y) end
	local carried={}
	local k=Enum.KeyCode
	for _,code in {k.W,k.A,k.S,k.D,k.Up,k.Left,k.Down,k.Right,k.Space,k.C} do
		if Input:IsKeyDown(code) then carried[code]=true end
	end
	if self.device=="gamepad" then
		local pad=controller()
		for _,code in {k.ButtonA,k.ButtonR3} do
			if Input:IsGamepadButtonDown(pad,code) then carried[code]=true end
		end
		local axis=sticks(pad,0)
		if axis.Magnitude>0 then carried[k.Thumbstick1]=axis end
	end
	self.carried=if next(carried) then carried else nil
end

local function held(self,code,pad)
	local down=if pad then Input:IsGamepadButtonDown(pad,code) else Input:IsKeyDown(code)
	if self.carried and self.carried[code] then
		if not down then self.carried[code]=nil end
		return false
	end
	return down
end

function Controls:frame(still)
	if self.framing~=still then
		self.framing=still
		self.drag,self.jog,self.dragTurn,self.dragTime=nil,nil,0,0
	end
end

function Controls:adjust(run,dt)
	if not self.framing or dt<=0 then return end
	local turn,seconds=self.dragTurn,self.dragTime
	self.dragTurn,self.dragTime=0,0
	if self.device=="gamepad" then
		local pad=controller()
		for _,input in Input:GetGamepadState(pad) do
			local p=stickValue(Vector2.new(input.Position.X,input.Position.Y))
			if input.KeyCode==Enum.KeyCode.Thumbstick1 then turn+=p.X*dt*1.6
			elseif input.KeyCode==Enum.KeyCode.Thumbstick2 then seconds+=p.Y*dt*.34 end
		end
	elseif self.device=="keyboard" then
		if Input:IsKeyDown(Enum.KeyCode.A) then turn-=dt*1.45 end
		if Input:IsKeyDown(Enum.KeyCode.D) then turn+=dt*1.45 end
		local jog=self.jog
		if jog then
			if Input:IsKeyDown(if jog.direction>0 then Enum.KeyCode.W else Enum.KeyCode.S) then
				local held=math.max(0,jog.age+dt-.24)-math.max(0,jog.age-.24)
				seconds+=jog.direction*held*.32
				jog.age+=dt
			else self.jog=nil end
		end
	end
	run:adjustStill(turn,seconds)
end

function Controls:setActive(active)
	active = active and self:available()
	self.layout.Visible = active and self.device == "touch"
	if not active then
		if self.captured then self:release() end
		return
	end
	self.captured = true
	Input.MouseBehavior = if self.device == "keyboard" then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
	Input.MouseIconEnabled = false
end

function Controls:configure(volley,visiting)
	volley = volley and not visiting
	if self.volley==volley and self.visiting==visiting then return end
	self.volley,self.visiting,self.guided=volley,visiting,nil
	for _,name in {"grab","throw","flow","duck","jump"} do self.layout[name].Visible=not visiting end
	self.layout.aim.Visible = volley == true
	self.layout.primary.Text = if visiting then "USE" elseif volley then "FIRE" else "ATTACK"
	self.layout.retry.Text = if visiting then "SKIP" else "RETRY"
	self.layout.grab.Text = if volley then "PRISM" else "GRAB"
	self.layout.throw.Text = if volley then "BANK" else "THROW"
end

-- The bell shares the upper right thumb position with the bank button.
-- configure restores its regular label and visibility on leaving the desk.
function Controls:deskBell(label)
	local button=self.layout.throw
	button.Visible=label~=nil
	if label then button.Text=label end
end

-- Keep movement, look, aim, fire and retry on the very first take.
-- Bring the other actions back as soon as the first shot goes out.
function Controls:guidance(first)
	if first==self.guided then return end
	self.guided=first
	for _,name in {"grab","throw","flow","duck","jump"} do self.layout[name].Visible=not first end
end

function Controls:sample(dt, active, volley, visiting)
	self:setActive(active)
	self:configure(volley,visiting)
	if not self.captured then return Vector2.zero, Vector2.zero, false, false end
	if self.device == "touch" then
		local look = self.aimDelta * 0.0048
		self.aimDelta = Vector2.zero
		return self.stick, look, self.flowTouch ~= nil, self.lowTouch ~= nil
	elseif self.device == "gamepad" then
		local pad=controller()
		local move,look=sticks(pad,dt)
		local prior=self.carried and self.carried[Enum.KeyCode.Thumbstick1]
		if prior then
			if move.Magnitude==0 or (move-prior).Magnitude>.15 then self.carried[Enum.KeyCode.Thumbstick1]=nil
			else move=Vector2.zero end
		end
		return move,look,held(self,Enum.KeyCode.ButtonA,pad),held(self,Enum.KeyCode.ButtonR3,pad)
	end
	local function key(a, b)
		return if held(self,a) or held(self,b) then 1 else 0
	end
	local move = Vector2.new(key(Enum.KeyCode.D, Enum.KeyCode.Right) - key(Enum.KeyCode.A, Enum.KeyCode.Left),
		key(Enum.KeyCode.S, Enum.KeyCode.Down) - key(Enum.KeyCode.W, Enum.KeyCode.Up))
	if move.Magnitude > 1 then move = move.Unit end
	return move,Input:GetMouseDelta()*.0027,held(self,Enum.KeyCode.Space),held(self,Enum.KeyCode.C)
end

function Controls:destroy()
	self:release()
	for _, connection in self.connections do connection:Disconnect() end
	self.gui:Destroy()
end

return Controls
