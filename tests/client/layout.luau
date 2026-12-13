-- Check the main interactive rectangles after layout, in virtual pixels.
-- Exercise each transient layer on a frozen opening to exclude combat timing.
return function(gui,camera,session,tick,V2,switch,device)
	local function rect(p)
		local w,h = camera.ViewportSize.X,camera.ViewportSize.Y
		local size,pos = p.Size,p.Position
		local dx,dy = w*size.X.Scale+size.X.Offset,h*size.Y.Scale+size.Y.Offset
		local x = w*pos.X.Scale+pos.X.Offset-p.AnchorPoint.X*dx
		local y = h*pos.Y.Scale+pos.Y.Offset-p.AnchorPoint.Y*dy
		return x,y,x+dx,y+dy
	end
	local names = {"Minimal","Equipment","Night score","Instruction","Move","Destination","Register","Curator","Wing meter","Drop preview","Award"}
	local function audit(step)
		local objects = {}
		for _,surface in {gui.AnteMotumHUD,gui.AnteMotumControls.TouchControls} do
			if surface:IsA("GuiObject") and not surface.Visible then continue end
			for _,p in surface:GetChildren() do
				if p.Visible and (p:IsA("TextButton") or table.find(names,p.Name)) then table.insert(objects,p) end
			end
		end
		for i,p in objects do
			local x,y,r,b = rect(p)
			local size = camera.ViewportSize
			assert(x>=0 and y>=0 and r<=size.X and b<=size.Y, `{size} {p.Name} outside the screen`)
			for j=i+1,#objects do
				local q=objects[j]
				local l,t,u,v=rect(q)
				assert(l>=r-2 or u<=x+2 or t>=b-2 or v<=y+2,`{size} {step} {p.Name} overlaps {q.Name}`)
			end
		end
	end
	local sim,vault = session.sim,session.vault
	local recent,age,original = vault.recent,vault.age,camera.ViewportSize
	local other=sim.partner
	sim.partner={item=vault:get(2),ammo=7,refill=0}
	local _,actor = next(sim.enemies)
	local armor,stored,fan = actor.armor,sim.overprint,sim.corona
	local originalCantor,originalChord = actor.cantor,sim.chord
	local items = {vault:get(0),vault:get(2)}
	for _,d in items do d.note,d.grade,d.gain="MASTERY",2,2 end
	for _,size in {V2.new(390,844),V2.new(844,390),V2.new(1024,768),V2.new(360,780),V2.new(667,375),V2.new(568,320)} do
		camera.ViewportSize = size
		for _,step in {"play","charged","corona","boss","cantor","chime","award","second","exit"} do
			sim.phase = if step=="exit" then "exit" else "play"
			sim.exitTime = if step=="exit" then 0 else nil
			sim.overprint = step=="charged" or step=="boss"
			sim.corona = step=="corona" or step=="boss"
			actor.cantor = step=="cantor"
			actor.armor = if step=="boss" then 600 elseif actor.cantor then 400 else nil
			sim.chord = if step=="chime" then 1 else 0
			vault.recent = items
			vault.age = if step=="award" then 1 elseif step=="second" then 2.3 else 6
			tick()
			audit(step)
			if size.Y<560 and (step=="award" or step=="second" or step=="boss") then
				local clock=gui.AnteMotumHUD:FindFirstChild("Room clock",true)
				assert(clock.Parent.Visible and clock.Parent.Name==(if step=="boss" then "Curator" else "Award"))
			end
		end
	end
	-- Keep both gates, the seal count and the compact meter clear of
	-- each other on either side of the desktop layout breakpoint.
	switch(device.Keyboard)
	for _,size in {V2.new(390,844),V2.new(568,320),V2.new(779,390),V2.new(780,390),V2.new(1366,768)} do
		camera.ViewportSize=size
		tick()
		assert(gui.AnteMotumHUD.Minimal.Visible and gui.AnteMotumHUD.Register.Visible)
		assert(not gui.AnteMotumHUD.Equipment.Visible)
		audit("minimal exit")
	end
	switch(device.Touch)
	sim.phase,sim.exitTime,actor.armor,sim.overprint,sim.corona = "play",nil,armor,stored,fan
	actor.cantor,sim.chord = originalCantor,originalChord
	vault.recent,vault.age,camera.ViewportSize = recent,age,original
	sim.partner=other
	tick()
	print("Touch controls, awards, Cantor, chimes, Curator and exit layout fit six viewports from 568x320 to 1024x768")
end
