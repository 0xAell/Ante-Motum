-- Inspect the actual client meshes and screen projection, including the
-- instant of release. Nothing in these checks drives the aim from the HUD.
return function(session,camera,V2,key,device,keys,input,hud,tap,press,switch,tick,run,client,moveMouse,V3,angle)
	local view,render=nil,client.render
	client.render=function(self,...)
		view=self
		render(self,...)
	end
	local function send(code)
		switch(device.Keyboard)
		press(code)
		tick()
	end
	local function down(kind)
		switch(kind)
		press(nil)
	end
	local function up(kind)
		input.InputEnded:fire({UserInputType=kind})
	end
	local function grip()
		return camera.CFrame:ToObjectSpace(view.grip)
	end
	-- Test projected edges, since two endpoints outside the opening
	-- can still put the entire length of a bright jet through the dot.
	local function aperture()
		local aim=hud("Sight").Position
		local h=camera.ViewportSize.Y
		local offset=V2.new(aim.X.Offset,aim.Y.Offset)*(720/h)
		local scale=360/math.tan(math.rad(camera.FieldOfView*.5))
		local lo,hi,gap=math.huge,-math.huge,math.huge
		local count,visible=0,0
		local function edge(a,b)
			local d=b-a
			local t=math.clamp(-a:Dot(d)/math.max(.0001,d:Dot(d)),0,1)
			gap=math.min(gap,(a+d*t).Magnitude)
		end
		for _,f in view.flares do
			if not f.jet then continue end
			count+=1
			assert((f.mount-view.hands:muzzle()).Magnitude<.0001)
			local p=f.part
			if p.Transparency>.88 then continue end
			visible+=1
			local transform=camera.CFrame:ToObjectSpace(p.CFrame)
			local function corner(i,j,k)
				local v=transform*(p.Size*V3.new(i,j,k)*.5)
				local q=V2.new(v.X,-v.Y)*(-scale/v.Z)-offset
				lo,hi=math.min(lo,q.X),math.max(hi,q.X)
				return q
			end
			local a,b,c
			for i=-1,1,2 do
				local x,y,z=corner(i,-1,-1),corner(i,1,1),corner(i,-1,1)
				edge(x,y) edge(y,z) edge(z,x)
				if a then edge(x,a) edge(y,b) edge(z,c) end
				a,b,c=x,y,z
			end
		end
		assert(count<=(if view.lean then 8 else 14))
		if visible>0 then
			assert(hi-lo<475,"flare covered the view")
			assert(gap>9,"flare obscured the dot")
		end
		return visible
	end

	local size,pack=camera.ViewportSize,session.vault:pack()
	for _=1,3 do send(key.Right) end
	send(key.Space)
	local poses=0
	for _,id in {0,2,5} do
		for _,focus in {false,true} do
			local expected={}
			for _,rate in {240,120,60,30,144} do
				camera.ViewportSize=if rate==144 then V2.new(390,844) else size
				send(key.R) tick(4)
				if id~=0 then send(if id==5 then key.V else key.Two) tick(22) end
				if focus then down(device.MouseButton2) end
				tick(23)
				local prior=grip()
				down(device.MouseButton1)
				run.callback(1/rate)
				up(device.MouseButton1)
				assert(view.hands.frame==id and session.sim.shotsFired==1)
				for i=0,rate/5 do
					if i>0 then run.callback(1/rate) end
					local now=grip()
					local shown=aperture()
					if i==0 then
						assert(shown>2 and view.kick>0)
						assert(prior.LookVector.Unit:Dot(now.LookVector.Unit)>math.cos(math.rad(1.55)),"first frame wrist snap")
						assert((prior.Position-now.Position).Magnitude<.014,"first frame hand jump")
					elseif rate==240 then
						assert(prior.LookVector.Unit:Dot(now.LookVector.Unit)>math.cos(math.rad(7.1)),"abrupt hand turn")
					end
					if rate~=144 and i%(rate/30)==0 then
						local j=i/(rate/30)
						if rate==240 then expected[j]=now else
							local ref=expected[j]
							assert((ref.Position-now.Position).Magnitude<.0004 and (ref.LookVector-now.LookVector).Magnitude<.0004
								and (ref.UpVector-now.UpVector).Magnitude<.0004,
								"grip depends on display rate")
						end
					end
					if i/rate>=.05 then assert(view.kick==view.discharge.offset) end
					prior=now
					poses+=1
				end
				if focus then up(device.MouseButton2) end
			end
		end
	end
	camera.ViewportSize=size
	send(key.M) send(key.Left) send(key.Space)
	tick(4)
	keys[key.Space]=true tick(72) keys[key.Space]=nil tick(8)
	local sim=session.sim
	local cue=hud("Intercept")
	assert(cue.Visible and hud("Binding").Text=="FIRE TO INTERCEPT")
	local t=sim.worldTime
	moveMouse(V2.new(75,0)) tick()
	assert(not cue.Visible and sim.worldTime==t)
	moveMouse(V2.new(-75,0)) tick()
	assert(cue.Visible)
	down(device.MouseButton1) tick() up(device.MouseButton1)
	assert(not cue.Visible)
	tick(8)
	keys[key.Space]=true tick(8) keys[key.Space]=nil tick(6)
	local ring=view.interception
	assert(sim.clashes==1 and #ring.active==1 and #view.debris.active==8)
	local first,pose=ring.parts[1],ring.parts[1].CFrame
	assert(#ring.parts<=56 and #ring.parts>=20)
	tick(12)
	assert(first.CFrame==pose and ring.parts[1]==first)
	ring:render(sim.renderTime,true,false)
	assert(#ring.parts>0 and #ring.parts<=24)
	ring:render(sim.renderTime,false,false)
	assert(ring.parts[1]==first and first.CFrame==pose)
	keys[key.Space]=true tick(24) keys[key.Space]=nil
	assert(#ring.parts==0 and #ring.active==0 and not first.Parent)

	local tape=session.tape
	tape:begin()
	local take=tape.takes[1]
	assert(take and take.clash and tape:highlight(take))
	for _,aspect in {16/9,390/844} do
		local plan=angle.plan(sim,take,aspect)
		assert(plan and plan.arc)
		local prev
		for i=0,80 do
			local cf=angle.sample(plan,take.start+(take.finish-take.start)*i/80)
			assert(sim:clearView(cf.Position,plan.target))
			assert(cf.LookVector:Dot((plan.target-cf.Position).Unit)>.99999)
			if prev then assert(prev.LookVector:Dot(cf.LookVector)>.99) end
			prev=cf
		end
	end
	local pre=tape:sample(take.impact-take.start-.0001)
	local e=take.clash
	local a,b=pre.shots[e.shotId],pre.shots[e.id]
	assert(math.abs(a.z-e.az)<.012 and math.abs(b.z-e.bz)<.006)
	local post,events=tape:sample(.0002)
	assert(not post.shots[e.shotId] and not post.shots[e.id] and table.find(events,e))
	send(key.M) send(key.Left) send(key.Left)
	assert(session.index==1 and session.mode=="title" and camera.ViewportSize==size and session.vault:pack()==pack)
	client.render=render
	print("Intercept |",poses,"hand poses at 30–240 Hz, clear sight, frozen split, two budgets, both camera aspects and replay contact")
end
