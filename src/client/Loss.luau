-- Leave the room in view after an impact. The loss card borrows the
-- menu controls so mouse, touch and gamepad keep the same bindings.
local Loss = {}
local at, rgb = UDim2.fromOffset, Color3.fromRGB
local ink, paper = rgb(19,22,27), rgb(246,245,239)
local gray, red, ice = rgb(199,205,212), rgb(237,53,42), rgb(142,230,255)
local bold, mono = Enum.Font.GothamBold, Enum.Font.Code
local function ease(x)
	local t = math.clamp(x,0,1)
	return t*t*(3-2*t)
end

function Loss.new(hud, enqueue, box, label, mark, action)
	local card = box(hud.page, "Take", ink, at(0,0), at(410,240), .025)
	local scale = Instance.new("UIScale")
	scale.Parent = card
	card.Visible = false
	box(card,"Spine",red,at(0,0),at(410,4))
	local edition = label(card,"Take number",17,14,379,23,15,mono,gray)
	for i=1,3 do mark(card,"Leaf",red,14+i*10,61,6,32,23) end
	label(card,"Result",64,36,330,48,38,Enum.Font.GothamBlack,paper).Text = "TAKE LOST"
	local detail = label(card,"Contact",17,83,380,25,16,mono,paper)
	local cost = label(card,"Cost",17,108,379,21,14,mono,gray)
	local returnTo = action(card, enqueue, "retake", 207,138,187,54,ice,15)
	returnTo.TextColor3 = ink
	local bar = box(hud.gui,"Retake clock",ink,at(0,0),at(218,31),.03)
	bar.AnchorPoint = Vector2.new(.5,0)
	bar.Visible = false
	local ticks = {}
	for i=1,17 do
		ticks[i] = mark(bar,"Division",gray,0,0,2,6)
	end
	local pointer = box(hud.gui,"Last threat",ink,at(0,0),at(28,16),1)
	pointer.AnchorPoint = Vector2.new(.5,.5)
	for _,side in {-1,1} do
		mark(pointer,"Edge",ink,14+side*5,8,16,7,-side*36)
		mark(pointer,"Needle",ice,14+side*5,8,13,3,-side*36)
	end
	local reading = label(bar,"Room time",0,0,218,29,15,bold,paper)
	reading.TextXAlignment = Enum.TextXAlignment.Center
	return {card=card, scale=scale, edition=edition, detail=detail, cost=cost, button=returnTo,
		bar=bar, ticks=ticks, reading=reading, pointer=pointer}
end

local function show(hud, loss, visible)
	if visible == loss.card.Visible then return end
	loss.card.Visible = visible
	hud.typeArea.Visible, hud.panel.Visible, hud.edge.Visible = not visible, not visible, not visible
	for _,button in {hud.enter,hud.watch,hud.back} do
		button.Parent = if visible then loss.card else hud.typeArea
		button.Visible = true
	end
	if visible then
		hud.enter.TextSize = 16
		hud.enter.Position = at(16,138)
		hud.back.Position, hud.watch.Position = at(16,196), at(207,196)
		hud.back.Size, hud.watch.Size = at(187,39), at(187,39)
		hud.back.TextSize, hud.watch.TextSize = 14,14
	else
		hud.enter.TextSize = 21
		hud.enter.Position, hud.enter.Size = at(0,401), at(404,65)
	end
end

local function describe(run)
	local x = math.sin(run.impactAngle)
	local where = if math.abs(x) > .58 then (if x > 0 then "RIGHT" else "LEFT")
		elseif math.cos(run.impactAngle) < 0 then "BEHIND" else "AHEAD"
	local how = if run.sim.loss == "strike" then "CLOSE CONTACT" else "SHOT"
	return string.format("%s   /   %s    •    WAVE %d OF %d",how,where,run.sim.wave,#run.level.waves)
end

local function placement(hud, loss, run, size, device)
	local touch, pad = device=="touch", device=="gamepad"
	local portrait = size.X < .98*size.Y
	local margin = math.clamp(.047*math.min(size.X,size.Y),12,54)
	local fit = math.max(.4, math.min((size.X-2*margin)/410,(size.Y-margin-63)/240,1.22))
	local drop = (1-ease((run.age-.03)/.148))*(margin+fit*244)
	loss.scale.Scale = fit
	loss.card.AnchorPoint = Vector2.new(if portrait then .5 else 0,1)
	loss.card.Position = if portrait then UDim2.new(.5,0,1,drop-margin) else UDim2.new(0,margin,1,drop-margin)
	loss.detail.Text = describe(run)
	local name = string.upper(run.level.title)
	if run.shift then
		loss.edition.Text = string.format("NIGHT %02d   /   %s   /   %d KEPT",run.shift.number,name,run.shift.score)
		loss.cost.Text = "CODE  "..(run.shift.code or "–")..(if run.retake then "     RETAKE COSTS 1 FOLD" else "")
	else
		loss.edition.Text = string.format("%s   /   TAKE %02d   /   %d SHATTERED",name,run.attempts,run.sim.kills)
		loss.cost.Text = if run.retake then "Rewind once. Move or fire to resume."
			elseif run.rescued then "Retake spent. Try a new route." else "Watch the last hit or try again."
	end
	loss.edition.TextSize = math.clamp(math.floor(586/#loss.edition.Text),12,15)
	hud.back.Text = (if touch then "" elseif pad then "B   " else "M   ").."ROOMS"
	hud.watch.Text = (if touch then "" elseif pad then "LB   " else "V   ").."LAST HIT"
	hud.enter.Text = (if touch then "" elseif pad then "Y   " else "R   ").."TRY AGAIN"
	hud.enter.Size = at(if run.retake then 187 else 378,54)
	loss.button.Visible = run.retake ~= nil
	if run.retake then
		local key = if touch then "" elseif pad then "↓  " else "F   "
		loss.button.Text = key..string.format("RETAKE  −%.2fs",run.retake.lead)
	end
end

-- Point to the shot that actually ended the take, even if another
-- one is closer. Before release, follow the figure that sent it.
local function locate(loss, wait, camera, sim, shots, age)
	local ray = shots[wait.id]
	local target = sim.enemies[wait.owner or wait.id]
	local point = if ray then ray.tip.Position elseif target then Vector3.new(target.x,3.69,target.z) else nil
	if not point then return end
	local size = camera.ViewportSize
	local p = camera.CFrame:PointToObjectSpace(point)
	local pixels = size.Y / (2*math.tan(math.rad(camera.FieldOfView*.5)))
	local scale = pixels / math.max(.01,-p.Z)
	local x,y = p.X * scale,-p.Y * scale
	local pulse = 2*math.cos(age*6)
	local angle = 0
	local clock = loss.bar.Position
	local function clearOfClock(dx,dy)
		local top = size.Y*.5+dy
		return top>=18 and (math.abs(dx-clock.X.Offset)>128 or top<clock.Y.Offset-18 or top>clock.Y.Offset+50)
	end
	if p.Z<-.1 and math.abs(x)<size.X*.41 and math.abs(y)<size.Y*.32 then
		-- Stay clear of the incoming brackets and the raised sight.
		local gap = math.clamp(scale*(if ray then .22 else .63)+27,32,73)+pulse
		if clearOfClock(x,y-gap) then
			y -= gap
		else
			-- Read the cue from below when the top edge or clock would hide it.
			y += gap
			angle = 180
		end
	else
		local axis = Vector2.new(p.X,-p.Y)
		if p.Z>=0 then
			local side = if p.X<0 then -1 else 1
			axis = Vector2.new(side*math.max(math.abs(p.X),p.Z),-p.Y*.5)
		end
		if axis.Magnitude<.001 then return end
		local a = axis.Unit
		local radius = math.min(size.X*.34, size.Y*.29, 210)+pulse
		-- Keep the bearing when the offscreen arrow crosses the clock.
		if a.Y<0 and not clearOfClock(a.X*radius,a.Y*radius) then
			radius = math.max(0,(size.Y*.5-clock.Y.Offset-51)/-a.Y)
		end
		x,y = a.X*radius,a.Y*radius
		angle = math.deg(math.atan2(-a.X,a.Y))
	end
	local pointer = loss.pointer
	pointer.Visible = true
	pointer.Position = UDim2.new(.5,x,.5,y)
	pointer.Rotation = angle
end

function Loss.update(hud, size, device, run, sim, camera, shots)
	local loss = hud.loss
	local dead, reverse = run.mode=="dead", run.mode=="rewind"
	show(hud, loss, dead)
	if dead then placement(hud,loss,run,size,device) end
	local hold = run.mode=="play" and run.waiting ~= nil
	loss.pointer.Visible = false
	loss.bar.Visible = reverse or hold
	if not loss.bar.Visible then return end
	local progress = if reverse then run.retake.progress else 1
	-- Use the room header's space on touch. The right edge belongs
	-- to the spare gun and the left edge to the Night Shift score.
	local compact = device=="touch" and size.Y<366
	local narrow = device=="touch" and size.X<480
	loss.bar.Position = UDim2.new(.5,if compact then -36 else 0,0,
		if compact then 18 elseif hold and narrow then 104 else 26)
	if hold then locate(loss,run.waiting,camera,sim,shots,run.age) end
	loss.reading.Text = if reverse then string.format("RETAKE      −%.2f s",run.sim.worldTime-sim.worldTime)
		else "TIME HELD   /   MOVE OR FIRE"
	loss.reading.TextSize = if hold then 13 else 15
	for i, tick in loss.ticks do
		local u = (i-1)/16
		local crest = math.max(0,1-math.abs(1-u-progress)*6)
		local h = if hold then 2 else (if i%4==1 then 7 else 3)+10*crest
		tick.Size = at(if hold then 12 else 3,h)
		tick.Position = at(7+204*u,30+h/2)
		tick.BackgroundColor3 = if 1-u<=progress then ice else red
	end
end

return Loss
