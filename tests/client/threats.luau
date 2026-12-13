-- The first lesson must never coach the player to run the clock into
-- their own defeat. Miss once in Payroll and let the first shot approach.
return function(run,camera,key,device,keys,input,hud,press,switch,tick,V2,mouse,read)
	local size=camera.ViewportSize
	switch(device.Keyboard)
	press(key.R) tick()
	local s=run.sim
	assert(run.guided and s.shotsFired==0)
	mouse(V2.new(.6/.0027,0))
	tick()
	switch(device.MouseButton1)
	keys[key.Space]=true
	press(nil) tick()
	input.InputEnded:fire({UserInputType=device.MouseButton1})
	switch(device.Keyboard)
	mouse(V2.new(-.6/.0027,0))
	tick(72)
	keys[key.Space]=nil
	assert(hud("Controls").Text:find("freeze"))
	tick()
	local frozen=s.worldTime
	local _,shot=next(s.shots)
	assert(shot and shot.hostile and s:threat(shot)<.33 and s.kills==0 and s.clock==0)
	for _,p in s.shots do assert(p.hostile) end
	local function lesson(deviceType,button,move)
		switch(deviceType) tick()
		local text=hud("Controls").Text
		assert(hud("Instruction").Visible and hud("Approach").Visible and not hud("Action").Visible)
		assert(text:find(button) and text:find(move) and not text:find("Hold"),text)
		assert(s.worldTime==frozen)
	end
	lesson(device.Keyboard,"Click","A or D")
	lesson(device.Gamepad1,"RT","Left stick")
	camera.ViewportSize=V2.new(390,844)
	lesson(device.Touch,"Tap Fire","Drag left")

	-- With the view still centered, project two simultaneous threats.
	-- Both hit the actual player outline if the room moves. Zoom should
	-- push only the closer one out of frame, preserving the center cue.
	local sim=setmetatable({shots={},enemies={}}, {__index=s})
	local function flight(id,x,z)
		local n=math.sqrt(x*x+z*z)
		local p={id=id,hostile=true,x=s.x+x,y=s.eye,z=s.z+z,dx=-x/n,dy=0,dz=-z/n}
		assert(sim:threat(p))
		sim.shots[id]=p
		return p
	end
	local near=flight(1,1.68,-6)
	local far=flight(2,0,-10)
	far.danger=s.worldTime
	local lens={CFrame=camera.CFrame,ViewportSize=camera.ViewportSize,FieldOfView=76}
	local arrow,focus,opening=read(sim,lens,{})
	assert(not arrow and focus.X>1 and not opening)
	lens.FieldOfView=50
	arrow,focus,opening=read(sim,lens,{})
	assert(arrow.X>.99 and math.abs(focus.X)<.001 and opening)
	sim.shots[2]=nil
	arrow,focus=read(sim,lens,{})
	assert(arrow.X>.99 and not focus)
	near.dx,near.dz=0,1
	assert(not sim:threat(near))
	local incoming
	arrow,focus,opening,incoming=read(sim,lens,{})
	assert(not arrow and not focus and not incoming)

	-- Verify the same handoff in the packed HUD, in both display modes.
	switch(device.Keyboard)
	mouse(V2.new(.4/.0027,0)) tick()
	assert(hud("Incoming").Visible and not hud("Approach").Visible)
	assert(hud("Controls").Text:find("dodge") and not hud("Controls").Text:find("intercept"))
	-- Turning sideways while the world is still changes which pair
	-- of movement keys takes the player across this same path.
	mouse(V2.new(1.15/.0027,0)) tick()
	assert(hud("Controls").Text:find("W or S") and s.worldTime==frozen)
	mouse(V2.new(-1.15/.0027,0)) tick()
	assert(hud("Controls").Text:find("A or D") and s.worldTime==frozen)
	press(key.H) tick()
	assert(run.fullHud and not run.guided and hud("Incoming").Visible and hud("Binding").Text=="DODGE")
	mouse(V2.new(-.4/.0027,0)) tick()
	assert(hud("Approach").Visible and hud("Binding").Text=="DODGE FOR COUNTER")
	press(key.H) tick()
	assert(run.guided and s.worldTime==frozen)
	camera.ViewportSize=size
	keys[key.D]=true tick(28) keys[key.D]=nil tick(12)
	assert(run.mode=="play" and s.counterReady and s.clock==0)
	assert(hud("Controls").Text:find("Counter ready"))
	print("Payroll | missed opener, first dodge, touch, stick, keyboard, portrait zoom and overlapping flights")
end
