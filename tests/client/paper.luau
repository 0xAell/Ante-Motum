-- Run against the packaged input loop. Keep a live sheet, seek to
-- another moment, then return to the same clock without respawning it.
return function(session,camera,V2,key,device,keys,input,hud,tap,press,switch,tick,client,setMouse)
	local old,view=client.render,nil
	client.render=function(self,...)
		view=self
		old(self,...)
	end
	local function send(code)
		switch(device.Keyboard)
		press(code)
		tick()
	end
	local function flow(n)
		keys[key.Space]=true
		tick(n)
		keys[key.Space]=nil
		tick(5)
	end

	for _=1,4 do tap("right") end
	send(key.Space)
	assert(session.level.title=="Records")
	local sim=session.sim
	local forms=view.world.forms
	local sheet=forms.desks[1].sheets[1]
	local upper,lower=sheet.pieces[1],sheet.pieces[2]
	local base=upper.CFrame
	switch(device.MouseButton1)
	press(nil)
	tick()
	input.InputEnded:fire({UserInputType=device.MouseButton1})
	tick(25)
	flow(10)
	assert(sim.papers[1] and sim.clock==0 and view.audio.cursor.paper==2)
	local time=sim.worldTime
	local front,back=upper.CFrame,lower.CFrame
	assert(front~=base and front.UpVector~=back.UpVector)
	local a=front.Position+front.ZVector*.223
	local b=back.Position-back.ZVector*.223
	assert((a-b).Magnitude<.001,"paper hinge split")
	tick(21)
	assert(upper.CFrame==front and lower.CFrame==back and sim.worldTime==time)
	local eye=camera.CFrame.Position
	local direction=(sheet.pose.Position-eye).Unit
	forms:render(sim,eye,false,direction)
	assert(upper.Transparency>.8 and upper.CFrame==front)
	forms:render(sim,eye,false,-direction)
	assert(upper.Transparency==0)
	forms:render(sim,sheet.pose.Position,false)
	assert(upper.Transparency==1)
	local later={worldTime=time+.27,papers=sim.papers}
	forms:render(later,eye,true)
	assert(upper.CFrame~=front and forms.desks[1].sheets[2].pieces[1].Transparency==1)
	forms:render(sim,eye,false)
	assert(upper.CFrame==front and lower.CFrame==back and forms.desks[1].sheets[2].pieces[1].Transparency==0)
	forms:render({worldTime=5,papers=sim.papers},eye,false)
	assert(upper.CFrame.UpVector.Y>.999 and lower.CFrame.UpVector.Y>.999)
	forms:render(sim,eye,false)
	assert(upper.CFrame==front and view.audio.cursor.paper==2)
	send(key.R)
	assert(upper.CFrame==base and not next(sim.papers))
	send(key.M)
	tap("left")
	tap("left")
	send(key.Space)
	assert(session.level.title=="Atrium")
	local size=camera.ViewportSize
	camera.ViewportSize=V2.new(1280,720)
	flow(80)
	local stream=view.slipstream
	local slot=stream.slots[1]
	assert(slot and #slot==14 and slot.root.Parent==view.folder and hud("Intercept").Visible)
	local initial=slot[4].CFrame
	local radius=view.hud.optic.pinchRadius
	local tip=stream.first.tip
	local rim=stream.first.folder.Rim
	assert(tip.Color==rim.Color and rim.Color.G>stream.first.folder.Edge.Color.G+.65)
	local hold=session.sim.worldTime
	tick(26)
	assert(session.sim.clock==0 and session.sim.worldTime==hold and initial==slot[4].CFrame)
	flow(9)
	assert(initial~=slot[4].CFrame and view.hud.optic.pinchRadius>radius)
	local delta=camera.CFrame:PointToObjectSpace(tip.Position)
	local pixels=-camera.ViewportSize.Y/(2*delta.Z*math.tan(math.rad(camera.FieldOfView*.5)))
	assert(view.hud.optic.pinchRadius-6>pixels*.22,"intercept markers overlap the tip")
	local shifted=slot[4].CFrame
	setMouse(V2.new(132,0))
	tick(3)
	assert(slot[4].CFrame==shifted and not hud("Intercept").Visible)
	setMouse(V2.new(-132,0))
	tick(3)
	assert(hud("Intercept").Visible)
	stream:render(1/pixels,true)
	assert(slot[8].Transparency==1 and slot[3].Transparency<1)
	if stream.slots[2] then assert(not stream.slots[2].root.Parent) end
	stream:render(1/pixels,false)
	assert(slot[8].Transparency<1 and slot[4].CFrame==shifted)
	send(key.R)
	assert(not slot.root.Parent)
	flow(80)
	assert(slot==stream.slots[1] and slot[4].CFrame==initial and #stream.slots<=2)
	camera.ViewportSize=size
	send(key.M)
	tap("left")
	tap("left")
	assert(session.index==1 and session.mode=="title")
	client.render=old
	print("Paper and pressure | actual input, hinge, lens clearance, stop, seek, lean, reuse and restart")
end
