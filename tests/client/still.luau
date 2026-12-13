-- Start at the real Records results screen. Choose the first impact
-- from the full replay and operate the camera through the packed inputs.
return function(run,workspace,camera,key,device,input,keys,pad,hud,press,tap,tick,switch,V2,V3,pieces,samePieces,playing)
	local original=camera.ViewportSize
	local time,paid,profile,attempts=run.sim.worldTime,run.sim.paid,run.vault:pack(),run.attempts
	local best,tape=run.best[5],run.tape
	local function send(k)
		press(k)
		tick()
	end
	local function quiet()
		for sound in playing do
			assert(not sound:IsDescendantOf(workspace.AnteMotumScene),sound.Name.." played during a seek")
		end
	end
	local function expect(at)
		assert(run.mode=="replay" and run.paused and run.feature and run.still)
		assert(math.abs(tape.time-at)<1e-6,string.format("expected %.5f, got %.5f",at,tape.time))
		quiet()
	end
	local function drag(dx,dy)
		local finger={UserInputType=device.Touch,Position=V3.new(150,130,0)}
		input.InputBegan:fire(finger,false)
		finger.Position+=V3.new(dx,dy,0)
		input.TouchMoved:fire(finger)
		input.InputEnded:fire(finger)
		input.TouchEnded:fire(finger)
		tick()
	end
	switch(device.Keyboard)
	tap("watch")
	assert(hud("still").Visible)
	send(key.F)
	local take=assert(run.feature)
	local start=tape.time
	assert(take==tape.takes[1] and start>take.impact and start<take.finish)
	assert(hud("Framing").Visible and hud("Playback").Top.Visible)
	local fixed=camera.CFrame
	local first=pieces()
	assert(#first>0)
	keys[key.D]=true
	tick(24)
	keys[key.D]=nil
	expect(start)
	local turned=camera.CFrame
	assert((turned.Position-fixed.Position).Magnitude>.1)
	samePieces(first,pieces())
	local p=take.hits[1].pose
	assert(run.sim:clearView(turned.Position,V3.new(p.x,2.28,p.z)))
	send(key.P)
	assert(hud("Performance").Visible)
	send(key.H)
	assert(not hud("Playback").Top.Visible and not hud("Playback").Bottom.Visible)
	assert(not hud("Performance").Visible)
	local prior=run.fullHud
	send(key.H)
	assert(hud("Playback").Top.Visible and run.fullHud==prior)
	assert(hud("Performance").Visible)
	send(key.P)
	assert(not hud("Performance").Visible)
	send(key.W)
	expect(start+1/60)
	assert(camera.CFrame==turned)
	send(key.S)
	expect(start)
	samePieces(first,pieces())
	keys[key.W]=true
	send(key.W)
	tick(28)
	keys[key.W]=nil
	assert(tape.time>start+2/60)
	run:adjustStill(0,5)
	tick()
	expect(take.finish)
	send(key.S)
	expect(take.finish-1/60)
	send(key.F)
	expect(start)
	assert(camera.CFrame==fixed)
	local function screen()
		for _,size in {V2.new(320,568),V2.new(568,320),V2.new(844,390),V2.new(1366,768)} do
			camera.ViewportSize=size
			tick()
			expect(start)
			local hint,freeze=hud("Framing"),hud("still")
			assert(hint.Visible and hint.Size.X.Offset<=size.X and freeze.Visible)
			assert(freeze.Size.X.Offset<=size.X*.36)
		end
		camera.ViewportSize=original
		tick()
	end
	switch(device.Touch)
	screen()
	drag(42,-3)
	expect(start)
	local tilted=camera.CFrame
	assert(tilted~=fixed)
	drag(1,-22)
	expect(start+3/60)
	assert(camera.CFrame==tilted)
	drag(0,0)
	assert(run.still.clean)
	drag(0,0)
	assert(not run.still.clean)
	tap("still")
	expect(start)
	switch(device.Gamepad1)
	send(key.ButtonR3)
	assert(run.still.clean)
	send(key.ButtonR3)
	pad[1]={KeyCode=key.Thumbstick1,Position=V3.new(1,0,0)}
	tick(15)
	expect(start)
	local angle=camera.CFrame
	assert(angle~=fixed)
	pad[1]={KeyCode=key.Thumbstick2,Position=V3.new(0,1,0)}
	tick(10)
	assert(tape.time>start and camera.CFrame==angle)
	table.clear(pad)
	send(key.DPadDown)
	expect(start)
	-- The Carbon pilot clears Records with only one recorded shot.
	-- Next wraps to that same shot. Move the camera first so a lost
	-- D-pad press cannot satisfy the time and index checks by accident.
	assert(run.feature==tape.takes[1])
	local nextTake=tape.takes[if #tape.takes==1 then 1 else 2]
	local nextTime=tape:opening(nextTake)
	pad[1]={KeyCode=key.Thumbstick1,Position=V3.new(1,0,0)}
	tick(8)
	table.clear(pad)
	assert(camera.CFrame~=fixed)
	local previous=run.still
	send(key.DPadRight)
	assert(run.mode=="replay" and run.paused,"advancing to the next shot left the paused replay")
	assert(run.still~=previous and run.feature==nextTake and nextTime>=nextTake.impact)
	if #tape.takes==1 then assert(camera.CFrame==fixed) end
	expect(nextTime)
	previous=run.still
	send(key.DPadLeft)
	assert(run.still~=previous and run.feature==tape.takes[1],"D-pad left should return to the first take")
	expect(start)
	switch(device.Keyboard)
	keys[key.D]=true
	tick(6)
	input.WindowFocusReleased:fire()
	local lost=camera.CFrame
	tick(10)
	assert(camera.CFrame==lost)
	keys[key.D]=nil
	input.WindowFocused:fire()
	send(key.Space)
	assert(not run.paused and camera.CFrame==lost and tape.time>start)
	tap("skip")
	assert(run.mode=="results" and not run.still)
	send(key.F)
	assert(run.paused and run.feature==tape.feature)
	local trigger=run.feature
	send(key.E)
	assert(not run.feature and not run.paused and not run.still and tape.time==0)
	send(key.E)
	assert(run.feature==tape.feature and run.slow and run.feature.index==trigger.index and run.feature.impact==trigger.impact)
	send(key.Space)
	assert(run.paused and run.still)
	tap("skip")
	assert(run.mode=="results" and run.sim.worldTime==time and run.sim.paid==paid)
	assert(run.vault:pack()==profile and run.attempts==attempts and run.best[5]==best and tape==run.tape)
	print("Still | Records orbit, held pose, 60 Hz steps, touch drag, sticks, focus, reset, resume and original rewards")
end
