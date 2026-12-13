-- One Cantor per room. Each pair has its own hinge, number of enamel
-- cuts and pitch. The model and its three chimes survive a retry or seek.
local World = game:GetService("Workspace")
local Combat = require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Combat"))
local V,C,A,rgb = Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local ink, slate, brass = rgb(31,27,49),rgb(73,61,78),rgb(171,80,19)
local sun, edge, pearl = rgb(253,161,24),rgb(255,200,65),rgb(255,248,165)
local calls = {.41,.83,1.19}
local Cantor = {}
Cantor.__index = Cantor

local function model(self,name)
	local root = Instance.new("Model")
	root.Name=name
	local group={root=root,parts={}}
	table.insert(self.models,group)
	return group
end

local function panel(group,name,size,offset,color,light,wedge,detail)
	local part = Instance.new(if wedge then "WedgePart" else "Part")
	part.Name,part.Color,part.Size=name,color,size
	part.Material=if light then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
	part.Parent=group.root
	table.insert(group.parts,{part=part,offset=offset,detail=detail})
	return part
end

local function pose(self,group,cf,space)
	if not cf then
		group.root.Parent=nil
		return
	end
	local parent=space or self.folder
	if group.root.Parent~=parent then group.root.Parent=parent end
	for _,piece in group.parts do
		local p=piece.part
		if piece.detail then
			if self.lean then
				if p.Parent then p.Parent=nil end
				continue
			elseif not p.Parent then
				p.Parent=group.root
			end
		end
		local n=#self.parts+1
		self.parts[n],self.frames[n]=p,cf*piece.offset
	end
end

local function wing(self,tier,side)
	local group=model(self,"Cantor wing "..tier)
	local length=1.38+.26*tier
	local stem=C(0,length*.5,0)
	-- A swept brass leading edge, split tip and gold inlaid spine.
	panel(group,"Pinion",V(.255,length,.123),stem,ink)
	panel(group,"Blade",V(.144,length*.89,.276),C(.127*side,length*.596,.011)*A(math.pi,side*math.pi*.5,0),brass,false,true)
	panel(group,"Filigree",V(.052,length*.94,.156),C(-side*.128,length*.556,0),sun)
	panel(group,"Fret",V(.074,length*.64,.143),C(0,length*.591,0),slate,false,false,true)
	group.light=panel(group,"Reed",V(.042,length*.54,.158),C(0,length*.568,0),pearl,true)
	panel(group,"Point",V(.165,.232,.169),C(0,length-.048,0)*A(0,0,.73),edge,true)
	panel(group,"Hinge",V(.329,.34,.226),C(0,.19,0)*A(0,0,side*.66),brass)
	panel(group,"Pin",V(.183,.183,.248),C(0,.19,0)*A(0,0,.7854),ink,false,false,true)
	for i=1,tier do
		panel(group,"Notch",V(.21,.035,.172),C(0,.31+.079*i,0)*A(0,0,-side*.3),edge,false,false,true)
	end
	return group
end

local function hinge(body,tier,side,t,hit,tell)
	local sweep=calls[tier]-.4+.042*math.sin(t*4.8+tier)+.17*hit+.14*tell
	return body*C(.37*side,(tier-2)*.24+.06,.258)*A(.13+.14*hit,-side*.18,side*(sweep-math.pi*.5))
end

local function diamond(self)
	local group=model(self,"Hanging chime")
	panel(group,"Heart",V(.4,.4,.4),C()*A(.615,0,math.pi*.25),pearl,true)
	for i=0,3 do
		local r=A(0,0,(i+.5)*math.pi*.5)
		panel(group,"Setting",V(.695,.103,.15),r*C(0,.322,0),ink)
		panel(group,"Leaf",V(.544,.058,.167),r*C(0,.328,0),edge,true)
		panel(group,"Inlay",V(.25,.047,.059),r*C(.19,.394,0),brass,false,false,true)
		panel(group,"Accent",V(.136,.095,.19),r*C(.31,.31,0)*A(0,0,-.7854),sun,false,false,true)
	end
	return group
end

function Cantor.new(folder)
	return setmetatable({folder=folder,models={},wings={},notes={},trim={},opening={},parts={},frames={}},Cantor)
end

function Cantor:update(sim,actors,time,lean)
	self.lean=lean
	table.clear(self.parts)
	table.clear(self.frames)
	local singer,body
	for id,e in sim.enemies do
		if e.cantor and actors[id] then
			singer=e
			body=actors[id].rig.joints.Chest.frame
			break
		end
	end
	local lost=if singer then 3-math.ceil(singer.armor/200) else 3
	local hit=if singer and singer.ringTime then math.max(0,1-(time-singer.ringTime)/.19) else 0
	for tier=1,3 do
		local pair=self.wings[tier]
		if tier>lost then
			if not pair then
				pair={[-1]=wing(self,tier,-1),[1]=wing(self,tier,1)}
				self.wings[tier]=pair
			end
			for side,group in pair do
				local cracked = tier==lost+1 and singer.armor%200>0
				group.light.Color=if hit>.68 then Color3.new(1,1,1) elseif cracked then sun else pearl
				pose(self,group,hinge(body,tier,side,time,hit,singer.windup))
			end
		elseif pair then
			for _,group in pair do pose(self,group,nil) end
		end
		local note=sim.chimes and sim.chimes[tier]
		local group=self.notes[tier]
		if note then
			if not group then group=diamond(self) self.notes[tier]=group end
			local x,y,z=Combat.chimePosition(note,time)
			local t=math.max(0,time-note.birth)
			local turn=math.pi*math.min(1,t/.224)
			pose(self,group,C(x,y,z)*A(.19*math.sin(t*3),-note.yaw+.44*math.sin(turn+t*.91),.12*math.sin(t*4)+turn*.5))
		elseif group then pose(self,group,nil) end
	end
	if #self.parts>0 then World:BulkMoveTo(self.parts,self.frames,Enum.BulkMoveMode.FireCFrameChanged) end
end

-- Each chime brings one matching pair to the sight. These parts belong
-- to the room so swapping any of the five primaries keeps the same prize.
local function feather(self,tier,side)
	local group=model(self,"Chorus "..tier)
	local h=.18+.024*tier
	local center=C(0,.5*h,0)
	panel(group,"Quill",V(.048,h,.062),center,ink)
	panel(group,"Fletching",V(.055,h*.92,.043),C(side*.022,.59*h,0)*A(math.pi,side*math.pi*.5,0),brass,false,true,true)
	panel(group,"Rail",V(.013,h*.87,.069),C(-.017*side,.53*h,0),sun)
	group.light=panel(group,"Inlay",V(.009,.57*h,.071),C(.005*side,.56*h,0),pearl,true)
	panel(group,"Tip",V(.044,.047,.075),C(0,h,0)*A(0,0,math.pi*.25),edge,true,false,true)
	return group
end

-- The hinges live on the same clock as the hand. A silent tape seek
-- installs the final pose directly, without playing the catch again.
function Cantor:advance(dt)
	if dt==0 or not next(self.opening) then return false end
	for tier,t in self.opening do
		self.opening[tier]=if t+dt<.24 then t+dt else nil
	end
	return true
end

function Cantor:attune(mount,style,chord,focus,kick,heat,space)
	local count=if mount then chord or 0 else 0
	if count==0 and not self.trim[1] then return end
	table.clear(self.parts)
	table.clear(self.frames)
	local heatColor=edge:Lerp(pearl,heat)
	for tier=1,3 do
		local pair=self.trim[tier]
		if tier<=count then
			if not pair then
				pair={[-1]=feather(self,tier,-1),[1]=feather(self,tier,1)}
				self.trim[tier]=pair
			end
			local lift=math.max(0,kick)
			local age=self.opening[tier]
			local tuck=if age then math.cos(25*age)*math.exp(-age*16)*(1-age/.24) else 0
			local angle=1.83-tier*.325+.27*lift+.43*tuck
			local y=-style.height*.86-.073+.019*tier
			local z=.035-.014*tier+.051*lift
			for side,group in pair do
				group.light.Color=if age and age<.065 then Color3.new(1,1,1) else heatColor
				local base=mount*C(side*(style.width-.014+.029*focus),y,z)
				pose(self,group,base*A(-.32-.23*lift,side*(.62-.5*focus+tuck*.96),-side*angle),space)
			end
		elseif pair then
			for _,group in pair do pose(self,group,nil) end
		end
	end
	local world=space or World
	if #self.parts>0 then world:BulkMoveTo(self.parts,self.frames,Enum.BulkMoveMode.FireCFrameChanged) end
end

-- Rebuild the angular debris from the event alone, including on a seek.
function Cantor.breakApart(debris,event)
	local point=C(event.x,event.y,event.z)
	if event.kind=="shed" then
		local body=point*A(0,-event.yaw,0)
		for side=-1,1,2 do
			local base=hinge(body,event.tier,side,event.time,0,0)
			for j=1,5 do
				local cf=base*C(0,.065+.163*j+.021*event.tier*j,0)
				local velocity=body:VectorToWorldSpace(V(side*(3+j*.94),1.7+j*.93,3-j*1.44))
				debris:add(cf,V(.125,.33,.254),if j%2==0 then ink else sun,
					velocity,V(2*j,side*6,-side*j*1.27),1.38)
			end
		end
	else
		for j=1,8 do
			local r=point*A(0,j*.61,j*math.pi*.25)
			debris:add(r*C(0,.25,0),V(.07,.34,.169),if j%2==0 then edge else brass,
				r.UpVector*8+V(0,3,0),V(j+1,3,j-3),.85)
		end
	end
end

function Cantor:destroy()
	for _,group in self.models do
		for _,piece in group.parts do
			if not piece.part.Parent then piece.part:Destroy() end
		end
		group.root:Destroy()
	end
	table.clear(self.models)
end

return Cantor
