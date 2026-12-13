-- Confirm and Flow share a button. Keep the physical key down across
-- the handoff rather than sending a one-frame menu tap.
return function(session,key,device,keys,pad,input,press,switch,tick,gui,signalFor,V3,menu,engine,client)
	local function down(code)
		keys[code]=true
		press(code)
	end
	local function up(kind,code)
		keys[code]=nil
		input.InputEnded:fire({UserInputType=kind,KeyCode=code})
	end
	local function stopped()
		tick(8)
		local sim=session.sim
		assert(session.mode=="play" and sim.worldTime==0 and sim.clock==0 and sim.crouch==0)
		assert(sim.shotsFired==0 and not sim.aiming)
	end
	assert(session.mode=="title" and session.index==1 and not session.frontDesk)
	switch(device.Keyboard)
	down(key.Space)
	stopped()
	-- A fast interruption can begin and end before the next render.
	for _,pair in {{input.WindowFocusReleased,input.WindowFocused},{menu.MenuOpened,menu.MenuClosed},
		{input.TextBoxFocused,input.TextBoxFocusReleased}} do
		switch(device.MouseButton1)
		press(nil)
		session.pending=true
		pair[1]:fire()
		keys[key.W]=true
		pair[2]:fire()
		switch(device.Keyboard)
		stopped()
		assert(not session.pending)
		up(device.Keyboard,key.W)
	end
	-- Release and re-press in one render interval. The new Flow must
	-- count immediately, even if there was no sample with the key up.
	up(device.Keyboard,key.Space)
	down(key.Space)
	tick()
	assert(session.sim.worldTime>0)
	down(key.W)
	down(key.C)
	tick(4)
	press(key.R)
	stopped()
	down(key.D)
	tick(4)
	assert(session.sim.x>session.level.spawn.x and session.sim.z==session.level.spawn.z)
	for _,code in {key.Space,key.W,key.C,key.D} do up(device.Keyboard,code) end
	press(key.R) tick()
	down(key.Space)
	-- At twice the simulation rate the shoulders should have two poses
	-- per step, without delaying the glint or the release by a frame.
	local render=client.render
	local raising,returning,release,locked=0,0,false,false
	client.render=function(view,sim,...)
		render(view,sim,...)
		if session.mode~="play" then return end
		for id,e in sim.enemies do
			local actor=view.actors[id]
			if e.windup>=.75 then
				assert(actor.windup>=.75)
				locked=true
			end
			if e.recoil==1 then
				assert(actor.recoil==1 and actor.windup==0)
				release=true
			end
			if sim.blend>.01 and sim.blend<.99 then
				if e.windup>0 and e.windup<.74 and actor.windup<e.windup then raising+=1 end
				if e.recoil>0 and actor.recoil>e.recoil then returning+=1 end
			end
		end
	end
	for _=1,960 do
		engine.callback(1/240)
		if session.mode=="dead" then break end
	end
	client.render=render
	assert(raising>12 and returning>5 and locked and release,`poses {raising} {returning} {locked} {release}`)
	assert(session.mode=="dead")
	up(device.Keyboard,key.Space)
	tick(13)
	switch(device.Gamepad1)
	pad[1]={KeyCode=key.Thumbstick1,Position=V3.new(.92,0,0)}
	down(key.ButtonA)
	stopped()
	input.WindowFocusReleased:fire()
	tick(3)
	pad[1].Position=V3.new(0,.9,0)
	input.WindowFocused:fire()
	pad[1].Position=V3.new(.03,.94,0)
	pad[2]={KeyCode=key.Thumbstick2,Position=V3.new(.6,0,0)}
	local yaw=session.yaw
	stopped()
	assert(yaw~=session.yaw)
	pad[1].Position=V3.new(1,0,0)
	tick(3)
	assert(session.sim.worldTime>0)
	table.clear(pad)
	up(device.Gamepad1,key.ButtonA)
	press(key.ButtonY)
	tick()
	down(key.ButtonA)
	tick()
	assert(session.sim.clock==1)
	up(device.Gamepad1,key.ButtonA)

	-- Keep a thumb down on Retry. Returning to neutral must not require
	-- lifting it, and a further drag of the same thumb must work.
	switch(device.Touch)
	local overlay=gui.AnteMotumControls.TouchControls
	local finger={UserInputType=device.Touch,Position=V3.new(82,420,0)}
	local look={UserInputType=device.Touch,Position=V3.new(710,210,0)}
	input.InputBegan:fire(finger,false)
	input.InputBegan:fire(look,false)
	finger.Position=V3.new(126,420,0)
	input.TouchMoved:fire(finger)
	for _,button in {overlay.flow,overlay.duck,overlay.aim,overlay.primary} do
		signalFor(button):fire({UserInputType=device.Touch})
	end
	tick(4)
	assert(session.sim.shotsFired>0 and session.sim.aiming)
	signalFor(overlay.retry):fire()
	stopped()
	assert(overlay.Visible and overlay.Move.Thumb.Position.X.Scale==.5)
	local facing=session.yaw
	look.Position=V3.new(744,210,0)
	input.TouchMoved:fire(look)
	tick()
	assert(session.sim.worldTime==0 and session.yaw~=facing)
	input.TouchEnded:fire(look)
	finger.Position=V3.new(126,390,0)
	input.TouchMoved:fire(finger)
	tick(4)
	assert(session.sim.z<session.level.spawn.z)
	input.TouchEnded:fire(finger)
	signalFor(overlay.retry):fire()
	tick()
	local fire={UserInputType=device.Touch}
	signalFor(overlay.primary):fire(fire)
	tick()
	assert(session.sim.shotsFired==1)
	input.TouchEnded:fire(fire)
	switch(device.Keyboard)
	press(key.M) tick()
	local saved=session.savedShift
	press(key.N) tick()
	assert(session.mode=="concourse")
	press(key.Space) tick()
	down(key.Space)
	stopped()
	up(device.Keyboard,key.Space)
	press(key.M) tick()
	session.savedShift=saved
	press(key.Right) tick()
	press(key.Left) tick()
	assert(session.mode=="title" and session.index==1 and not session.frontDesk)
	print("Room entry | held confirms, retry, new press, analog drift, touch re-center and desk exit")
end
