-- Both primaries are available on every fresh start. Only actual player
-- controls drive the transfer and the subsequent frozen-clock Duet.
return function(session,camera,V2,V3,key,device,input,hud,tap,press,switch,tick,moveMouse,scene,flow)
	local v=session.vault
	local saved,window=v:pack(),camera.ViewportSize
	assert(v.selected==0 and v:second().id==2)
	switch(device.Keyboard)
	press(key.Space) tick(5)
	local s=session.sim
	assert(s.item.frame==0 and s.partner.item.frame==2)
	local original=scene["First person"]
	assert(hud("switch").Visible and hud("switch").Text:find("MERIDIAN"))
	local wheel={UserInputType=device.MouseWheel,Position=V3.new(0,0,1)}
	input.InputChanged:fire(wheel,false)
	tick(3)
	local draw=s.draw
	assert(s.exchange and draw>0 and s.item.id==2 and s.partner.item.id==0)
	press(key.G) tick(9)
	assert(v.open and s.draw==draw)
	input.InputChanged:fire(wheel,false)
	tap("slot:0")
	tap("equip")
	tick(19)
	local second=scene["First person"]
	assert(second~=original and not original.Parent and s.draw==0 and s.item.id==2)
	assert(v:pack()==saved and s.worldTime==0)
	switch(device.Gamepad1)
	press(key.DPadRight) tick(14)
	local noon=scene["First person"]
	assert(s.weapon=="noon" and noon~=second and not second.Parent)
	press(key.DPadLeft) tick(17)
	assert(s.item.id==0 and s.weapon=="pulse" and not noon.Parent and scene["First person"]==original)
	switch(device.Touch)
	camera.ViewportSize=V2.new(390,844)
	tick()
	tap("switch") tick(19)
	assert(scene["First person"]==second and s.item.id==2 and s.switches==3)
	assert(s.worldTime==0 and s.shotsFired==0 and v:pack()==saved)
	camera.ViewportSize=window
	switch(device.Keyboard)
	press(key.R) tick(2)
	assert(s.item.id==0 and s.partner.item.id==2 and s.switches==0)
	press(key.Two) tick(18)
	assert(s.item.frame==2)
	local function aim(x,z)
		local dx,dz=x-s.x,z-s.z
		local yaw=(math.atan2(dx,-dz)-session.yaw+math.pi)%(math.pi*2)-math.pi
		local pitch=math.atan2(.36,math.sqrt(dx*dx+dz*dz))-session.pitch
		local power=session.combat.magnification(s)
		moveMouse(V2.new(yaw*power/.0027,-pitch*power/.0027))
		tick()
	end
	local function fire()
		switch(device.MouseButton1) press(nil) tick()
		input.InputEnded:fire({UserInputType=device.MouseButton1})
		tick(10)
		switch(device.Keyboard)
	end
	aim(0,9.8)
	switch(device.MouseButton2) press(nil) tick(17)
	fire()
	assert(s.kills==1 and s.leadFrame==2 and hud("Duet").Visible)
	local hold=s.worldTime
	press(key.One) tick(14)
	assert(s.draw==0 and s.item.frame==0 and s.worldTime==hold)
	assert(hud("Drop preview").Text:find("DUET") and hud("Drop preview").Visible)
	aim(-9.1,8.4)
	fire() flow(12)
	input.InputEnded:fire({UserInputType=device.MouseButton2})
	tick(5)
	assert(s.duets==1 and s.overprint and s.kills==2)
	assert(hud("Aligned").Text=="DUET ×1" and not hud("Duet").Visible)
	press(key.M) tick()
	assert(session.mode=="title" and v:pack()==saved)
	print("Immediate switching, all three devices, reserved move and frozen Duet verified")
end
