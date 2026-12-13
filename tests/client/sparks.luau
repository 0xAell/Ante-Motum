-- Clock separation, camera-safe projection, geometry and bounded pools.
local roblox = require("@lune/roblox")
local V, C = roblox.Vector3, roblox.CFrame
return function(workspace, scripts, loadModule)
	local sparks = loadModule(scripts.Sparks)
	local r = {bounds={minX=-4,maxX=4,minZ=-6,maxZ=6},walls={{x=0,z=-.5,w=8,d=.5,h=6}}}
	local s = sparks.new(r,workspace)
	local e = {kind="kill", id=1, dx=0, dy=0, dz=-1, x=0,y=1,z=0, time=.01, critical=true}
	local function draw(dt,time,lean)
		s:advance(dt,lean)
		s:render(time)
		assert(#s.active<=(if lean then 24 else 64) and #s.pool+#s.active<=64)
		assert(#s.group:GetChildren()==#s.active)
		for _,p in s.active do
			local f=p.part.CFrame
			local tip=f*V.new(0,0,-p.part.Size.Z/2)
			assert(tip.Z>=-.2501 and tip.Y>=0 and tip.X>=-4 and tip.X<=4)
			assert(math.abs(f.UpVector.Magnitude-1)<1e-4)
		end
	end
	s:contact(e,.01)
	s:launch({id=4,gun="pulse"},V.new(0,1,2),-V.zAxis,roblox.Color3.new(1,1,1))
	draw(0,.01)
	local start = s.active[1].part.CFrame
	local count = #s.active
	assert(count>10 and s.active[count].launch)
	draw(.16,.01)
	assert(#s.active<count and #s.active>0 and s.active[1].part.CFrame==start)
	draw(.1,.01)
	assert(#s.moving==0)
	for i=1,18 do draw(1/120,.01+i/120) end
	s:reset()
	assert(#s.group:GetChildren()==0)
	-- Two nearby breaks share their accent. A parallel lane and a later
	-- contact must retain their own. A seek replays the same decisions.
	for _=1,2 do
		local nextHit=table.clone(e)
		assert(not s:contact(e,.01))
		nextHit.id,nextHit.time,nextHit.z=2,.126,4.1
		local n=#s.active
		assert(s:contact(nextHit,.126) and #s.active-n<=3)
		nextHit.id,nextHit.x=3,3.82
		assert(not s:contact(nextHit,.126))
		nextHit.id,nextHit.time=4,.41
		assert(not s:contact(nextHit,.41))
		s:reset()
	end
	s:contact(e,.01)
	draw(0,.01)
	assert(s.active[1].part.CFrame==start)
	for i=1,48 do
		e.id = i
		s:contact(e,.01)
		draw(0,.01,i>28)
	end
	draw(.5,.5,true)
	assert(#s.active==0 and #s.pool==64)
	-- New ground flashes share the same capped pool and reconstruct
	-- from the original shoulder contact, including on a silent seek.
	for _,lean in {true,false} do
		draw(0,1,lean)
		local p=V.new(0,.43,1)
		s:floor(p,V.xAxis,1,1.03)
		draw(0,1.03,lean)
		assert(#s.active==(if lean then 4 else 10))
		local first=s.active[1].part.CFrame
		draw(.5,1.03,lean)
		assert(#s.moving==0 and s.active[1].part.CFrame==first)
		draw(.5,1.4,lean)
		s:floor(p,V.xAxis,1,1.4)
		assert(#s.active==0)
		s:floor(p,V.xAxis,1,1.03)
		draw(0,1.03,lean)
		assert(s.active[1].part.CFrame==first)
		s:reset()
	end
	s:destroy()
	assert(#s.pool==0 and not workspace:FindFirstChild("Sparks"))

	local collection = loadModule(scripts.Collection)
	local screen=roblox.Instance.new("ScreenGui")
	local ui=collection.new(screen,function() end)
	local camera=workspace.CurrentCamera
	local viewport,old=camera.ViewportSize,camera.CFrame
	camera.CFrame=C.identity
	local sim={charge=0,solar=2,weapon="pulse",enemies={},phase="play",zoom=0,worldTime=1.4}
	local run={mode="play",level={volley=true}}
	for _,size in {roblox.Vector2.new(390,844),roblox.Vector2.new(568,320),roblox.Vector2.new(1280,720)} do
		camera.ViewportSize=size
		local batch={{kind="reset"}}
		for i=1,8 do
			table.insert(batch,{kind=if i == 3 then "shell" else "kill",
				x=0,y=0,z=-10,critical=i%2==1,damage=300})
		end
		run.fullHud=false
		ui:update(sim,camera,"keyboard",run,1/60,batch)
		assert(#ui.placed==1 and ui.placed[1].label.Text=="SHELL")
		run.fullHud=true
		for _=1,24 do
			ui:update(sim,camera,"keyboard",run,1/60,batch)
			table.clear(batch)
			assert(#ui.placed>=6)
			for i,a in ui.placed do
				assert(math.abs(a.x)>=a.w*.5+18 and a.label.Visible)
				for j,b in ui.placed do
					if i==j then continue end
					assert(math.abs(a.x-b.x)>(a.w+b.w)*.5 or math.abs(a.y-b.y)>(a.h+b.h)*.5)
				end
			end
		end
		ui:update(sim,camera,"keyboard",run,0,{{kind="reset"}})
		assert(#ui.placed==0)
	end
	camera.ViewportSize,camera.CFrame=viewport,old
	screen:Destroy()
	-- Capture a suspended wave, let it expire, then seek straight back.
	local wave=loadModule(scripts.Sunburst).new(workspace)
	local sun={id=1,birth=0,x=0,z=-4,y=2.82,delay=.055,duration=.18,fade=.12,radius=11,rim={}}
	for i=1,36 do
		sun.rim[i]={x=math.cos(i*math.pi/18),z=math.sin(i*math.pi/18),limit=if i==18 then .23 else 1}
	end
	wave:update({sun},.177,false)
	assert(#wave.pieces>60 and #wave.pool<=108)
	local poses={}
	for i,p in wave.pieces do
		poses[i]=p.CFrame
		assert(math.abs(p.CFrame.UpVector.Magnitude-1)<1e-4)
	end
	wave:update({sun},.177,false)
	for i,f in poses do assert(wave.pieces[i].CFrame==f) end
	wave:update({sun},.25,false)
	assert(wave.pieces[1].CFrame~=poses[1])
	wave:update(nil,.42,false)
	for _,p in wave.pool do assert(not p.Parent) end
	wave:update({sun},.177,false)
	assert(#wave.pieces==#poses)
	for i,f in poses do assert(wave.pieces[i].CFrame==f) end
	wave:update({sun,sun},.17,true)
	assert(#wave.pieces>0 and #wave.pieces<=42)
	local arc={time=.125,points={{x=-2,y=3,z=4},{x=0,y=3,z=6},{x=2,y=3,z=4}}}
	wave:update(nil,.34,false,arc)
	local frozen={}
	for i,p in wave.pieces do frozen[i]=p.CFrame end
	assert(#frozen==60)
	wave:update(nil,.34,true,arc)
	assert(#wave.pieces==18)
	wave:update({sun},.28,true,arc)
	assert(#wave.pieces<=42 and #wave.pieces>18)
	wave:update(nil,.85,false,arc)
	assert(#wave.pieces==0)
	wave:update(nil,.34,false,arc)
	for i,p in frozen do assert(wave.pieces[i].CFrame==p) end
	assert(#wave.pool<=108)
	wave:destroy()
	assert(#wave.pool==0)
	print("Spark contacts, Sunburst, pause, seek, reduced budget and simultaneous readouts verified")
end
