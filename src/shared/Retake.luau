-- A Retake forks the existing tape. Only the last fraction of a room
-- second needs full state. All earlier frames remain pose-only.
local Lens = if script then require(script.Parent:WaitForChild("Lens")) else require("./Lens")
local Handling = if script then require(script.Parent:WaitForChild("Handling")) else require("./Handling")
local Retake = {}
local limit = 16

-- Copy a graph, not a tree. Rays from one fan share a single reward
-- and trigger entry, and both grips reference the original item records.
local function copy(source, seen)
	if seen[source] then return seen[source] end
	local result = table.clone(source)
	seen[source] = result
	for key, value in source do
		if type(value) == "table" then result[key] = copy(value, seen) end
	end
	return result
end

local function save(sim)
	local shared = {[sim.level] = sim.level, [sim.nodes] = sim.nodes}
	-- Pile locations and the impulses already recorded are immutable.
	if sim.paperDesks then shared[sim.paperDesks]=sim.paperDesks end
	if sim.papers then shared[sim.papers]=sim.papers end
	if sim.drafts then shared[sim.drafts]=sim.drafts end
	if sim.item then shared[sim.item] = sim.item end
	if sim.partner then shared[sim.partner.item] = sim.partner.item end
	return copy(sim, shared)
end

local ledger = {"points", "multiplier", "chainTime", "last", "high", "lastGain"}

function Retake.start(run)
	run.retake, run.waiting, run.rescued = nil, nil, false
	run.history = if run.level.volley then {index = 0} else nil
end

function Retake.capture(run, slot)
	local history, sim = run.history, run.sim
	if not history or not slot or sim.phase ~= "play" then return end
	local last = history[history.index]
	if last and sim.worldTime - last.sim.worldTime < 1/30 - 1e-7 then return end
	local saved = {sim = save(sim), slot = slot, frame = run.tape.frames[slot]}
	if run.shift then
		for _, key in ledger do saved[key] = run.shift[key] end
	end
	history.index = history.index % limit + 1
	history[history.index] = saved
end

function Retake.offer(run, x, z, flow, low)
	local history, sim = run.history, run.sim
	run.history = nil
	if not history or (run.shift and sim.folds == 0) then return end
	local shot = sim.loss == "shot"
	local best, distance = nil, math.huge
	for i = 1, limit do
		local point = history[i]
		-- A very long turn can overwrite an old frame even on a stopped clock.
		if not point or run.tape.frames[point.slot] ~= point.frame then continue end
		if run.shift and point.sim.folds == 0 then continue end
		local lead = sim.worldTime - point.sim.worldTime
		if lead < .18 or lead > .64 then continue end
		local score = math.abs(lead - (if shot then .34 else .43))
		-- Prefer a visible red shot to a slightly earlier empty room.
		if shot and not point.sim.shots[sim.fatal.id] then score += .12 end
		if score < distance then best, distance = point, score end
	end
	if best then
		run.retake = {target = best, lead = sim.worldTime - best.sim.worldTime,
			input = {x=x, z=z, flow=flow, low=low, id=sim.fatal.id, owner=sim.fatal.owner}}
	end
end

function Retake.begin(run)
	local take = run.retake
	local tail = run.tape.frames[run.tape.tail]
	take.span = tail.t - take.target.frame.t
	if take.span>1.08 then take.bias = .09/take.span end
	take.length = math.clamp(.31 + .59 * take.span, .49, .72)
	take.fall = 1 - math.exp(-run.age * 6)
	take.yaw, take.pitch = run.yaw, run.pitch
	-- Last Hit can finish looking over a shoulder. In that case,
	-- turn once by the shortest arc instead of replaying the scan.
	if take.bias or take.yaw~=tail.yaw or take.pitch~=tail.pitch then
		take.turn = (take.target.frame.yaw - take.yaw + math.pi) % (2 * math.pi) - math.pi
	end
end

function Retake.step(run)
	local take, tape = run.retake, run.tape
	local t = math.clamp(run.age / take.length, 0, 1)
	local u = t * t * (3 - 2 * t)
	local fresh = take.progress == nil
	take.progress = u
	local point = take.target
	if t < 1 then
		local frame, events = tape:reverse(point, u, fresh, take.bias)
		if take.turn then
			frame.yaw = take.yaw + take.turn * u
			frame.pitch = take.pitch + (point.frame.pitch - take.pitch) * u
		end
		return frame, events
	end
	local sim = point.sim
	run.sim, run.yaw, run.pitch = sim, point.frame.yaw, point.frame.pitch
	run.waiting, run.rescued, run.pending, run.retake = take.input, true, false, nil
	if run.shift then
		for _, key in ledger do run.shift[key] = point[key] end
		sim.folds -= 1
		if sim.folds == 0 then sim.anchor = nil end
	end
	-- The end of the film is exactly a simulation sample. Remove the
	-- subframe lag so a moving player cannot jump back on the first tick.
	sim.previousX, sim.previousZ, sim.previousEye, sim.previousFeet = sim.x, sim.z, sim.eye, sim.feet
	sim.renderX, sim.renderZ, sim.renderEye = sim.x, sim.z, sim.eye
	sim.clock, sim.sustained, sim.aiming, sim.blend = 0, false, false, 1
	sim.previousTime, sim.renderTime = sim.worldTime, sim.worldTime
	return sim, tape:branch(point.slot)
end

-- Let the player study the threat and change focus. A direction, Flow
-- or Duck held through the loss must first change to restart the clock.
function Retake.hold(run, dt, x, z, flow, low, actions, held, dir)
	local prior = run.waiting
	if not prior then return false end
	-- Allow a held analog stick to drift without spending the pause.
	local slack = if prior.x==0 and prior.z==0 then .015 else .15
	local moved = (x~=0 or z~=0) and ((x-prior.x)^2 + (z-prior.z)^2 > slack^2)
	if moved or (flow and not prior.flow) or (low and not prior.low) or held or #actions > 0 then
		run.waiting = nil
		return false
	end
	if x == 0 and z == 0 then prior.x, prior.z = 0, 0 end
	if not low then prior.low = false end
	if not flow then prior.flow = false end
	local sim = run.sim
	sim.zoom = Lens.sample(sim, dt, sim.handRemainder)
	local frame = if sim.weapon=="noon" then 5 elseif sim.item then sim.item.frame else 0
	Handling.look(sim.handling, dt, dir, frame)
	sim.handPose = Handling.sample(sim.handling, sim.handRemainder * 120)
	return true
end

return Retake
