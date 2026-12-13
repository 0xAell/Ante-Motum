-- Exercise the actual handoff between the last live frame, the loss
-- screen, backwards playback and the first frame the player owns.
return function(session,camera,V2,key,device,keys,input,hud,tap,press,switch,tick,run,client,moveMouse)
	local view,render=nil,client.render
	client.render=function(self,...)
		view=self
		render(self,...)
	end
	local function send(code)
		switch(device.Keyboard)
		press(code)
		tick()
	end
	local function aim(yaw,pitch)
		moveMouse(V2.new((yaw-session.yaw)/.0027,(session.pitch-pitch)/.0027))
		tick()
	end
	local function down(kind)
		switch(kind)
		press(nil)
		tick()
	end
	local function up(kind)
		input.InputEnded:fire({UserInputType=kind})
	end
	local function wrist()
		return camera.CFrame:ToObjectSpace(view.grip)
	end
	local size,pack=camera.ViewportSize,session.vault:pack()
	for _=1,3 do send(key.Right) end
	send(key.Space)
	send(key.Two)
	tick(25)
	aim(math.atan2(-1.9,13),math.atan2(-.6,math.sqrt(13*13+1.9^2)))
	down(device.MouseButton2)
	tick(19)
	keys[key.Space]=true
	tick(71)
	down(device.MouseButton1)
	up(device.MouseButton1)
	local prior=wrist()
	for _=1,44 do
		tick()
		if session.mode=="dead" then break end
		prior=wrist()
	end
	keys[key.Space]=nil
	up(device.MouseButton2)
	assert(session.mode=="dead" and session.sim.kills==1 and not session.sim.panes[1])
	assert((wrist().Position-prior.Position).Magnitude<.09,"hands vanished on contact")
	tick(30)
	assert(hud("Cover").Visible and hud("Take").Visible and not hud("Ink").Visible)
	assert(hud("retake").Visible and hud("retake").Text:find("RETAKE"))
	local loop=view.audio
	local spill,release=loop.spill,loop.release
	loop.spill=function() error("audible pane during reverse") end
	loop.release=function() error("repeated shot during reverse") end
	switch(device.Touch)
	camera.ViewportSize=V2.new(390,844)
	tick(3)
	local card=hud("Take")
	assert(card.Position.X.Scale==.5 and card.UIScale.Scale*410<=390)
	tap("retake")
	assert(session.mode=="rewind" and hud("Retake clock").Visible and not hud("Cover").Visible)
	local pane,plates,impulse,cell=false,false,false,false
	local last=wrist()
	for _=1,175 do
		run.callback(1/240)
		local pose=wrist()
		assert(pose.LookVector:Dot(last.LookVector)>.97 and (pose.Position-last.Position).Magnitude<.18)
		last=pose
		if session.mode~="rewind" then break end
		assert(view.reversing and not view.discharge.settled)
		if view.kick>.22 then impulse=true end
		for _,piece in view.debris.active do
			if piece.sheet then pane=true end
			if piece.node and not piece.launched then plates=true end
		end
		for _,item in view.discharge.slots do if item.time then cell=true end end
	end
	loop.spill,loop.release=spill,release
	assert(pane and plates and impulse and cell)
	local sim=session.sim
	assert(session.waiting and sim.kills==0 and sim.panes[1] and sim.shotsFired==0 and sim.ammo==7)
	assert(not view.reversing and #view.debris.active==0 and not hud("Cover").Visible)
	local t=sim.worldTime
	tick(28)
	assert(hud("Room time").Text:find("TIME HELD") and sim.worldTime==t)
	local pointer=hud("Last threat")
	assert(pointer.Visible and session.waiting.id==sim.shots[session.waiting.id].id)
	switch(device.Keyboard)
	-- Sweep the fatal flight through the header on a short display.
	camera.ViewportSize=V2.new(568,320)
	local flipped=false
	for i=0,30 do
		aim(0,-i*.025)
		local px,py=pointer.Position.X.Offset,160+pointer.Position.Y.Offset
		local clock=hud("Retake clock").Position
		assert(pointer.Visible and sim.worldTime==t and py>=16 and py<=304)
		assert(math.abs(px-clock.X.Offset)>126 or py<clock.Y.Offset-16 or py>clock.Y.Offset+48,"pointer crossed clock")
		if pointer.Rotation==180 then flipped=true end
	end
	assert(flipped)
	aim(1.56,0)
	assert(pointer.Visible and pointer.Position.X.Offset<0 and sim.worldTime==t)
	-- The saved incoming shot is still there. Intercept it. After
	-- another loss the old Take button must stay out of the menu.
	camera.ViewportSize=size
	tick(16)
	aim(0,0)
	down(device.MouseButton1)
	up(device.MouseButton1)
	keys[key.Space]=true
	tick(9)
	assert(sim.clashes==1 and not session.waiting and not hud("Retake clock").Visible and not pointer.Visible)
	for _=1,200 do
		if session.mode=="dead" then break end
		tick()
	end
	keys[key.Space]=nil
	assert(session.mode=="dead" and not session.retake and not hud("retake").Visible)
	send(key.R)
	keys[key.Space]=true
	tick(112)
	assert(session.retake)
	switch(device.Gamepad1)
	press(key.DPadDown)
	tick()
	assert(session.mode=="rewind")
	keys[key.Space]=nil
	tick(48)
	assert(session.waiting and session.sim.shotsFired==0)
	keys[key.ButtonR3]=true
	tick(3)
	keys[key.ButtonR3]=nil
	assert(not session.waiting and session.sim.crouch>0)
	send(key.M)
	for _=1,3 do send(key.Left) end
	assert(hud("Type").Visible and hud("Ink").Visible and session.index==1 and session.mode=="title")
	assert(session.vault:pack()==pack)
	client.render=render
	print("Retake | touch, D-pad, moving wrists, plate return, silent glass, restored cell and interception verified")
end
