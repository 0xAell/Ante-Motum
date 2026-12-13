-- A full Pulse clear from the default loadout. Keep the second Breach,
-- its Best Shot and the actual reward receipt in one input-only test.
return function(session,camera,V2,key,device,keys,input,hud,tap,press,switch,tick,moveMouse)
	local function aim(x,z,steps,height)
		local s=session.sim
		local dx,dz=x-s.x,z-s.z
		local yaw=(math.atan2(dx,-dz)-session.yaw+math.pi)%(2*math.pi)-math.pi
		local pitch=math.atan2(height-s.eye,math.sqrt(dx*dx+dz*dz))-session.pitch
		local previous=0
		for i=1,steps do
			local t=i/steps
			local u=t*t*(3-2*t)
			local delta=(u-previous)*session.combat.magnification(s)/.0027
			moveMouse(V2.new(yaw*delta,-pitch*delta))
			tick()
			previous=u
		end
	end
	local function hold() switch(device.MouseButton1) press(nil) end
	local function endfire() input.InputEnded:fire({UserInputType=device.MouseButton1}) end
	local function click() hold() tick() endfire() end
	local function focus(on)
		if on then switch(device.MouseButton2) press(nil)
		else input.InputEnded:fire({UserInputType=device.MouseButton2}) end
	end
	local function flow(n)
		keys[key.Space]=true
		tick(n)
		keys[key.Space]=nil
	end

	switch(device.Keyboard) press(key.Space) tick(15)
	aim(0,9.8,18,2.65)
	focus(true) tick(16)
	click() tick(1)
	tick(5)

	tick(9)
	tick(8)
	focus(false) tick(13)
	aim(-9.1,8.4,18,3.7)
	click() tick(6) flow(12) tick(5)
	aim(-6.1,-7.5,23,3.68)
	flow(30)
	focus(true) tick(17)
	hold() tick(10)
	aim(3.5,-12,11,3.71)
	aim(3.1,-9.6,15,3.74)
	aim(9.8,-5.7,11,3.71) tick(18) endfire()
	tick(13)
	tick(21)
	focus(false) tick(14)
	flow(12)
	aim(-5.7,12.4,25,3.65) flow(21) tick(5)
	click() tick(7) flow(10)
	keys[key.D]=true aim(-10.8,-8,15,3.73) keys[key.D]=nil
	focus(true) tick(10) aim(-12.7,-12.5,10,3.70) tick(5)
	click() tick(9) flow(14)
	focus(false) aim(4.8,-13.1,23,3.72) tick(4)
	click() tick(10) flow(14)
	aim(11.8,12.2,24,2.65)
	focus(true) tick(19)
	click() tick(11) flow(12)
	focus(false) tick(15)
	assert(session.sim.kills==9 and session.sim.breaches==2)
	assert(session.sim.phase=="exit" and hud("Minimal").Visible and not hud("Equipment").Visible)
	assert(not hud("Reserve").Visible and hud("Drop preview").Visible and not hud("Register").Visible)
	aim(3.4,-7,24,3.18)
	keys[key.W]=true tick(98)
	aim(0,-20.5,11,3.22)
	tick(32) keys[key.W]=nil
	tick(25)
	assert(session.mode=="replay" and session.sim.paid)
	switch(device.Keyboard)
	press(key.E) tick()
	assert(session.feature and session.feature.breaches==1)
	tick(235)
	assert(session.mode=="results")
	local v=session.vault
	local before=v:pack()
	local saved=camera.ViewportSize
	assert(#v.recent==2 and v.prize==2 and v.recent[2].breaches==2 and v.recent[2].gain>=2 and v.recent[1].id~=v.recent[2].id)
	assert(hud("drop2").Source.Text=="BREACH  ×2")
	for _,size in {V2.new(390,844),V2.new(830,480),V2.new(568,320),V2.new(1024,768),V2.new(2048,1080),saved} do
		camera.ViewportSize=size
		tick(2)
		local wide=size.X>=830 and size.X>=size.Y and size.Y>=480
		assert(hud("Rewards").Visible==wide)
		local display=hud("Prize")
		assert((display:FindFirstChild("Exhibit")~=nil)==wide)
		if wide then
			local scale=hud("Rewards"):FindFirstChildOfClass("UIScale").Scale
			assert(scale*548<=size.X*.44 and scale*530+95<=size.Y)
			assert(hud("Reveal").Parent==display and hud("Reveal").CFrame.Position.Magnitude>3)
		end
	end
	local function check(i)
		assert(v.prize==i and hud("Rewards").Weapon.Text==v.recent[i].name)
		assert(hud("Rewards").Effect.Text==v.recent[i].detail)
		assert(v:pack()==before and session.mode=="results")
	end
	check(2)
	tap("drop1") check(1)
	tap("cyclePrize") check(2)
	switch(device.Gamepad1)
	press(key.ButtonL2) tick() check(1)
	switch(device.Keyboard)
	press(key.Q) tick() check(2)
	tap("inspectPrize")
	assert(v.open and v.cursor==v.recent[2].id)
	assert(not hud("Prize"):FindFirstChild("Exhibit") and hud("Display"):FindFirstChild("Exhibit"))
	tap("vault") check(2)
	assert(not hud("Display"):FindFirstChild("Exhibit"))
	switch(device.Touch)
	print("Reward exhibits, drop selectors, direct Vault inspection and compact layouts verified")
	switch(device.Keyboard)
	press(key.M) tick(2)
	assert(session.mode=="title" and session.index==1)
end
