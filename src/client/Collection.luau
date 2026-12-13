-- Private collection, award banners, armor telemetry and floating damage.
-- The inventory itself is built lazily and only redrawn on a change.
local Archive = require(script.Parent:WaitForChild("Archive"))
local Card = require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Timecard"))
local Art = require(script.Parent:WaitForChild("Art"))
local Shell = require(script.Parent:WaitForChild("EmitterShell"))
local Sentinel = require(script.Parent:WaitForChild("Sentinel"))

local Collection = {}
Collection.__index = Collection

local rgb = Color3.fromRGB
local ink, slate, panel, paper = rgb(15,18,23), rgb(35,41,50), rgb(24,29,36), rgb(243,242,236)
local faint, line = rgb(160,172,183), rgb(60,70,84)
local coral, sky, gold, mint = rgb(240,57,43), rgb(132,223,255), rgb(255,198,72), rgb(102,247,193)
local colors = {[0] = paper, sky, rgb(208,159,255), gold}
local mono, bold, heavy = Enum.Font.Code, Enum.Font.GothamBold, Enum.Font.GothamBlack
local at, center = UDim2.fromOffset, Vector2.new(.5,.5)
local left, right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local mid = Enum.TextXAlignment.Center

local function piece(parent, class, name, x, y, w, h, color)
	local p = Instance.new(class)
	p.Name, p.BorderSizePixel = name, 0
	p.Size, p.Position = at(w,h), at(x,y)
	p.BackgroundColor3, p.BackgroundTransparency = color or ink, if color then 0 else 1
	p.Parent = parent
	return p
end

local function block(parent, name, x, y, w, h, color, rotation)
	local p = piece(parent,"Frame",name,x,y,w,h,color)
	p.Rotation = rotation or 0
	return p
end

local function text(parent, name, x, y, w, h, size, color, str, align, font)
	local p = piece(parent,"TextLabel",name,x,y,w,h)
	p.Font, p.TextSize = font or mono, size
	p.TextXAlignment = align or left
	p.TextColor3, p.Text = color, str or ""
	return p
end

local function button(parent, send, name, x, y, w, h, str, color, bg, size, action)
	local p = piece(parent,"TextButton",name,x,y,w,h,bg)
	p.Font, p.TextSize, p.TextColor3, p.Text = bold, size or 14, color, str
	p.Selectable = false
	p.Activated:Connect(function() send(action or name) end)
	return p
end

-- Both guns are ready on the first frame. This screen only changes
-- the opener. It uses one turntable and no scrolling or unlock grid.
local function build(self)
	local veil=block(self.gui,"Vault",0,0,0,0,ink)
	veil.Size,veil.Active,veil.ZIndex=UDim2.fromScale(1,1),true,10
	local canvas=block(veil,"Loadout",0,0,960,508)
	canvas.AnchorPoint,canvas.Position=center,UDim2.fromScale(.5,.5)
	self.veil,self.canvas=veil,canvas
	self.scale=Instance.new("UIScale")
	self.scale.Parent=canvas
	for i=0,4 do block(canvas,"Blade",5+i*7,7,4,23,coral,24) end
	text(canvas,"Heading",51,0,225,38,32,paper,"LOADOUT",left,heavy)
	self.hudSwitch=button(canvas,self.send,"hud",244,0,180,38,"",sky,slate,13)
	button(canvas,self.send,"vault",436,0,112,38,"BACK",paper,slate)
	self.stage=piece(canvas,"ViewportFrame","Display",0,62,548,193,rgb(203,207,211))
	self.stage.Ambient=rgb(186,186,186)
	self.stage.LightColor=rgb(255,255,255)
	self.stage.LightDirection=Vector3.new(.66,-.7,-.45)
	local orbit=Instance.new("Camera")
	orbit.Name,orbit.FieldOfView,orbit.Parent="Orbit",22,self.stage
	self.orbit,self.stage.CurrentCamera=orbit,orbit
	button(canvas,self.send,"rotate",0,62,548,193,"",paper)
	self.rotate=text(canvas,"Rotate",338,70,194,18,13,ink,nil,right)
	self.rail=block(canvas,"Grade",0,254,548,3,sky)
	self.name=text(canvas,"Frame",0,262,362,44,37,paper,nil,left,heavy)
	self.trait=text(canvas,"Role",366,269,182,30,18,sky,nil,right,bold)
	self.frameAction=text(canvas,"Gun description",0,307,542,44,17,paper)
	self.frameAction.TextWrapped=true
	self.stats=text(canvas,"Statistics",0,350,548,25,17,faint)
	self.motion=button(canvas,self.send,"motionMode",0,384,204,58,"",sky,slate,14)
	self.sound=button(canvas,self.send,"soundMode",213,384,163,58,"",sky,slate,14)
	self.voices=button(canvas,self.send,"voiceMode",385,384,163,58,"",sky,slate,14)
	block(canvas,"Rule",0,452,548,1,line)
	self.files=button(canvas,self.send,"cards",0,460,548,48,"",mint,slate,16)
	local plate=block(canvas,"Order",582,0,378,508)
	self.plate=plate
	text(plate,"Heading",0,0,198,38,16,faint,"START WITH")
	self.status=text(plate,"Save",190,0,188,38,14,faint,nil,right)
	self.slot={}
	for key,id in {0,2} do
		local cell=button(plate,self.send,"slot:"..id,0,62+(key-1)*149,378,136,"",paper,panel,16)
		local edge=block(cell,"Selected",0,0,5,136,mint)
		local title=text(cell,"Name",22,12,240,35,25,paper,nil,left,heavy)
		local ready=text(cell,"Opener",265,16,91,26,14,mint,"FIRST",right)
		local progress=text(cell,"Marks",22,56,337,26,16,faint)
		local path=block(cell,"Track",22,99,334,7,line)
		local fill=block(path,"Progress",0,0,0,7,mint)
		self.slot[id]={root=cell,title=title,ready=ready,progress=progress,edge=edge,fill=fill}
	end
	self.next=text(plate,"Next",0,355,378,60,16,faint)
	self.next.TextWrapped=true
	self.equip=button(plate,self.send,"equip",0,439,378,62,"RETURN",ink,mint,18)
end

local function redraw(self,v,size,device)
	local portrait=size.X/size.Y<1.05
	local w,h=if portrait then 548 else 960,if portrait then 1036 else 508
	self.canvas.Size=at(w,h)
	self.plate.Position=if portrait then at(85,528) else at(582,0)
	self.scale.Scale=math.min(1.56,(size.X-30)/w,(size.Y-44)/h)
	self.status.Text=v.status
	local pad,touch=device=="gamepad",device=="touch"
	local key=if touch then "" elseif pad then "LB    " else "V    "
	local pinned=if v.pinned~=0 then "   /   "..Card.file(v.pinned).pass.title else ""
	self.files.Text=key..string.format("TIMECARDS   %02d / %02d",v:collected(),Card.size)..pinned
	self.files.TextColor3=if v.pinned~=0 and v.cards[v.pinned]==Card.full then gold else mint
	self.rotate.Text=if touch then "TAP TO TURN" elseif pad then "Y   ROTATE" else "R   ROTATE"
	for i,id in v.ids do
		local p,item=self.slot[id],v:get(id)
		local here=v.cursor==id
		local tint=colors[item.grade]
		p.title.Text=string.format("%02d   %s",i,item.name)
		p.ready.Visible=v.selected==id
		p.root.BackgroundColor3=if here then slate else panel
		p.title.TextColor3=if here then paper else faint
		p.edge.Visible=here
		p.edge.BackgroundColor3=tint
		p.progress.Text=string.format("%s    /    %d MARKS",v.grades[item.grade],item.marks)
		p.progress.TextColor3=tint
		p.fill.Size=UDim2.new(math.min(1,item.marks/v.solar),0,1,0)
		p.fill.BackgroundColor3=tint
	end
	local item=v:get(v.cursor)
	local tint=colors[item.grade]
	self.rail.BackgroundColor3,self.trait.TextColor3=tint,tint
	self.name.Text,self.trait.Text=item.name,Shell.style(item.frame).kind
	self.frameAction.Text=item.ability
	self.stats.Text=string.format("%02d CELLS    %.1f / S    %.2f S RECHARGE",item.capacity,120/item.ticks,item.refill)
	self.next.Text=if item.grade==3 then "Solar reached. Extra marks count toward your career total."
		elseif item.grade==2 then string.format("%d marks to Solar. Recharge takes 18%% less time.",v.solar-item.marks)
		else string.format("%d marks to Epic. Gain one extra cell.",v.epic-item.marks)
	self.equip.BackgroundColor3=tint
	self.equip.Text=if v.cursor==v.selected then "RETURN" else "START WITH "..item.name
end

local function exhibit(self,stage,item)
	if Sentinel.decorated then Shell.request(item.frame) end
	local shell = Shell.get(item.frame)
	if not self.exhibit or self.shown ~= item or self.shell ~= shell or self.exhibit.Parent ~= stage then
		if self.exhibit then self.exhibit:Destroy() end
		self.exhibit = Art.exhibit(stage,item)
		self.shown,self.shell = item,shell
	end
end

-- A paid clear gets one full-size inspection. Reuse the catalogue's
-- exhibit slot so opening the Vault never leaves a second rig behind.
local frost,steel=rgb(220,227,229),rgb(75,89,99)
local function buildReward(self)
	local area=block(self.gui,"Rewards",0,0,548,530)
	area.AnchorPoint,area.Position=center,UDim2.new(.742,0,.5,20)
	local scale=Instance.new("UIScale")
	scale.Parent=area
	local tabs={}
	for i=1,2 do
		local tab=button(area,self.send,"drop"..i,276*(i-1),0,264,62,"",ink,frost)
		local bar=block(tab,"Track",0,0,4,62,slate)
		local source=text(tab,"Source",18,5,226,21,15,steel)
		local name=text(tab,"Roll",18,25,240,31,17,ink,nil,left,bold)
		tabs[i]={tab=tab,bar=bar,source=source,name=name}
	end
	local stage=piece(area,"ViewportFrame","Prize",0,79,540,222,frost)
	stage.Ambient=rgb(186,186,186)
	stage.LightColor=rgb(255,255,255)
	stage.LightDirection=Vector3.new(.67,-.74,-.44)
	local camera=Instance.new("Camera")
	camera.Name,camera.FieldOfView,camera.Parent="Reveal",22,stage
	stage.CurrentCamera=camera
	for i=0,20 do
		local h=if i%5==0 then 9 else 4
		block(area,"Tick",i*27,303-h,if i%5==0 then 2 else 1,h,steel)
	end
	local rank=block(area,"Rank",0,331,119,30,ink)
	local badge=text(rank,"Tier",0,0,119,30,16,paper,nil,mid,bold)
	local note=text(area,"Status",138,331,238,30,17,steel)
	local marks={}
	for i=1,12 do marks[i]=block(area,"Mark",413+i*10,339,6,15,steel,18) end
	local name=text(area,"Weapon",0,363,343,70,57,ink,nil,left,heavy)
	local trait=text(area,"Trait",351,380,188,42,23,ink,nil,right,bold)
	local effect=text(area,"Effect",2,432,544,32,18,ink)
	local view=button(area,self.send,"inspectPrize",0,482,262,48,"",paper,ink,16,"vault")
	local nextDrop=button(area,self.send,"cyclePrize",276,482,264,48,"",ink,rgb(198,208,213),16,"throw")
	self.reward={area=area,scale=scale,tabs=tabs,stage=stage,camera=camera,rank=rank,badge=badge,
		note=note,marks=marks,name=name,trait=trait,effect=effect,view=view,nextDrop=nextDrop}
end

local function reveal(self,v,run,size,device)
	if not self.reward then buildReward(self) end
	local ui=self.reward
	ui.area.Visible=true
	ui.scale.Scale=math.min(1.6,size.X*.437/548,(size.Y-96)/530)
	local item=v.recent[v.prize]
	if ui.item~=item or ui.device~=device or self.shown~=item then
		ui.item,ui.changed,ui.device=item,run.age,device
		for i,p in ui.tabs do
			local drop=v.recent[i]
			p.tab.Visible=drop~=nil
			if drop then
				local focus=i==v.prize
				local count=drop.breaches or 0
				local duets=drop.duets or 0
				p.source.Text=if i==1 then "GATE" elseif duets>0 then "DUET  ×"..duets..(if count>0 then "    BREACH  ×"..count else "")
					elseif count>0 then "BREACH  ×"..count else "BONUS"
				p.name.Text=drop.name.."   /   +"..drop.gain
				p.source.TextColor3=if focus then (if duets>0 then mint elseif count>0 then gold else colors[drop.grade]) else steel
				p.name.TextColor3=if focus then paper else slate
				p.tab.BackgroundColor3=if focus then ink else frost
				p.bar.BackgroundColor3=if focus then colors[drop.grade] else steel
			end
		end
		ui.badge.Text,ui.badge.TextColor3=v.grades[item.grade],colors[item.grade]
		ui.note.Text=item.note.."    /    "..item.marks.." MARKS"
		for i,bar in ui.marks do bar.BackgroundColor3=if i<=item.marks*#ui.marks/v.solar then ink else rgb(171,184,190) end
		ui.name.Text,ui.trait.Text,ui.effect.Text=item.name,item.trait,item.detail
		ui.nextDrop.Visible=#v.recent==2
		local pad,touch=device=="gamepad",device=="touch"
		ui.view.Text=(if touch then "" elseif pad then "VIEW   " else "G   ").."LOADOUT"
		ui.nextDrop.Text=(if touch then "" elseif pad then "LT   " else "Q   ").."OTHER GUN"
	end
	exhibit(self,ui.stage,item)
	local t=math.max(0,run.age-ui.changed)
	local steady=run.comfort and run.comfort.steady
	local enter=if steady then 0 else math.max(0,1-t/.72)^3
	local a=if steady then .19 else .15+.14*math.sin(t*.84)-.59*enter
	local eye=Vector3.new(-math.cos(a),.18-.12*math.sin(a),math.sin(a))
	local style=Shell.style(item.frame)
	local point=style.display
	ui.camera.CFrame=CFrame.lookAt(point+eye*(style.distance*1.12+enter*.85),point)*CFrame.Angles(0,0,.09)
end

-- Move just the viewport camera. Hold still at each stop so an idle
-- catalogue never has to move or reskin individual parts.
local function showcase(self,v,run)
	local now,step = run.catalogueTime or 0,run.inspectStep or 0
	local item = self.selection
	if not item or item.id ~= v.cursor or item.marks ~= (v.marks[v.cursor] or 0) then
		item = v:get(v.cursor)
		self.selection = item
	end
	exhibit(self,self.stage,item)
	if self.step ~= step then
		self.from,self.target = self.angle or .32,.32-step*math.pi*.5
		self.step,self.turn = step,now
	end
	if not self.turn then return end
	local t = if run.comfort and run.comfort.steady then 1 else math.min(1,(now-self.turn)/.48)
	local angle = self.from+(self.target-self.from)*t*t*(3-2*t)
	-- Flatten the orbit as the long tail approaches the lens.
	local tail = math.sin(angle)
	local style=Shell.style(item.frame)
	local centerPoint=style.display
	local eye = Vector3.new(-math.cos(angle),.156-.128*math.max(0,tail),tail)
	self.orbit.CFrame = CFrame.lookAt(centerPoint+eye*style.distance,centerPoint)
	self.angle = angle
	if t==1 or self.from==self.target then self.turn=nil end
end

local function ability(self,gui,send)
	local link=button(gui,send,"switch",0,0,152,28,"",paper,ink,13)
	link.AnchorPoint=Vector2.new(1,1)
	self.link=link
	self.linkLine=block(link,"Reserve charge",0,0,1,3,mint)
	self.linkLine.Position=UDim2.new(0,0,1,-3)
	self.duetLine=block(link,"Duet",0,0,1,3,mint)
	self.swap = button(gui,send,"noon",0,0,93,28,"",gold,ink,12)
	self.swap.AnchorPoint = Vector2.new(1,1)
	self.ability = button(gui,send,"compose",0,0,166,38,"",faint,ink,13)
	self.ability.AnchorPoint = Vector2.new(1,1)
	self.bars, self.points = {}, {}
	for i=1,4 do
		self.bars[i] = block(self.ability,"Charge",(i-1)*42,35,40,3,line)
	end
	local layer = block(gui,"Triptych",0,0,0,0)
	self.composition = layer
	layer.Size = UDim2.fromScale(1,1)
	for i=1,2 do
		local group = block(layer,"Ray",0,0,0,0)
		for _,side in {-1,1} do
			block(group,"Corner",-9,side*13-1,18,3,gold)
			block(group,"Corner",side*13-1,-9,3,18,gold)
		end
		local index = text(group,"Index",18,-25,22,22,14,ink,tostring(i),mid,bold)
		index.BackgroundColor3,index.BackgroundTransparency = gold,0
		self.points[i]=group
	end
	self.cue = text(layer,"Compose",0,0,304,30,14,gold,nil,mid,bold)
	self.cue.BackgroundTransparency,self.cue.BackgroundColor3 = .065,ink
	self.cue.AnchorPoint=Vector2.new(.5,0)
end

local function project(self,sim,camera,device,active,replay)
	local marking = sim.marks
	local touch,size = device=="touch",camera.ViewportSize
	local primed = sim.overprint or sim.corona
	local option = marking and #marking==0 and sim.zenith==nil
	local wind = sim.winding or 0
	self.swap.Visible = active and sim.phase=="play" and wind==0 and (not marking or option) or false
	if self.swap.Visible then
		local noon = sim.weapon=="noon"
		local label = if option then "ZENITH" elseif noon then string.upper(sim.stowed or "pulse")
			elseif sim.zenith then "ZEN "..sim.zenith else "NOON "..sim.solar
		local prefix = if touch then "" elseif device=="gamepad" then "→  " else "V  "
		self.swap.Text = prefix..label
		self.swap.BackgroundColor3 = if option then sky else ink
		self.swap.TextColor3 = if option then ink elseif noon or sim.zenith then sky elseif sim.solar>0 then gold else faint
		self.swap.Size=if touch then at(63,39) elseif self.wide then at(90,28) else at(166,26)
		self.swap.Position=if touch then UDim2.new(1,-13,1,-224)
			elseif self.wide then UDim2.new(0,107,1,-102)
			else UDim2.new(1,-21,1,if primed then -148 else -123)
	end
	local beside=touch and (size.Y<366 or (primed and size.Y<390 and size.X<750))
	local nextGun=sim.partner
	self.link.Visible=active and sim.phase=="play" and not marking and wind==0 and nextGun~=nil
	if self.link.Visible then
		local it=nextGun.item
		local prefix=if touch then "" elseif device=="gamepad" then "←   " elseif (if sim.exchange then sim.item else it).frame==0 then "1   " else "2   "
		local name=if sim.exchange then sim.item.name else it.name
		local ammo=if sim.exchange then sim.ammo else nextGun.ammo
		local span=if beside then 94 elseif touch then math.clamp(size.X-266,52,126) else 152
		if span<90 then name=name:sub(1,3) end
		self.link.TextSize=if span<115 then 11 else 13
		self.link.Text=prefix..name.."  "..string.format("%02d",ammo)
		self.link.BackgroundColor3=if sim.exchange then slate else ink
		self.link.TextColor3=if sim.exchange then mint else colors[it.grade]
		self.link.Size=if touch then at(span,39) elseif self.wide then at(152,28) else at(166,26)
		self.link.Position=if touch then UDim2.new(0,(if beside then 118 else 12)+span,1,-172)
			elseif self.wide then UDim2.new(0,438,1,if primed then -127 else -102)
			else UDim2.new(1,-21,1,if primed then -178 else -153)
		local ready=if sim.exchange then 1-(sim.handDraw or sim.draw) elseif nextGun.refill>0 then 1-nextGun.refill/nextGun.refillLength else 1
		local fuse=if sim.leadFrame and sim.switches<=sim.leadPass+1 then sim.leadUntil-sim.worldTime else 0
		self.duetLine.Visible=fuse>0
		if fuse>0 then self.duetLine.Size=UDim2.new(fuse,0,0,3) end
		self.linkLine.Size=UDim2.new(ready,0,0,3)
		self.linkLine.BackgroundColor3=if sim.exchange then mint elseif nextGun.refill>0 then gold else colors[it.grade]
	end
	self.ability.Visible = active and sim.phase == "play"
	local key = if touch then "" elseif device=="gamepad" then "L3   " else "X   "
	if self.ability.Visible then
		local ready = sim.charge == 4
		local on = ready and not marking
		self.ability.BackgroundColor3 = if on then gold else ink
		self.ability.TextColor3 = if wind>0 then sky elseif on then ink elseif marking then gold else faint
		self.ability.Text = if wind>0 then "WINDING" elseif marking then key.."CANCEL"
			elseif ready then key.."POWER READY"
			else "POWER    "..sim.charge.." / 4"
		local narrow = size.X<605 and size.Y>=600
		local split=beside and self.link.Visible
		if split and not marking and wind==0 then self.ability.Text=if ready then "POWER" else "POWER "..sim.charge.."/4" end
		self.ability.TextSize=if split then 11 else 13
		self.ability.Position = if beside then UDim2.new(0,if split then 112 else 178,1,-172)
			elseif touch then UDim2.new(1,-82,1,if narrow or primed then -264 else -235)
			elseif self.wide then UDim2.new(0,278,1,if primed then -127 else -102)
			else UDim2.new(1,-21,1,if primed then -106 else -81)
		self.ability.Size=at(if split then 100 else 166,if self.wide then 28 else 38)
		for i,tick in self.bars do
			tick.Position=at((i-1)*(if split then 25 else 42),if self.wide then 25 else 35)
			tick.Size=at(if split then 23 else 40,3)
		end
		for i,tick in self.bars do
			tick.BackgroundColor3 = if wind>0 then (if (1-wind)*4>=i-1 then sky else line)
				elseif sim.charge>=i then (if on then paper else gold) else line
		end
	end
	self.composition.Visible = (active or replay) and marking ~= nil
	if not self.composition.Visible then return end
	self.cue.Position = UDim2.new(.5,0,.5,math.min(if touch then 59 else 108,size.Y*.19))
	self.cue.Text = if option then "FIRE   Triptych     /     "..(if touch then "TAP" elseif device=="gamepad" then "→" else "V").."   Zenith"
		else "TAP FIRE    /    SET SHOT  "..(#marking+1).." OF 3"
	local scale = .5*size.Y/math.tan(math.rad(camera.FieldOfView)*.5)
	for i,p in self.points do
		local d = marking[i]
		p.Visible = d ~= nil
		if d then
			local point = camera.CFrame:VectorToObjectSpace(Vector3.new(d.x,d.y,d.z))
			local factor = scale/math.max(.001,-point.Z)
			local x,y = point.X * factor, -point.Y * factor
			if point.Z >= 0 and math.abs(x)+math.abs(y)<1 then x=size.X end
			local k = math.max(1,math.abs(x)/math.max(1,size.X*.5-48),math.abs(y)/math.max(1,size.Y*.5-48))
			p.Position = UDim2.new(.5,x/k,.5,y/k)
		end
	end
end

function Collection.new(gui, send, page)
	local self = setmetatable({gui=gui,page=page,send=send,alerts={},numbers={},placed={},index=0},Collection)
	ability(self,gui,send)
	self.open = button(gui,send,"vault",0,0,132,36,"VAULT",paper,ink,13)
	self.open.AnchorPoint = Vector2.new(1,0)
	self.open.ZIndex = 3
	self.boss = block(gui,"Curator",0,0,246,30,ink)
	self.boss.AnchorPoint = Vector2.new(.5,0)
	self.chief = text(self.boss,"Phase",10,0,226,25,14,paper,nil,mid,bold)
	self.life = block(self.boss,"Armor",0,26,246,4,gold)
	self.offer = text(gui,"Drop preview",0,0,306,27,14,paper,nil,mid)
	self.offer.BackgroundTransparency,self.offer.BackgroundColor3 = .08,ink
	self.offer.AnchorPoint = Vector2.new(.5,0)
	for i=1,2 do
		local root = block(gui,"Award",0,0,248,55,panel)
		root.AnchorPoint = Vector2.new(1,0)
		root.ZIndex = 2
		local rail = block(root,"Grade",0,0,4,55,sky)
		local outer = block(root,"Crystal",16,19,17,17,sky,45)
		block(root,"Negative",20,23,9,9,ink,45)
		local note = text(root,"Found",47,3,194,22,13,sky)
		local title = text(root,"Item",47,24,196,25,15,paper,nil,left,bold)
		self.alerts[i] = {root=root,title=title,note=note,rail=rail,outer=outer}
	end
	for i=1,8 do
		local p = text(gui,"Damage",0,0,90,34,20,paper,nil,mid,heavy)
		p.Visible,p.AnchorPoint = false,center
		p.TextStrokeColor3,p.TextStrokeTransparency = ink,.16
		self.numbers[i] = {label=p,age=1}
	end
	return self
end

-- A crossing ray can break a shell and a second figure on a single frame.
-- Keep numbers outside the reticle. Earlier labels take their lane first
-- so the next hit will not make the first one jump across the screen.
local function fitNumber(n, placed, size, x, y, t, scale)
	local mx,my = size.X*.5, size.Y*.5
	if math.abs(x)>mx or math.abs(y)>my or mx<48 or my<36 then return false end
	local rise = (17+42*t*(2-t))*scale
	local width = (if n.blocked then 48 elseif n.critical then 63 else 50)*scale
	local height = (if n.critical then 30 else 24)*scale
	local margin = width*.5+3
	for trial=0,11 do
		local lane = if trial==0 then n.lane else trial-1
		local side = if lane%2==0 then n.side else -n.side
		local row = math.floor(lane/2)
		local px = x+side*(margin+(26+12*t)*scale)
		local py = y-rise-33*scale*(if row==0 then 0 elseif row%2==1 then (row+1)/2 else -row/2)
		if math.abs(px)+margin>mx or math.abs(py)+height*.5+4>my then continue end
		if math.abs(px)<margin+18 and math.abs(py)<height*.5+19 then continue end
		local overlap = false
		for _,prior in placed do
			if math.abs(px-prior.x)<(width+prior.w)*.5+4 and math.abs(py-prior.y)<(height+prior.h)*.5+2 then
				overlap = true
				break
			end
		end
		if overlap then continue end
		n.x,n.y,n.w,n.h,n.lane=px,py,width,height,lane
		table.insert(placed,n)
		return true
	end
	return false
end

local function feedback(self, camera, dt, events, visible, detailed)
	for _,event in events do
		local signal=event.kind=="sweep" or event.kind=="catch"
		if event.kind == "reset" then
			for _,n in self.numbers do n.age = 1 end
			self.index = 0
		elseif visible and not event.hostile and not event.crossfire and (signal or event.kind=="shell"
			or (event.damage and (event.kind=="kill" or event.kind=="armor"))) then
			self.index = self.index % #self.numbers + 1
			local n = self.numbers[self.index]
			local blocked = event.kind == "shell" or signal
			n.p = Vector3.new(event.x,event.y,event.z)
			n.age,n.critical,n.blocked,n.lane = 0,event.critical,blocked,0
			n.side = if self.index%2==1 then 1 else -1
			n.label.Text = if signal then string.upper(event.kind) elseif blocked then "SHELL" else tostring(event.damage)
			n.label.TextColor3 = if signal then gold elseif blocked then sky elseif event.critical then gold else paper
		end
	end
	local size = camera.ViewportSize
	local scale = size.Y*.5/math.tan(math.rad(camera.FieldOfView)*.5)
	local unit = math.clamp(math.min(size.X,size.Y)/570,.74,1.16)
	table.clear(self.placed)
	for age=1,#self.numbers do
		local n = self.numbers[(self.index+age-1)%#self.numbers+1]
		if n.age >= .52 then
			if n.label.Visible then n.label.Visible = false end
			continue
		end
		local delta = camera.CFrame:PointToObjectSpace(n.p)
		local k = math.min(1,n.age/.52)
		n.label.Visible = visible and (detailed or n.blocked) and delta.Z < -.2 and fitNumber(n,self.placed,size,
			-delta.X*scale/delta.Z, delta.Y*scale/delta.Z,k,unit)
		if n.label.Visible then
			local bounce = 1+.17*math.max(0,1-k*4)^2
			local sizePx = if n.blocked then 13 elseif n.critical then 24 else 18
			n.label.TextSize = math.round(sizePx*unit*bounce)
			n.label.Position = UDim2.new(.5,n.x,.5,n.y)
			local fade = math.max(0,(k-.52)/.48)
			n.label.TextTransparency = fade
			n.label.TextStrokeTransparency = .14 + .86*fade
		end
		n.age += dt
	end
end

-- A tapered gold ribbon sweeps behind each of the three leading points.
-- Local offsets let the core and its edges move together on a single parent.
local function buildCorona(self)
	self.arc = {}
	self.corona = block(self.gui,"Afterglow",0,0,0,0)
	self.corona.Position = UDim2.fromScale(.5,.5)
	local function fleck(parent, name, color, length, width, rotation)
		local p = block(parent,name,0,0,1,1,color,rotation)
		p.AnchorPoint = center
		if length then
			p.Position = UDim2.fromScale(.5,.5)
			p.Size = UDim2.fromScale(length,width)
		end
		return p
	end
	for i=1,24 do
		local lead = i%8 == 0
		local p = fleck(self.corona,"Corona",if lead then paper else gold)
		local tail = if lead then fleck(p,"Haze",rgb(255,142,24),.45,3.33,45)
			else fleck(p,"Haze",rgb(255,142,24),1.13,3)
		local edge = fleck(p,"Filament",rgb(255,255,235),1,if lead then .61 else .43)
		local spark = fleck(self.corona,"Spark",if i%3==0 then gold else paper)
		local cross = if lead then fleck(p,"Cross",paper,1.45,.30,90) else nil
		local star = if lead then fleck(p,"Star",paper,.26,1.88,45) else nil
		self.arc[i] = {p=p,tail=tail,edge=edge,spark=spark,cross=cross,star=star}
	end
end

-- Keep the space inside the three arcs clear. The eighth frame at 60 Hz
-- is the brightest. Both the rise and the fall follow the replay clock.
local function corona(self, size, dt, events, active)
	if self.phase then self.phase += dt end
	for _,event in events do
		if event.kind=="reset" then self.phase=nil end
		if event.kind=="triptych" then self.phase=0 end
	end
	local t = self.phase
	if not self.corona and (self.composition.Visible or t) then buildCorona(self) end
	if not active or not t or t >= .32 then
		if self.corona then self.corona.Visible=false end
		if t and t>=.32 then self.phase=nil end
		return
	end
	self.corona.Visible = true
	local u = math.clamp((t-.035)/.098,0,1)
	local attack = u*u*(3-2*u)
	local fade = math.max(0,(t-.133)/.187)
	local envelope = attack*(1-fade)^2
	local span = math.min(size.X,size.Y)
	local thickness = math.clamp(span*.009,3,10)
	local base = span*(.078 + .134*attack + .22*fade)
	for i,ribbon in self.arc do
		local p,j = ribbon.p,(i-1)%8
		local lead = j==7
		local angle = math.floor((i-1)/8)*120 - 133 + j*12 + 34*attack + 13*fade
		local phi = math.rad(angle)
		local x,y = math.cos(phi), math.sin(phi)
		local radius = base * (.89+.016*j)
		local strength = envelope*(.39+.087*j)
		p.Position = at(radius*x,radius*y)
		p.Size = at(radius*(if lead then .41 else .216),thickness*(if lead then 1.31 else .34+.094*j))
		p.Rotation = angle + (if lead then 0 else 86)
		p.BackgroundTransparency = 1-strength
		ribbon.tail.BackgroundTransparency = 1-strength*.36
		ribbon.edge.BackgroundTransparency = 1-strength*.97
		if lead then
			ribbon.cross.BackgroundTransparency = 1-strength*.96
			ribbon.star.BackgroundTransparency = 1-strength
		end
		local spark = ribbon.spark
		local d = radius + span*(.018+.009*(i*13%7)+fade*.17)
		local length = thickness*(1.3+(i*17%9)*.73)
		spark.Position = at(d*x,d*y)
		spark.Size = at(length,thickness*(if i%3==0 then .78 else .36))
		spark.Rotation = angle-18+j*4
		spark.BackgroundTransparency = 1-envelope*(if i%2==0 then .88 else .56)
	end
end

-- A short chip of ivory trails each hit. Project the meter above the
-- wings only when there is space and the figure is visible from here.
local function makeMeter(self)
	local root=block(self.gui,"Wing meter",0,0,168,24,ink)
	root.AnchorPoint=Vector2.new(.5,1)
	root.BackgroundTransparency=.08
	local emblem=block(root,"Crest",0,0,21,24,gold)
	for i=1,3 do block(emblem,"Quill",4+(i-1)*4,7,2,11,ink,22) end
	text(root,"Singer",27,0,82,18,12,paper,"CANTOR",left,bold)
	self.strength=text(root,"Strength",115,0,47,18,13,gold,nil,right,bold)
	root.Visible=false
	self.wingMeter=root
	self.plates={}
	for i=1,3 do
		local cell=block(root,"Pair",26+46*(i-1),18,44,4,line)
		local trail=block(cell,"Loss",0,0,44,4,paper)
		local bar=block(cell,"Intact",0,0,44,4,gold)
		self.plates[i]={bar=bar,trail=trail}
	end
end

local function meter(self,singer,camera,sim,dt,top)
	if not self.wingMeter then makeMeter(self) end
	local size=camera.ViewportSize
	local hp=singer.armor
	local fraction=sim.blend or 1
	local x0,z0=singer.lastX or singer.x,singer.lastZ or singer.z
	local point=Vector3.new(x0+(singer.x-x0)*fraction,3.38,z0+(singer.z-z0)*fraction)
	local aim=camera.CFrame:PointToObjectSpace(point)
	if aim.Z>=-.1 then return false end
	local scale=size.Y*.5/math.tan(math.rad(camera.FieldOfView)*.5)
	local x=size.X*.5-aim.X*scale/aim.Z
	local y=size.Y*.5+aim.Y*scale/aim.Z
	local high=point+Vector3.new(0,2.45,0)
	local p=camera.CFrame:PointToObjectSpace(high)
	if p.Z>=-.1 then return false end
	local bottom=math.min(size.Y*.5+p.Y*scale/p.Z-9,y-49,size.Y*.5-47-56*sim.zoom)
	if bottom<top+68 or x<96 or x>size.X-96 or y<16 or y>size.Y then return false end
	if sim.clearView and not sim:clearView(camera.CFrame.Position,point) then return false end
	self.wingMeter.Visible=true
	self.wingMeter.Position=at(math.round(x),math.round(bottom))
	if singer~=self.singer then
		self.singer,self.loss=singer,hp
	end
	self.loss=math.max(hp,self.loss-dt*740)
	self.strength.Text=tostring(hp)
	for i,plate in self.plates do
		local start=(i-1)*200
		plate.bar.Size=UDim2.fromScale(math.clamp((hp-start)/200,0,1),1)
		plate.trail.Size=UDim2.fromScale(math.clamp((self.loss-start)/200,0,1),1)
	end
	return true
end

function Collection:update(sim,camera,device,run,dt,events,corner)
	local v,size = run.vault,camera.ViewportSize
	local play,touch = run.mode=="play",device=="touch"
	local visible = v and v.open
	local thin = size.X < 750
	local narrow = thin and touch and size.X < 480
	local top = if narrow then 140 elseif thin then 96 else 57
	local compact = touch and size.Y < 560
	self.header = nil
	local live = play and not visible and run.level.volley == true
	local quiet = live and not run.fullHud
	self.open.Visible = (touch or not live or (not quiet and sim.zoom < .16)) and v ~= nil and not visible and not run.codeInput and (live or run.mode=="title" or run.mode=="results" or run.mode=="dead")
	if self.open.Visible then
		self.open.Position = UDim2.new(1,if touch and play then -122 else -18,0,if touch and play then 13 else 18)
		self.open.Size = at(if touch and play then 74 elseif thin then 103 else 135,36)
		self.open.Text = if touch then "GEAR" elseif device=="gamepad" then "VIEW  GEAR" else "G    GEAR"
	end
	local reward=run.mode=="results" and not visible and v and run.sim.paid==true and v.prize~=nil and size.X>=830 and size.Y>=480 and size.X>=size.Y
	if self.page then
		self.page.BackgroundTransparency=if reward then 0 else 1
		if reward then self.page.BackgroundColor3=frost end
	end
	if reward then self.open.Visible=false end
	if self.reward then self.reward.area.Visible=reward end
	if visible and not self.veil then build(self) end
	if self.canvas then self.canvas.Visible=visible==true and not v.file end
	if self.archive and not (visible and v.file) then self.archive.root.Visible=false end
	if visible and v.file then
		if not self.archive then self.archive=Archive.new(self.veil,self.send,block,text,button) end
		self.archive:update(v,run,size,device)
	elseif visible then
		local key = if touch then "" elseif device=="gamepad" then "X   " else "H   "
		self.hudSwitch.Text = key .. (if run.fullHud then "HUD   /   FULL" else "HUD   /   MINIMAL")
		local pad=device=="gamepad"
		local steady=run.comfort and run.comfort.steady
		local sound=if run.comfort then run.comfort.sound else "ON"
		self.motion.Text=(if touch then "" elseif pad then "RB   " else "J   ").."MOTION   /   "..(if steady then "STEADY" else "FULL")
		self.sound.Text=(if touch then "" elseif pad then "LT   " else "K   ").."SOUND   /   "..sound
		self.motion.TextColor3=if steady then mint else sky
		self.sound.TextColor3=if sound=="OFF" then faint elseif sound=="SOFT" then mint else sky
		local ready=run.comfort and run.comfort:hasVoices()
		local voices=ready and run.comfort.voices
		self.voices.AutoButtonColor=ready==true
		self.voices.Text=if ready then (if touch then "" elseif pad then "R3   " else "L   ")..
			"VOICES   /   "..(if voices then "ON" else "OFF") else "CAPTIONS ONLY"
		self.voices.TextColor3=if voices and sound~="OFF" then sky else faint
		showcase(self,v,run)
		if not self.veil.Visible or self.lastSlot~=v.cursor or self.lastVersion~=v.revision
			or size~=self.size or self.device~=device or self.saved~=v.status or self.records~=v.records then
			self.records = v.records
			redraw(self,v,size,device)
			self.lastSlot,self.lastVersion,self.size,self.device,self.saved = v.cursor,v.revision,size,device,v.status
		end
	elseif reward then
		reveal(self,v,run,size,device)
		self.step,self.angle,self.turn=nil,nil,nil
	elseif self.exhibit then
		self.exhibit:Destroy()
		self.exhibit,self.shown,self.shell = nil,nil,nil
		self.step,self.angle,self.turn = nil,nil,nil
	end
	if self.veil then self.veil.Visible = visible == true end

	project(self,sim,camera,device,live and not corner,run.mode=="replay")
	corona(self,size,dt,events,live or run.mode=="replay")
	local curator
	if live then
		for _,enemy in sim.enemies do
			if enemy.armor then
				curator = enemy
				break
			end
		end
	end
	if self.wingMeter then self.wingMeter.Visible=false end
	if self.chordAge then self.chordAge+=dt end
	if self.breachAge then self.breachAge+=dt end
	for _,e in events do
		if e.kind=="reset" then self.chordAge,self.breachAge=nil,nil end
		if (e.breach or e.kind=="duet") and live then self.breachAge=0 end
		if e.kind=="chime" then self.chordAge=0 end
	end
	local singer=curator and curator.cantor
	local mounted=singer and not thin and not compact and meter(self,curator,camera,sim,dt,top)
	local complete=sim.chord==3
	local chord=live and ((singer and sim.chord>0) or (complete and self.chordAge and self.chordAge<1.8))
	local bar=curator and not mounted
	self.boss.Visible=bar==true or chord==true
	if self.boss.Visible then
		if compact then self.header=self.boss end
		self.boss.Position = if compact then at(math.min(size.X*.5,size.X-328),16) else UDim2.new(.5,0,0,top)
		if bar then
			local title=if singer then "CANTOR" elseif curator.enraged then "CURATOR   /   BREACH" else "CURATOR"
			self.chief.Text = title.."   "..curator.armor..(if chord then "  /  "..sim.chord.."/3" else "")
			self.life.Size = UDim2.fromScale(curator.armor/600,4/30)
			self.life.BackgroundColor3 = if curator.enraged then coral else gold
		else
			local chimeReward=if sim.chord==1 then "NOON" else "OVERPRINT"
			local label=if complete then "CHORUS   /   ENDLESS PULSE"
				elseif self.chordAge and self.chordAge<.82 then chimeReward else "ARMOR BREAKS"
			self.chief.Text=if complete then label else label.."    "..sim.chord.." / 3"
			self.life.Size=UDim2.new(sim.chord/3,0,0,4)
			self.life.BackgroundColor3=if complete then mint else gold
		end
	end
	local offers = run.level.offers
	local notice = self.breachAge and self.breachAge<1.42 and not thin and size.Y>=500
	local lead=sim.partner and sim.leadFrame and (not notice or sim.leadFrame~=sim.item.frame) and sim.switches<=sim.leadPass+1 and sim.weapon~="noon"
		and sim.worldTime<sim.leadUntil and sim.phase=="play" and not sim.marks
		and not thin and size.Y>=500 and not sim.arrivals
	self.offer.Visible = live and not sim.gateShot and not (compact and size.X<640) and not curator and not chord
		and not (corner and run.shift and thin)
		and (not quiet or sim.phase=="exit" or (touch and lead==true))
		and (lead==true or (offers~=nil and (sim.phase=="exit" or notice==true)))
	if self.offer.Visible and lead then
		local key=if touch then "TAP "..sim.partner.item.name elseif device=="gamepad" then "D-PAD LEFT" else "SWITCH"
		self.offer.Position=UDim2.new(.5,0,0,top)
		self.offer.TextColor3=mint
		self.offer.Text=if sim.leadFrame==sim.item.frame then key.."   /   DUET"
			else "DUET   /   HIT THE CENTER"
	elseif self.offer.Visible then
		local item = offers.doors[1]
		local bonus = v.bonus(sim)
		self.offer.Position = UDim2.new(.5,0,0,top)
		local bonusText = "+"..v.bonusGrade(sim).." BONUS"
		self.offer.Text = if (sim.duets or 0)>0 then "DUET   /   "..bonusText elseif (sim.breaches or 0)>0 then bonusText.."   /   ON CLEAR"
			elseif sim.bestFan==3 then "THREE RAYS   /   "..bonusText
			elseif complete then "CHORUS   /   "..bonusText
			elseif run.shift then (if bonus then "BONUS   /   SECURED" else "")
			else item.name.."  +"..item.grade..(if bonus then "   /   BONUS" else "  MARKS")
		if self.offer.Text=="" then self.offer.Visible=false end
		self.offer.TextColor3 = if (sim.duets or 0)>0 or (sim.breaches or 0)>0 then colors[v.bonusGrade(sim)]
			elseif bonus then mint elseif run.shift then paper else colors[item.grade]
	end
	local show = not reward and v and v.age and v.age<3.85 and not visible and (play or run.mode=="results" or run.mode=="clear")
	for i,p in self.alerts do
		local item = show and v.recent[i]
		if compact and item then
			local slot = if v.recent[2] and v.age >= 2 then 2 else 1
			if curator or chord or sim.phase == "exit" or slot ~= i then item = nil end
		end
		p.root.Visible = item ~= nil and item ~= false
		if item then
			local age = v.age - (if run.shift and play then .24 else 0) - (i-1)*.115
			local shift = math.clamp(math.max(1-age/.19,(age-3.34)/.28),0,1)^3
			local y = if narrow then 175 elseif thin then 101 else 73
			if thin and size.Y<500 then y = 60 end
			if compact then
				self.header = p.root
				p.root.Position = at(math.min(size.X*.5+124,size.X-202),2-64*shift)
			else
				p.root.Position = UDim2.new(1,-16+275*shift,0,y+(i-1)*60)
			end
			local tint = colors[item.grade]
			p.title.Text = item.name.."    +"..item.gain
			local source = if (item.duets or 0)>0 then "DUET ×"..item.duets elseif (item.breaches or 0)>0 then "BREACH ×"..item.breaches else item.note
			p.note.Text = source.."    /    "..v.grades[item.grade].."   "..item.marks.." MK"
			p.rail.BackgroundColor3,p.outer.BackgroundColor3,p.note.TextColor3 = tint,if (item.breaches or 0)>0 then gold else tint,tint
		end
	end
	feedback(self,camera,dt,events,live,not quiet)
end

return Collection
