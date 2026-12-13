-- Check the real title transition rather than constructing a second
-- presentation beside the room. The visit has no combat HUD or tape.
return function(session,workspace,gui,camera,V2,key,device,keys,hud,press,switch,tick,input,signalFor)
	local original=camera.ViewportSize
	local function send(k)
		press(k)
		tick()
	end
	assert(session.mode=="concourse")
	local visit=session.shift.concourse
	assert(visit.file==session.level.case and not visit.read)
	assert(hud("Lift destination").Text:find("PAYROLL") and hud("Lift destination").Text:find("1 OF 5"))
	local scene=workspace.AnteMotumScene
	local hall=scene.Returns
	local shutter
	local copies=0
	for _,p in hall:GetDescendants() do
		if p:IsA("BasePart") then
			assert(not p.CanTouch and not p.CanCollide and not p.CanQuery and p.Anchored)
			if p.Name=="Shutter" and p.CFrame.X>0 then shutter=p end
			if p.Name=="Cheek" then copies+=1 end
		end
	end
	assert(copies==2 and shutter.Size.Y>3 and hall:FindFirstChild("Overcoat"))
	assert(hud("Speaker").Text=="MARA VALE" and hud("Message").Text==visit.lines[1])
	assert(not scene:FindFirstChild("Payroll") and session.sim.worldTime==0)
	local function checkPocket()
		for _,p in hall:GetChildren() do
			if p.Name=="Car door" or p.Name=="Return stripe" or p.Name=="Sight glass" or p.Name=="Footplate" then
				assert(math.abs(p.CFrame.X)+p.Size.X*.5<3.04,p.Name)
			end
		end
	end
	checkPocket()
	local head=hall.Cheek.CFrame
	local controls=gui.AnteMotumControls.TouchControls
	for _,size in {V2.new(320,568),V2.new(390,844),V2.new(568,320),V2.new(844,390),V2.new(1024,768)} do
		switch(device.Touch)
		camera.ViewportSize=size
		tick(3)
		local plate=hud("Conversation")
		assert(controls.Visible and controls.primary.Text=="USE" and not controls.aim.Visible and not controls.throw.Visible)
		local pw,ph=plate.Size.X.Offset,plate.Size.Y.Offset
		local margin=-plate.Position.Y.Offset
		assert(pw>=300 and ph>75 and ph+margin<size.Y*.57)
		assert(math.tan(math.rad(camera.FieldOfView)/2)*size.X/size.Y*12.6>7.25)
		if margin<120 then
			local left=(size.X-pw)/2+plate.Position.X.Offset
			assert(left>=119 and left+pw<size.X-98)
		end
	end
	assert(hall.Cheek.CFrame~=head)
	local function use()
		local touch={UserInputType=device.Touch}
		signalFor(controls.primary):fire(touch)
		tick()
		input.TouchEnded:fire(touch)
	end
	use()
	assert(visit.read and hud("Message").Text==visit.lines[1])
	tick(24)
	assert(shutter.Size.Y>3.4 and hud("Message").Text==visit.lines[1])
	checkPocket()
	tick(13)
	assert(shutter.Size.Y<3 and shutter.Size.Y>.2)
	local position,elapsed=camera.CFrame,visit.elapsed
	input.WindowFocusReleased:fire()
	tick(34)
	assert(camera.CFrame==position and visit.elapsed==elapsed)
	input.WindowFocused:fire()
	tick(26)
	assert(hud("Message").Text==visit.lines[2])
	assert(shutter.Size.Y<.1 and not session.pending and not session.sim.paid)
	checkPocket()
	assert(controls.throw.Visible and controls.throw.Text=="BELL" and hall["Coat pass"].Transparency==1)
	local keyY=hall["Bell button"].CFrame.Y
	local touch={UserInputType=device.Touch}
	signalFor(controls.throw):fire(touch)
	tick(6)
	input.TouchEnded:fire(touch)
	assert(visit.turn==1 and hud("Speaker").Text=="COPY 014" and controls.throw.Text=="NEXT")
	assert(hall["Bell button"].CFrame.Y<keyY-.07)
	local left,right
	for _,p in hall:GetChildren() do
		if p.Name=="Desk lamp" then
			if p.CFrame.X>0 then right=p else left=p end
		end
	end
	local on,off=right.Color,left.Color
	assert(on~=off)
	switch(device.Keyboard)
	send(key.Q)
	assert(hud("Speaker").Text=="MARA VALE" and right.Color==off and left.Color~=off)
	send(key.Q)
	tick(47)
	assert(visit.turn==3 and hud("Action").Text:find("BACK") and hall["Coat pass"].Transparency==0)
	local replied,hired,at=visit.caption,visit.hiredAt,visit.time
	send(key.M)
	assert(session.mode=="title" and session.savedShift.concourse==visit and not scene.Parent)
	-- Temporarily use fixed shifts so the packaged client constructs each
	-- physical notice as well as the silent copy machine at the last stop.
	local originalShift=session.savedShift
	local shift=session.night
	-- An open lift used to pass through this wave from Ivo's window.
	session.savedShift=shift.load(shift.revisit(2))
	send(key.N)
	send(key.Space)
	tick(62)
	send(key.Q)
	tick(31)
	local function waving(side)
		for _,p in workspace.AnteMotumScene.Returns:GetChildren() do
			if p.Name=="Finger" and p.CFrame.X*side>0 and p.CFrame.Y>4.52 and p.Transparency==0 then return true end
		end
		return false
	end
	assert(waving(1))
	send(key.Q)
	tick(34)
	assert(waving(-1))
	send(key.M)
	local evidence={"Dispatch print","Coffee stain","Drawing","Cable","Dispatch print","Film leader","Roll call","Unsigned"}
	for i=1,9 do
		local set=shift.load(shift.revisit(math.min(i,8)))
		if i==9 then set.number,set.clears=41,40 else set.number+=3 end
		session.savedShift=set
		send(key.N)
		local room=workspace.AnteMotumScene.Returns
		local v=set.concourse
		assert(v and (if i==9 then v.final else v.platform))
		if i<9 then
			assert(hud("Lift destination").Text:find("4 OF 5"))
			assert(room:FindFirstChild("Dispatch board") and room:FindFirstChild(evidence[i]))
		else
			assert(not room:FindFirstChild("Cheek") and room:FindFirstChild("Chair back"))
			assert(hud("Chapter").Text:find("18:01"))
		end
		local copy,blind
		for _,p in room:GetChildren() do
			if p:IsA("BasePart") and p.CFrame.X>0 then
				if p.Name=="Carbon paper" then copy=p end
				if p.Name=="Shutter" then blind=p end
			end
		end
		switch(device.Gamepad1)
		send(key.ButtonA)
		tick(61)
		assert(v.read and (copy.CFrame.Y>4)==(i<8))
		assert(hud("Message").Text==v.lines[2])
		tick(86)
		assert((blind.Size.Y>3)==(i~=9) and copy.CFrame.Y<3)
		send(key.ButtonL2)
		assert(v.turn==1 and hud("Action").Text:find("LT NEXT") and hud("Message").Text==v.caption)
		if v.voice=="wire" then
			assert(hud("Speaker").Text:find("LINE") and room["Line lamp"].Color~=off)
		end
		send(key.ButtonB)
		assert(session.mode=="title")
		switch(device.Keyboard)
	end
	session.savedShift=originalShift
	send(key.N)
	assert(session.mode=="concourse" and session.shift.concourse==visit)
	assert(hud("Message").Text==replied and visit.time==at and visit.hiredAt==hired)
	assert(workspace.AnteMotumScene.Returns["Coat pass"].Transparency==0)
	send(key.Q)
	assert(hud("Message").Text==visit.lines[2])
	camera.ViewportSize=original
	keys[key.W]=true
	for _=1,260 do
		tick()
		if session.mode=="play" then break end
		assert(session.sim.worldTime==0 and session.tape.duration==0)
	end
	keys[key.W]=nil
	assert(session.mode=="play" and session.sim.worldTime==0 and session.sim.shotsFired==0)
	assert(not workspace.AnteMotumScene:FindFirstChild("Returns") and not session.shift.concourse)
	assert(controls.primary.Text=="FIRE" and controls.aim.Visible and controls.throw.Text=="BANK")
	print("Returns window | copy, bell, staff lamps, waving hands, door pockets, menu resume and walking into play")
end
