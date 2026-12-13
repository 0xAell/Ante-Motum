local roblox = require("@lune/roblox")
local V, C = roblox.Vector3, roblox.CFrame
local level = {bounds={minX=-12,maxX=12,minZ=-12,maxZ=12},walls={}}

local function check(a, b, label)
	assert((a-b).Magnitude < .00025, label)
end

local function checkFloor(part,floor)
	local cf,size=part.CFrame,part.Size*.5
	local lift=math.abs(cf.RightVector.Y)*size.X
	for _,tip in {V.new(0,-size.Y,-size.Z),V.new(0,-size.Y,size.Z),V.new(0,size.Y,size.Z)} do
		assert((cf*tip).Y-lift>=floor-.0002,"Ruby tip entered its support")
	end
end

-- An asymmetric triangle makes the original half-pivot error visible.
-- Compare a 120 Hz fall onto a counter with a Retake that starts at rest.
local function tabletop(art,fragments,motion,host)
	local room={bounds=level.bounds,walls={{x=0,z=0,w=20,d=20,h=2}}}
	local fx=fragments.new(room,host,{})
	local a,b,c=V.new(-.46,4.4,0),V.new(-.63,3.82,0),V.new(.72,3.82,0)
	local center=(a+b+c)/3
	local tint=roblox.Color3.fromRGB(213,7,25)
	local function spawn(reverse)
		fx.born,fx.cut=0,if reverse then 0 else nil
		local shard
		art.triangle(a,b,c,function(size,cf)
			size=V.new(.082,size.Y,size.Z)
			if shard then
				fx:join(shard,cf,size,tint)
			else
				shard=fx:add(cf,size,tint,V.new(1,1,-2),V.new(5,-4,3),3,0,false,nil,motion)
				shard.tint,shard.hot=tint,roblox.Color3.fromRGB(255,63,51)
			end
		end)
		assert(shard.mate and shard.part.Size.Z<shard.mate.Size.Z)
		return shard
	end
	local function centroid(part)
		return part.CFrame*V.new(0,-part.Size.Y/6,part.Size.Z/6)
	end
	local f=spawn(false)
	local samples={}
	for i=0,160 do
		local t=i/120
		fx:render(t,true)
		checkFloor(f.part,2)
		checkFloor(f.mate,2)
		assert(f.part.Color==f.mate.Color)
		if i<=25 then
			local p,q=f.part,f.mate
			local actual=centroid(p):Lerp(centroid(q),q.Size.Z/(p.Size.Z+q.Size.Z))
			check(actual,center+f.velocity*t-V.yAxis*(14*t*t),"centroid drift")
		end
		samples[i]={f.part.CFrame,f.mate.CFrame,f.part.Color}
	end
	assert(f.fixed and math.abs(f.part.CFrame.RightVector.Y)>.999)
	assert(math.abs(f.part.CFrame.Position.Y-2.041)<.0002)
	fx:reset()
	f=spawn(true)
	for i=160,0,-2 do
		local t=i/120
		fx:render(t,true)
		local saved=samples[i]
		check(f.part.CFrame.Position,saved[1].Position,"Retake contact")
		check(f.mate.CFrame.Position,saved[2].Position,"Retake mate")
		assert(f.part.Color==saved[3] and f.part.Color==f.mate.Color)
		fx:render(t,true)
		assert(f.part.CFrame==saved[1] and f.part.Color==saved[3])
	end
	local hit=motion.hit
	local left,swing=motion:scatter(hit-V.xAxis,nil,V.zero,V.zero,0)
	local right,other=motion:scatter(hit+V.xAxis,nil,V.zero,V.zero,0)
	local large,slow=motion:scatter(hit+V.xAxis,nil,V.zero,V.zero,1)
	assert(left.X<0 and right.X>0 and swing:Dot(other)<0)
	assert(large.Magnitude<right.Magnitude and slow.Magnitude<other.Magnitude)
	fx:destroy()
end

-- Vary starting stride, height of the bench and incident angle.
-- Verify the most constrained folds at a full 120 Hz, including an
-- arm almost perpendicular to the wall and a knee crossing its ankle.
local function besideCover(actor,kind,collapse)
	local room={bounds=level.bounds}
	for _,i in {39,47,70,80,84} do
		room.walls={{x=0,z=-1.57,d=1.21,w=7,h=.88+(i%6)*.55},{x=2,z=0,d=8,w=2,h=4.5}}
		actor:pose(0,0,i*.314,i*.231,.8,0,kind,.14,.21,1)
		local event={id=i,x=-.09,y=if i%2==1 then 3.61 else 2.87,z=.28,pose={x=0,z=0},
			dx=math.sin(i*.765),dy=0,dz=-math.cos(i*.765)}
		local motion=collapse.new(room,actor.joints,event,1)
		local fall=assert(motion.fall)
		local prev={}
		for j=0,93 do
			local t=j/120
			local frames=motion:sample(t)
			for name,node in motion.nodes do
				if t>node.delay then continue end
				local p=frames[name].Position
				if prev[name] then assert((prev[name]-p).Magnitude<.21,name.." jumped") end
				prev[name]=p
				if t>.066 then
					for _,w in room.walls do
						assert(p.Y>w.h or math.abs(p.X-w.x)>.5*w.w or math.abs(p.Z-w.z)>.5*w.d,name.." crossed cover")
					end
				end
			end
		end
		local landed=motion:sample(fall.contact)
		assert(landed.Chest.Position.Y<.60 and math.abs(landed.Chest.UpVector.Y)<.01)
		assert(motion.nodes.Chest.delay==fall.contact and motion.nodes.FootL.delay>fall.contact)
	end
end

local function poseCheck(actor, motion)
	-- Reuse the source immediately. Its new pose must not leak into any
	-- part of the falling figure.
	actor:pose(3,4,1,0,0,0,"pistol",0,0,0)
	local saved = motion:sample(.137).Chest
	for _, t in {0,.017,.102,.206,.285,.398,.446,.52,.609,.74} do
		local pose = motion:sample(t)
		local planted = false
		for _, side in {"L","R"} do
			local thigh, shin, foot = pose["Thigh"..side], pose["Shin"..side], pose["Foot"..side]
			local upper, lower, palm = pose["UpperArm"..side], pose["Forearm"..side], pose["Hand"..side]
			check(thigh*V.new(0,-.465,0), shin*V.new(0,.425,0), "knee")
			check(shin*V.new(0,-.425,0), foot.Position, "ankle")
			check(upper*V.new(0,-.32,0), lower*V.new(0,.325,0), "elbow")
			check(lower*V.new(0,-.325,0), palm.Position, "wrist")
			local start = motion.start["Foot"..side]
			if start.Position.Y < .1321 then
				if not motion.fall or t<=.398 then assert(foot == start) end
				assert(math.abs(foot.Position.Y-.132)<.0002)
				if motion.fall then assert((thigh*V.new(0,-.465,0)).Y>.194) end
				planted = true
			end
		end
		assert(planted)
	end
	assert(saved == motion:sample(.137).Chest)
end

return function(workspace, scripts, loadModule, geometry)
	local art = loadModule(scripts.Art)
	local collapse = loadModule(scripts.BreakPose)
	local sentinel = loadModule(scripts.Sentinel)
	local fragments = loadModule(scripts.Fragments)
	local event = {id=3, x=0, y=3.62, z=.29, dx=0, dy=.01, dz=-1, pose={x=0,z=0}}
	sentinel.prepare()
	local builds = geometry.builds
	for _, kind in {"fists","prism","pistol"} do
		local actor = art.enemy(workspace,kind)
		for i = 0, 18 do
			actor:pose(0,0,i*.32,i*.19,.87,0,kind,.14,.21,1)
			local turn = collapse.new(level, actor.joints, event, 1)
			poseCheck(actor, turn)
			local head = turn.nodes.Head
			assert(not head.source and head.delay < turn.nodes.Chest.delay)
			assert(turn:hold("Head",head.origin.Position-V.zAxis) and not turn:hold("Head",head.origin.Position+V.zAxis))
		end
		if kind=="fists" or kind=="pistol" then besideCover(actor,kind,collapse) end
		actor:pose(0,0,0,0,0,0,kind,0,0,0)
		local line=table.clone(event)
		line.line=1
		assert(not collapse.new(level,actor.joints,line,1).fall)
		local tight={bounds={minX=-1,maxX=1,minZ=-1,maxZ=1},walls={}}
		assert(not collapse.new(tight,actor.joints,event,1).fall)
		local low = table.clone(event)
		low.x, low.y, low.z = -.33,.16,.24
		local strike = collapse.new(level, actor.joints, low, 1)
		assert(not strike.fall)
		assert(strike.nodes.FootL.split and strike.nodes.FootL.delay < strike.nodes.ShinL.delay)
		assert(strike.nodes.ThighR.delay < strike.nodes.Chest.delay)
		actor:destroy()
	end

	local host = roblox.Instance.new("Folder")
	host.Parent = workspace
	local cracks,flashes=0,0
	local fx=fragments.new(level,host,{
		land=function() end,
		separate=function(_,pos,grounded)
			assert(grounded and pos.Y<.6)
			cracks+=1
		end,
	},{
		floor=function(_,pos,dir,birth,now)
			assert(pos.Y<.6 and dir.Y==0 and birth<=now)
			flashes+=1
		end,
	})
	local function run(actor, skip, light, interrupt)
		local frames = {}
		local initial=flashes
		fx.limit = if light then 184 else 320
		actor:pose(0,0,.25,.4,.88,0,"prism",0,0,1,true)
		local motion = collapse.new(level, actor.joints, event, 1)
		fx.born = 0
		actor:fracture(function(cf, size, color, mate, second, name)
			local node = motion:hold(name, cf.Position)
			local piece = fx:add(cf,size,color,V.new(1,2,-1),V.new(.1,2,1),2,0,false,node,motion)
			if mate then fx:join(piece,mate,second,color) end
		end)
		motion:seams(fx,roblox.Color3.new(1,.9,.8))
		local function step(t) fx:render(t,skip) end
		local prev=0
		for _, t in {.089,.179,.241,.391,.583,.84,1.1} do
			if not skip then
				while prev+1/144 < t do
					prev += 1/144
					step(prev)
				end
			end
			step(t)
			local visible, moving = 0, 0
			for _, shard in fx.active do
				if shard.part.Transparency < .98 then visible += 1 end
				if shard.node then moving += 1 end
				if shard.ruby and not shard.node then
					checkFloor(shard.part,0)
					if shard.mate then checkFloor(shard.mate,0) end
				end
				table.insert(frames,shard.part.CFrame)
			end
			if t == .089 then
				assert(visible > 8 and moving > 40)
				assert((fx.surfaces>0) == (not light and sentinel.ready))
				if interrupt then break end
			elseif t==.583 then
				assert(fx.surfaces>0 or light or not sentinel.ready)
				assert(moving>0 and flashes==initial+1)
			elseif t>.8 then
				assert(fx.surfaces==0 and moving==0)
			end
			local count = cracks
			step(t)
			assert(cracks==count)
			prev=t
		end
		assert(flashes==initial+(if interrupt then 0 else 1))
		fx:reset()
		assert(fx.surfaces==0 and #host:GetChildren()==0 and #fx.spare==fx.count)
		for _, shard in fx.spare do assert(shard.Material==roblox.Enum.Material.SmoothPlastic) end
		return frames
	end
	local actor = art.enemy(workspace,"prism")
	run(actor,true,false,true)
	run(actor,true,true,true)
	local smooth = run(actor,false,false)
	local coarse = run(actor,true,false)
	assert(cracks == 1 and #smooth==#coarse)
	for i, frame in smooth do
		check(frame.Position,coarse[i].Position,"seek position")
		check(frame.LookVector,coarse[i].LookVector,"seek rotation")
	end
	run(actor,true,true)
	tabletop(art,fragments,collapse.new(level,actor.joints,event,1),host)
	actor:destroy()
	assert(geometry.builds==builds)
	sentinel.clear()
	local solid = art.enemy(workspace,"prism")
	run(solid,false,false)
	assert(cracks==2 and geometry.live==0)
	solid:destroy()
	fx:destroy()
	host:Destroy()
	print("Impact pose, planted support, joint release, interrupted motion, silent seek and low-memory shards verified")
	print("Ruby plates | opposing curls, shared centroid, both tips above the counter and Retake lighting verified")
end
