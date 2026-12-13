-- Drive the packaged bindings. The hands move on a frozen camera and
-- a real shot can interrupt at any point without costing a frame.
return function(session,camera,V2,key,device,input,hud,tap,press,switch,tick,gui,geometry)
	local size,save=camera.ViewportSize,session.vault:pack()
	local function keyboard(k)
		switch(device.Keyboard)
		press(k)
	end
	local function check(name)
		local layer=gui.AnteMotumHands
		assert(layer.Enabled and not hud("Sight").Visible and not hud("Instruction").Visible)
		local model=assert(layer:FindFirstChild("First person",true))
		local lens=layer.Near.Lens
		local top=math.tan(math.rad(lens.FieldOfView*.5))
		local side=top*camera.ViewportSize.X/camera.ViewportSize.Y
		assert(model:FindFirstChild(name.." shell"))
		for _,part in model:GetChildren() do
			if not part:IsA("MeshPart") then continue end
			local pose=lens.CFrame:ToObjectSpace(part.CFrame)
			for _,v in geometry:shape(part).v do
				local p=pose*v
				assert(p.Z<-.1 and math.abs(p.X)<-p.Z*side and math.abs(p.Y)<-p.Z*top,part.Name.." out of frame")
			end
		end
		return model[name.." shell"].CFrame
	end
	local function clear()
		assert(hud("Sight").Visible and not gui.AnteMotumHands.Enabled)
	end
	keyboard(key.Space) tick(4)
	local s=session.sim
	keyboard(key.T) tick(33)
	local first=check("Origin")
	tick(53)
	local across=check("Origin")
	assert(first~=across and s.worldTime==0 and s.ammo==8 and session.tape.duration==0)
	switch(device.MouseButton1) press(nil) tick()
	-- The shot and reticle are immediate. The same hands ease out
	-- underneath them and stay in the near layer until the turn ends.
	assert(s.shotsFired==1 and s.ammo==7 and hud("Sight").Visible)
	local turning=gui.AnteMotumHands:FindFirstChild("Origin shell",true).CFrame
	assert(across~=turning and across.LookVector:Dot(turning.LookVector)>.95)
	input.InputEnded:fire({UserInputType=device.MouseButton1})
	keyboard(key.T) tick(5)
	clear()

	keyboard(key.R) tick(4)
	s=session.sim
	for _,view in {V2.new(390,844),V2.new(1366,768)} do
		camera.ViewportSize=view
		for _,name in {"Origin","Meridian","Noon"} do
			if name=="Meridian" then keyboard(key.Two) tick(22)
			elseif name=="Noon" then keyboard(key.V) tick(22) end
			local duration=session.tape.duration
			if view.X<view.Y then
				switch(device.Touch) tick()
				assert(hud("inspect").Visible)
				tap("inspect")
			else
				switch(device.Gamepad1)
				press(key.ButtonR3) tick()
				clear()
				press(key.DPadUp) tick()
			end
			tick(30) check(name)
			tick(41) check(name)
			tick(22) check(name)
			assert(s.worldTime==0 and s.shotsFired==0 and session.tape.duration==duration)
			tick(72) clear()
			assert(not hud("Instruction").Visible,"lesson flashed when lowering the hands")
		end
		keyboard(key.R) tick(4)
		s=session.sim
	end
	keyboard(key.T) tick(39)
	check("Origin")
	keyboard(key.T) tick()
	assert(hud("Sight").Visible)
	tick(6) clear()
	keyboard(key.T) tick(36)
	switch(device.MouseButton2) press(nil) tick(7)
	clear()
	assert(s.zoom>0)
	input.InputEnded:fire({UserInputType=device.MouseButton2})
	tick(18)
	keyboard(key.T) tick(37)
	check("Origin")
	keyboard(key.Two) tick()
	assert(hud("Sight").Visible and s.item.frame==2 and gui.AnteMotumHands:FindFirstChild("Origin shell",true))
	tick(6) clear()
	tick(16)
	keyboard(key.T) tick(44)
	check("Meridian")
	keyboard(key.G) tick()
	assert(session.vault.open and hud("Vault").Visible)
	keyboard(key.G) tick(10)
	clear()
	keyboard(key.M) tick()
	camera.ViewportSize=size
	assert(session.mode=="title" and session.vault:pack()==save)
	print("Three frozen inspections, camera bounds, tape, interrupt priority and all input bindings verified")
end
