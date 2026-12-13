-- A gate only accepts a fresh press once the last threat has passed.
-- The face is in the XY plane. The exact same diamonds drive the art,
-- the sight and the route choice, including from a steep angle.
local Trace=if script then require(script.Parent:WaitForChild("Trace")) else require("./Trace")
local Gate={height=4.56,radius=1.08,core=.35,returnTime=.24}
local EPS=1e-7

function Gate.safe(sim,level)
	if sim.phase~="exit" or not (level or sim.level).volley or sim.gateShot or next(sim.enemies) then return false end
	for _,shot in sim.shots do
		if shot.hostile then return false end
	end
	return true
end

function Gate.ready(sim)
	if not Gate.safe(sim) or sim.marks or sim.burst or sim.draw>0 or sim.winding>0 or sim.recovery>EPS then return false end
	if sim.weapon=="noon" then return (sim.zenith or sim.solar)>0 end
	return sim.ammo>0 or (sim.chord==3 and sim.weapon=="pulse")
end

-- Glass along this segment can still shatter. A wall in front of
-- the centre should never hide a clear corner, or the reverse.
local function hit(sim,door,dx:number,dy:number,dz:number)
	local t=(door.z-sim.z)/dz
	if t<.6 then return nil end
	local x,y=sim.x+dx*t,sim.eye+dy*t
	local margin=math.abs(x-door.x)+math.abs(y-Gate.height)
	if margin>Gate.radius+EPS then return nil end
	if Trace.solidAt(sim.level,sim.x,sim.eye,sim.z,x-sim.x,y-sim.eye,door.z-sim.z)<math.huge then return nil end
	-- A Cantor can leave playable chimes in front of an exit.
	-- A press on one of them still belongs to the current room.
	for _,note in sim.chimes do
		local px,py,pz=sim.chimePosition(note,sim.worldTime)
		local ax,ay,az=px-sim.x,py-sim.eye,pz-sim.z
		local along=math.clamp((ax*dx+ay*dy+az*dz)/(dx*dx+dy*dy+dz*dz),0,t)
		if (ax-along*dx)^2+(ay-along*dy)^2+(az-along*dz)^2<=.53^2 then return nil end
	end
	return t,margin<=Gate.core+EPS
end

function Gate.aim(sim,dir)
	if dir.z>=-EPS or not Gate.ready(sim) then return nil end
	local level=sim.level
	if level.gates then
		for i,door in level.gates do
			local t,center=hit(sim,door,dir.x,dir.y,dir.z)
			if t then return i,center,t end
		end
	else
		local t,center=hit(sim,level.exit,dir.x,dir.y,dir.z)
		if t then return 1,center,t end
	end
	return nil
end

function Gate.launch(sim,dir)
	local door,center,t=Gate.aim(sim,dir)
	if not door then return nil end
	local vx,vy,vz=dir.x*t,dir.y*t,dir.z*t
	local distance=math.sqrt(vx*vx+vy*vy+vz*vz)
	local frame=if sim.weapon=="noon" then 5 elseif sim.item then sim.item.frame else 0
	return {
		door=door,center=center,power=center and sim.level.gatePower==true,
		frame=frame,gun=sim.weapon,focus=sim.zoom,
		dx=vx/distance,dy=vy/distance,dz=vz/distance,
		length=distance,duration=math.clamp(distance/108,.085,.37),
	}
end

-- Called on the same clock as every other moving object. The gate
-- supplies the light, so this final press never spends a cell, changes
-- precision credit or consumes a pattern stored for the next room.
function Gate.step(sim,cutGlass,event)
	local shot=sim.gateShot
	local age=sim.worldTime-shot.time
	local prev=sim.previousTime-shot.time
	local span=shot.duration
	if prev<span and next(sim.panes) then
		local start=shot.length*math.max(0,prev/span)
		local travel=shot.length*math.min(1,age/span)-start
		cutGlass(sim,shot.x+shot.dx*start,shot.y+shot.dy*start,shot.z+shot.dz*start,
			shot.dx*travel,shot.dy*travel,shot.dz*travel,0)
	end
	if prev<span and age>=span then
		event(sim,"unlock",shot.x+shot.dx*shot.length,shot.y+shot.dy*shot.length,shot.z+shot.dz*shot.length,
			{door=shot.door,power=shot.power})
	end
	if age+EPS>=span+Gate.returnTime then Gate.finish(sim,shot.door,event) end
end

function Gate.finish(sim,index,event)
	sim.phase,sim.clock,sim.speed,sim.exitChoice="won",0,0,index
	sim.burst=nil
	event(sim,"won",sim.x,sim.eye,sim.z,{door=index})
end

return Gate
