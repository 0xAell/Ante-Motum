-- The clock stores one impulse for each pile of forms. Sheet poses are
-- sampled from it, so a stop, rewind or seek needs no particle history.
local Trace=if script then require(script.Parent:WaitForChild("Trace")) else require("./Trace")
local Paper={}
local abs,min,max=math.abs,math.min,math.max
local exp,sin,cos=math.exp,math.sin,math.cos
local slab=Trace.slab
local clearance=.88
Paper.count=4

-- Keep the counter layout identical in the scene and the simulation.
-- On the clock desk the stack must clear the punch and its token.
function Paper.layout(level)
	local desks={}
	if not level.scene then return desks end
	for i,w in level.walls do
		if w.h>=3.6 or w.w<2.1 or w.d<1.55 then continue end
		local seat=level.seal
		local stamped=seat and seat.x==w.x and seat.z==w.z
		if stamped and w.w<4.8 then continue end
		local offset=if stamped then w.w/2-.84 elseif w.w>3.1 then min(w.w*.207,1.86) else 0
		local x=w.x-offset
		table.insert(desks,table.freeze({index=i,x=x,y=w.h,z=w.z,yaw=.17}))
	end
	return table.freeze(desks)
end

local function cross(p,x,z,vx,vz,pad)
	local left,right=slab(x-p.x,vx,-p.w*.5-pad,p.w*.5+pad)
	local front,back=slab(z-p.z,vz,-p.d*.5-pad,p.d*.5+pad)
	local enter=max(0,left,front)
	return if enter<=min(right,back,1) then enter else math.huge
end

-- Test the finite segment that survived collisions, including either
-- half of a bank shot. A sheet never opens through an intact screen.
function Paper.sweep(sim,shot,vx:number,vy:number,vz:number,emit): ()
	local span=vx*vx+vy*vy+vz*vz
	if span<1e-12 then return end
	local reach=if shot.overprint or shot.gun=="noon" then 3.55 else 2.78
	for i,p in sim.paperDesks do
		if sim.papers[i] then continue end
		local x,z=shot.x-p.x,shot.z-p.z
		if abs(x)>reach+abs(vx) or abs(z)>reach+abs(vz) then continue end
		local y=shot.y-p.y-.15
		local dot=x*vx+y*vy+z*vz
		local t=math.clamp(-dot/span,0,1)
		x,y,z=x+vx*t,y+vy*t,z+vz*t
		local gap=x*x+y*y+z*z
		if gap>=reach*reach then continue end
		if Trace.solidAt(sim.level,p.x,p.y+.15,p.z,x*.999,y*.999,z*.999)<math.huge then continue end
		local blocked,panes=false,0
		for j,screen in sim.panes do
			if cross(screen,p.x,p.z,x,z,0)<1 then
				blocked=true
				break
			end
			panes=bit32.bor(panes,bit32.lshift(1,j-1))
		end
		if blocked then continue end
		-- Push away from the flight line and carry some of its forward
		-- motion. A shot directly overhead spreads to both sides.
		local side=math.clamp(x*shot.dz-z*shot.dx,-1,1)
		local dx,dz=shot.dx*.72-shot.dz*side,shot.dz*.72+shot.dx*side
		if dx*dx+dz*dz<.001 then dx,dz=0,-1 end
		local impulse=table.freeze({
			time=sim.worldTime,angle=math.atan2(dx,-dz),side=side,
			seed=(shot.id*83+i*151)%211/211,panes=panes,
			hard=shot.overprint or shot.gun=="noon" or false,
		})
		local nextState=table.clone(sim.papers)
		nextState[i]=impulse
		sim.papers=table.freeze(nextState)
		sim.paperLeft-=1
		emit(sim,"paper",p.x,p.y+.15,p.z,{id=i})
	end
end

-- The sheet follows a straight horizontal corridor with a little sway.
-- Reserve the full corner radius while planning, including at the walls.
local function limit(level,p,motion,dx,dz)
	local bounds=level.bounds
	local _,tx=slab(p.x,dx,bounds.minX+clearance,bounds.maxX-clearance)
	local _,tz=slab(p.z,dz,bounds.minZ+clearance,bounds.maxZ-clearance)
	local stop=min(1,tx,tz)
	for i,w in level.walls do
		if i~=p.index then stop=min(stop,cross(w,p.x,p.z,dx,dz,clearance)) end
	end
	for i,w in level.panes or {} do
		if bit32.btest(motion.panes,bit32.lshift(1,i-1)) then
			stop=min(stop,cross(w,p.x,p.z,dx,dz,clearance))
		end
	end
	return max(0,stop)
end

local function height(path,t)
	return path.start+path.lift*(1-exp(-path.drag*t))-path.terminal*t
end

-- Solve the descending contact once. A short throw stays on the desk.
-- Longer throws have to clear the edge before gravity takes them below it.
function Paper.path(level,p,motion,i:number)
	local u=(motion.seed+i*.618034)%1
	local fan=(i-2.5)*(.79-.29*abs(motion.side))
	local angle=motion.angle+fan+(u-.5)*.27
	local forward=if motion.hard then 1.18 else 1
	local distance=(3.55+1.95*u)*forward
	local dx,dz=sin(angle)*distance,-cos(angle)*distance
	local span=limit(level,p,motion,dx,dz)
	local desk=level.walls[p.index]
	local _,tx=slab(p.x-desk.x,dx,-desk.w/2-clearance,desk.w/2+clearance)
	local _,tz=slab(p.z-desk.z,dz,-desk.d/2-clearance,desk.d/2+clearance)
	local landed=min(tx,tz)>span*.81
	if landed then
		local _,mx=slab(p.x-desk.x,dx,-desk.w/2+.72,desk.w/2-.72)
		local _,mz=slab(p.z-desk.z,dz,-desk.d/2+.72,desk.d/2-.72)
		span=max(0,min(span,mx,mz))
	end
	local drag=4.9+1.36*u
	local terminal=25/drag
	local speed=(16.9+u*6.6-i*1.08)*forward
	local path={
		start=p.y+.058+.019*(Paper.count-i),base=if landed then p.y+(if span*distance<1.25 then .052 else .01)+i*.012 else .007+i*.007,
		delay=motion.time+(i-1)*.031,dx=dx*span,dz=dz*span,drag=drag,terminal=terminal,
		lift=(speed+terminal)/drag,spin=(if i%2==1 then 1 else -1)*(2.15+3.5*u),seed=u,
		sway=min(.138,span*.46),duration=0,range=0,
	}
	local lo,hi=.22,3
	for _=1,15 do
		local mid=(lo+hi)/2
		if height(path,mid)>path.base then lo=mid else hi=mid end
	end
	path.duration=(lo+hi)/2
	path.range=1/(1-exp(-3.61*path.duration))
	return path
end

-- Pitch and curl come out of phase as the sheet stalls and reverses.
-- The two halves flatten against their support, never tumbling through it.
function Paper.sample(p,path,now:number)
	local age=math.clamp(now-path.delay,0,path.duration)
	local u=age/path.duration
	local w=(1-exp(-3.61*age))*path.range
	local y=if u>=1 then path.base else height(path,age)
	local floor=if w<.81 then p.y+.04 else path.base
	local flex=min(1,age*11,(1-u)*6,max(0,(y-floor-.012)*1.16))
	local phase=age*(11.4+2.4*path.seed)+path.seed*math.pi
	local pitch=flex*(.81*sin(phase)+.32*sin(phase*.52))
	local roll=flex*(.79*cos(phase*.77)+.48*sin(phase*1.37))
	local curl=flex*(.26*cos(phase)+.13*sin(2*phase))
	local yaw=p.yaw+path.spin*(w*.57+u*.43)
	local drift=path.sway*flex*sin(phase*.91)
	return p.x+path.dx*w+drift,y,p.z+path.dz*w-drift*.58,pitch,yaw,roll,curl
end
return Paper
