-- Walk and run share a distance clock but use different arcs. Exercise
-- both masks and both feet across a wrap, then seek back without blending.
local function checkMasks(art, geometry, host)
	local peaks = {}
	for kind, mask in {prism = "PrismMask", fists = "JackalMask"} do
		local actor = art.enemy(host, kind)
		local part = actor.model[mask]
		assert(part:IsA("MeshPart") and not actor.model:FindFirstChild("Head"))
		local bind, saved
		local peak = 0
		local support = {}
		for i = 0, 320 do
			local d = i / 50
			actor:pose(0, -d, 0, d, 0, 0, kind, 0, .11, 1, false, 0, true)
			local localMask = actor.joints.Head.frame:ToObjectSpace(part.CFrame)
			bind = bind or localMask
			assert((localMask.Position - bind.Position).Magnitude < 1e-4)
			assert(localMask.LookVector:Dot(bind.LookVector) > .99999)
			if i == 100 then saved = part.CFrame end
			local contacts = 0
			for _, suffix in {"L", "R"} do
				local foot = actor.model["Foot" .. suffix]
				local bottom = math.huge
				for _, v in geometry:shape(foot).v do
					bottom = math.min(bottom, foot.CFrame:PointToWorldSpace(v).Y)
				end
				assert(bottom > -.0002, "toe under floor")
				if math.abs(foot.CFrame.UpVector.Z) < 1e-5 then
					assert(bottom < .0002)
					if support[foot] then assert((foot.Position - support[foot]).Magnitude < .0001) end
					support[foot] = foot.Position
					contacts += 1
				else
					support[foot] = nil
				end
				peak = math.max(peak, actor.joints["Foot" .. suffix].frame.Position.Y)
			end
			assert(contacts > 0)
		end
		peaks[kind] = peak
		actor:pose(0, -2, 0, 2, 0, 0, kind, 0, .11, 1, false, 0, true)
		assert(saved == part.CFrame)
		local tips = 0
		actor:fracture(function(frame, _, tint)
			if frame.Position.Y > actor.joints.Head.frame.Position.Y + .25 and tint.B > .9 then tips += 1 end
		end)
		assert(tips == (if kind == "prism" then 3 else 0))
		actor:destroy()
	end
	assert(peaks.fists > peaks.prism + .2)
	print("Prism and Jackal masks tracked, fractured and replayed with distinct planted gaits")
end

return checkMasks
