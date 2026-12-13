-- Run a complete shift through the packaged controls. Use all three
-- input devices in the same drawer, including a narrow touch screen.
return function(session,camera,V2,key,device,keys,hud,tap,press,switch,tick,keyboardFrame,pilot)
	local original=camera.ViewportSize
	camera.ViewportSize=V2.new(1280,720)
	local function send(k,d)
		switch(d or device.Keyboard)
		press(k)
		tick()
	end
	local v=session.vault
	send(key.M)
	send(key.G)
	send(key.V)
	assert(v.file and hud("Personnel").Visible and not hud("Loadout").Visible)
	send(key.Eight)
	assert(v.file==8 and hud("Pin card").Text:find("LOCKED"))
	send(key.Return)
	assert(v.open and v.pinned==0)
	send(key.DPadRight,device.Gamepad1)
	assert(v.file==1 and hud("Benefit").Text=="LAST BUS")
	send(key.ButtonB,device.Gamepad1)
	assert(not v.open and not v.file)
	send(key.V)
	for digit in ("0001522509"):gmatch(".") do tap(digit) end
	tap("load")
	for i,door in {1,2,1,2,1} do
		assert(session.level.floor==i)
		if i==1 or i==4 then
			assert(session.mode=="concourse" and session.shift.concourse.platform==(i==4))
			send(key.ButtonA,device.Gamepad1)
			assert(session.shift.concourse.read)
			send(key.ButtonA,device.Gamepad1)
			assert(session.mode=="play" and session.sim.worldTime==0 and session.sim.shotsFired==0)
		end
		if i==5 then
			assert(not v.cards[1] and session.level.pass.id==1 and session.level.pass.loan)
			switch(device.Keyboard)
			tick(115)
			assert(hud("Instruction").Visible and hud("Controls").Text:find("CARD ON LOAN"))
			local viewport=camera.ViewportSize
			switch(device.Touch)
			tick(123)
			for _,size in {V2.new(320,568),V2.new(375,667),V2.new(390,844),V2.new(568,320)} do
				camera.ViewportSize=size
				tick()
				local band=hud("Instruction")
				local bottom=size.Y+band.Position.Y.Offset
				assert(band.Visible and hud("Controls").Text:find("CARD ON LOAN"))
				assert(bottom<size.Y/2-24 or bottom-band.Size.Y.Offset>size.Y/2+24)
			end
			switch(device.Keyboard)
			camera.ViewportSize=viewport
			tick(60)
			assert(hud("Controls").Text:find("OPTIONAL STAMP"))
		end
		for attempt=0,18 do
			if session.mode=="dead" then send(key.R) end
			for n=0,1450 do
				if session.mode~="play" then break end
				keyboardFrame(pilot(session,n,60,attempt*.45,door))
			end
			table.clear(keys)
			keyboardFrame(0,0,session.yaw,{},false)
			if session.mode=="turn" or session.mode=="clear" then break end
			if session.mode=="play" then send(key.R) end
		end
		if i<5 then
			assert(session.mode=="turn" and not v.receipt)
			tick(15)
		else
			assert(session.mode=="clear" and v.receipt.id==1)
			tick(30)
			tap("skip")
			tick(36)
		end
	end
	assert(session.mode=="results" and hud("File reward").Visible and hud("File reward").Text:find("LAST BUS"))
	assert(session.busMask==1 and hud("Last bus").Text:find("1 OF 8") and hud("primary").Text:find("IVO"))
	send(key.N)
	assert(v.file==1 and hud("Personnel").Visible and hud("Stamped").Text:find("/ 5"))
	local stamp=v.cards[1]
	assert(stamp~=nil)
	switch(device.Touch)
	camera.ViewportSize=V2.new(390,844)
	tick(20)
	assert(hud("Drawer").Position.Y.Offset>hud("Stock").Size.Y.Offset)
	for id=8,1,-1 do
		tap("file:"..id)
		assert(v.file==id and #hud("Label"):GetChildren()>0)
	end
	tap("Pin card")
	assert(not v.open and session.mode=="results" and v.pinned==1 and hud("File reward").Text:find("PINNED"))
	send(key.Space)
	assert(session.mode=="concourse" and session.shift.concourse.id==2)
	send(key.ButtonY,device.Gamepad1)
	assert(session.level.case.id==2 and session.level.pass.id==1 and session.sim.passLeft>=1)
	assert(hud("Pinned card").Visible and hud("Pinned card").Text=="01 x"..session.sim.passLeft)
	local frozen=session.sim.worldTime
	send(key.ButtonSelect,device.Gamepad1)
	send(key.ButtonL1,device.Gamepad1)
	assert(v.file==1 and hud("Pin card").Text:find("UNPIN"))
	send(key.ButtonA,device.Gamepad1)
	assert(v.pinned==0 and not v.open and session.level.pass.id==1 and session.sim.worldTime==frozen)
	send(key.M)
	local saved=session.savedShift
	switch(device.Touch)
	tap("vault")
	tap("cards")
	tap("file:1")
	assert(hud("revisit").Visible)
	tap("revisit")
	assert(session.codeInput=="0001522509" and session.savedShift==saved)
	tap("load")
	send(key.R)
	assert(not hud("Pinned card").Visible)
	assert(session.level.case.id==1 and not session.level.pass and session.shift.score==0 and v.cards[1]==stamp)
	camera.ViewportSize=original
	switch(device.Keyboard)
	tick()
	print("Personnel | five floors, clock-out, all eight tabs, portrait, gamepad, pin, unpin and confirmed revisit")
end
