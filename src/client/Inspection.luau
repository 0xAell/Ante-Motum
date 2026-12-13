-- A voluntary look at a stopped moment. This is a local performance,
-- outside simulation and tape time. A live shot always takes priority.
local Inspection={}
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local Shoulder=require(script.Parent:WaitForChild("Shoulder"))
local Shell=require(script.Parent:WaitForChild("EmitterShell"))

-- Extremities of the visible silhouette, in the same coordinates as
-- the model. Project these instead of assuming a landscape viewport.
local profiles={
	[0]={duration=2.65, distance=1.64,
		V(0,-.25,-1.76),V(0,-.395,-1.76),V(0,.14,0),V(0,-.97,-.52),
		V(0,-.83,.48),V(0,-.13,1.43),V(0,-.7,1.47)},
	[2]={duration=2.08, distance=.89,
		V(0,0,-.87),V(0,-.34,-.87),V(0,.02,.13),V(0,-.75,.26),V(0,-.8,.02)},
	[5]={duration=2.44, distance=1.04,
		V(0,0,-1.11),V(0,-.42,-1.11),V(0,.02,.14),V(0,-.89,.29),V(0,-.89,0)},
}

local function ease(t,a,b)
	local u=math.clamp((t-a)/(b-a),0,1)
	return u*u*(3-2*u)
end

local function pose(state,camera)
	local profile=profiles[state.id]
	local pivot=Shell.style(state.id).display
	local u=state.time/profile.duration
	local swing=math.sin(math.pi*u)
	local wrist=ease(u,.265,.539)*(1-ease(u,.604,.874))
	local check=math.sin(math.pi*ease(u,.077,.29))
	local height=math.tan(math.rad(camera.FieldOfView*.5))
	local aspect=camera.ViewportSize.X/math.max(camera.ViewportSize.Y,1)
	local width=height*math.clamp(aspect,.34,1.86)
	local portrait=1-ease(aspect,.44,1.42)
	local tilt,yaw,roll
	if state.id==0 then
		tilt=-.198-.069*check+.115*wrist
		yaw=1.34+.158*check-.326*wrist-.072*u
		roll=.105+1.016*wrist-.197*check
	elseif state.id==2 then
		tilt=-.32+.164*check-.142*wrist
		yaw=1.54+.153*check-.654*wrist+.09*u
		roll=-.116+1.117*wrist+.221*check
	else
		tilt=-.287+.187*wrist-.116*check
		yaw=1.49-.816*wrist+.054*check
		roll=.173+.744*wrist-.329*check
	end
	local rotation=A(0,0,tilt-portrait*1.08)*A(0,yaw,0)*A(0,0,roll)
	local distance=profile.distance+.087*(1-swing)
	for _,point in ipairs(profile) do
		local p=rotation*(point-pivot)
		distance=math.max(distance,p.Z+math.max(.44,(math.abs(p.X)+.124)/(.89*width),(math.abs(p.Y)+.13)/(.81*height)))
	end
	local dip=.037*math.sin(u*math.pi*4)
	state.target=C(0,dip,-distance)*rotation*C(-pivot)
	state.flex=wrist
end

function Inspection.step(state,request,sim,camera,dt,audio,displayed)
	local id=if sim.weapon=="noon" then 5 elseif sim.item then sim.item.frame else 0
	-- The command takes effect on its original frame. Keep the outgoing
	-- inspection in its own hand until the draw takes it below the view.
	if state and sim.draw>0 then
		if displayed~=state.id then return nil end
		local pass=if sim.exchange then Shoulder.pass else Shoulder.quickPass
		local phase=(1-(sim.handDraw or sim.draw))/pass
		state.depart=state.depart or state.weight
		state.release=state.depart
		state.weight=state.depart*(1-ease(phase,0,1))
		return state
	end
	if not profiles[id] or sim.draw>0 or (state and state.id~=id) then return nil end
	local ready=not sim.marks and sim.winding==0 and (sim.ammo>0 or id==5)
		and sim.clock==0 and sim.speed<.01 and not sim.airborne and sim.zoom==0
		and not sim.aiming and sim.recovery<=0 and not sim.recall
	local profile=profiles[id]
	local eye=camera.CFrame
	if not state then
		if not request or not ready then return nil end
		state={id=id,time=0,weight=0,shots=sim.shotsFired,pattern=sim.weapon}
		audio:note("cloth",eye.Position,.91,.22,.267,-.52)
	elseif request or not ready or state.shots~=sim.shotsFired or state.pattern~=sim.weapon then
		state.release=state.release or state.weight
	end
	if state.release then
		local duration=if state.shots~=sim.shotsFired then .094 else .114
		state.out=(state.out or 0)+dt/duration
		if state.out>=1 then return nil end
		state.weight=state.release*(1-ease(state.out,0,1))
	else
		local before=state.time/profile.duration
		state.time+=dt
		local u=state.time/profile.duration
		if u>=1 then return nil end
		state.weight=ease(u,0,.175)*(1-ease(u,.805,1))
		if before<.157 and u>=.157 then
			audio:note("latch",eye*V(.37,-.23,-.86),if id==2 then 2.23 else 1.52,.18,.088,-.29)
		end
		if before<.318 and u>=.318 then
			audio:note("cloth",eye*V(-.35,-.27,-.94),.67,.135,.41,.25)
		end
		if before<.852 and u>=.852 then
			audio:note("air",eye.Position,1.13,.178,.223,-.67)
		end
	end
	if not state.release then pose(state,camera) end
	return state
end

return Inspection
