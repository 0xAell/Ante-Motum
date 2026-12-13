-- Keep the glass and the sight clear. The corner meter reads the very
-- same ammo, bonuses and planning cues as the full and touch displays.
local Minimal = {}
Minimal.__index = Minimal

local ink = Color3.fromRGB(17,19,22)
local paper = Color3.fromRGB(249,249,246)
local ash = Color3.fromRGB(182,186,186)
local red = Color3.fromRGB(218,36,29)
local mono, bold = Enum.Font.Code, Enum.Font.GothamBold
local at = UDim2.fromOffset

function Minimal.new(gui,box,label,mark)
	local self = setmetatable({rest=0, lift=0, cells={}, chain={}}, Minimal)
	local base = box(gui,"Minimal",paper,at(0,0),at(207,63),.07)
	base.AnchorPoint = Vector2.new(0,1)
	self.base = base
	self.digits = label(base,"Rounds",7,0,47,42,30,Enum.Font.GothamBlack,ink)
	self.digits.TextXAlignment = Enum.TextXAlignment.Center
	self.name = label(base,"Frame name",62,3,82,21,13,bold,ink)
	for i=1,4 do
		self.chain[i] = mark(base,"Chain tick",ash,5,9+7*(4-i),2,5)
	end
	for i=1,12 do
		self.cells[i] = box(base,"Round",ink,at(0,0),at(1,6))
	end
	self.refill = box(base,"Replenishing",red,at(62,26),at(0,6))
	self.reserve = box(base,"Reserve",ink,at(149,0),at(58,42))
	self.special = label(self.reserve,"Reserve key",0,0,58,20,13,mono,paper)
	self.power = label(self.reserve,"Power key",0,20,58,22,13,mono,paper)
	self.power.BackgroundColor3 = red
	self.special.TextXAlignment = Enum.TextXAlignment.Center
	self.power.TextXAlignment = Enum.TextXAlignment.Center
	box(base,"Rule",ink,at(0,42),UDim2.new(1,0,0,2))
	self.tempo = box(base,"Pace",red,at(0,42),at(0,2))
	local cue = box(base,"Cue",ink,at(0,-24),at(207,22),.05)
	self.cue = cue
	self.note = label(cue,"Callout",8,0,192,22,14,mono,paper)
	self.fuse = box(cue,"Window",red,at(0,20),at(0,2))
	return self
end

-- Screen time, independent of the frozen world. Never prompt for a
-- stalled shot until it has actually been sitting still for a moment.
function Minimal:step(sim,dt,events,inspecting)
	if inspecting or sim.clock>0 or sim.marks then self.rest=0 else self.rest+=dt end
	for _,e in events do
		if e.kind=="reset" or e.kind=="fire" or e.kind=="swap" then self.rest=0 end
		if e.kind=="reset" then self.wave,self.lift=nil,0 end
	end
	if self.wave~=sim.wave then
		self.wave,self.arrival=sim.wave,1.45
	else
		self.arrival=math.max(0,self.arrival-dt)
	end
end

local function ammunition(self,ammo,capacity,progress)
	-- Group longer magazines into twelve ticks. The digits stay exact.
	local n=math.min(12,capacity)
	local changed=self.capacity~=capacity
	if changed then
		self.capacity=capacity
		local span=78/n
		for i,p in self.cells do
			p.Visible=i<=n
			if i<=n then
				p.Position=at(62+math.round((i-1)*span),26)
				p.Size=at(math.round(i*span)-math.round((i-1)*span)-2,6)
			end
		end
	end
	if self.last~=ammo or changed then
		self.last=ammo
		for i,p in self.cells do
			p.BackgroundColor3=if i<=math.ceil(n*ammo/capacity) then ink else ash
		end
	end
	self.refill.Visible=progress>0
	if progress>0 then self.refill.Size=at(math.round(76*progress),6) end
end

function Minimal:show(hud,sim,device,size,dt,ammo,capacity,chorus,streak,scored)
	local pad = device=="gamepad"
	local focused = (sim.zoom or 0)>.55
	local margin = if hud.wide then 34 else 14
	local exiting = sim.phase=="exit"
	local narrow = exiting or focused or size.X<600
	-- Keep the count available for a last interception. On narrow
	-- Night Shift exits the two gate offers occupy the bottom row.
	local aboveGates=exiting and hud.level.gates and size.X<780
	if aboveGates then
		local card=hud.routes[2].frame
		local lift=math.max(126,card.Size.Y.Offset-card.Position.Y.Offset+8)
		self.base.Position=UDim2.new(1,-163,1,-lift)
	else
		self.base.Position=UDim2.new(0,margin,1,-margin)
	end
	self.reserve.Visible=not narrow
	local width=if narrow then 149 else 207
	self.base.Size=at(width,63)
	self.cue.Size=at(width,22)
	self.note.Size=at(width-12,22)
	self.digits.Text=if chorus then "∞" else string.format("%02d",ammo)
	self.digits.TextColor3=if ammo<=2 and not chorus then red else ink
	self.name.Text=hud.weapon.Text
	ammunition(self,ammo,capacity,hud.charge.Size.X.Scale)
	for i,p in self.chain do p.BackgroundColor3=if i<=streak then red else ash end
	self.tempo.Size=hud.clock.Size
	local special=if sim.weapon=="noon" then "BACK" elseif sim.zenith then "Z"..sim.zenith else tostring(sim.solar)
	self.special.Text=(if pad then "→ " else "V ")..special
	self.power.Text=(if pad then "L3 " else "X ")..(if sim.charge==4 then "MAX" else sim.charge.."/4")
	self.power.BackgroundTransparency=if sim.charge==4 then 0 else 1

	-- A single line can announce a result, a primed effect or a window
	-- to switch. Leave advance planning (line or fan) beside the reticle.
	local lead=not exiting and sim.partner and sim.leadFrame and sim.switches<=sim.leadPass+1
		and sim.worldTime<sim.leadUntil and not sim.arrivals and sim.weapon~="noon"
	local text = if exiting then nil elseif scored then hud.aligned.Text
		elseif hud.prime.Visible then hud.ready.Text
		elseif lead then (if sim.leadFrame==sim.item.frame then "SWITCH   /   DUET" else "DUET   /   PRECISION")
		elseif sim.arrivals then string.format("NEXT   /   WAVE %02d",sim.wave+1)
		elseif self.arrival>0 and not focused and sim.clock==0 then
			(if narrow then string.format("WAVE   %02d / %02d",sim.wave,#hud.level.waves) elseif hud.level.job then string.format("%s   /   %d OF %d",string.upper(hud.level.title),sim.wave,#hud.level.waves)
			else hud.caption.Text)
		else nil
	self.lift=math.clamp(self.lift+(if text then 1 else -1)*dt*9,0,1)
	self.cue.Visible=self.lift>0
	if text then
		self.note.Text=text
		self.note.TextSize=math.clamp(math.floor((width-14)*1.63/math.max(#text,1)),11,14)
		self.note.TextColor3=if scored then (if hud.beacon.BackgroundColor3==ink then paper else hud.beacon.BackgroundColor3) elseif hud.prime.Visible then hud.prime.BackgroundColor3 else paper
		self.fuse.Visible=lead==true
		if lead then self.fuse.Size=UDim2.new(math.clamp(sim.leadUntil-sim.worldTime,0,1),0,0,2) end
	end
	if self.cue.Visible then
		local t=(1-self.lift)^2
		self.cue.Position=at(-9*t,-24)
		self.cue.BackgroundTransparency=.05+.95*t
		self.note.TextTransparency=t
		self.fuse.BackgroundTransparency=t
	end
end

return Minimal
