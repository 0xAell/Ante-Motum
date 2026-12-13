-- Exercise the live art bindings from the Rojo place, including the
-- unprivileged path, a cancelled bake and every high-detail silhouette.
local roblox = require("@lune/roblox")
local V, C = roblox.Vector3, roblox.CFrame

return function(workspace, scripts, loadModule, geometry)
	local art = loadModule(scripts.Art)
	local shell = loadModule(scripts.EmitterShell)
	local function exercise(id)
		local rig = art.hands(workspace, id)
		local model = rig.model
		local parts = model:GetChildren()
		assert(#parts < 220)
		local function pose(zoom, ammo, recharge, width, hot)
			rig:pose(C.new(), "pulse", 0, 0, 0, 0, false, width or 1, 0, ammo, hot, zoom, recharge or 0, 0)
			local sum, n, lit, strips = V.zero, 0, 0, 0
			for _, part in parts do
				if part.Name == "Sightline" then
					sum += part.Position
					n += 1
				elseif part.Name == "Readout" then
					strips += 1
					if part.Color.R > .15 or part.Color.G > .15 then lit += 1 end
				end
			end
			assert(n == 2 and strips == 14)
			assert(lit == (if ammo == 8 then 13 elseif ammo == 7 then 9 else 12))
			return sum / n
		end
		local hip = pose(0, 8)
		assert(hip.X > .5 and hip.Y < 0 and rig:muzzle().Z < -1.5)
		local lens = model.Glass.Transparency
		assert(model.Foil.Position.Y < -20)
		local function aligned(width)
			local eye = pose(1, 7, 0, width, true)
			assert(math.abs(eye.X) < .0001 and math.abs(eye.Y) < .0001 and eye.Z < -.5)
			assert(model.Glass.Transparency > lens and model.Foil.Position.Y > -1)
			assert(model.Ring.Material == roblox.Enum.Material.Neon)
		end
		aligned(.49)
		aligned(1)
		local dial = model["Flux dial"].Position
		pose(1, 0, .5)
		assert(model.Ring.Material == roblox.Enum.Material.SmoothPlastic)
		assert((model["Flux dial"].Position - dial).Magnitude > .1)
		pose(1, 0, 1)
		assert((model["Flux dial"].Position - dial).Magnitude < .0001)
		assert(#model:GetChildren() == #parts)
		rig:destroy()
	end

	geometry.limit = 0
	shell.request(0)
	assert(not shell.get(0))
	exercise(0)
	shell.clear()
	geometry.limit = nil
	geometry.pauseAt = geometry.builds + 1
	local request = coroutine.create(function() shell.request(1) end)
	assert(coroutine.resume(request) and not shell.get(1) and geometry.live == 1)
	shell.clear()
	assert(coroutine.resume(request) and geometry.live == 0 and not shell.get(1))
	geometry.pauseAt = nil

	local start = geometry.builds
	for id = 0, 4 do
		shell.request(id)
		local record = assert(shell.get(id))
		assert(record.faces > 1000 and record.faces < 12000)
		exercise(id)
		shell.request(id)
		assert(record == shell.get(id))
	end
	assert(geometry.builds == start + 5 and geometry.live == 5)
	shell.clear()
	assert(geometry.live == 0)
	print("Five emitter shells and solid fallback align in both aspect ratios, count down and recover without rebaking")
end
