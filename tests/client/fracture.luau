local roblox = require("@lune/roblox")
local V, C = roblox.Vector3, roblox.CFrame
local level = {bounds={minX=-12,maxX=12,minZ=-12,maxZ=12},walls={}}

local function check(a, b, label)
	assert((a-b).Magnitude < .00025, label)
end

local function poseCheck(actor, motion)
	-- Reuse the source immediately. Its new pose must not leak into any
	-- part of the falling figure.
	actor:pose(3,4,1,0,0,0,"pistol",0,0,0)
	local saved = motion:sample(.137).Chest
	for _, t in {0,.017,.102,.206,.285,.398} do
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
				assert(foot == start)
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
		local low = table.clone(event)
		low.x, low.y, low.z = -.33,.16,.24
		actor:pose(0,0,0,0,0,0,kind,0,0,0)
		local strike = collapse.new(level, actor.joints, low, 1)
		assert(strike.nodes.FootL.split and strike.nodes.FootL.delay < strike.nodes.ShinL.delay)
		assert(strike.nodes.ThighR.delay < strike.nodes.Chest.delay)
		actor:destroy()
	end

	local host = roblox.Instance.new("Folder")
	host.Parent = workspace
	local cracks = 0
	local fx = fragments.new(level,host,{land=function() end, separate=function() cracks+=1 end})
	local function run(actor, skip, light, interrupt)
		local frames = {}
		fx.limit = if light then 184 else 320
		actor:pose(0,0,.25,.4,.88,0,"prism",0,0,1,true)
		local motion = collapse.new(level, actor.joints, event, 1)
		fx.born = 0
		actor:fracture(function(cf, size, color, mate, second, name)
			local node = motion:hold(name, cf.Position)
			local piece = fx:add(cf,size,color,V.new(1,2,-1),V.new(.1,2,1),2,0,false,node)
			if mate then fx:join(piece,mate,second,color) end
		end)
		motion:seams(fx,roblox.Color3.new(1,.9,.8))
		local function step(t) fx:render(t,skip) end
		local prev=0
		for _, t in {.089,.179,.241,.391,.583,1.1} do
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
				table.insert(frames,shard.part.CFrame)
			end
			if t == .089 then
				assert(visible > 8 and moving > 40)
				assert((fx.surfaces>0) == (not light and sentinel.ready))
				if interrupt then break end
			elseif t > .5 then
				assert(fx.surfaces==0 and moving==0)
			end
			local count = cracks
			step(t)
			assert(cracks==count)
			prev=t
		end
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
end
