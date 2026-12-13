local Guide = require(script.Parent:WaitForChild("ShiftGuide"))
local RouteChoice = require(script.Parent:WaitForChild("RouteChoice"))
local Collection = require(script.Parent:WaitForChild("Collection"))
local Zenith = require(script.Parent:WaitForChild("Zenith"))
local Optic = require(script.Parent:WaitForChild("Optic"))
local RoomClock = require(script.Parent:WaitForChild("RoomClock"))
local Minimal = require(script.Parent:WaitForChild("Minimal"))
local Loss = require(script.Parent:WaitForChild("Loss"))
local Gate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Gate"))
local Card = require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Timecard"))
local office = Color3.fromRGB(9, 46, 49)
local brass = Color3.fromRGB(255, 192, 73)
local jade = Color3.fromRGB(29, 73, 74)
local Hud = {}
Hud.__index = Hud

local ink = Color3.fromRGB(19, 22, 27)
local stock = Color3.fromRGB(246, 245, 239)
local muted = Color3.fromRGB(178, 184, 193)
local vermilion = Color3.fromRGB(237, 53, 42)
local cyan = Color3.fromRGB(142, 230, 255)
local amber = Color3.fromRGB(255, 171, 54)
local orchid = Color3.fromRGB(205, 151, 255)
local mint = Color3.fromRGB(111, 255, 213)
local mono = Enum.Font.Code
local bold = Enum.Font.GothamBold
local display = Enum.Font.GothamBlack
local center = Vector2.new(0.5, 0.5)
local fill = UDim2.fromScale(1, 1)
local at = UDim2.fromOffset

local function box(parent, name, color, position, size, transparency)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position, frame.Size = position, size
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = transparency or 0
	frame.Parent = parent
	return frame
end

local function label(parent, name, x, y, width, height, size, font, color)
	local item = Instance.new("TextLabel")
	item.Name = name
	item.BackgroundTransparency = 1
	item.Position, item.Size = at(x, y), at(width, height)
	item.Font, item.TextSize, item.Text = font, size, ""
	item.TextColor3 = color
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.Parent = parent
	return item
end

local function action(parent, enqueue, kind, x, y, width, height, color, fontSize)
	local button = Instance.new("TextButton")
	button.Name = kind
	button.Text = ""
	button.TextColor3 = stock
	button.Font = bold
	button.TextSize = fontSize
	button.BackgroundColor3 = color
	button.BorderSizePixel = 0
	button.Position = at(x, y)
	button.Size = at(width, height)
	button.Selectable = false
	button.Activated:Connect(function() enqueue(kind) end)
	button.Parent = parent
	return button
end

local function mark(parent, name, color, x, y, width, height, angle)
	local item = box(parent, name, color, at(x, y), at(width, height))
	item.AnchorPoint = center
	item.Rotation = angle or 0
	return item
end

local function menu(self, gui, enqueue)
	local page = box(gui, "Cover", ink, at(0, 0), fill, 1)
	self.page = page
	self.edge = box(page, "Edge", brass, at(0, 0), fill)
	self.panel = box(page, "Ink", office, at(0, 0), fill)
	self.edge.AnchorPoint, self.panel.AnchorPoint = center, center
	local typeArea = box(page, "Type", ink, at(0, 0), at(410, 472), 1)
	typeArea.AnchorPoint = center
	self.typeArea = typeArea
	self.scale = Instance.new("UIScale")
	self.scale.Parent = typeArea

	-- The same sign hangs above Personnel on every floor.
	for i=0,1 do mark(typeArea,"Hour mark",stock,9+i*13,16,8,28,17.5) end
	mark(typeArea,"Period",brass,34,26,7,7)
	self.edition = label(typeArea, "Edition", 55, 0, 348, 32, 16, mono, mint)
	self.style = action(typeArea, enqueue, "style", 280, -1, 124, 36, cyan, 13)
	self.style.TextColor3 = ink
	self.first = label(typeArea, "FirstLine", -5, 38, 417, 100, 100, display, stock)
	self.bus=label(typeArea,"Last bus",0,128,404,24,14,mono,mint)
	self.seats={}
	for i=1,Card.size do
		self.seats[i]=box(self.bus,"Seat "..i,jade,at(244+20*(i-1),7),at(16,10))
	end
	self.receipt = action(typeArea,enqueue,"cards",240,55,164,66,mint,14)
	self.receipt.Name,self.receipt.TextColor3,self.receipt.Visible="File reward",ink,false
	self.second = label(typeArea, "SecondLine", -5, 138, 423, 100, 100, display, stock)
	self.description = label(typeArea, "Prompt", 0, 251, 409, 52, 20, Enum.Font.GothamMedium, stock)
	self.description.TextWrapped = true
	box(typeArea, "Rule", Color3.fromRGB(72, 113, 108), at(0, 328), at(404, 1))
	self.roomName = label(typeArea, "Room", 0, 333, 270, 48, 22, bold, stock)
	self.left = action(typeArea, enqueue, "left", 294, 332, 51, 51, jade, 26)
	self.right = action(typeArea, enqueue, "right", 353, 332, 51, 51, jade, 26)
	self.left.Text, self.right.Text = "‹", "›"
	self.enter = action(typeArea, enqueue, "primary", 0, 401, 404, 65, jade, 19)
	self.night = action(typeArea, enqueue, "night", 0, 264, 300, 58, brass, 16)
	self.night.TextColor3 = ink
	self.ticket = action(typeArea, enqueue, "watch", 306, 264, 98, 58, jade, 14)
	self.ticket.Name = "Ticket"
	self.watch = action(typeArea, enqueue, "watch", 231, 332, 173, 51, jade, 16)
	self.highlight = action(typeArea, enqueue, "highlight", 246, 332, 157, 51, mint, 14)
	self.highlight.Name = "BestShot"
	self.highlight.TextColor3 = ink
	self.back = action(typeArea, enqueue, "menu", 0, 332, 207, 51, jade, 16)
	self.keypad = box(typeArea, "Keypad", ink, at(-4, 0), at(412, 472))
	self.keypad.ZIndex = 2
	self.keypad.Active = true
	self.keypad.Visible = false
	label(self.keypad, "Title", 4, 0, 404, 58, 36, display, stock).Text = "NIGHT SHIFT"
	self.explain = label(self.keypad, "Instructions", 5, 55, 400, 53, 16, mono, muted)
	self.input = label(self.keypad, "Code", 4, 111, 404, 67, 41, mono, cyan)
	self.input.TextXAlignment = Enum.TextXAlignment.Center
	self.digits = {}
	for n = 0, 9 do
		self.digits[n] = action(self.keypad, enqueue, tostring(n), 4 + n % 5 * 82, 195 + math.floor(n/5)*64,
			76, 58, ink, 23)
		self.digits[n].Text = tostring(n)
	end
	self.cancel = action(self.keypad, enqueue, "menu", 4, 329, 197, 51, muted, 16)
	self.cancel.Name = "Cancel"
	self.erase = action(self.keypad, enqueue, "erase", 210, 329, 198, 51, muted, 16)
	self.load = action(self.keypad, enqueue, "load", 4, 400, 404, 65, vermilion, 20)
end

local function film(self, gui, enqueue)
	local screen = box(gui, "Playback", ink, at(0, 0), fill, 1)
	self.film = screen
	self.wake = action(screen, function() self.filmSince=nil end, "Show playback", 0,0,0,0,ink,14)
	self.wake.Size,self.wake.BackgroundTransparency=fill,1
	self.wake.AutoButtonColor=false
	local top = box(screen, "Top", ink, at(0, 0), UDim2.new(1, 0, 0, 46))
	self.filmTop = top
	self.filmTitle = label(top, "Title", 0, 0, 224, 46, 15, mono, stock)
	self.filmTitle.TextXAlignment = Enum.TextXAlignment.Center
	self.timecode = label(top, "Timecode", 0, 0, 206, 46, 14, mono, muted)
	self.timecode.TextXAlignment = Enum.TextXAlignment.Right
	self.timecode.Position = UDim2.new(1, -226, 0, 0)
	self.still=action(top,enqueue,"still",0,0,118,40,mint,14)
	self.still.TextColor3=ink
	self.still.AnchorPoint=Vector2.new(1,0)
	self.still.Position=UDim2.new(1,-6,0,3)
	self.foot = box(screen, "Bottom", ink, at(0, 0), fill)
	self.foot.AnchorPoint = Vector2.new(0, 1)
	self.foot.Position = UDim2.fromScale(0, 1)
	self.filmHint=label(self.foot,"Framing",0,0,340,25,13,mono,stock)
	self.filmHint.AnchorPoint=Vector2.new(.5,0)
	self.filmHint.Position=UDim2.new(.5,0,0,-32)
	self.filmHint.BackgroundColor3,self.filmHint.BackgroundTransparency=ink,.06
	self.filmHint.TextXAlignment=Enum.TextXAlignment.Center
	self.track = box(self.foot, "Track", Color3.fromRGB(75, 81, 88), at(0, 0), UDim2.new(1, 0, 0, 3))
	self.progress = box(self.track, "Elapsed", vermilion, at(0, 0), at(0, 3))
	self.buttons, self.cuts = {}, {}
	for _, name in {"previous", "pause", "next", "speed", "highlight", "skip"} do
		local button = action(self.foot, enqueue, name, 0, 0, 72, 40, ink, 14)
		button.Font = mono
		table.insert(self.buttons, button)
	end
end

local function showFilm(self, size, device, run, events)
	local tape = run.tape
	local start = if run.feature then run.feature.start else tape.startTime
	local stop = if run.feature then run.feature.finish else tape.duration
	local length = math.max(0.001, stop - start)
	local progress = math.clamp((tape.time - start) / length, 0, 1)
	local compact = size.X < 720
	local touch, pad = device == "touch", device == "gamepad"
	local framing=run.paused and run.still~=nil
	local clean=framing and run.still.clean
	self.still.Visible=tape.feature~=nil
	self.still.Size=at(if size.X<450 then 85 else 118,40)
	self.still.TextSize=if size.X<450 then 12 else 14
	self.still.Text=(if touch or size.X<450 then "" elseif pad then "↓  " else "F  ")
		..(if framing then "RESET" else "FREEZE")
	self.filmHint.Visible=framing
	if framing then
		self.filmHint.Size=at(math.min(396,size.X-12),25)
		self.filmHint.TextSize=if size.X<420 then 11 else 13
		self.filmHint.Text=if touch then "↔  ORBIT     ↕  TIME     TAP  HIDE"
			elseif pad then "L  ORBIT     R  TIME     R3  HIDE"
			else "A D  ORBIT     W S  TIME     H  HIDE"
	end
	local title = if run.feature then "BEST SHOT" elseif run.review then "LAST HIT" else "REPLAY"
	local detail = if run.review then string.upper(run.sim.loss) else string.upper(self.level.title)
	if run.feature then
		if run.feature ~= tape.feature then
			title = string.format("SHOT %02d / %02d", run.feature.index, #tape.takes)
		end
		if run.feature.clash then
			title=string.format("CLASH %02d / %02d",run.feature.index,#tape.takes)
			detail=if run.feature.clash.piercing then "OVERPRINT" else "INTERCEPT"
		elseif (run.feature.breaches or 0)>=2 then detail = string.format("BREACH  ×%d",run.feature.breaches)
		elseif run.feature.sunburst then detail = string.format("SUNBURST  ×%d", #run.feature.hits)
		elseif run.feature.series then detail = string.format("CADENCE  ×%d", #run.feature.hits)
		elseif run.feature.fan then detail = string.format("%s  ×%d", if run.feature.corona then "CORONA" else "PRISM", #run.feature.hits)
		elseif #run.feature.hits > 1 then detail = string.format("%d IN LINE", #run.feature.hits)
		elseif run.feature.duet then detail = "DUET"
		elseif run.feature.breaches then detail = "BREACH"
		elseif run.feature.counter then detail = "COUNTER" end
	end
	if framing then
		title=string.format("STILL  %02d",run.feature.index)
		detail=string.format("%+.0f ms",(tape.time-run.feature.impact)*1000)
	end
	self.filmTitle.Text = if size.X < 540 then title else title .. "   /   " .. detail
	self.filmTitle.TextSize=if size.X<400 then 12 else 15
	self.filmTitle.Position = UDim2.new(if size.X<485 and not tape.feature then .65 else .5,-112,0,0)
	self.timecode.Visible = if tape.feature then size.X>=984 else not compact
	self.timecode.Position=UDim2.new(1,if tape.feature then -352 else -226,0,0)
	if self.timecode.Visible then
		local rate = if run.paused then "PAUSED" elseif run.ramp or (run.slow and run.feature and run.feature.clash) then "AUTO"
			elseif run.slow then "0.25x"
			elseif run.review and run.focus > 0 then "0.28x" else "1x"
		self.timecode.Text = string.format("%s    %05.2f / %05.2f", rate, tape.time - start, length)
	end
	self.progress.Size = UDim2.new(progress, 0, 0, 3)
	local marks = if run.feature then run.feature.marks else tape.marks
	if self.lastMarks ~= marks or self.markWidth~=size.X then
		self.markWidth=size.X
		self.lastMarks = marks
		for _, pip in self.cuts do pip:Destroy() end
		table.clear(self.cuts)
		local previous, stack = -math.huge, 0
		for _, cut in marks do
			local color = if cut.duet then mint elseif cut.breach then amber elseif cut.fan then orchid elseif cut.counter or cut.kind == "dodge" or cut.kind=="signal" or cut.kind=="chime" then amber elseif cut.line then mint elseif cut.crossfire or cut.kind == "bank" or cut.kind == "shell" then amber
				elseif cut.kind == "clash" or cut.kind == "return" or cut.kind == "fold" then cyan else stock
			local pip = mark(self.track, "Impact", color, 0, 0, 7, 7, 45)
			local fraction = (cut.time - start) / length
			-- Keep simultaneous hits at the same instant on the tape.
			stack = if run.feature and (fraction-previous)*size.X<10 then stack+1 else 0
			previous=fraction
			pip.Position = UDim2.new(fraction, 5 - fraction * 10, 0, 1-10*stack)
			table.insert(self.cuts, pip)
		end
	end
	local width = math.min(774, size.X - (if compact then 18 else 62))
	local play = if run.paused then "PLAY" else "PAUSE"
	local speed = if run.slow then (if run.review then "AUTO" else "1x") elseif run.feature and run.feature.clash then "AUTO" else "0.25x"
	local texts
	if touch or compact then
		texts = {"PREV", play, "NEXT", speed, "SKIP"}
	elseif pad then
		texts = {"‹  PREV", "A  " .. play, "NEXT  ›", "LB  " .. speed, "RT  SKIP"}
	else
		texts = {"‹  PREV", "SPACE  " .. play, "NEXT  ›", "V  " .. speed, if framing then "SKIP" else "CLICK  SKIP"}
	end
	local slots = if tape.feature then 6 else 5
	if tape.feature then
		local key = if touch or compact then "" elseif pad then "X  " else "E  "
		table.insert(texts, 5, key .. (if run.feature then "FULL" else "BEST"))
	end
	local height = if touch then 44 else 35
	self.foot.Size = UDim2.new(1, 0, 0, height + (if touch then 34 else 22))
	for i, button in self.buttons do
		button.Visible = i ~= 5 or tape.feature ~= nil
		if not button.Visible then continue end
		local index = if i == 6 then slots else i
		local highlighted = (i == 2 and run.paused) or (i == 4 and run.slow) or (i == 5 and run.feature)
		button.Text, button.TextSize = texts[index], if size.X < 400 then 12 else 14
		button.TextColor3 = if highlighted then ink else stock
		button.BackgroundColor3 = if highlighted then stock else Color3.fromRGB(36, 40, 46)
		button.Position = UDim2.new(0.5, (index - 1 - slots / 2) * width / slots + 2, 0, 12)
		button.Size = at(width / slots - 4, height)
	end
	-- Use presentation time for the transport, including quarter-speed
	-- playback. A new cut, a seek or a speed change brings it back.
	local cut=events and events[1] and events[1].kind=="reset"
	if not self.filmSince or cut or run.age==0 or run.paused or run.fullHud
		or self.filmDevice~=device or self.filmSlow~=run.slow then
		self.filmSince=run.age
	end
	self.filmSlow,self.filmDevice=run.slow,device
	local t=math.clamp((run.age-self.filmSince-(if touch then 1.45 else .85))/.23,0,1)
	local slide=t*t*(3-2*t)
	self.filmTop.Position=at(0,-46*slide)
	self.foot.Position=UDim2.new(0,0,1,slide*(self.foot.Size.Y.Offset+36))
	self.filmTop.Visible,self.foot.Visible=t<1 and not clean,t<1 and not clean
	self.wake.Visible=touch and t>0 and not clean
end

local function sights(self, gui)
	self.sight = box(gui, "Sight", ink, UDim2.fromScale(0.5, 0.5), at(0, 0), 1)
	if self.level.volley then
		self.optic=Optic.new(self.sight,mark)
		self.orbit=box(self.sight,"Focus ring",ink,at(0,0),at(0,0),1)
		self.arcs={}
		for i=1,24 do
			local a=(i-.5)*math.pi/12
			local edge=mark(self.orbit,"Arc edge",ink,0,0,1,1,math.deg(a)+90)
			local line=mark(self.orbit,"Arc",stock,0,0,1,1,math.deg(a)+90)
			self.arcs[i]={x=math.cos(a),y=math.sin(a),edge=edge,line=line}
		end
	end
	self.reticle=mark(self.sight, "Edge", stock, 0, 0, 7, 7, 45)
	self.point = mark(self.sight, "Dot", ink, 0, 0, 4, 4, 45)
	self.hit = box(self.sight, "Contact", ink, at(0, 0), at(0, 0), 1)
	self.ticks, self.contacts, self.contours = {}, {}, {}
	for i = 0, 3 do
		local theta = math.rad(45 + i * 90)
		table.insert(self.contours,mark(self.hit,"Contrast",ink,0,0,11,5,math.deg(theta)))
		table.insert(self.contacts, mark(self.hit, "Hit", vermilion, 0, 0, 9, 3, math.deg(theta)))
		local tick = mark(self.sight, "Recovery", ink, 0, 0, 5, 2, 90 * i)
		table.insert(self.ticks, tick)
	end
	self.inbound = box(gui, "Approach", ink, at(0, 0), at(0, 0), 1)
	self.brackets = {}
	for i = 1, 4 do
		local theta = math.rad(i * 90 + 45)
		local rim = mark(self.inbound, "Rim", ink, 0, 0, 13, 4, math.deg(theta) + 90)
		local inner = mark(self.inbound, "Light", vermilion, 0, 0, 11, 2, math.deg(theta) + 90)
		table.insert(self.brackets, {rim = rim, inner = inner})
	end
	self.hint = box(self.sight, "Action", ink, at(-89, 30), at(178, 26), 0.12)
	self.hintText = label(self.hint, "Binding", 0, 0, 178, 26, 14, mono, stock)
	self.hintText.TextXAlignment = Enum.TextXAlignment.Center
	if self.level.volley then
		self.beacon = box(self.sight, "Line", ink, at(-39, -53), at(78, 20), 0.06)
		self.aligned = label(self.beacon, "Aligned", 0, 0, 78, 20, 13, mono, mint)
		self.aligned.TextXAlignment = Enum.TextXAlignment.Center
	end
	self.danger = box(gui, "Incoming", ink, at(0, 0), at(20, 14), 1)
	self.danger.AnchorPoint = center
	for _, side in { -1, 1 } do
		mark(self.danger, "Outline", ink, 10 + side * 4, 6, 13, 6, side * 39)
		mark(self.danger, "Direction", vermilion, 10 + side * 4, 6, 12, 3, side * 39)
	end
end

local function nightHud(self, gui, enqueue)
	local score = box(gui, "Night score", ink, at(20, 64), at(190, 50), 0.09)
	self.score = score
	self.total = label(score, "Total", 10, 1, 175, 25, 16, mono, stock)
	self.pin = label(score, "Pinned card", 130, 4, 53, 19, 14, mono, ink)
	self.pin.TextXAlignment=Enum.TextXAlignment.Center
	self.pin.BackgroundTransparency=0
	self.chain = label(score, "Chain", 10, 24, 174, 22, 13, mono, cyan)
	self.fuse = box(score, "Time left", cyan, at(0, 47), at(190, 3))
	self.fold = action(gui, enqueue, "fold", 0, 0, 126, 40, ink, 14)
	self.fold.TextColor3 = cyan
	self.routes = {}
	for i, color in {cyan, amber} do
		local route = box(gui, "Destination", ink, at(0, 0), at(210, 58), 0.06)
		route.AnchorPoint = Vector2.new(if i == 1 then 1 else 0, 1)
		local name = label(route, "Place", 0, 5, 210, 23, 16, bold, stock)
		local rule = label(route, "Rule", 0, 29, 210, 24, 14, mono, color)
		name.TextXAlignment, rule.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
		local rail=box(route, "Route", color, at(0, 0), UDim2.new(1, 0, 0, 3))
		local item = label(route, "Reward", 0, 52, 210, 22, 14, bold, stock)
		local rarity = label(route, "Quality", 0, 73, 210, 21, 13, mono, stock)
		item.TextXAlignment, rarity.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
		self.routes[i] = {frame = route, title = name, rule = rule, item = item, rarity = rarity, rail=rail}
	end
	self.turn = box(gui, "Page turn", ink, at(0, 0), fill)
	self.turnTitle = label(self.turn, "Next", 0, 0, 400, 80, 24, display, stock)
	self.turnTitle.TextXAlignment = Enum.TextXAlignment.Center
	self.turnTitle.Size = fill
end

local function showNight(self, size, run, device)
	local shift = run.shift
	local active = shift ~= nil and run.mode == "play"
	local small, touch = size.X < 750, device == "touch"
	self.turn.Visible = run.mode == "turn"
	if self.turn.Visible then
		local u = math.clamp(run.age / 0.18, 0, 1)
		self.turn.BackgroundTransparency = 1 - u
		self.turnTitle.TextTransparency = 1 - u
		self.turnTitle.TextColor3 = if shift.next.risk then amber else cyan
		self.turnTitle.TextSize = math.clamp(math.floor(size.X/21),15,24)
		self.turnTitle.Text = Guide.transition(shift)
	end
	self.score.Visible = active
	self.fold.Visible = active and run.sim.folds > 0
	for _, panel in self.routes do panel.frame.Visible = active and run.sim.phase == "exit" end
	if not active then return end
	local sim = run.sim
	local life = math.clamp(1 - (sim.worldTime - shift.chainTime) / shift.window, 0, 1)
	local chainColor = if shift.ticket.risk then amber else cyan
	self.score.Position = if touch then at(12, if size.Y<366 then 58 elseif size.X < 480 then 50 elseif small then 92 else 68)
		elseif self.wide then at(36,70) elseif not run.fullHud and self.minimal then at(14,58)
		else UDim2.new(0,20,1,-71)
	self.total.Text = string.format("%07d  PTS", shift.score + shift.points)
	local pass=run.level.pass
	self.pin.Visible=pass~=nil
	if pass then
		self.pin.Text=if pass.loan then "TRY ×"..sim.passLeft else string.format("%02d x%d",pass.id,sim.passLeft)
		self.pin.BackgroundColor3=if sim.passLeft==0 then muted elseif pass.uses==2 then brass else mint
	end
	self.chain.TextColor3, self.fuse.BackgroundColor3 = chainColor, chainColor
	self.chain.Text = if life > 0 then string.format("x%d   %s  +%d", shift.multiplier, shift.last, shift.lastGain)
		else string.upper(run.level.contract) .. (if shift.ticket.risk then "   /   2X" else "")
	self.fuse.Size = UDim2.new(life, 0, 0, 3)
	local key = if touch then "" elseif device == "gamepad" then "D-PAD ↓   " else "F   "
	local fold = sim:foldAction()
	self.fold.Text = key .. (fold or "") .. (if fold == "MARK" then "  " .. sim.folds else "")
	self.fold.TextColor3 = if fold == "BLOCKED" then amber elseif fold == "LAND" then muted else cyan
	self.fold.Position = if touch then UDim2.new(0,12,1,-166)
		elseif self.wide then at(36,126) elseif not run.fullHud and self.minimal then at(14,112)
		else UDim2.new(0,20,1,-116)
	if sim.phase ~= "exit" then return end
	RouteChoice.show(self,size,run,device)
end

-- A larger instrument for wide screens. Each edge of the diamond is a
-- streak light. The center spells out the active pattern without text.
local function instrument(self)
	local face = box(self.ammo,"Pattern",ink,at(-45,27),at(0,0),1)
	self.instrument=face
	mark(face,"Rim",ink,0,0,54,54,45)
	self.tile=mark(face,"Tile",cyan,0,0,42,42,45)
	self.patterns={}
	for _,name in {"pulse","prism","bank","noon"} do
		local glyph=box(face,name,ink,at(0,0),at(0,0),1)
		self.patterns[name]=glyph
		if name=="noon" then
			mark(glyph,"Star",ink,0,0,13,13,45)
			for j=0,7 do
				local a=j*math.pi/4
				mark(glyph,"Spoke",ink,math.cos(a)*12,math.sin(a)*12,6,2.5,j*45)
			end
		elseif name=="bank" then
			mark(glyph,"In",ink,-5,0,4,19,-37)
			mark(glyph,"Out",ink,5,0,4,19,37)
			mark(glyph,"Plane",ink,0,10,20,2)
		elseif name=="prism" then
			for j=-1,1 do mark(glyph,"Ray",ink,j*7,0,3,if j==0 then 27 else 22,j*21) end
		else
			mark(glyph,"Core",ink,0,-3,7,20,0)
			mark(glyph,"Tip",ink,0,-12,5,5,45)
			mark(glyph,"Tail",ink,0,11,7,3,0)
			for _,s in {-1,1} do mark(glyph,"Wake",ink,8*s,3,2,10) end
		end
	end
	self.trait=label(self.ammo,"Trait",11,21,93,18,12,mono,muted)
	self.remaining=label(self.ammo,"Remaining",86,0,45,39,28,display,stock)
	self.remaining.TextXAlignment=Enum.TextXAlignment.Right
	self.limit=label(self.ammo,"Capacity",132,6,29,32,13,mono,muted)
end

local function arrange(self,wide)
	if self.wide==wide then return end
	self.wide=wide
	if not self.instrument and wide then instrument(self) end
	self.count.Visible=not wide
	if self.instrument then
		self.instrument.Visible,self.remaining.Visible,self.limit.Visible,self.trait.Visible=wide,wide,wide,wide
	end
	self.ammo.Size=if wide then at(166,62) else at(166,54)
	self.ammo.BackgroundTransparency=if wide then .19 else .12
	self.charge.Position=at(0,if wide then 59 else 51)
	self.weapon.Size=if wide then at(90,25) else at(74,28)
	self.weapon.Font=if wide then bold else mono
	self.weapon.TextSize=if wide then 15 else 14
	for i,bar in self.streak do
		local t=math.rad(-135+(i-1)*90)
		bar.Parent=if wide then self.instrument else self.ammo
		bar.Position=if wide then at(25*math.cos(t),25*math.sin(t)) else at(78+i*5,14)
		bar.Size=if wide then at(3,45) else at(3,9)
		bar.Rotation=if wide then math.deg(t) else 0
	end
	self.capacity=nil
end

-- Four fixed gradients shape the edge of the image while the eye comes
-- up to the glass. Draw them under the HUD and leave the middle clear.
local function surround(gui)
	local layer=box(gui,"Eye relief",Color3.fromRGB(0,0,0),at(0,0),fill,1)
	layer.Visible=false
	local edges={}
	local point=NumberSequenceKeypoint.new
	local fade=NumberSequence.new({
		point(0,0),point(.2,.39),point(.42,.72),point(.72,.94),point(1,1)
	})
	local function shade(angle,x,y,w,h)
		local p=box(layer,"Shade",Color3.fromRGB(8,15,32),UDim2.fromScale(x,y),UDim2.fromScale(w,h),1)
		local g=Instance.new("UIGradient")
		g.Transparency,g.Rotation=fade,angle
		g.Parent=p
		table.insert(edges,p)
	end
	shade(0,0,0,.45,1)
	shade(180,.55,0,.45,1)
	shade(90,0,0,1,.405)
	shade(-90,0,.595,1,.405)
	local previous=0
	return function(t,frame)
		local amount=math.round(t*(if frame==2 then 66 elseif frame==4 then 55 else 43))/256
		if amount==previous then return end
		previous=amount
		layer.Visible=amount>0
		for _,p in edges do p.BackgroundTransparency=1-amount end
	end
end

function Hud.new(level, guiParent, enqueue)
	local gui = Instance.new("ScreenGui")
	gui.Name = "AnteMotumHUD"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = guiParent
	local self = setmetatable({ gui = gui, level = level }, Hud)
	if level.volley then self.surround=surround(gui) end
	self.flash = box(gui, "Exposure", stock, at(0, 0), fill, 1)
	self.strip = box(gui, "Register", ink, UDim2.new(0.5, -114, 0, 19), at(228, 29), 0.12)
	self.timepiece=RoomClock.new(self.strip,box,label)
	self.caption = label(self.strip, "Room", 0, 0, 228, 29, 14, mono, stock)
	self.caption.TextXAlignment = Enum.TextXAlignment.Center
	self.clock = box(self.strip, "Tempo", vermilion, at(0, 27), at(228, 2))
	if level.job then
		self.card = label(self.strip,"Timecard",0,-17,228,17,12,mono,stock)
		self.card.TextXAlignment=Enum.TextXAlignment.Center
		self.card.BackgroundTransparency,self.card.BackgroundColor3=0,office
		self.punches={}
		for i=1,Card.length do
			self.punches[i]=box(self.strip,"Punch",jade,at(166+12*(i-1),10),at(8,9))
		end
	end
	self.ammo = box(gui, "Equipment", ink, at(0, 0), at(118, 32), 0.12)
	self.ammo.AnchorPoint = Vector2.new(1, 1)
	self.weapon = label(self.ammo, "Held", 10, 0, 70, 32, 14, mono, stock)
	self.pips = {}
	if level.volley then
		self.ammo.Size = at(166, 54)
		self.weapon.Size = at(74, 28)
		self.count = label(self.ammo, "Cells", 80, 0, 76, 28, 14, mono, cyan)
		self.streak = {}
		for i = 1, 4 do
			self.streak[i] = mark(self.ammo, "Streak", muted, 78 + i * 5, 14, 3, 9, 0)
		end
		self.count.TextXAlignment = Enum.TextXAlignment.Right
		self.prime = box(self.ammo, "Overprint", mint, at(0, -25), at(166, 23))
		self.ready = label(self.prime, "Ready", 0, 0, 166, 23, 13, mono, ink)
		self.ready.TextXAlignment = Enum.TextXAlignment.Center
		self.charge = box(self.ammo, "Charge time", cyan, at(0, 51), at(0, 3))
		-- Two rows fit the largest Spindle roll plus four Night Shift cells.
		local cells = 34
		for i = 1, cells do
			local span = 144 / 17
			self.pips[i] = mark(self.ammo, "Cell", cyan, 11 + (i - 0.5) * span, 36, span - 4, 12, 12)
		end
	else
		for i = 1, 4 do
			table.insert(self.pips, mark(self.ammo, "Charge", stock, 72 + i * 8, 16, 4, 12, 12))
		end
	end
	if level.volley then
		self.minimal=Minimal.new(gui,box,label,mark)
		self.inspect=action(self.ammo,enqueue,"inspect",0,0,0,0,ink,14)
		self.inspect.Size,self.inspect.BackgroundTransparency=fill,1
		self.inspect.AutoButtonColor=false
	end
	self.lesson = box(gui, "Instruction", ink, UDim2.new(0.5, 0, 1, -26), at(450, 58), 0.1)
	self.lesson.AnchorPoint = Vector2.new(0.5, 1)
	self.help = label(self.lesson, "Controls", 10, 0, 430, 58, 15, mono, stock)
	self.help.TextWrapped = true
	self.help.TextXAlignment = Enum.TextXAlignment.Center
	if level.night then nightHud(self, gui, enqueue) end
	if level.carbon then
		self.stamp=action(gui,enqueue,"fold",0,0,138,40,office,14)
		self.stamp.TextColor3=mint
	end
	film(self, gui, enqueue)
	sights(self, gui)
	menu(self, gui, enqueue)
	self.loss = Loss.new(self,enqueue,box,label,mark,action)
	self.collection = Collection.new(gui, enqueue, self.page)
	return self
end

-- Ignore head-on threats before ranking. A shot in the sights must not hide a flanking strike.
local function incoming(sim, camera, player)
	local bestTime, alert = math.huge, nil
	local function consider(delta, time)
		if time >= bestTime then return end
		local v = camera.CFrame:VectorToObjectSpace(delta)
		if v.Z < -0.5 and math.abs(v.X) + math.abs(v.Y) <= -v.Z * 0.45 then return end
		local axis = Vector2.new(v.X, -v.Y + math.max(0, v.Z))
		if axis.Magnitude > 0.001 then bestTime, alert = time, axis.Unit end
	end
	for _, shot in sim.shots do
		if not shot.hostile then continue end
		local delta = Vector3.new(shot.x, shot.y, shot.z) - player
		local time = sim:threat(shot)
		if time then consider(delta, time) end
	end
	for _, enemy in sim.enemies do
		if enemy.windup <= 0.12 or not sim:chargeThreat(enemy) then continue end
		local delta = Vector3.new(enemy.x, 3.35, enemy.z) - player
		local armed = enemy.gun ~= "fists"
		local windup = sim.windupTime[enemy.gun]
		consider(delta, (1 - enemy.windup) * windup + (if armed then delta.Magnitude / sim.incomingSpeed else 0))
	end
	return alert
end

local function showMenu(self, size, run, device)
	local title = run.mode == "title"
	local portrait = size.X / math.max(1, size.Y) < 0.92
	local inset = 24 * math.exp(-10 * run.age)
	if portrait then
		self.panel.Position = UDim2.new(0.5, 0, 0.85, inset)
		self.panel.Size = UDim2.fromScale(1.4, 0.84)
		self.panel.Rotation = 0
		self.edge.Position = UDim2.new(0.5, 0, 0.85, inset - 5)
		self.scale.Scale = math.clamp(math.min((size.X - 52) / 410, (size.Y * 0.55 - 30) / 472), 0.34, 1.1)
		self.typeArea.Position = UDim2.new(0.5, 0, 0.71, inset)
	else
		self.panel.Position = UDim2.new(0.13, -inset, 0.5, 0)
		self.panel.Size = UDim2.fromScale(0.665, 1.5)
		self.panel.Rotation = 0
		self.edge.Position = UDim2.new(0.13, 5 - inset, 0.5, 0)
		local scale = math.min(size.X * 0.36 / 410, (size.Y - 94) / 472)
		self.scale.Scale = math.clamp(scale, 0.35, 1.5)
		self.typeArea.Position = UDim2.new(0.226, -inset, 0.52, 10)
	end
	self.edge.Size, self.edge.Rotation = self.panel.Size, self.panel.Rotation
	local gamepad = device == "gamepad"
	local trigger = if gamepad then "RT    " else ""
	self.style.Visible = title and run.night ~= nil and run.codeInput == nil
	self.style.Text = (if gamepad then "L3   " elseif device == "touch" then "↔   " else "Z   ")
		.. (if run.carbon then "CARBON" else "PULSE")
	self.style.BackgroundColor3 = if run.carbon then muted else mint
	self.keypad.Visible = run.codeInput ~= nil
	if self.keypad.Visible then
		self.explain.Text = if run.invalid then "Check the ten digits and try again."
			elseif gamepad then "D-pad moves. A adds a digit.\nLoads a new run with a fresh score."
			else "Enter a ten-digit chapter code.\nLoading replaces this run and its score."
		local code = run.codeInput .. string.rep("_", 10 - #run.codeInput)
		self.input.Text = code:sub(1, 5) .. "  " .. code:sub(6)
		self.input.TextColor3 = if run.invalid then vermilion else cyan
		for n, button in self.digits do
			local selected = gamepad and run.digit == n
			button.BackgroundColor3 = if selected then cyan else jade
			button.TextColor3 = if selected then ink else stock
		end
		self.cancel.Text = if gamepad then "B    BACK" elseif device == "touch" then "BACK" else "M   BACK"
		self.erase.Text = if gamepad then "X    ERASE" else "ERASE"
		self.cancel.TextColor3, self.erase.TextColor3 = ink, ink
		local loadKey = if gamepad then "LB    " elseif device == "touch" then "" else "ENTER    "
		self.load.Text = loadKey .. (if run.codeInput == "" then "GET DAILY CODE" else "LOAD")
	end
	local choosing = run.shift ~= nil and run.mode == "results"
	local receipt=if choosing and run.vault then run.vault.receipt else nil
	self.receipt.Visible=receipt~=nil
	if receipt then
		local prefix=if device=="gamepad" then "↑   " elseif device=="touch" then "" else "N   "
		local gold=receipt.mask==Card.full
		local state=if run.vault.pinned==receipt.id then "PINNED" elseif gold then "GOLD CARD"
			elseif receipt.prior==nil then "NEW CARD" else "VIEW CARD"
		self.receipt.Text=prefix..state.."\n"..Card.file(receipt.id).pass.title
		self.receipt.BackgroundColor3=if gold then brass else mint
	end
	self.left.Visible, self.right.Visible = title or choosing, title or choosing
	self.back.Visible = not title
	self.watch.Visible = not title
	self.roomName.Visible = title or choosing
	self.roomName.TextSize = if choosing then 17 else 20
	self.roomName.TextColor3 = if choosing and run.shift.choice==3 then brass else stock
	self.description.TextSize = if title or choosing then 17 else 20
	self.first.Size = at(417,if choosing then 86 else 100)
	self.second.Size = at(423,if choosing then 36 else 100)
	self.bus.Visible = choosing
	if choosing then
		local mask=run.busMask or 0
		local count=0
		for i,seat in self.seats do
			local aboard=Card.has(mask,i)
			if aboard then count+=1 end
			seat.BackgroundColor3=if aboard then brass else jade
		end
		self.bus.Text=if run.busDeparted then "LAST BUS   /   DEPARTED"
			elseif count==Card.size then "LAST BUS   /   ALL ABOARD"
			elseif run.sharedBus then string.format("LAST BUS  /  SERVER  %d OF %d",count,Card.size)
			else string.format("LAST BUS   /   %d OF %d ABOARD",count,Card.size)
	end
	self.enter.BackgroundColor3 = if title then jade else brass
	self.enter.TextColor3 = if title then stock else ink
	self.second.Position = at(-5, if choosing then 158 elseif title then 119 else 138)
	local row = if choosing then 263 else 332
	local best = run.mode == "results" and run.tape.feature ~= nil
	self.highlight.Visible = best
	self.highlight.Text = (if gamepad then "X   " elseif device == "touch" then "" else "E   ") .. "BEST SHOT"
	self.highlight.Position = at(246, row)
	self.back.Position, self.watch.Position = at(0, row), at(if best then 115 else 231, row)
	self.back.Size, self.watch.Size = at(if best then 110 else 207, 51), at(if best then 126 else 173, 51)
	self.back.TextSize, self.watch.TextSize = if best then 13 else 16, if best then 13 else 16
	self.night.Visible = title and run.night ~= nil
	self.ticket.Visible = self.night.Visible
	self.ticket.Text = if gamepad then "LB CODE" elseif device == "touch" then "CODE" else "V CODE"
	self.description.Position = at(0, if choosing then 199 elseif self.night.Visible then 207 else 251)
	self.back.Text = (if gamepad then "B    " else "") .. "ROOMS"
	local watchKey = if gamepad then "LB  " elseif device == "touch" then "" else "V  "
	self.watch.Text = watchKey .. "REPLAY"
	self.first.TextSize, self.second.TextSize = if title then 88 else 96, if title then 86 else 90
	local serial = string.format("%02d / %02d", run.index, #run.levels)
	if title then
		local recordTime = run.best[run.index]
		local lobby=run.frontDesk
		local nightKey = if device=="touch" then "" elseif gamepad then (if lobby then "A    " else "↑    ")
			else (if lobby then "SPACE    " else "N    ")
		self.night.BackgroundColor3=if lobby then brass else jade
		self.night.TextColor3=if lobby then ink else stock
		self.enter.BackgroundColor3=if lobby then jade else brass
		self.enter.TextColor3=if lobby then stock else ink
		local heading,action,prompt=Guide.title(run)
		self.night.Text = nightKey..action
		self.edition.Text = heading
		self.first.Text, self.second.Text = "ANTE", "MOTUM"
		self.description.Text = prompt
		self.roomName.Text = string.format("%02d    %s",run.index,string.upper(run.level.title))
			..(if recordTime then string.format("   %.2fs",recordTime) else "")
		self.enter.Text = (if lobby then "" else trigger) .. (if run.carbon then "PRACTICE   /   CARBON" else "PRACTICE   /   PULSE")
	elseif run.shift then
		local shift = run.shift
		self.edition.Text = "NEXT CODE    " .. (shift:nextCode() or "–")
		local file=Card.file(shift:chapterNumber())
		self.first.TextSize, self.second.TextSize = if receipt then 73 else 83, 23
		self.first.Text = if run.level.overtime then "18:01" else "18:00"
		self.second.Text = string.format("CHOOSE A PERK    %d / %d", shift.choice, #shift.options)
		local message=if run.level.overtime then "Overtime   /   "..file.pass.title.." filed." else file.home
		self.description.Text = message..string.format("\n%d/5 stamps    %d pts    Next  /  %s",shift.chapterSeals,shift.score,shift.next.title)
		self.roomName.Text = (if shift.choice==3 then "★  " else "")..string.upper(shift:plateName())
		self.enter.Text = trigger .. Guide.next(shift)
	else
		local detail = if run.sim.crossfires > 0 then string.format("%d CROSSFIRE", run.sim.crossfires) else serial
		self.edition.Text = string.upper(run.level.title) .. "    /    " .. detail
		self.first.Text, self.second.Text = "ROOM", "CLEAR"
		local report = if run.level.carbon then string.format("%d shattered   /   %d pairs   /   %d shots",run.sim.kills,run.sim.copyPairs,run.sim.shotsFired)
			elseif (run.sim.duets or 0)>0 then string.format("%d shots   /   %d swaps   /   %d %s",
			run.sim.shotsFired,run.sim.switches,run.sim.duets,if run.sim.duets==1 then "duet" else "duets")
			elseif (run.sim.breaches or 0)>0 then string.format("%d shots   /   %d streak   /   %d %s",
			run.sim.shotsFired,run.sim.precision.best,run.sim.breaches,if run.sim.breaches==1 then "breach" else "breaches")
			elseif (run.sim.triads or 0)>0 then string.format("%d shots   /   %d streak   /   %d %s",
			run.sim.shotsFired,run.sim.precision.best,run.sim.triads,if run.sim.triads==1 then "triad" else "triads")
			elseif run.sim.bestFan>=2 then string.format("%d shots   /   %d streak   /   %d rays",
			run.sim.shotsFired, run.sim.precision.best, run.sim.bestFan)
			elseif run.sim.longestLine >= 2 then string.format("%d shots   /   %d streak   /   %d in line",
			run.sim.shotsFired, run.sim.precision.best, run.sim.longestLine)
			elseif run.level.volley then string.format("%d shots    /    %d streak    /    %d banks",
			run.sim.shotsFired, run.sim.precision.best, run.sim.banks)
			else string.format("%d shattered   /   %d returned   /   %d blocked", run.sim.kills, run.sim.returns, run.sim.clashes)
		self.description.Text = string.format("%.2fs    /    Best %.2fs\n%s", run.sim.worldTime, run.best[run.index], report)
		self.enter.Text = trigger .. (if run.index == #run.levels then "FINISH" else "NEXT ROOM")
	end
end

-- Project the nearest incoming shot so a head-on round is still visible against a red target.
local function approach(self, sim, camera, counter, shots)
	local closest, range, opening = nil, 23, false
	for _, shot in sim.shots do
		if not shot.hostile or (counter and shot ~= counter) or (not counter and not sim:threat(shot)) then continue end
		local drawn = shots[shot.id]
		local position = if drawn then drawn.tip.Position else Vector3.new(shot.x, shot.y, shot.z)
		local delta = position - camera.CFrame.Position
		local distance = delta.Magnitude
		if distance > range or delta.X * shot.dx + delta.Z * shot.dz >= 0 then continue end
		local localDir = camera.CFrame:VectorToObjectSpace(delta)
		if localDir.Z < -0.25 then
			closest, range = localDir, distance
			opening = shot.danger ~= nil and not shot.passed and not (shot.volley and shot.volley.spent)
				and sim.worldTime - shot.danger <= .43
		end
	end
	if not closest then return end
	local viewport = camera.ViewportSize
	local scale = -viewport.Y / (2 * math.tan(math.rad(camera.FieldOfView / 2)) * closest.Z)
	local cx = viewport.X / 2 + scale * closest.X
	local cy = viewport.Y / 2 - scale * closest.Y
	if cx < 0 or cy < 0 or cx > viewport.X or cy > viewport.Y then return end
	self.inbound.Visible = true
	self.inbound.Position = at(cx, cy)
	local radius = if self.optic then math.clamp(scale*.302+12,19,83)
		else math.clamp(scale*.195+8,12,52)
	for i, arc in self.brackets do
		local theta = math.rad(i * 90 + 45)
		arc.rim.Position = at(math.cos(theta) * radius, math.sin(theta) * radius)
		arc.inner.Position = arc.rim.Position
		arc.rim.Size = if opening then at(16, 4) else at(11, 4)
		arc.inner.Size = if opening then at(14, 2) else at(9, 2)
		arc.inner.BackgroundColor3 = if counter then cyan elseif opening then amber else vermilion
	end
	return cx - viewport.X / 2, cy - viewport.Y / 2, radius, opening
end

local function hintText(sim, device, target, counter, strike, waiting, quiet)
	local gamepad = device == "gamepad"
	local touch = device == "touch"
	if counter then return if touch then "ATTACK TO RETURN" elseif gamepad then "RT  RETURN" else "CLICK  RETURN" end
	if sim.airborne and sim.clock == 0 and waiting then
		return if touch then "HOLD FLOW TO LAND" elseif gamepad then "HOLD A TO LAND" else "HOLD SPACE TO LAND"
	end
	if sim.phase == "exit" then
		if sim.gateShot then return "" end
		if sim.level.volley then
			if not Gate.safe(sim) then return if waiting then "RED SHOT IN FLIGHT" else "" end
			if sim.draw>0 or sim.recovery>1e-7 then return "" end
			if not Gate.ready(sim) then return if sim.level.gates then "WALK TO A DOOR" else "WALK TO THE EXIT" end
			return if sim.level.gates then "WALK OR SHOOT ◇" else "SHOOT THE DIAMOND"
		end
		return "REACH THE EXIT"
	end
	if sim.level.volley then
		if waiting and sim.clock == 0 then
			local hanging = false
			for _, shot in sim.shots do
				if shot.overprint or (not shot.hostile and shot.gun=="prism" and sim.level.scene=="eclipse") or shot.gun=="noon" or (not shot.hostile and sim.signal) then
					hanging = true
					break
				end
			end
			if hanging or sim.arrivals or (sim.surges and next(sim.surges)) or (sim.suns and next(sim.suns)) then
				return if touch then "HOLD FLOW TO ADVANCE" elseif gamepad then "HOLD A TO ADVANCE" else "HOLD SPACE TO ADVANCE"
			end
		end
		if not quiet and sim.weapon~="noon" and sim.ammo == 0 and not (sim.chord==3 and sim.weapon=="pulse") then return "RECHARGING" end
		return ""
	end
	if strike and strike.gun ~= "fists" then
		return if touch then "ATTACK TO DISARM" elseif gamepad then "RT  DISARM" else "CLICK  DISARM"
	end
	if target and (sim.weapon == "fists" or sim.ammo == 0 or (target.gun ~= sim.weapon and target.ammo > 0)) then
		local key = if touch then "" elseif gamepad then "X  " else "E  "
		local verb = if target.moving then "CATCH " else "GRAB "
		return key .. verb .. (if target.ammo == 0 then "EMPTY " else "") .. string.upper(target.gun)
	end
	if sim.weapon ~= "fists" and sim.ammo <= 0 then
		return if touch then "THROW" elseif gamepad then "LT  THROW" else "Q  THROW"
	end
	if sim.arrivals and sim.clock == 0 then
		return if touch then "HOLD FLOW TO ADVANCE" elseif gamepad then "HOLD A TO ADVANCE" else "HOLD SPACE TO ADVANCE"
	end
	return ""
end

-- Teach what is happening right now. Waiting or looking around never
-- costs the player a line, and nothing is gated by reading the help.
local function firstShift(sim,device)
	local pad,touch=device=="gamepad",device=="touch"
	local move=if pad then "Left stick" elseif touch then "Left thumb" else "WASD"
	local flow=if pad then "A" elseif touch then "Flow" else "Space"
	local fire=if pad then "Hold RT" elseif touch then "Hold Fire" else "Hold click"
	if sim.arrivals then return "Hold "..flow.." to let time run." end
	if sim.airborne and sim.clock==0 then return "Hold "..flow.." to land." end
	if sim.shotsFired==0 and sim.kills==0 then
		if sim.clock>.15 then return "Stop moving to freeze the room." end
		return "Time is stopped.\n"..fire.." on the red figure."
	end
	if sim.kills==0 then
		if next(sim.shots) then
			if sim.clock==0 then return "Hold "..flow.." to move the shots." end
			return "Stop moving to freeze the shots."
		end
		return "Aim at the red figure and fire."
	end
	if sim.clock>.18 then return "Stand still to stop the red shots." end
	if sim.kills==1 then return move.." to dodge. Stop to aim." end
	return "Look around for the last copy."
end

local function tutorial(run, device, count)
	if run.level.carbon and run.sim.phase=="play" then
		local shoot=if device=="touch" then "Tap Fire" elseif device=="gamepad" then "RT Shoot" else "Click Shoot"
		local key=if device=="touch" then "Tap Stamp" elseif device=="gamepad" then "D-pad down" else "F"
		if not run.sim.imprint then return key.." to stamp this direction. Turn to another figure.\n"..shoot.." to fire both shots." end
		if run.sim.ammo>0 then return shoot.." to fire both shots.\nBreak two figures to get a shot back." end
	end
	if run.level.volley then
		if run.level.scene=="eclipse" then
			local prism = if device=="touch" then "Prism" elseif device=="gamepad" then "X" else "E"
			local flow = if device=="touch" then "Flow" elseif device=="gamepad" then "A" else "Space"
			local s=run.sim
			if s.corona then
				if s.wave==1 and not s.arrivals then
					if s.weapon=="prism" then return prism.."  Pulse   /   Keep Corona in reserve.\nFinish the center figure." end
					return "Finish the center figure.\nSave Corona for the next three."
				end
				local place = if s.item and s.item.frame==2 then "Hold Aim from the doorway." else "Move up to the low desk."
				return place.."\n"..(if s.weapon=="prism" then "Fire when the sight reads 3 IN FAN." else prism.."  Prism   /   Line up three figures.")
			end
			if s.weapon=="prism" then
				return "Fire at the center without aiming in.\nHold "..flow.." to carry the fan through."
			end
			return prism.."  Prism   /   Fire at the center.\nBreak both sides to charge Corona."
		end
		if run.level.scene=="express" then
			local flow=if device=="touch" then "Flow" elseif device=="gamepad" then "A" else "Space"
			return "Hit gold. Hold "..flow.." to move the light.\nSweep two for Overprint".." and a bonus mark."
		end
		if run.level.cantor==1 and run.sim.kills==0 then
			return "Keep firing at the red figure.\nThree armor breaks give you endless Pulse."
		end
		if run.sim.weapon=="noon" then
			return "Noon precision hits release a sunburst.\nStop to freeze the wave. Move to let it spread."
		end
		if run.level.scene == "skyline" and run.sim.overprint and run.sim.weapon == "pulse" then
			if count >= 2 then
				local flow = if device == "touch" then "Flow" elseif device == "gamepad" then "A" else "Space"
				return "Tap fire once. Hold " .. flow .. " to let the shot travel.\nOverprint passes through figures and shells."
			end
			local side = if run.level.mirror then "left" else "right"
			return "Step " .. side .. " and aim at the nearest figure.\nLine up all three for Overprint."
		end
		local keys = if device == "gamepad" then "RT Fire   /   LB Aim   /   D-pad left Switch"
			elseif device == "touch" then "Hold Fire or Aim. Tap the other gun to switch."
			else "Hold click to fire   /   RMB Aim   /   Wheel Switch"
		if not run.shift then return run.level.prompt .. "\n" .. keys end
		if run.shift.number == 1 then
			local fold = if device == "touch" then "Mark" elseif device == "gamepad" then "D-pad down" else "F"
			return "Use "..fold.." to mark this spot.\nPress it again to return."
		end
	end
	if run.shift then
		if run.shift.number % 5 == 2 then
			return run.level.case.name.."   /   "..run.level.notice.."\n3 stamps unlock a rare perk choice."
		end
		return run.level.contract .. (if run.level.risk then "    /    DOUBLE POINTS" else "") .. "\n" .. run.level.prompt
	end
	local pad = device == "gamepad"
	if device == "touch" then
		return if run.index == 1 then "Drag left to move. Drag right to look.\nHold Duck while running to slide." else run.level.prompt
	end
	local verb = if run.sim.weapon == "fists" then "Strike" else "Shoot"
	local keys = if pad then "RT " .. verb .. "  X Grab  LT Throw  A Flow  R3 Duck  RB Jump"
		else "Click " .. verb .. "  E Grab  Q Throw  Space Flow  C Duck  Shift Jump"
	if run.index == 1 then
		return (if pad then "Sticks  Move / Look     Y  Retry     B  Rooms" else "WASD  Move    Mouse  Look    R  Retry    M  Rooms") .. "\n" .. keys
	end
	return run.level.prompt .. "\n" .. keys
end

local function focusRing(self,sim,size,ready,contact)
	local zoom=sim.zoom or 0
	self.orbit.Visible = not ready and not sim.marks and contact~="intercept"
	local bright = if sim.overprint and sim.weapon=="pulse" then mint elseif sim.weapon=="bank" then amber else stock
	local lock=if contact=="precision" then vermilion elseif contact=="shell" or contact=="intercept" then cyan elseif contact then vermilion else nil
	if lock then
		bright=lock
		self.reticle.BackgroundColor3=ink
		self.point.BackgroundColor3=lock
	elseif ready then
		self.reticle.BackgroundColor3=ink
		self.point.BackgroundColor3=if sim.overprint and sim.weapon=="pulse" then mint else Color3.fromRGB(255,218,96)
	else
		self.reticle.BackgroundColor3=stock
	end
	if not self.orbit.Visible then return end
	local radius=math.floor(math.clamp(size.Y*.029,12,30)*(1-.77*zoom)
		+ math.min(8,sim.recovery*39)+3*sim.speed/15+.5)
	if self.orbitSize==radius and self.orbitColor==bright then return end
	self.orbitSize,self.orbitColor=radius,bright
	local length=math.ceil(radius*.27)
	for i,pair in self.arcs do
		local pos=at(pair.x*radius,pair.y*radius)
		local gap = if i%6==1 or i%6==0 then 1 else .46
		pair.line.Position,pair.edge.Position=pos,pos
		pair.line.Size,pair.edge.Size=at(length,1),at(length,3)
		pair.line.BackgroundColor3=bright
		pair.line.BackgroundTransparency=gap
		pair.edge.BackgroundTransparency=.64+.36*gap
	end
end

-- The pass happens outside the sight. Send a fan of light in from that
-- edge, leaving the center free for the answer. Allocate only on a dodge.
local function closeCall(self, sim, camera, run, dt, events)
	local replay = run.mode == "replay"
	if run.mode ~= "play" and not replay or run.feature then
		self.passAge = nil
	else
		for _, event in events do
			if event.kind == "reset" then self.passAge = nil end
			if event.kind ~= "dodge" then continue end
			local offset = camera.CFrame:PointToObjectSpace(Vector3.new(event.x, event.y, event.z))
			self.passSide = if event.overhead then -math.pi / 2 elseif event.underfoot then math.pi / 2
				elseif offset.X < 0 then math.pi else 0
			self.passAge = 0
		end
	end
	if not self.passAge or self.passAge >= 0.62 then
		if self.pass then self.pass.Visible = false end
		return
	end
	if not self.pass then
		self.pass = box(self.gui, "CloseCall", ink, UDim2.fromScale(.5,.5), at(0,0), 1)
		self.rays = {}
		for i = 1, 15 do
			local color = if i % 3 == 2 then stock elseif i % 3 == 1 then amber else mint
			self.rays[i] = mark(self.pass, "Glint", color, 0, 0, 1, 1)
		end
		self.passTag = mark(self.pass, "Timing", ink, 0, 0, 122, 22)
		self.passText = label(self.passTag, "Dodge", 0, 0, 122, 22, 14, mono, amber)
		self.passText.TextXAlignment = Enum.TextXAlignment.Center
		self.passText.Text = "CLOSE CALL"
	end
	self.pass.Visible = true
	local size = camera.ViewportSize
	local radius = math.min(size.X, size.Y)
	local t = self.passAge / .62
	for i, ray in self.rays do
		local v = math.clamp((t - i%3*.046)*1.85, 0, 1)
		local a = self.passSide + (i-8) * (.115 - .038*v)
		local r = radius * (.20 + (1-v)^2 * .36 + (i%3)*.021)
		ray.Rotation = math.deg(a)
		ray.Position = at(r*math.cos(a), r*math.sin(a))
		ray.Size = at(math.max(1, radius * (.042 + i%4*.023) * (1-v)), 2 + i%2)
		ray.BackgroundTransparency = v*v
	end
	local fade = math.clamp(4*t-3,0,1)
	self.passTag.Position = at(0, -math.min(140, size.Y * .19) - t*12)
	self.passTag.BackgroundTransparency = .08 + .92*fade
	self.passText.TextTransparency = fade
	self.passAge += if replay then run.playbackDelta or 0 else dt
end

-- Keep the projected marks on the actual flight through shoulder motion.
-- A single parent translation covers the reticle, hit marker and hip arcs.
function Hud:align(camera,dir,sim,aim,counter,targetId)
	local v=camera.CFrame:VectorToObjectSpace(dir)
	local scale=camera.ViewportSize.Y/(2*math.tan(math.rad(camera.FieldOfView*.5)))
	local k=-scale/v.Z
	local x,y=math.round(k*v.X),math.round(-k*v.Y)
	if x~=self.aimX or y~=self.aimY then
		self.aimX,self.aimY=x,y
		self.sight.Position=UDim2.new(.5,x,.5,y)
	end
	self.alignedRays=self.optic:fan(sim,aim,camera,scale,x,y,counter,targetId)
end

function Hud:update(sim, camera, device, run, hit, flash, target, counter, strike, coolHit, shots, count, line, dt, events, contact, inspecting)
	local size = camera.ViewportSize
	local active, touch = run.mode == "play", device == "touch"
	local result = run.mode == "results" or run.mode == "dead"
	self.page.Visible = run.mode == "title" or result
	Loss.update(self, size, device, run, sim, camera, shots)
	if self.page.Visible and run.mode ~= "dead" then showMenu(self, size, run, device) end
	self.flash.BackgroundTransparency = 1 - flash
	self.film.Visible = run.mode == "replay"
	if self.film.Visible then showFilm(self, size, device, run, events) else self.filmSince=nil end
	local wind=sim.winding or 0
	if self.surround then
		local visible=(active or self.film.Visible and not run.feature) and wind==0 and not sim.aimYaw
		local frame=if sim.weapon=="noon" then 5 elseif sim.item then sim.item.frame else 0
		self.surround(if visible then run.combat.focus(sim) else 0,frame)
	end
	local quiet = active and self.minimal and not run.fullHud and not (run.vault and run.vault.open)
	local corner = quiet and not touch and not sim.marks and wind==0
	if self.minimal then
		self.minimal.base.Visible=corner==true
		self.inspect.Visible=touch and active and not sim.marks and wind==0
		if active then self.minimal:step(sim,dt or 0,events or {},inspecting) end
	end
	self.sight.Visible = active and wind==0 and not inspecting and not sim.gateShot
	self.strip.Visible = active and not run.waiting and (not corner or run.shift~=nil)
	self.ammo.Visible = active and not corner and sim.weapon ~= "fists"
	self.danger.Visible, self.lesson.Visible, self.inbound.Visible = false, false, false
	if self.count then
		arrange(self,not touch and size.X>=1080 and size.Y>=560)
		self.collection.wide=self.wide
	end
	if self.score then showNight(self, size, run, device) end
	closeCall(self, sim, camera, run, dt or 0, events or {})
	self.collection:update(sim,camera,device,run,dt or 0,events or {},corner)
	if self.collection.header then
		self.strip.Visible=false
		if self.score and size.X<560 then self.score.Visible=false end
	end
	if self.stamp then
		local label=if touch then "" elseif device=="gamepad" then "↓   " else "F   "
		self.stamp.Visible=active and sim.phase=="play" and not (run.vault and run.vault.open)
		self.stamp.Position=UDim2.new(0,12,1,if touch then -166 else -65)
		self.stamp.Text=label..(if not sim.imprint then "STAMP" elseif sim.copyPairs>0 then "RESTAMP  /  "..sim.copyPairs else "RESTAMP")
	end
	if not active then return end
	local narrow = size.X < 750
	self.strip.Position = if touch and size.Y<366 then UDim2.new(.5,-150,0,18)
		else UDim2.new(0.5, -114, 0, if narrow and touch and size.X < 480 then 104 elseif narrow and not corner then 58 else 20)
	self.caption.Text = if sim.arrivals then string.format("NEXT    /    WAVE %02d", sim.wave + 1)
		else string.format("%s    /    %d OF %d", string.upper(self.level.title), sim.wave, #self.level.waves)
	if run.shift and self.card then
		local large=size.X>=900 and size.Y>=540
		if not active or self.passLevel~=run.level or run.age<(self.issuedAge or 0) then
			self.passUntil=nil
			self.passLevel=run.level
		end
		self.issuedAge=run.age
		for _,event in events or {} do
			if event.kind=="timecard" and active then
				self.passUntil=run.age+1.45
				local pass=Card.file(event.id).pass
				self.passName=string.upper(pass.title.."   /   "..pass.grant)
			end
		end
		local used=self.passUntil and run.age<self.passUntil and sim.phase~="exit"
		self.card.Visible=large
		self.card.BackgroundColor3=if used then brass else office
		self.card.TextColor3=if used then ink else stock
		self.card.Text=if used then self.passName elseif sim.phase=="exit" then run.level.notice
			elseif run.level.overtime then string.format("OVERTIME   /   FLOOR %d OF 5",run.level.floor)
			else string.format("%s   /   FLOOR %d OF 5",run.level.case.name,run.level.floor)
		if large then self.strip.Position=UDim2.new(.5,-114,0,24) end
		local punchCount=run.shift.chapterSeals+(if sim.sealed and not run.shift.done then 1 else 0)
		local job=run.level.job
		local exit=sim.phase=="exit"
		local punches=not sim.arrivals and not exit and not (used and not large)
		self.caption.Size=at(if punches then 165 else 228,29)
		self.caption.TextSize=if punches then 13 else 14
		self.caption.TextColor3=if punches and sim.sealed then mint else stock
		for i,p in self.punches do
			p.Visible=punches
			local stamped=Card.has(run.level.punches,i) or (i==run.level.floor and sim.sealed)
			p.BackgroundColor3=if stamped then brass elseif i==run.level.floor then stock
				elseif i<run.level.floor then mint else jade
		end
		if exit then
			self.caption.Text = if sim.gateShot and sim.gateShot.power then "+1 POWER NEXT FLOOR"
				elseif not large then run.level.notice
				elseif punchCount>=3 then "RARE PERK UNLOCKED" else string.format("STAMPS   %d / 3",punchCount)
		elseif used and not large then
			self.caption.Text,self.caption.TextColor3=self.passName,brass
		elseif punches then
			self.caption.Text=if sim.sealed then "STAMPED   +1 FOLD"
				else string.format("%s   %d/%d",job.label,Card.count(job,sim),job.target)
		end
	end
	local teaching=run.guided and (sim.shotsFired==0 or not corner) and not inspecting and sim.phase=="play"
		and not run.waiting and wind==0 and not sim.marks
	local dock=if teaching then self.lesson elseif corner then self.minimal.base else self.collection.header or self.strip
	self.timepiece:show(dock,corner==true and not teaching,self.level,sim,dt or 0,run.waiting)
	self.clock.Size = UDim2.new(if sim.marks or wind>0 then 0 else sim.clock, 0, 0, 2)
	self.ammo.Position = if self.wide then UDim2.new(0,278,1,-35) else UDim2.new(1, if touch then -82 else -21, 1, if touch then -177 else -21)
	self.weapon.Text = string.upper(sim.weapon)
	if self.count then
		local noon = sim.weapon == "noon"
		local chorus = sim.chord==3 and sim.weapon=="pulse"
		local zenith = noon and sim.zenith~=nil
		local ammo = if zenith then math.min(sim.zenith,2*Zenith.pairs(wind))
			elseif noon then sim.solar elseif chorus then sim.capacity else sim.ammo
		local capacity = if zenith then 6 elseif noon then 3 else sim.capacity
		local radiant = zenith and ammo%2==1
		if zenith then self.weapon.Text="ZENITH" end
		local charged = sim.overprint and sim.weapon == "pulse"
		local fan = sim.weapon=="prism" and sim.corona
		local showFan = sim.corona and (fan or not sim.overprint or (noon and sim.stowed~="pulse"))
		local color = if fan then orchid elseif radiant then cyan elseif noon or chorus or (sim.counterReady and charged) then amber elseif charged then mint elseif sim.weapon == "bank" then amber elseif sim.weapon == "prism" then stock else cyan
		self.prime.Visible = (showFan or (sim.overprint and not (noon and sim.stowed~="pulse"))) == true
		self.prime.BackgroundColor3 = if showFan then orchid elseif sim.counterReady then amber elseif charged then mint else stock
		local key = if noon then (if touch then "SWAP" elseif device=="gamepad" then "RIGHT" else "V")
			elseif sim.weapon == "prism" then (if touch then "PRISM" elseif device == "gamepad" then "X" else "E")
			else (if touch then "BANK" elseif device == "gamepad" then "LT" else "Q")
		local effect = if sim.counterReady then "COUNTER" else "OVERPRINT"
		local prismKey = if touch then "PRISM" elseif device=="gamepad" then "X" else "E"
		self.ready.Text = if fan then "CORONA   READY" elseif showFan then prismKey .. "   /   CORONA"
			elseif charged then effect .. "   READY" else key .. "   /   " .. effect
		if self.fanTimer then self.fanTimer=math.max(0,self.fanTimer-dt) end
		if self.breachTimer then self.breachTimer=math.max(0,self.breachTimer-dt) end
		if self.duetTimer then self.duetTimer=math.max(0,self.duetTimer-dt) end
		if self.beat then
			self.beatTime-=dt
			if self.beatTime<=0 then self.beat=nil end
		end
		for _,e in events or {} do
			if e.kind=="reset" then self.fanTimer,self.breachTimer,self.duetTimer=nil,nil,nil end
			if e.kind=="duet" then self.duetTimer=.695 end
			if e.breach then self.breachTimer=.59 end
			if e.kind=="fire" and e.beat then self.beat,self.beatTime=e.beat,1/15 end
			if e.kind=="reset" or e.kind=="swap" or e.kind=="pattern" then self.beat=nil end
			if e.kind=="fan" then
				self.fanTimer,self.rays=.65,#e.points
			end
			if e.kind=="triad" then self.fanTimer,self.rays=.75,nil end
		end
		local praise = (self.fanTimer or 0)>0 and count<2
		local spread = (self.alignedRays or 0)>=2 and not praise
		local duet = (self.duetTimer or 0)>0 and not (spread or count>=2)
		local breach = (self.breachTimer or 0)>0 and not (praise or spread or count>=2 or line>=2)
		local beacon=duet or breach or praise or spread or count>=2 or line>=2
		local scored=duet or praise or (not spread and count<2 and (breach or line>=2))
		self.beacon.Visible=beacon and not (corner and scored)
		if duet then
			self.aligned.Text=string.format("DUET ×%d",sim.duets)
			self.aligned.TextColor3,self.beacon.BackgroundColor3=ink,mint
		elseif breach then
			self.aligned.Text=string.format("BREACH ×%d",sim.breaches)
			self.aligned.TextColor3,self.beacon.BackgroundColor3=stock,ink
		elseif beacon then
			self.aligned.Text = if praise then (if self.rays then string.format("%d RAYS",self.rays) else "TRIAD")
				elseif spread then string.format("%d IN FAN",self.alignedRays)
				elseif count >= 2 then string.format("%d IN LINE", count) else string.format("%d HITS", line)
			self.beacon.BackgroundColor3 = if praise then (if self.rays then orchid else cyan) elseif spread or count >= 2 then ink else mint
			self.aligned.TextColor3 = if spread then orchid elseif count >= 2 then mint else ink
		end
		local p = sim.precision
		local streak = if p.flash > 0 then 4 else p.streak % 4
		for i, bar in self.streak do
			bar.BackgroundColor3 = if i <= streak then amber else Color3.fromRGB(73, 82, 88)
		end
		if self.wide then
			self.tile.BackgroundColor3=if p.flash>0 then amber else color
			for name,icon in self.patterns do icon.Visible=name==sim.weapon end
			self.remaining.Text=if chorus then "∞" else string.format("%02d",ammo)
			self.remaining.TextColor3=if zenith then color elseif chorus or ammo<=2 then amber else stock
			self.limit.Text=if chorus then "" else string.format("/%02d",capacity)
			self.trait.Text=if zenith and not radiant then "PAIRED" elseif noon then "SUNBURST" elseif chorus then "CHORUS" elseif p.flash>0 then "REFILL" elseif sim.item then
				(if sim.weapon=="pulse" then sim.item.trait else sim.item.name) else "ORIGIN"
			self.trait.TextColor3=if p.flash>0 then amber else color
		end
		self.count.Text = if chorus then "MAX" elseif not noon and p.flash > 0 then "REFILL" else string.format("%02d/%02d", ammo, capacity)
		self.charge.BackgroundColor3 = color
		self.count.TextColor3 = if not zenith and ammo<=2 then amber else color
		self.charge.Size = UDim2.new(if wind>0 then 1-wind elseif not noon and not chorus and sim.refill > 0 then 1 - sim.refill / sim.refillLength else 0, 0, 0, 3)
		if self.capacity ~= capacity then
			self.capacity = capacity
			local split = capacity>17
			local columns = if split then math.ceil(capacity/2) else capacity
			local span = 144/columns
			for i,pip in self.pips do
				pip.Visible = i<=capacity
				local y=if not split then 36 elseif i<=columns then 40 else 32
				pip.Position = at(11+((i-1)%columns+.5)*span,y+(if self.wide then 10 else 0))
				pip.Size = at(span-3,if split then 6 else 12)
			end
		end
		if sim.item and sim.weapon == "pulse" then
			self.weapon.Text = sim.item.name
		end
		if self.litCells~=ammo or self.litColor~=color or self.paired~=zenith then
			self.litCells,self.litColor,self.paired=ammo,color,zenith
			for i,pip in self.pips do
				pip.BackgroundColor3 = if i>ammo then Color3.fromRGB(71,78,84)
					elseif zenith then (if i%2==1 then cyan else amber) else color
			end
		end
		if corner then
			self.minimal:show(self,sim,device,size,dt,ammo,capacity,chorus,streak,scored)
		end
	else
		for i, pip in self.pips do
			pip.Visible = sim.weapon ~= "prism" or i <= 2
			pip.BackgroundColor3 = if i > sim.ammo then Color3.fromRGB(82, 84, 90) elseif sim.weapon == "prism" then cyan else stock
		end
	end
	self.hit.Visible = hit > 0
	if self.hit.Visible then
		for _,e in events or {} do
			if (e.kind=="armor" or e.kind=="kill") and not e.hostile and not e.crossfire then
				self.precise = e.critical == true
			elseif e.kind=="reset" or e.kind=="clash" or e.kind=="shell" then
				self.precise = false
			end
		end
		local amplitude = math.min(1, hit / .14)
		local radius = (if self.precise then 21 else 17) - 9 * amplitude * amplitude
		local color = if self.precise then amber elseif coolHit then cyan else vermilion
		for i, petal in self.contacts do
			local theta = math.rad(45 + (i - 1) * 90)
			local length = if self.precise then 13 else 9
			local atPoint = at(math.cos(theta) * radius, math.sin(theta) * radius)
			local rim = self.contours[i]
			rim.Position,petal.Position = atPoint,atPoint
			rim.Size,petal.Size=at(length+2,5),at(length,3)
			rim.BackgroundTransparency=1-math.min(.81,amplitude*1.65)
			petal.BackgroundTransparency=1-math.min(1,amplitude*2)
			petal.BackgroundColor3=color
		end
	end
	local sx, sy, radius, opening = approach(self, sim, camera, counter, shots)
	self.point.BackgroundColor3 = if sim.marks then amber elseif counter then cyan elseif strike then vermilion else ink
	if self.orbit then
		local raised=(sim.zoom or 0)>.74 and not sim.marks
		if counter or sim.marks or (sim.draw or 0)>0 or (sim.reload or 0)>0 then contact=nil end
		focusRing(self,sim,size,raised,contact)
		local span=if sx then math.max(0,radius-12-math.sqrt(sx*sx+sy*sy)) else 0
		self.optic:show(sim,size,raised,counter~=nil,hit,contact,self.beat,span)
	end
	for i, tick in self.ticks do
		local a = (i - 1) * math.pi / 2
		local distance = 8 + math.min(14, sim.recovery * 40)
		tick.Visible = (not self.orbit and sim.recovery > 0.005) or counter ~= nil
			or (count > 0 and contact~="intercept" and not (self.optic and self.optic.group.Visible))
		tick.BackgroundColor3 = if counter then cyan elseif count > 1 then Color3.fromRGB(0, 91, 86) else ink
		tick.Position = at(math.cos(a) * distance, math.sin(a) * distance)
	end
	local aimDirection = if run.waiting then nil else incoming(sim, camera, camera.CFrame.Position)
	if sim.phase == "exit" and not aimDirection and not self.gate and not sim.gateShot then
		local exit = self.level.exit
		if self.level.gates then
			local first,second=self.level.gates[1],self.level.gates[2]
			exit=self.level.gates[if sim.x<0 then 1 else 2]
			if Gate.safe(sim) then
				-- A single arrow can otherwise keep pointing straight
				-- into a wall, even with a clear view of the other route.
				local function clear(door)
					return sim:clearView(camera.CFrame.Position,Vector3.new(door.x,Gate.height,door.z))
				end
				local other=if exit==first then second else first
				if not clear(exit) and clear(other) then exit=other end
			end
		end
		local delta = camera.CFrame:PointToObjectSpace(Vector3.new(exit.x, 3.35, exit.z))
		local axis = Vector2.new(delta.X, math.max(0, delta.Z))
		if axis.Magnitude > 0.1 and (delta.Z >= 0 or math.abs(delta.X) > -delta.Z * 0.58) then aimDirection = axis.Unit end
	end
	if aimDirection then
		self.danger.Visible = true
		local alertRadius = math.clamp(math.min(size.X, size.Y) * 0.20, 51, 118)
		self.danger.Position = UDim2.new(0.5, aimDirection.X * alertRadius, 0.5, aimDirection.Y * alertRadius)
		self.danger.Rotation = math.deg(math.atan2(aimDirection.X, -aimDirection.Y))
	end
	for _,e in events or {} do
		if e.kind=="emptySun" then self.emptySun=1.6 end
		if e.kind=="solar" or e.kind=="reset" then self.emptySun=nil end
	end
	if self.emptySun then self.emptySun=math.max(0,self.emptySun-dt) end
	local power=self.gateCenter and self.level.gatePower
	local hint = if self.gate then (if power then "FIRE   /   +1 POWER" elseif run.shift then "FIRE TO ENTER" else "FIRE TO EXIT")
		elseif opening and sim.clock == 0 and not sim.airborne then "DODGE FOR COUNTER"
		elseif contact=="intercept" and sim.clock==0 and not run.waiting then "FIRE TO INTERCEPT"
		elseif self.emptySun and self.emptySun>0 and not sim.zenith and sim.solar==0 then "PRECISION FOR NOON"
		else hintText(sim, device, target, counter, strike, not quiet or self.minimal.rest>=.72, quiet)
	-- At small landscape sizes the door cards and the touch buttons
	-- already fill the space below the sight. Use the existing header.
	local inHeader=run.shift and sim.phase=="exit" and self.strip.Visible and size.Y<500
		and hint~="" and not sim.marks and not sim.gateShot
	if inHeader then self.caption.Text=hint end
	self.hint.Visible = hint ~= "" and not sim.marks and not inHeader
	local lift = if counter then 0.145 else 0.235
	local above = -math.max(53, math.floor(size.Y * lift))
	local hintY = if counter or (size.Y < 410 and size.X < 750) then 58 else above
	if sx and math.abs(sx) <= 89 + radius and sy > hintY - radius and sy < hintY + 26 + radius then
		hintY = if hintY == above then 58 else above
	end
	self.hint.Position = at(-89, hintY)
	self.hintText.Text = hint
	self.hintText.TextColor3=if power then mint elseif self.gate==2 then amber elseif self.gate then cyan else stock
	if run.guided and not (run.vault and run.vault.open) and not inspecting and not run.waiting and sim.phase=="play" and wind==0 and not sim.marks then
		self.strip.Visible,self.score.Visible,self.fold.Visible=false,false,sim.shotsFired>0
		self.hint.Visible,self.beacon.Visible,self.prime.Visible=false,false,false
		self.collection.offer.Visible=false
		self.collection.open.Visible=false
		self.inspect.Visible=false
		if sim.shotsFired==0 then self.ammo.Visible,self.minimal.base.Visible=false,false end
		local narrowPhone=touch and size.Y<480
		local w=math.min(size.X-24,398)
		local h=if narrowPhone then 43 else 54
		self.lesson.Position=UDim2.new(.5,0,0,(if touch then 52 else 24)+h)
		self.lesson.Size=at(w,h)
		self.lesson.Visible=true
		self.lesson.BackgroundTransparency=.06
		self.help.Position=at(8,0)
		self.help.Size=at(w-16,h)
		self.help.TextSize=if w<340 or narrowPhone then 12 else 14
		self.help.TextTransparency=0
		self.help.Text=firstShift(sim,device)
		return
	end
	local stacked = touch and size.X < 605 and size.Y >= 550
	local offset = if touch and not stacked then -45 else 0
	local width = math.min(500, size.X - (if touch and not stacked then 350 else 32))
	if corner then width=math.min(width,size.X-(if self.wide then 506 else 460)) end
	if run.shift and not touch and size.X >= 720 then width = math.min(width, size.X - 448) end
	local openingLesson = not run.shift and sim.kills==0 and run.age<8 and sim.worldTime<1.4
	if quiet then openingLesson=openingLesson and self.minimal.rest>=.95 and sim.shotsFired==0 end
	-- Leave the floor clear during play. Let the assignment reappear
	-- when someone has stopped to think, even after the first wave.
	local assignment=run.shift and not sim.sealed and not sim.arrivals and not opening
		and self.minimal.rest>=1.2 and (sim.shotsFired==0 or self.minimal.rest>=3.5)
		and not next(sim.shots) and (sim.shotsFired==0 or not self.prime.Visible)
	local grant=assignment and run.level.pass and run.level.pass.loan and sim.passLeft>0
		and sim.shotsFired==0 and self.minimal.rest<(if stacked then 7.5 else 4.75)
	local fanLesson = run.level.scene=="eclipse" and sim.corona and sim.wave<=2 and sim.worldTime<2.8 and run.age<14
	-- Let the first move reveal the arms. When the player stops to
	-- plan, the short room lesson can return until its usual deadline.
	local motion=sim.handling
	local fade=if motion then math.clamp(math.max(motion.gait,motion.slide,motion.cruise,motion.lift)*2-.12,0,1) else 0
	local reward=run.vault and run.vault.age and run.vault.age<3.85
	if not inspecting and not run.rescued and (assignment or openingLesson or fanLesson) and fade<1 and not sim.marks and wind==0 and not sim.aiming and (sim.zoom or 0)<.16
		and (not reward or assignment and not stacked) and width>=(if touch then 210 else 260) and sim.phase=="play" then
		self.lesson.Visible = true
		self.lesson.BackgroundTransparency=.1+.9*fade
		self.help.TextTransparency=fade
		local y = if stacked then (if size.Y<810 then 242-size.Y else -319)
			elseif run.shift and not touch and size.X < 720 then -126 else -26
		self.lesson.Position = UDim2.new(0.5, offset, 1, y)
		self.lesson.Size = at(width, 62)
		self.help.Size = at(width - 16, 62)
		self.help.TextSize = if width < 270 then 11 elseif width < 440 then 12 else 15
		if grant then
			local file=run.level.case
			self.help.Text=file.name.."   /   CARD ON LOAN\n"..file.pass.action.."  →  "..file.pass.grant
		elseif assignment then
			self.help.Text=Guide.assignment(run,device)
		else
			self.help.Text = tutorial(run, device, count)
		end
	end
end

function Hud:meter(meter,detailed,clean)
	if not meter.visible or clean then
		if self.counter then self.counter.Visible=false end
		return
	end
	if not self.counter then
		local p=label(self.gui,"Performance",0,0,370,26,14,mono,mint)
		p.TextXAlignment,p.AnchorPoint=Enum.TextXAlignment.Center,Vector2.new(.5,0)
		p.Position,p.ZIndex=UDim2.new(.5,0,0,2),12
		p.BackgroundColor3,p.BackgroundTransparency=ink,.08
		self.counter=p
	end
	self.counter.Visible=true
	self.counter.TextScaled=true
	self.counter.Text=(if detailed then "MESH   " else "PARTS   ")..(meter.summary or "MEASURING FRAME TIMES")
end

function Hud:destroy()
	self.gui:Destroy()
end

return Hud
