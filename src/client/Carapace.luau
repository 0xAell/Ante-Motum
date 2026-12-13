-- An extra layer is carried on the chest, inside the silhouette.
-- There is no target here. Even a graze anywhere else breaks the shell.
local Carapace={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local claret,ruby,flare=rgb(116,3,19),rgb(235,7,25),rgb(255,66,61)
local white=rgb(255,200,166)

function Carapace.attach(add,group)
	for _,side in {-1,1} do
		local edge=C(side*.36,.13,-.04)*A(.18,-.3*side,.26*side)
		add(group,"Red shell",V(.32,.66,.53),edge,claret,"WedgePart")
		add(group,"Red shell",V(.33,.54,.52),edge*C(0,.05,.025)*A(math.pi,0,0),ruby,"WedgePart")
		for _,sign in {-1,1} do
			local frame=C(.236*side,.05,sign*.29)*A(0,-.23*sign*side,.38*side)
			local p=add(group,"Fault",V(.515,.052,.046),frame,flare)
			p.Material,p.CastShadow=Enum.Material.Neon,false
		end
	end
end

-- Two short fans of slivers peel away at the exact point of contact.
-- No mesh or live rig is needed to seek back to the moment of impact.
function Carapace.release(debris,event)
	local direction=V(event.dx,event.dy,event.dz).Unit
	local origin=V(event.x,event.y,event.z)
	local basis=CFrame.lookAt(origin,origin+direction,if math.abs(direction.Y)>.95 then Vector3.xAxis else Vector3.yAxis)
	local rng=Random.new(312+event.id*29)
	local born=debris.born
	debris.born=event.time-.024
	for i=1,12 do
		local side=if i<=6 then -1 else 1
		local a=(i%6-2.5)*.29+rng:NextNumber(-.07,.07)
		local cf=basis*A(0,0,a)*C(.085*side,0,0)
		local size=V(.031,.067,rng:NextNumber(.105,.247))
		local color=if i%3==0 then claret elseif i%2==0 then ruby else flare
		local v=cf.RightVector*side*rng:NextNumber(4,10)+Vector3.yAxis*2-direction*rng:NextNumber(1,5)
		local f=debris:add(cf,size,color,v,cf.UpVector*side*rng:NextNumber(7,22),rng:NextNumber(.32,.68))
		if i<=10 and (debris.limit>=200 or i%2==0) then debris:join(f,cf*A(math.pi,0,0),size,color) end
		f.tint,f.hot=color,if i%3==0 then flare else white
	end
	debris.born=born
end

return Carapace
