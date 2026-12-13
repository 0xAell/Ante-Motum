-- One collision check per hostile flight. A shot can be close to the
-- optical axis and still be outside a portrait or zoomed-in view.
local function onScreen(v,halfWidth,halfHeight)
	return v.Z < -.25 and math.abs(v.X) <= -v.Z*halfWidth and math.abs(v.Y) <= -v.Z*halfHeight
end

local function read(sim,camera,shots,counter)
	local lens,size=camera.CFrame,camera.ViewportSize
	local halfHeight=math.tan(math.rad(camera.FieldOfView*.5))
	local halfWidth=halfHeight*size.X/math.max(1,size.Y)
	local alert,alertTime,offscreen=nil,math.huge,false
	local function consider(v,time,visible)
		-- Save the single arrow for a threat the player cannot see.
		-- A visible flank can still earn it if nothing is out of frame.
		if visible and (offscreen or math.abs(v.X)+math.abs(v.Y)<=-v.Z*.45) then return end
		local outside=not visible
		if outside==offscreen and time>=alertTime then return end
		local axis=Vector2.new(v.X,-v.Y+math.max(0,v.Z))
		if axis.Magnitude>.001 then
			alert,alertTime,offscreen=axis.Unit,time,outside
		end
	end

	local closest,range,opening=nil,23,false
	local incoming=nil
	local first=math.huge
	for _,shot in sim.shots do
		if not shot.hostile then continue end
		local time=sim:threat(shot)
		if not time and shot~=counter then continue end
		local drawn=shots[shot.id]
		local position=if drawn then drawn.tip.Position else Vector3.new(shot.x,shot.y,shot.z)
		local v=lens:PointToObjectSpace(position)
		local visible=onScreen(v,halfWidth,halfHeight)
		if time then
			if time<first or (time==first and incoming and shot.id<incoming.id) then
				first,incoming=time,shot
			end
			consider(v,time,visible)
		end
		-- Reject offscreen tips before ranking. A closer shot around
		-- the corner must not take the brackets off a head-on shot.
		if not visible or (counter and shot~=counter) then continue end
		local delta=position-lens.Position
		local distance=delta.Magnitude
		if distance>range or delta.X*shot.dx+delta.Z*shot.dz>=0 then continue end
		closest,range=v,distance
		opening=shot.danger~=nil and not shot.passed and not (shot.volley and shot.volley.spent)
			and sim.worldTime-shot.danger<=.43
	end
	for _,enemy in sim.enemies do
		if enemy.windup<=.12 or not sim:chargeThreat(enemy) then continue end
		local v=lens:PointToObjectSpace(Vector3.new(enemy.x,3.35,enemy.z))
		local delay=(1-enemy.windup)*sim.windupTime[enemy.gun]
		if enemy.gun~="fists" then delay+=v.Magnitude/sim.incomingSpeed end
		consider(v,delay,onScreen(v,halfWidth,halfHeight))
	end
	return alert,closest,opening,incoming
end

return read
