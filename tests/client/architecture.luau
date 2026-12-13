-- Exercise the actual generated architecture in the packaged place.
-- Both Night Shift doorways and the single-floor exit must open clear
-- of the wall finish, window bars and roof supports at player height.
return function(game,scripts,loadModule,rbx)
	local world=game:GetService("Workspace")
	local lighting=game:GetService("Lighting")
	local shared=game:GetService("ReplicatedStorage").AnteMotum
	local levels=loadModule(shared.Levels)
	local shift=loadModule(shared.NightShift)
	local room=loadModule(scripts.Room)
	local Office=loadModule(scripts.Office)
	local District=loadModule(scripts.District)
	local RoomClock=loadModule(scripts.RoomClock)
	local function field() return {} end
	local register=RoomClock.new({},field,field)
	local function display(level,sim)
		register:show({},true,level,sim,1/60,false)
		return register.digits.Text
	end
	assert(display({night=40,case={},floor=5},{worldTime=5,exitTime=4,clock=1})=="18:00:00")
	assert(register.state.Text=="OUT")
	assert(display({night=41,case={},floor=1},{worldTime=0,clock=0})=="18:01:00")
	assert(register.state.Text=="STILL")
	for _,finish in {.01,17.4,59.83,83.25} do
		assert(District.seconds(finish-.01,finish)==District.seconds(finish-.01,nil))
		local last=District.seconds(finish,nil)
		assert(District.seconds(finish,finish)==last)
		for j=1,24 do
			local sample=District.seconds(finish+j/60,finish)
			assert(sample>=last and sample<=60)
			last=sample
		end
		assert(last==60)
	end
	local V=rbx.Vector3.new
	local old={}
	for _,name in {"Ambient","OutdoorAmbient","ClockTime","Brightness","ExposureCompensation","FogColor","FogStart","FogEnd"} do
		old[name]=lighting[name]
	end
	local prior=#lighting:GetChildren()
	local total,peak,cast,glass,gates=0,0,0,0,0

	local function inspect(level)
		local env=room.build(level,world)
		local model=env.model
		local windows,solid,casters,parts=0,0,0,0
		local scene=level.scene
		local day=scene=="gallery" or scene=="lightwell" or scene=="eclipse"
		local views=day or scene=="skyline" or scene=="express"
		local sim={worldTime=.25,phase="play",panes=level.panes}
		local function seek(t)
			sim.worldTime=t
			env:sync(sim)
		end
		seek(.25)
		local tram=model:FindFirstChild("Staff carriage")
		assert((tram~=nil)==day)
		local hands=model:FindFirstChild("District minute") or model:FindFirstChild("Minute hand",true)
		local wallHand=model:FindFirstChild("Minute",true)
		if scene=="loom" then
			local dial=model["Clock face"]
			assert(dial.CFrame.Position.X<level.spawn.x-10 and dial.CFrame.Position.Y>4)
			assert(model["Blank register"].CFrame.Position.X==level.spawn.x)
		end
		local function checkTime()
			if hands then assert(math.abs(wallHand.CFrame.UpVector.Y-hands.CFrame.UpVector.Y)<1e-5) end
			if (level.night or 0)>40 then
				local t=(sim.renderTime or sim.worldTime)%60
				local expected=string.format("18:01:%02d",math.floor(t))
				assert(display(level,sim)==expected)
				assert(model["Clock display"]:FindFirstChildWhichIsA("TextLabel",true).Text==expected)
				-- The minute hand must be on the other side of twelve.
				assert(math.abs(wallHand.CFrame.UpVector.X-math.sin((61+t/60)*math.pi/30))<1e-5)
			end
		end
		sim.clock=0
		checkTime()
		if (level.night or 0)>40 then
			local function printed(name)
				return model[name]:FindFirstChildWhichIsA("TextLabel",true).Text
			end
			assert(printed("Identity")=="OVERTIME" and printed("Staff name")=="STAFF OFF DUTY")
			assert(not model:FindFirstChild("Overcoat"))
			if scene=="eclipse" then assert(printed("Policy")=="MEETING ADJOURNED") end
			local lights={}
			for _,p in model:GetChildren() do
				if p.Name=="Card position" then table.insert(lights,p) end
			end
			table.sort(lights,function(l,r) return l.CFrame.X<r.CFrame.X end)
			local gold,mint=rbx.Color3.fromRGB(254,181,43),rbx.Color3.fromRGB(143,255,205)
			assert(#lights==5 and lights[1].Color==mint and lights[2].Color==gold)
			assert(lights[3].Color==mint and lights[4].Color==gold and lights[5].Color~=gold)
			sim.clock,sim.sealed=1,true
			seek(59.75)
			checkTime()
			assert(lights[5].Color==gold and register.state.Text=="FLOW" and register.sweep.Size.X.Scale==.75)
			sim.clock,sim.exitTime,sim.renderTime=0,59,59.75
			seek(61)
			checkTime()
			assert(register.state.Text=="STILL" and printed("Desk record")=="FILED")
			sim.renderTime=nil
			seek(60.25)
			checkTime()
			assert(register.sweep.Size.X.Scale==.25)
			sim.sealed,sim.exitTime=false,nil
			seek(.25)
			assert(lights[5].Color~=gold and printed("Identity")=="OVERTIME")
		end
		local position,minute=tram and tram.CFrame,hands and hands.CFrame
		local nodes=model:GetDescendants()
		for _,p in nodes do
			if p:IsA("BasePart") then
				parts+=1
				if p.CastShadow then casters+=1 end
				if p.Transparency==0 then solid+=1 end
				assert(p.Anchored and not p.CanQuery and not p.CanTouch and not p.CanCollide,p.Name)
				if p.Name=="Window light" or p.Name=="Cast shade" then
					assert(not p.CastShadow and p.CFrame.Y<0)
				end
			elseif p.Name=="Horizon" then
				windows+=1
				assert(p:IsA("SurfaceGui") and not p.Active and p.Face==rbx.Enum.NormalId.Back)
				local keys=p.Frame.UIGradient.Color.Keypoints
				assert(keys[1].Value~=keys[#keys].Value and not p.Parent.CastShadow)
			elseif p.Name=="Threshold light" then
				assert(not p.Enabled and not p.Shadows)
			end
		end
		assert(windows==(if views then 4 else 0))
		total+=1
		peak=math.max(peak,parts)
		cast=math.max(cast,casters)
		glass=math.max(glass,parts-solid)
		assert(parts<1150 and casters<180 and parts-solid<160,scene.." budget "..parts.." / "..casters.." / "..(parts-solid))
		sim.renderTime=.25
		seek(.72)
		if tram then assert(tram.CFrame==position) end
		if hands then assert(hands.CFrame==minute) end
		sim.renderTime=nil
		seek(1.22)
		if tram then assert(tram.CFrame~=position) end
		if hands then assert(hands.CFrame~=minute) end
		seek(.25)
		if tram then assert(tram.CFrame==position) end
		if hands then assert(hands.CFrame==minute) end

		local leaf=model["Sliding leaf"]
		local closed,width=leaf.CFrame,leaf.Size.X
		local light=model:FindFirstChild("Threshold light",true)
		sim.exitTime,sim.phase=1,"exit"
		seek(1)
		assert(leaf.CFrame==closed and not light.Enabled)
		seek(1.19)
		checkTime()
		local half,power=leaf.CFrame,light.Brightness
		assert(leaf.Size.X<width and leaf.Size.X>.3 and power>0 and light.Enabled)
		seek(1.5)
		checkTime()
		assert(leaf.Size.X<.02 and power<light.Brightness)
		for _,door in level.gates or {level.exit} do
			gates+=1
			local lining=0
			for _,p in nodes do
				if not p:IsA("BasePart") then continue end
				local pos=p.CFrame.Position
				if math.abs(pos.X-door.x)>p.Size.Magnitude*.5+2.2 or math.abs(pos.Z-level.bounds.minZ)>p.Size.Magnitude*.5+.61 then continue end
				if p.Name=="Lift lining" and math.abs(pos.X-door.x)<3 then
					lining+=1
					if level.gates then
						assert(door.scene and p.Color==Office.palette(door.scene).paint)
					end
				end
				for _,dx in {-1.86,0,1.86} do
					for _,y in {1.7,3.35,4.56} do
						for _,dz in {-.19,0,.17,.31} do
							local q=p.CFrame:PointToObjectSpace(V(door.x+dx,y,level.bounds.minZ+dz))
							local size=p.Size*.5
							assert(math.abs(q.X)>size.X or math.abs(q.Y)>size.Y or math.abs(q.Z)>size.Z,
								scene.." door crossed by "..p.Name)
						end
					end
				end
			end
			assert(lining==2,"missing lining in "..scene)
		end
		seek(1.19)
		assert(leaf.CFrame==half and light.Brightness==power)
		sim.exitTime,sim.phase=nil,"play"
		seek(.25)
		assert(leaf.CFrame==closed and leaf.Size.X==width and not light.Enabled)
		if tram then assert(tram.CFrame==position) end
		env:destroy()
		for k,v in old do assert(lighting[k]==v,"did not restore "..k) end
		assert(#lighting:GetChildren()==prior)
	end

	for _,level in levels do inspect(level) end
	for i=1,8 do
		for _,seed in {18,4011} do
			local run=shift.new(seed)
			run.number,run.ticket.index,run.ticket.rule=2,i,"glass"
			local level=run:build(levels)
			assert(level.mirror==(seed==4011))
			inspect(level)
		end
		-- Stamps on two and four must stay in those slots on the last floor.
		local overtime=shift.new(18)
		overtime.number,overtime.ticket.index,overtime.punches=45,i,10
		inspect(overtime:build(levels))
	end
	print("Architecture |",total,"rooms,",gates,"openings, peak",peak,"parts,",cast,"casting,",glass,"transparent, freeze and seek verified")
end
