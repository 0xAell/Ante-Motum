-- The ten gold facets are reused as the starting poses of the splinters.
-- Only the small central crystal is a target. All motion after release
-- runs on the same clock and inside the same budget as shattered glass.
local shared=game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum")
local Trace=require(shared:WaitForChild("Trace"))
local Crown={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local amber,brass,ivory,ink=rgb(255,170,24),rgb(222,104,13),rgb(255,247,194),rgb(47,31,18)
local radius=Trace.crownRadius
local rim={}
local tilt=C(0,-.072,0)*A(.255,0,0)
for i=1,10 do
	rim[i]=tilt*A(0,(i-.5)*math.pi/5,0)*C(0,0,-.54)
end
local size=V(.293,.076,.091)
local diamond=A(0,0,math.pi/4)
local function placeGem(add,group,name,scale,depth,tint,hot)
	local w=scale*radius
	local p=add(group,name,V(w,w,depth*radius),diamond,tint)
	if hot then p.Material=Enum.Material.Neon end
	p.CastShadow=false
end

function Crown.attach(add,group)
	for i,cf in rim do
		local part=add(group,"Halo",size,cf,if i%5==0 then ivory else amber)
		part.Material,part.CastShadow=Enum.Material.Neon,false
	end
	-- Nested facets read from either side, including on a bank shot.
	placeGem(add,group,"Crown",1.59,1.37,ink,false)
	placeGem(add,group,"Amber",1.27,1.46,amber,true)
	placeGem(add,group,"Light",.64,1.50,ivory,true)
end

function Crown.pose(floor,armored)
	return floor*C(0,Trace.crownHeight(armored),0)
end

local halfTurn=A(math.pi,0,0)
local up=Vector3.yAxis
function Crown.release(debris,event)
	local ring=event.haloPose
	local origin=C(ring.x,ring.y,ring.z)*A(0,-ring.yaw,0)
	local push=V(event.dx,event.dy,event.dz)
	local direct=event.crown
	local rng=Random.new(7193+event.id*73)
	local previous=debris.born
	-- Start slightly apart so time can stop on the exact instant of
	-- contact and the gap between the pieces is already visible.
	debris.born=event.time-(if direct then .029 else .021)
	for i,localFrame in rim do
		local frame=origin*localFrame
		local radial=frame.LookVector
		local side=frame.RightVector
		local spin=side*rng:NextNumber(6,14)+radial*rng:NextNumber(-11,11)
		local v=if direct then radial*rng:NextNumber(7,12)+side*3+push*2+up*rng:NextNumber(2,7)
			else radial*rng:NextNumber(2,5)+push*3.8+up*rng:NextNumber(-2,2)
		local color=if i%2==0 then amber else brass
		local f=debris:add(frame,size,color,v,spin,rng:NextNumber(.64,1.1))
		if debris.limit>=200 or i%2==0 then debris:join(f,frame*halfTurn,size,color) end
		f.tint,f.hot=color,if direct then ivory else amber
	end
	-- Scatter the two halves of the gem down opposite sides of the mask.
	for sign=-1,1,2 do
		local v=origin.RightVector*(sign*4.9)+push*2-up*(if direct then 8 else 4)
		local frame=origin*diamond*(if sign<0 then halfTurn else CFrame.identity)
		local f=debris:add(frame,V(.19,.30,.26),amber,v,V(sign*15,6,3),.69)
		f.tint,f.hot=brass,ivory
	end
	debris.born=previous
end

return Crown
