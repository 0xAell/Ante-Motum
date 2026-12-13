-- Compare the sight against the actual tick, including contact ordering.
local Combat=require("../src/shared/Combat")
local Scenario=require("./support/Scenario")
local forward={x=0,y=0,z=-1}
local flow={x=0,z=0,flow=true}
local function create()
	local map=Scenario.level()
	map.volley=true
	map.waves={{{x=17,z=-23,gun="pistol"}}}
	local s=Combat.new(map)
	s:drainEvents()
	return s
end
local function add(s,id,x,y,z,dx,dz)
	local shot={id=id,x=x,y=y,z=z,dx=dx,dy=0,dz=dz,hostile=true}
	s.shots[id]=shot
	return shot
end
local function frontal(s,z)
	return add(s,99,0,s.eye,z,0,1)
end
local function fire(s,dir,rate)
	assert(s:act("primary",dir))
	Scenario.run(s,.27,flow,rate)
	local found
	for _,event in s:drainEvents() do
		if event.kind=="clash" then
			assert(event.id and event.shotId and event.travel>0)
			found=found or event
		end
	end
	return found
end

-- No assistance is applied. A crossing shot can meet the central ray
-- even though aiming at its current position would miss it.
local checks=0
for _,rate in {20,30,60,144,240} do
	for _,distance in {2,5,9,16,22} do
		for _,side in {-1,0,1} do
			for _,errorY in {0,.25,.29} do
				local s=create()
				local t=distance/95
				local dx,dz=side*.8,if side==0 then 1 else .6
				local shot=add(s,77,-31*t*dx,s.eye+errorY,-distance-31*t*dz,dx,dz)
				local cue=s:interception(forward)
				assert(cue==s:interception(forward) and #s:drainEvents()==0)
				assert(s.shots[77]==shot and s.worldTime==0 and s.ammo==8)
				local event=fire(s,forward,rate)
				assert((cue~=nil)==(event~=nil) and (event~=nil)==(errorY<.27))
				if event then
					assert(event.id==77 and event.incomingX==dx and event.incomingZ==dz)
					assert(s.overprint and s.ammo==8 and s.charge==2 and s.clashes==1)
				end
				checks+=1
			end
		end
	end
end

for _,z in {-3,-9,-11} do
	-- Test both flights and the tiny gap between them at the intercept.
	local s=create()
	s.level.walls={{x=0,z=z,w=9,h=6,d=.04}}
	frontal(s,-12)
	assert(not s:interception(forward) and not fire(s,forward,60))
end
do
	local s=create()
	s.panes={{x=0,z=-3,w=9,h=5,d=.04}}
	local near=frontal(s,-12)
	assert(s:interception(forward)==near and fire(s,forward,60))
	assert(not next(s.panes))
end
do
	local s=create()
	local near=frontal(s,-10)
	local earlier=add(s,101,0,s.eye,-3,0,-1)
	earlier.hostile=false
	assert(not s:interception(forward))
	s.shots[101]=nil
	assert(s:interception(forward)==near)
	local first=add(s,100,0,s.eye,-7,0,1)
	assert(s:interception(forward)==first)
	assert(fire(s,forward,60).id==first.id)
end
do
	local s=create()
	local red=frontal(s,-12)
	local e=Scenario.only(s.enemies)
	e.x,e.z=0,-4
	assert(not s:interception(forward))
	s.overprint=true
	assert(s:interception(forward)==red)
	local event=fire(s,forward,60)
	assert(event.piercing and s.kills==1 and s.clashes==1)
end
do
	local s=create()
	frontal(s,-10)
	s.surges={{x=0,z=-9,y=5,half=2,speed=4,birth=0,duration=1}}
	assert(not s:interception(forward))
	s.surges=nil
	assert(s:interception(forward))
	s.shots[99].z=-1
	assert(not s:interception(forward) and not fire(s,forward,60) and s.phase=="dead")
end
do
	local s=create()
	local shot=frontal(s,-7)
	for key,value in {ammo=0,draw=.12,marks={},recovery=.05,winding=1,phase="dead"} do
		local old=s[key]
		s[key]=value
		assert(not s:interception(forward))
		s[key]=old
	end
	s.weapon,s.solar="noon",0
	assert(not s:interception(forward))
	s.solar=1
	assert(s:interception(forward)==shot)
	s.level.volley=false
	assert(not s:interception(forward))
end
do
	local s=create()
	assert(s:act("prism"))
	local ray={}
	s:fanRay(forward,-1,ray)
	local intercept=add(s,91,ray.x*9,s.eye,ray.z*9-9/95*31,0,1)
	assert(not s:interception(forward) and s:interception(ray)==intercept)
	assert(fire(s,forward,60).id==91 and s.shotsFired==1)
end
print("Interception |",checks,"moving encounters plus glass, cover, first contact, piercing, Prism and ready states verified")
