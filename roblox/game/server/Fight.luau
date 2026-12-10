local Workspace = game:GetService("Workspace")
local Art = require(script.Parent.CombatArt)

local Fight = {}
Fight.__index = Fight

local UP = Vector3.yAxis
local V = Vector3.new
local GEAR = {
	Fists = {ammo = 0, cooldown = 0.32},
	Prop = {ammo = 0, cooldown = 0.47},
	Pistol = {ammo = 5, cooldown = 0.31, speed = 72, enemyDelay = 1.65},
	Auto = {ammo = 10, cooldown = 0.13, speed = 78, enemyDelay = 0.74},
	Scatter = {ammo = 3, cooldown = 0.68, speed = 67, enemyDelay = 2.2},
}
local SHARD_COUNT = 26
local SHARD_LIMIT = 130
local INTERCEPT_RADIUS = 0.72
local SHOT_ANGLES = {{0,0}, {-0.075,0.025}, {0.066,0.048}, {-0.04,-0.061}, {0.095,-0.04}}
local function flat(v)
	local xz = V(v.X,0,v.Z)
	return if xz.Magnitude < 0.001 then -Vector3.zAxis else xz.Unit
end

local function group(parent, name)
	local f = Instance.new("Folder")
	f.Name, f.Parent = name, parent
	return f
end

local function includes(objects)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = objects
	p.IgnoreWater = true
	return p
end

local function clearLine(origin, point, filter)
	local delta = point - origin
	return delta.Magnitude < 0.01 or not Workspace:Raycast(origin, delta, filter)
end

local function straight(origin, dir)
	local up = if math.abs(dir.Y) > 0.96 then Vector3.zAxis else UP
	return CFrame.lookAt(origin,origin+dir,up)
end

local function nearby(origin, direction, point, reach, cone)
	local offset = point - origin
	local dist = offset.Magnitude
	if dist > reach then return nil end
	if dist < 0.05 then return 0 end
	local alignment = offset.Unit:Dot(direction)
	if alignment < cone then return nil end
	return dist + (1-alignment)*2
end

local function firstOnSegment(start, delta, center, radius)
	local len = delta.Magnitude
	if len < 0.0001 then return nil end
	local axis = delta / len
	local offset = start-center
	local along = -offset:Dot(axis)
	local determinant = along*along - offset:Dot(offset) + radius*radius
	if determinant < 0 then return nil end
	local intercept = math.sqrt(determinant)
	if along+intercept < 0 then return nil end
	local dist = math.max(0,along-intercept)
	return if dist <= len then dist else nil
end

function Fight.new(stage, callbacks)
	local self = setmetatable({}, Fight)
	self.stage,self.cb = stage,callbacks
	self.root = group(Workspace,"AnteFight")
	self.actors = group(self.root,"Attendants")
	self.pickups = group(self.root,"Pickups")
	self.fx = group(self.root,"Motion")
	self.floorFilter = includes({stage.model})
	self.playerShotFilter = includes({stage.model,self.actors})
	self.enemies,self.lookup,self.loose,self.shots,self.splinters,self.hands = {},{},{},{},{},{}
	self.shardPool = {}
	self.random = Random.new()
	for i, entry in stage.enemies do
		local rig = Art.attendant(self.actors,entry.weapon)
		local foe = {
			at=entry.position, face=flat(stage.spawn.Position-entry.position), rig=rig, weapon=entry.weapon,
			ammo=GEAR[entry.weapon].ammo, cooldown=0.8+(i%4)*0.27, stun=0, windup=0,
			walk=0, balance=2, strafe=if i%2 == 0 then 1 else -1, retarget=0,
		}
		self.lookup[rig.hit] = foe
		table.insert(self.enemies,foe)
		Art.pose(rig,foe.at,foe.face,0,0,0,false)
	end
	for _, entry in stage.drops do
		self:addDrop(entry.weapon,entry.ammo or GEAR[entry.weapon].ammo,entry.position+UP*0.36,nil,nil)
	end
	return self
end

function Fight:remaining()
	return #self.enemies
end

function Fight:event(kind, at, player, detail)
	self.cb.event(kind,at,player,detail)
end

function Fight:equip(player, name, ammo)
	local hand = self.hands[player] or { ready=0 }
	if hand.visual then hand.visual:Destroy() end
	hand.name = name
	hand.ammo = math.clamp(ammo or GEAR[name].ammo,0,GEAR[name].ammo)
	hand.visual = Art.inHand(player.Character,name)
	self.hands[player] = hand
	self.cb.inventory(player,name,hand.ammo)
end

function Fight:removePlayer(player)
	local hand = self.hands[player]
	if hand and hand.visual then hand.visual:Destroy() end
	self.hands[player] = nil
end

function Fight:destroy()
	for _, hand in self.hands do
		if hand.visual then hand.visual:Destroy() end
	end
	table.clear(self.hands)
	for _, body in self.shardPool do body:Destroy() end
	table.clear(self.shardPool)
	self.root:Destroy()
end

function Fight:addDrop(name, ammo, pos, velocity, owner)
	if name == "Fists" then return end
	local frame = CFrame.new(pos) * CFrame.Angles(0, self.random:NextNumber(-math.pi,math.pi), math.pi/2)
	local item = Art.equipment(self.pickups,name,frame)
	item:SetAttribute("Weapon",name)
	item:SetAttribute("Ammo",ammo)
	item:SetAttribute("Airborne",velocity ~= nil)
	table.insert(self.loose,{
		model=item, name=name, ammo=ammo, at=pos, start=pos, velocity=velocity,
		owner=owner, age=0, hit=false, spin=0,
	})
end

function Fight:disarm(foe, player, direction)
	if foe.weapon == "Fists" then return end
	local name = foe.weapon
	local pos = if foe.rig.item then foe.rig.item:GetPivot().Position else foe.at + UP*3
	if foe.rig.item then foe.rig.item:Destroy(); foe.rig.item=nil end
	-- A disarmed item lifts toward the attacker, placing it within the catch window.
	self:addDrop(name,foe.ammo,pos,-flat(direction)*6 + UP*11,nil)
	foe.weapon,foe.ammo,foe.windup = "Fists",0,0
	self:event("Disarm",pos,player,name)
end

function Fight:recycleShard(index)
	local shard = table.remove(self.splinters, index)
	shard.body.Parent = nil
	table.insert(self.shardPool, shard.body)
end

function Fight:addFragment(name, size, frame, color, material, velocity, lifetime)
	if #self.splinters >= SHARD_LIMIT then self:recycleShard(1) end
	local body = table.remove(self.shardPool)
	if body then
		body.Name, body.Size, body.CFrame = name, size, frame
		body.Color, body.Material, body.Transparency = color, material, 0
		body.Parent = self.fx
	else
		body = Art.piece(self.fx,name,size,frame,color,material,"wedge")
	end
	table.insert(self.splinters, {
		body=body, frame=frame, velocity=velocity, age=0, lifetime=lifetime,
		axis=self.random:NextUnitVector(), spin=self.random:NextNumber(-9,9),
	})
end

function Fight:burst(rig, direction)
	local surfaces = {}
	for _, piece in rig.m:GetChildren() do
		if piece:IsA("BasePart") and piece ~= rig.hit then table.insert(surfaces, piece) end
	end
	for i = 1, SHARD_COUNT do
		local source = surfaces[(i-1) % #surfaces + 1]
		local scale = if i <= 6 then self.random:NextNumber(0.55,0.9) else self.random:NextNumber(0.18,0.47)
		local size = V(scale*0.75,scale*1.6,scale*0.56)
		local offset = V(self.random:NextNumber(-0.3,0.3),self.random:NextNumber(-0.3,0.3),self.random:NextNumber(-0.3,0.3)) * source.Size
		local frame = source.CFrame * CFrame.new(offset) * CFrame.Angles(i*0.43,i*0.29,i*0.55)
		local kick = V(self.random:NextNumber(-1,1),self.random:NextNumber(0.25,1.45),self.random:NextNumber(-1,1))
		self:addFragment("Porcelain splinter",size,frame,source.Color,Enum.Material.SmoothPlastic,direction*9+kick*12,2.3)
	end
end

function Fight:interceptSpark(at)
	for i=1,6 do
		local ray = self.random:NextUnitVector()
		local color = if i%2==0 then Color3.fromRGB(255,208,108) else Color3.fromRGB(255,248,225)
		local frame = straight(at + ray*0.14,ray)
		self:addFragment("Interception spark",V(0.14,0.22,0.54),frame,color,Enum.Material.Neon,ray*9,0.36)
	end
end

function Fight:shatter(foe, player, direction, cause)
	local index = table.find(self.enemies,foe)
	if not index then return end
	local pos = foe.at+UP*2.8
	self:disarm(foe,player,direction)
	self.lookup[foe.rig.hit] = nil
	table.remove(self.enemies,index)
	self:burst(foe.rig,direction)
	foe.rig.m:Destroy()
	self:event("Shatter",pos,player,cause)
end

function Fight:stagger(foe, player, dir, cause, force)
	foe.balance -= force
	if foe.balance <= 0 then
		self:shatter(foe,player,dir,cause)
	else
		self:disarm(foe,player,dir)
		foe.stun,foe.windup,foe.cooldown=1.1,0,0.8
		self:event("Stagger",foe.at+UP*3,player,cause)
	end
end

function Fight:melee(player, origin, direction, cause, reach)
	local nearest, best = nil, math.huge
	for _, foe in self.enemies do
		local point = foe.at + UP*3.4
		local aim = nearby(origin,direction,point,reach,-0.06)
		if aim and aim < best and clearLine(origin,point,self.floorFilter) then
			nearest,best=foe,aim
		end
	end
	if not nearest then return false end
	self:stagger(nearest,player,direction,cause,if cause=="SlideHit" or cause=="Prop" then 2 else 1)
	return true
end

function Fight:fire(name, origin, direction, player)
	local frame = straight(origin,direction)
	local count=if name=="Scatter" then #SHOT_ANGLES else 1
	for i=1,count do
		local offsets = SHOT_ANGLES[i]
		local dir = (direction + frame.RightVector*offsets[1] + frame.UpVector*offsets[2]).Unit
		local tint=if player then Color3.fromRGB(236,167,81) else Color3.fromRGB(242,45,52)
		local model=Instance.new("Model")
		model.Name="Travelling round"
		local head=Art.piece(model,"Tip",V(0.31,0.31,0.39),CFrame.new(),tint,Enum.Material.Neon,"ball")
		local tailColor=if player then Color3.fromRGB(72,49,29) else Color3.fromRGB(88,24,35)
		Art.piece(model,"Bright wake",V(0.185,0.185,1.10),CFrame.new(0,0,0.68),tint,Enum.Material.Neon)
		Art.piece(model,"Trailing thread",V(0.08,0.08,1.25),CFrame.new(0,0,1.75),tailColor,Enum.Material.Neon)
		model.PrimaryPart=head
		model:PivotTo(straight(origin,dir))
		model.Parent=self.fx
		table.insert(self.shots,{at=origin,velocity=dir*GEAR[name].speed,model=model,owner=player,weapon=name,distance=0})
	end
	self:event("Shot",origin,player,name)
end

function Fight:take(player, hand, origin, dir)
	local best, index = math.huge,nil
	for i, drop in self.loose do
		if drop.velocity and drop.owner==player and drop.age<0.28 then continue end
		local reach=if drop.velocity then 10 else 7.5
		local weighting=nearby(origin,dir,drop.at,reach,-0.3)
		if weighting and weighting<best and clearLine(origin,drop.at,self.floorFilter) then
			best,index=weighting,i
		end
	end
	if not index then return false end
	local drop=table.remove(self.loose,index)
	drop.model:Destroy()
	if hand.name~="Fists" then self:addDrop(hand.name,hand.ammo,origin,flat(dir)*2+UP,player) end
	self:equip(player,drop.name,drop.ammo)
	self:event(if drop.velocity then "Catch" else "Grab",drop.at,player,drop.name)
	return true
end

function Fight:act(player,kind,origin,direction)
	local hand=self.hands[player]
	if not hand then return false end
	local now=os.clock()
	if kind=="SlideHit" then
		-- Match checks contact from the current character position each slide tick
		-- and latches the first successful hit for that specific slide.
		if not player:GetAttribute("Sliding") then return false end
		local hit = self:melee(player,origin,flat(direction),"SlideHit",5.8)
		if hit then self:event("SlideHit",origin,player,hand.name) end
		return hit
	end
	if now<hand.ready then return false end
	if kind=="Grab" then
		if not self:take(player,hand,origin,direction) then return false end
		hand.ready=now+0.1
	elseif kind=="Throw" then
		if hand.name=="Fists" then return false end
		self:addDrop(hand.name,hand.ammo,origin,direction*49 + UP*4,player)
		self:event("Throw",origin,player,hand.name)
		self:equip(player,"Fists")
		hand.ready=now+0.18
	elseif kind=="Primary" then
		hand.ready=now+GEAR[hand.name].cooldown
		if hand.name=="Fists" or hand.name=="Prop" then
			self:event("Punch",origin,player,hand.name)
			self:melee(player,origin,direction,hand.name,7.5)
		elseif hand.ammo>0 then
			hand.ammo-=1
			self.cb.inventory(player,hand.name,hand.ammo)
			self:fire(hand.name,origin,direction,player)
		else
			self:event("Dry",origin,player,hand.name)
			return false
		end
	else
		return false
	end
	return true
end

function Fight:shotPath(s, dt, targets)
	local delta = s.velocity*dt
	local length = delta.Magnitude
	local hit = Workspace:Raycast(s.at,delta,if s.owner then self.playerShotFilter else self.floorFilter)
	local stop = if hit then hit.Distance else math.huge
	local victim
	if not s.owner then
		for _,target in targets do
			local distance = firstOnSegment(s.at,delta,target.position+UP*0.45,1.35)
			if distance and distance<stop then stop,victim=distance,target.player end
		end
	end
	local remainingRange = math.max(0,300-s.distance)
	if remainingRange<=length and remainingRange<stop then stop,hit,victim=remainingRange,nil,nil end
	return {shot=s, delta=delta, hit=hit, victim=victim, stop=stop/length}
end

local function contactTime(a,b)
	local relative = a.shot.at-b.shot.at
	local sweep = a.delta-b.delta
	if relative.Magnitude<=INTERCEPT_RADIUS then return 0 end
	local distance = firstOnSegment(relative,sweep,Vector3.zero,INTERCEPT_RADIUS)
	return if distance then distance/sweep.Magnitude else nil
end

function Fight:stepShots(dt, targets)
	if dt<=0 or #self.shots==0 then return end
	local paths, friendly, hostile, contacts = {}, {}, {}, {}
	for i,s in self.shots do
		local path = self:shotPath(s,dt,targets)
		paths[i] = path
		table.insert(if s.owner then friendly else hostile,path)
	end
	for _,a in friendly do
		for _,b in hostile do
			local t = contactTime(a,b)
			if t and t<a.stop and t<b.stop then
				local pa,pb = a.shot.at+a.delta*t,b.shot.at+b.delta*t
				if clearLine(pa,pb,self.floorFilter) then
					table.insert(contacts,{a=a,b=b,time=t,at=(pa+pb)*0.5})
				end
			end
		end
	end
	table.sort(contacts,function(a,b) return a.time<b.time end)
	for _,c in contacts do
		if c.a.cancelled or c.b.cancelled then continue end
		c.a.cancelled,c.b.cancelled=true,true
		self:interceptSpark(c.at)
		self:event("Intercept",c.at,c.a.shot.owner,c.a.shot.weapon)
	end
	for i=#paths,1,-1 do
		local path=paths[i]
		local s,delta=path.shot,path.delta
		if not path.cancelled and path.stop<=1 then
			local at=s.at+delta*path.stop
			if path.victim then
				self.cb.hitPlayer(path.victim)
			elseif path.hit then
				local foe=self.lookup[path.hit.Instance]
				if foe and s.owner then self:shatter(foe,s.owner,delta.Unit,s.weapon) end
				self:event("Impact",at,s.owner,s.weapon)
			end
		end
		if path.cancelled or path.stop<=1 then
			s.model:Destroy()
			table.remove(self.shots,i)
		else
			s.at+=delta
			s.distance+=delta.Magnitude
			s.model:PivotTo(straight(s.at,delta.Unit))
		end
	end
end

function Fight:stepDrops(dt)
	for _,d in self.loose do
		if not d.velocity then continue end
		d.age+=dt
		d.spin+=dt*7
		d.velocity-=UP*34*dt
		local delta=d.velocity*dt
		local hit=if delta.Magnitude>0.0001 then Workspace:Raycast(d.at,delta,if d.owner and not d.hit then self.playerShotFilter else self.floorFilter) else nil
		if hit then
			local foe=self.lookup[hit.Instance]
			if foe and not d.hit then
				d.at=hit.Position
				d.hit=true
				self:stagger(foe,d.owner,delta.Unit,"Throw",if d.name=="Prop" then 2 else 1)
				d.velocity=-flat(d.velocity)*4 + UP*5
			else
				d.at=hit.Position+hit.Normal*0.32
				if hit.Normal.Y>0.45 then
					d.velocity=nil
					d.model:SetAttribute("Airborne",false)
				else
					d.velocity=(d.velocity-2*d.velocity:Dot(hit.Normal)*hit.Normal)*0.3
				end
			end
		else
			d.at+=delta
		end
		if d.at.Y < self.stage.spawn.Position.Y-14 then
			d.at=V(d.start.X,self.stage.spawn.Position.Y-2.85,d.start.Z)
			d.velocity=nil
			d.model:SetAttribute("Airborne",false)
		end
		d.model:PivotTo(CFrame.new(d.at)*CFrame.Angles(if d.velocity then d.spin else 0,d.spin*0.8,math.pi/2))
	end
end

function Fight:stepFragments(dt)
	for i=#self.splinters,1,-1 do
		local f=self.splinters[i]
		f.age+=dt
		if f.age>=f.lifetime then self:recycleShard(i);continue end
		if f.velocity.Magnitude>0.01 then
			f.velocity-=UP*26*dt
			local delta=f.velocity*dt
			local hit=Workspace:Raycast(f.frame.Position,delta,self.floorFilter)
			if hit then
				f.frame=f.frame+(hit.Position+hit.Normal*0.16-f.frame.Position)
				f.velocity=Vector3.zero
			else
				f.frame=(f.frame+delta)*CFrame.fromAxisAngle(f.axis,f.spin*dt)
			end
			f.body.CFrame=f.frame
		end
		f.body.Transparency=math.clamp((f.age/f.lifetime-0.72)/0.28,0,1)
	end
end

local function nearestTarget(point,targets)
	local closest, dist=nil,math.huge
	for _,t in targets do
		local n=(point-t.position).Magnitude
		if n<dist then closest,dist=t,n end
	end
	return closest,dist
end

function Fight:waypoint(foe,dest)
	local eye=foe.at+UP*2.8
	local best, point=math.huge,nil
	for _,p in self.stage.waypoints do
		local position=p+UP*2.8
		local dist=(position-eye).Magnitude
		if dist<3 or not clearLine(eye,position,self.floorFilter) then continue end
		local cost=dist*0.65+(position-dest).Magnitude
		if clearLine(position,dest,self.floorFilter) then cost-=24 end
		if cost<best then best,point=cost,p end
	end
	return point
end

function Fight:stepEnemy(foe,target,range,dt)
	local eye=foe.at+UP*3.6
	local dest=target.position+UP*0.44
	local delta=dest-eye
	local look=flat(delta)
	foe.face=look
	foe.cooldown=math.max(0,foe.cooldown-dt)
	foe.stun=math.max(0,foe.stun-dt)
	if foe.stun>0 then
		Art.pose(foe.rig,foe.at,look,foe.walk,0,foe.stun,false)
		return
	end
	local visible=clearLine(eye,dest,self.floorFilter)
	local armed=GEAR[foe.weapon].speed~=nil
	if foe.windup>0 then
		foe.windup=math.max(0,foe.windup-dt)
		if foe.windup==0 and visible then
			if armed then
				local muzzle=eye+look*1.12
				if clearLine(eye,muzzle,self.floorFilter) then self:fire(foe.weapon,muzzle,foe.aim,nil) end
				foe.ammo-=1
				foe.cooldown=GEAR[foe.weapon].enemyDelay
				if foe.ammo<=0 then self:disarm(foe,nil,look) end
			elseif range<6.1 then
				self.cb.hitPlayer(target.player)
				foe.cooldown=1.0
			end
		end
	elseif visible and foe.cooldown==0 and (if armed then range<135 else range<5.3) then
		foe.windup=if armed then 0.58 else 0.45
		foe.aim=if delta.Magnitude>0.05 then delta.Unit else look
		self:event("Windup",eye,nil,foe.weapon)
	end
	local stride=0
	if foe.windup==0 then
		local dir=look
		if not visible then
			foe.retarget-=dt
			if foe.retarget<=0 or not foe.waypoint or (foe.waypoint-foe.at).Magnitude<3 then
				foe.waypoint=self:waypoint(foe,dest)
				foe.retarget=0.6
			end
			if foe.waypoint then dir=flat(foe.waypoint-foe.at) end
		elseif armed and range<27 then
			dir=look:Cross(UP)*foe.strafe
		end
		local step=dt*(if armed then 6 else 10)
		if range>3.1 and clearLine(foe.at+UP*1.8,foe.at+UP*1.8+dir*(step+1.1),self.floorFilter) then
			foe.at+=dir*step
			stride=1
			foe.walk+=dt*(if armed then 7 else 11)
		else
			foe.strafe=-foe.strafe
		end
	end
	Art.pose(foe.rig,foe.at,look,foe.walk,stride,0,foe.windup>0)
end

function Fight:step(dt)
	local targets=self.cb.targets()
	if dt<=0 then return end
	dt=math.min(dt,0.15)
	for _,foe in self.enemies do
		local target,dist=nearestTarget(foe.at+UP*3,targets)
		if target then self:stepEnemy(foe,target,dist,dt) end
	end
	self:stepShots(dt,targets)
	self:stepDrops(dt)
	self:stepFragments(dt)
end

return Fight
