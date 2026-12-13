-- Exercise the departing vehicle without relying on a hosted server.
return function(game,scripts,loadModule,r)
	local Room=loadModule(scripts.Room)
	local LastBus=loadModule(scripts.LastBus)
	local Card=loadModule(game:GetService("ReplicatedStorage").AnteMotum.Timecard)
	local function build()
		local hall=r.Instance.new("Model")
		hall.Parent=game:GetService("Workspace")
		local add,letter=Room.fixtures(hall)
		local update=LastBus.build(add,letter,{time=0})
		local count=0
		for _,p in hall:GetDescendants() do
			if p:IsA("BasePart") then
				assert(p.Anchored and not p.CanTouch and not p.CanCollide and not p.CanQuery and not p.CastShadow)
				assert(p.CFrame.X+.5*p.Size.Z< -12,p.Name)
				count+=1
			end
		end
		assert(count<=145,"Bus and lane exceed part budget")
		return hall,update
	end
	local hall,update=build()
	local function text(name)
		return hall[name]:FindFirstChildWhichIsA("TextLabel",true).Text
	end
	assert(text("Route blind")=="18:02   LAST BUS" and text("Staff service")=="OFFICE OF HOURS")
	local bus,door,stripe=hall["Last bus"],hall["Boarding door"],hall["Wheel stripe"]
	local stop,open,mark=bus.CFrame,door.CFrame,stripe.CFrame
	local windows={}
	for i=1,8 do windows[i]=hall["Seat "..Card.file(i).desk] end
	local dark=windows[1].Color
	update(5,129)
	for i,w in windows do assert((w.Color~=dark)==(i==1 or i==8)) end
	update(40,251)
	assert(windows[3].Color==dark and bus.CFrame==stop and door.CFrame==open)
	update(40,255)
	for _,w in windows do assert(w.Color~=dark) end
	update(41.7,255)
	assert(door.CFrame~=open and bus.CFrame==stop)
	update(43,255)
	local early=stop.Z-bus.CFrame.Z
	assert(early>0 and early<2 and stripe.CFrame~=mark)
	local tyre=hall["Bus tyre"]
	local stripeDirection=stripe.CFrame.UpVector
	assert(math.abs(stripeDirection.Y-math.cos(early/(tyre.Size.Y/2)))<1e-4)
	assert(math.abs(stripeDirection.Z+math.sin(early/(tyre.Size.Y/2)))<1e-4)
	local fixed=stripe.CFrame
	update(43,255)
	assert(stripe.CFrame==fixed)
	update(44,255)
	assert(stop.Z-bus.CFrame.Z>early*2)
	update(99,255)
	assert(bus.CFrame.Z< -39 and math.abs(bus.CFrame.X-stop.X)<1e-4)
	-- A visitor joining a full server sees the same departure sampled
	-- at their own clock. Large jumps and small frames agree.
	local again,arrive=build()
	arrive(0,255)
	for i=1,90 do arrive(i/30,255) end
	assert(again["Wheel stripe"].CFrame==fixed)
	local returned,resume=build()
	resume(0,255,3)
	assert(returned["Wheel stripe"].CFrame==fixed)
	resume(5,255,8)
	assert(returned["Last bus"].CFrame==bus.CFrame)
	returned:Destroy()
	hall:Destroy()
	again:Destroy()
	-- The real desk keeps the lift available, points left as seats fill
	-- and restores the destination without moving the player's camera.
	local shared=game:GetService("ReplicatedStorage").AnteMotum
	local Relief=loadModule(shared.Relief)
	local Concourse=loadModule(scripts.Concourse)
	local rider=loadModule(scripts.DeparturesClient).new()
	local root=r.Instance.new("Folder")
	local camera={ViewportSize=r.Vector2.new(320,568)}
	local cues={}
	local function visit()
		local stop=Relief.enter(loadModule(shared.NightShift).new(845))
		local view=Concourse.new(stop,root,nil,{title="Payroll",floor=1})
		local note=view.audio.note
		function view.audio:note(kind,position,...)
			if position.X< -15 then table.insert(cues,kind) end
			return note(self,kind,position,...)
		end
		return view,stop
	end
	local view,stop=visit()
	local function desk(dt,mask)
		stop:step(dt,0,0,0,0,{})
		view:renderDesk(camera,"touch",dt>0,mask,rider)
		return view.folder.Returns.Seats:FindFirstChildWhichIsA("TextLabel",true).Text
	end
	assert(desk(.1,254):find("7 / 8"))
	local eye=camera.CFrame
	assert(desk(.1,255)=="ALL ABOARD" and view.floor.Text:find("LEAVING"))
	for _=1,9 do desk(.1,255) end
	assert(camera.CFrame==eye and #cues==1 and cues[1]=="air")
	local before=rider.elapsed
	desk(0,255)
	assert(rider.elapsed==before)
	view:destroy()
	view,stop=visit()
	for _=1,52 do desk(.1,255) end
	assert(desk(.1,255)=="DEPARTED" and view.floor.Text:find("PAYROLL"))
	assert(#cues==2 and cues[2]=="latch" and camera.CFrame==eye)
	local downStreet=view.folder.Returns["Last bus"].CFrame.Z
	view:destroy()
	view,stop=visit()
	assert(desk(.1,255)=="DEPARTED" and view.folder.Returns["Last bus"].CFrame.Z<downStreet)
	for _=1,18 do desk(.1,255) end
	assert(#cues==2 and view.folder.Returns["Last bus"].CFrame.Z< -39)
	view:destroy()
	root:Destroy()
	print("Last bus | lights, doors, wheel roll, pauses, reentry, departure cues and lift sign verified")
end
