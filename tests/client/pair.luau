-- Only keyboard, wheel, controller and touch events change this take.
-- Pair a real drop, then repeat the opening with a borrowed long sight.
return function(session,camera,V2,V3,key,device,input,hud,tap,press,switch,tick,moveMouse,scene,flow)
	local v=session.vault
	local earned=assert(v.recent[2])
	local saved,window=v:pack(),camera.ViewportSize
	assert(v.selected==0 and v.partner==nil)
	switch(device.Keyboard)
	tap("vault")
	tap("slot:"..earned.id)
	assert(hud("pair").Visible)
	press(key.Three) tick()
	assert(v.partner==earned.id and hud("pair").Text:find("UNPAIR"))
	local pinned=v:pack()
	assert(pinned~=saved)
	tap("vault")
	press(key.Space) tick(5)
	local s=session.sim
	local original=scene["First person"]
	assert(hud("switch").Visible and hud("switch").Text:find(earned.name))
	local wheel={UserInputType=device.MouseWheel,Position=V3.new(0,0,1)}
	input.InputChanged:fire(wheel,false)
	tick(3)
	local draw=s.draw
	assert(s.exchange and draw>0 and s.item.id==earned.id and s.partner.item.id==0)
	press(key.G) tick(9)
	assert(v.open and s.draw==draw)
	input.InputChanged:fire(wheel,false)
	tap("slot:0")
	tap("equip")
	tick(19)
	local second=scene["First person"]
	assert(second~=original and not original.Parent and s.draw==0 and s.item.id==earned.id)
	assert(v:pack()==pinned and s.worldTime==0)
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
	assert(scene["First person"]==second and s.item.id==earned.id and s.switches==3)
	assert(s.worldTime==0 and s.shotsFired==0 and v:pack()==pinned)
	camera.ViewportSize=window
	switch(device.Keyboard)
	press(key.R) tick(2)
	assert(s.item.id==0 and s.partner.item.id==earned.id and s.switches==0)
	press(key.M) tick()
	tap("vault")
	tap("slot:"..earned.id)
	switch(device.Gamepad1)
	press(key.ButtonL2) tick()
	assert(v:pack()==saved and v.partner==nil and v.open)
	tap("slot:2")
	tap("trial") tick(13)
	local trial=session.sim
	assert(trial.item.frame==2 and trial.partner.item.frame==0 and not trial.level.offers)
	switch(device.Keyboard)
	local function aim(x,z)
		local dx,dz=x-trial.x,z-trial.z
		local yaw=(math.atan2(dx,-dz)-session.yaw+math.pi)%(math.pi*2)-math.pi
		local pitch=math.atan2(.36,math.sqrt(dx*dx+dz*dz))-session.pitch
		local power=session.combat.magnification(trial)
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
	assert(trial.kills==1 and trial.leadFrame==2 and hud("Duet").Visible)
	local hold=trial.worldTime
	press(key.Three) tick(14)
	assert(trial.draw==0 and trial.item.frame==0 and trial.worldTime==hold)
	assert(hud("Drop preview").Text:find("DUET") and hud("Drop preview").Visible)
	aim(-9.1,8.4)
	fire() flow(12)
	input.InputEnded:fire({UserInputType=device.MouseButton2})
	tick(5)
	assert(trial.duets==1 and trial.overprint and trial.kills==2)
	assert(hud("Aligned").Text=="DUET ×1" and not hud("Duet").Visible)
	press(key.G) tick()
	assert(session.mode=="title" and v.open and v:pack()==saved)
	tap("slot:0") tap("vault")
	print("Paired loadouts, preserved controls, three warm grips and a two-frame Duet through the packaged client verified")
end
