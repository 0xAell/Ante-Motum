-- The sight reports only the first visible contact at the current pose.
-- Check its prediction against the actual unassisted shot in a static lane.
local Combat=require("../src/shared/Combat")
local Vault=require("../src/shared/Vault")
local S=require("./support/Scenario")
local still,flow={x=0,z=0},{x=0,z=0,flow=true}

local function encounter(frame,shield,blocked)
	local map=S.level()
	map.volley=true
	map.waves={{{x=0,z=-11,gun="pistol",halo=shield},{x=0,z=-17,gun="pistol"}}}
	map.panes={{x=0,z=-4,w=4,h=6,d=.1}}
	if blocked then map.walls={{x=0,z=-7,w=4,h=5,d=.04}} end
	local s=Combat.new(map)
	if frame==5 then
		assert(s:act("noon"))
		S.run(s,.3,still)
	else
		s:equip(Vault.item(frame,0),true)
	end
	s:drainEvents()
	return s
end

for frame=0,5 do
	for _,shield in {false,true} do
		for _,height in {2.55,3.79} do
			local s=encounter(frame,shield)
			local a=math.atan2(height-s.eye,11)
			local aim={x=0,y=math.sin(a),z=-math.cos(a)}
			local line,contact=s:alignment(aim)
			local precise=height>3
			local halo=shield and not (precise and (frame==2 or frame==5))
			assert(line==0 and contact==(if halo then "halo" elseif precise then "precision" else "body"))
			assert(select(2,s:alignment({x=1,y=0,z=0}))==nil)
			assert(select(2,encounter(frame,shield,true):alignment(aim))==nil)
			assert(s.shotsFired==0 and s.worldTime==0 and #s:drainEvents()==0)
			assert(s:act("primary",aim))
			local shot=S.only(s.shots)
			S.close(shot.dx,aim.x)
			S.close(shot.dy,aim.y)
			S.close(shot.dz,aim.z)
			S.run(s,.25,flow)
			assert(s.halos==(if halo then 1 else 0))
			assert(s.kills==(if halo then 0 else 1))
			assert(s.criticals==(if precise and not halo then 1 else 0))
		end
	end
end

local s=encounter(0,true)
s.overprint=true
local count,contact=s:alignment({x=0,y=0,z=-1})
assert(count==2 and contact=="body")
print("Sight colors match 24 contacts and respect cover, glass, charge and exact shot direction")
