-- Use the real controls and both clocks, including the pause between
-- launching a shot and the return of the gate to the hand.
return function(session,camera,V2,key,device,keys,input,hud,tap,press,switch,tick,gui,signalFor,
	client,moveMouse,pilot,keyboardFrame)
	local render,view=client.render,nil
	client.render=function(self,...)
		view=self
		render(self,...)
	end
	local function send(k)
		switch(device.Keyboard)
		press(k)
		tick()
	end
	if session.mode~="title" then send(key.M) end
	if session.carbon then send(key.Z) end
	if session.vault.selected~=0 then tap("vault") tap("slot:0") tap("equip") end
	send(key.V)
	for digit in ("0001522509"):gmatch(".") do tap(digit) end
	tap("load")
	assert(session.mode=="concourse")
	send(key.R)
	local function clearRoom()
		local s=session.sim
		for n=1,1250 do
			if session.mode~="play" or s.phase~="play" then break end
			keyboardFrame(pilot(session,n,60,0,if session.shift then 2 else nil))
		end
		table.clear(keys)
		keyboardFrame(0,0,session.yaw,{},false)
		tick(56)
		assert(s.phase=="exit" and session.mode=="play")
		return s
	end
	local s=clearRoom()
	assert(s.level.title=="Payroll" and hud("Timecard").Text==s.level.notice)
	for i,gate in s.level.gates do
		local panel=view.hud.routes[i]
		assert(panel.frame.Visible and panel.title.Text:find(string.upper(gate.title),1,true))
		assert(panel.rule.Text:find(if gate.risk then "2× POINTS" else "SAFER",1,true))
		assert(panel.rarity.Text:find("STAMP",1,true))
		assert(panel.rarity.Text:find(gate.job.label,1,true))
		assert(panel.item.Text:find(s.level.offers.doors[i].name,1,true) and panel.item.Text:find("MARK"))
	end
	local offer=s.level.offers.doors[1]
	local marks=session.vault.marks
	local previous=marks[offer.id]
	for _,case in {{11,"EPIC +1 CELL"},{35,"SOLAR FASTER"},{36,"SOLAR MAX"}} do
		marks[offer.id]=case[1]
		tick()
		assert(view.hud.routes[1].item.Text:find(case[2],1,true))
	end
	marks[offer.id]=previous
	tick()
	local function point(g,dy)
		local dx,dz=g.x-s.x,g.z-s.z
		local yaw=math.atan2(dx,-dz)
		local pitch=math.atan2(4.56+(dy or 0)-s.eye,math.sqrt(dx*dx+dz*dz))
		local k=session.combat.magnification(s)/.0027
		switch(device.Keyboard)
		moveMouse(V2.new(((yaw-session.yaw+math.pi)%(math.pi*2)-math.pi)*k,(session.pitch-pitch)*k))
		tick()
	end
	local door=s.level.gates[1]
	point(s.level.gates[2])
	local blue,amber=view.hud.routes[1],view.hud.routes[2]
	assert(amber.rail.Size.Y.Offset>blue.rail.Size.Y.Offset)
	assert(blue.frame.BackgroundTransparency>amber.frame.BackgroundTransparency)
	point(door,.6)
	assert(view.hud.gate==1 and not view.hud.gateCenter and hud("Binding").Text=="FIRE TO ENTER")
	local normal=blue.rail.BackgroundColor3
	point(door)
	assert(view.hud.gate==1 and view.hud.gateCenter and hud("Binding").Text:find("+1 POWER",1,true))
	assert(blue.rail.BackgroundColor3~=normal and blue.rail.Size.Y.Offset>amber.rail.Size.Y.Offset)
	local ammo,shots,clears=s.ammo,s.shotsFired,session.vault.clears
	switch(device.Touch)
	local original=camera.ViewportSize
	for _,size in {V2.new(480,320),V2.new(540,320),V2.new(568,320),V2.new(667,375),V2.new(844,390),V2.new(320,568),V2.new(390,844)} do
		camera.ViewportSize=size
		tick()
		assert(view.hud.gateCenter)
		local controls=gui.AnteMotumControls.TouchControls
		for _,panel in view.hud.routes do
			local f=panel.frame
			local x=size.X*.5+f.Position.X.Offset-f.AnchorPoint.X*f.Size.X.Offset
			local bottom=size.Y+f.Position.Y.Offset
			local top=bottom-f.Size.Y.Offset
			assert(top>=0 and bottom<=size.Y and x>=0 and x+f.Size.X.Offset<=size.X)
			assert(top>=size.Y*.5+16 or x>=size.X*.5+16 or x+f.Size.X.Offset<=size.X*.5-16)
			for _,control in controls:GetChildren() do
				if control.Visible then
					local w,h=control.Size.X.Offset,control.Size.Y.Offset
					local left=control.Position.X.Scale*size.X+control.Position.X.Offset-control.AnchorPoint.X*w
					local y=control.Position.Y.Scale*size.Y+control.Position.Y.Offset-control.AnchorPoint.Y*h
					assert(left>=x+f.Size.X.Offset or left+w<=x or y>=bottom or y+h<=top, control.Name)
				end
			end
			assert(panel.item.Text:find("\n") and panel.item.Size.Y.Offset>=panel.item.TextSize*2)
			assert(panel.item.Visible and panel.rarity.Visible and not f.Active)
			assert(panel.rarity.Position.Y.Offset+panel.rarity.Size.Y.Offset<=f.Size.Y.Offset)
		end
		if size.Y<500 then
			assert(hud("Register").Visible and not hud("Action").Visible)
			assert(view.hud.caption.Text:find("+1 POWER",1,true))
		else
			assert(hud("Action").Visible)
		end
	end
	camera.ViewportSize=original
	local finger={UserInputType=device.Touch}
	signalFor(gui.AnteMotumControls.TouchControls.primary):fire(finger)
	tick()
	input.TouchEnded:fire(finger)
	local shot=s.gateShot
	local lights=view.gateLight
	assert(shot and shot.door==1 and shot.power and #lights.items>0)
	assert(lights.release==shot and lights.start and not hud("Drop preview").Visible)
	local frozen=s.worldTime
	input.WindowFocusReleased:fire()
	tick(5)
	assert(s.worldTime==frozen and session.mode=="play")
	input.WindowFocused:fire()
	local trail,returning=false,false
	for _=1,48 do
		assert(#lights.items<=64)
		for _,part in lights.items do
			if part.Name=="Courier" then trail=true end
			if part.Name=="Ribbon" then returning=true end
		end
		if session.mode~="play" then break end
		tick()
	end
	assert(trail and returning and #lights.items==0)
	assert(session.mode=="turn" and s.paid and s.ammo==ammo and s.shotsFired==shots)
	tick(18)
	assert(session.mode=="play" and session.level.title==door.title and session.sim.charge==1)
	assert(session.vault.clears==clears+1 and not view.hud.gate and #view.gateLight.items==0)

	-- Use a single Pulse exit with the controller. The replay must
	-- bring the light back to the grip without paying for it twice.
	send(key.M)
	for _=1,7 do
		if session.index==3 then break end
		send(key.Right)
	end
	send(key.Space)
	s=clearRoom()
	point(s.level.exit)
	assert(hud("Binding").Text=="FIRE TO EXIT")
	switch(device.Gamepad1)
	press(key.ButtonR2)
	tick()
	input.InputEnded:fire({UserInputType=device.Gamepad1,KeyCode=key.ButtonR2})
	assert(s.gateShot and not s.gateShot.power)
	local replay=false
	for _=1,1200 do
		if session.mode=="results" then break end
		if session.mode=="replay" and view.gateLight.shot==s.gateShot then
			for _,p in view.gateLight.items do
				if p.Name=="Ribbon" then replay=true end
			end
		end
		tick()
	end
	assert(replay and session.mode=="results" and session.vault.clears==clears+2)
	send(key.M)
	send(key.N)
	assert(session.shift and session.shift.number==2 and session.sim.charge==1)
	client.render=render
	print("Gate shots | touch, pause, Power in Atrium, gamepad and Pulse replay")
end
