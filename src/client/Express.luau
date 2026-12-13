-- Whiteout. The player and the deck share a coordinate system. Only the
-- track, bridge and oncoming train translate. A time jump re-evaluates the
-- same poses as live play, without a velocity accumulator or physics bodies.
local Art=require(script.Parent:WaitForChild("Art"))
local World=game:GetService("Workspace")
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local pi=math.pi
local snow,ice,mist=rgb(249,248,239),rgb(210,225,232),rgb(198,222,237)
local rock,slate,ink=rgb(135,160,180),rgb(75,100,119),rgb(26,45,58)
local brass,amber,hot=rgb(189,111,29),rgb(255,166,28),rgb(255,237,156)
local teal,blue=rgb(66,246,220),rgb(22,144,193)
local neon=Enum.Material.Neon

local function group(parent,name)
	local model=Instance.new("Model")
	model.Name,model.Parent=name,parent
	return model
end

-- Ridgelines use actual triangular planes. Keep both bases below the
-- railway and break the silhouette with a second, shorter line of peaks.
local function valley(add)
	local function face(a,b,c,color)
		Art.triangle(a,b,c,function(size,cf)
			add("Ridge",size,cf,color,"WedgePart")
		end)
	end
	for sign=-1,1,2 do
		add("Sky",V(1,288,290),C(sign*144,0,0),mist)
		add("Sky",V(290,288,1),C(0,0,sign*144),mist)
		add("Sky",V(290,1,290),C(0,sign*144,0),mist)
	end
	local dial=C(-48,42,-88)*A(0,.51,.02)
	local sun=add("Winter sun",V(.28,32,32),dial*A(0,pi/2,0),rgb(255,172,74),nil,neon)
	sun.Shape=Enum.PartType.Cylinder
	for i=1,3 do
		add("Cloud",V(24+i*6,.22*i,.17),dial*C(8-i*4,-10+i*2.25,2+i*.56),snow,nil,neon)
	end
	for i=0,13 do
		local frame=A(0,2*pi*(i+.03)/14,0)*C(0,0,-85+(i*13)%16)
		local h=if i==0 then 22 elseif i==1 then 27 else 25+(i*29)%27
		local left=frame*V(-28,-19,0)
		local tip=frame*V(i%7-3,h,0)
		local center=frame*V(2,-19,19)
		local right=frame*V(28,-19,0)
		local edge=tip:Lerp(center,.36)
		local cut=tip:Lerp(left,.52)
		face(left,cut,edge,rock)
		face(left,center,edge,slate)
		face(cut,tip,edge,ice)
		face(tip,right,center,snow)
	end
	add("Glacier",V(270,1,278),C(0,-18,0),ice)
	for sign=-1,1,2 do
		for i=1,5 do
			local z=32*i-96
			local p=V(sign*(42+(i*11)%15),6+(i*11)%17,z)
			local seam=V(sign*36,-20,z+3)
			face(V(sign*56,-20,z-28),p,seam,rock)
			face(V(sign*56,-20,z+28),p,seam,ice)
		end
	end
end

local function deck(add,level)
	local b=level.bounds
	local endZ=b.minZ
	-- The locomotive and the rear coupling close the playable strip.
	add("Cab",V(25.96,7.86,5.8),C(0,3.7,endZ-2.91),ice)
	add("Windscreen",V(25.99,2.22,5.86),C(0,5.35,endZ-2.9),slate)
	add("Sun visor",V(26.24,.34,6.24),C(0,7.68,endZ-2.94),snow)
	add("Rear",V(26,1.43,.22),C(0,.7,b.maxZ),ice)
	add("Roof access",V(6,.81,2.5),C(0,7.97,endZ-4),slate)
	for sign=-1,1,2 do
		local edge=sign*12.93
		add("Side plate",V(.18,1.04,50),C(edge,.5,-3),ice)
		add("Sill",V(.24,.16,50),C(edge,1.09,-3),slate)
		add("Handrail",V(.14,.128,50),C(edge,1.88,-3),snow)
		add("Cable",V(.07,.084,228),C(sign*8,13.1,-3),slate)
		for i=-2,2 do
			add("Clamp",V(.16,1.41,.19),C(edge,1.33,i*10-3),slate)
		end
		for j=1,3 do
			add("Forward lamp",V(.22,.61,.08),C(sign*(11.8-.48*j),5.44,endZ+.076)*A(0,0,-.48*sign),hot,nil,neon)
		end
		for _,x in {2.55,9.85} do
			add("Channel",V(.175,.01,50),C(sign*x,.004,-3),slate)
			add("Inlay",V(.048,.012,50),C(sign*x,.012,-3),ice)
		end
		for z=-20,20,8 do
			for side=-1,1,2 do
				add("Arrow",V(.064,.01,.79),C(sign*6.2+.28*side,.008,z)*A(0,side*.82,0),rock)
			end
		end
	end
	for _,spot in level.signals do
		local side=math.sign(spot.x)
		add("Bracket",V(.26,10,.28),C(12.73*side,5,spot.z),slate)
		add("Crane",V(7.59,.3,.37),C(9.1*side,9.88,spot.z),snow)
		add("Strut",V(.16,3.4,.23),C(11.54*side,8.63,spot.z)*A(0,0,side*.79),slate)
		add("Dock",V(1.22,.37,.42),C(spot.x,9.61,spot.z),ink)
	end
end

-- A viaduct portal repeats well beyond the ends of the deck. A second
-- train travels faster on the far line, with its own length and period.
local function line(add,move)
	for sign=-1,1,2 do
		add("Viaduct",V(.35,1.24,240),C(-20.6+sign*4.3,-2,0),slate)
		add("Parallel track",V(.22,.22,240),C(-20.6+sign*2.4,-1.16,0),ink)
	end
	add("Approach",V(8.72,.33,240),C(-20.6,-1.51,0),ice)
	for i=1,6 do
		local z=i*27-99
		local function beam(name,size,cf,color)
			move(add(name,size,cf,color),cf,1,z)
		end
		beam("Portal",V(46,.48,.39),C(-5,13.65,0),ice)
		for side=-1,1,2 do
			local x=if side<0 then -27 else 17
			beam("Pier",V(1.25,30,1.24),C(x,-1.45,0),ice)
			beam("Stripe",V(1.27,1,1.26),C(x,5,0),slate)
			beam("Corbel",V(.31,7,.36),C(x-2.4*side,11.19,0)*A(0,side*.01,side*.80),rock)
			beam("Insulator",V(.39,.55,.37),C(side*8,13.29,0),ink)
		end
	end
	local function car(name,size,cf,color,shape,material)
		local at=C(-20.6,0,0)*cf
		move(add(name,size,at,color,shape,material),at,2,0)
	end
	for i=0,1 do
		local z=-12.8-i*26.28
		car("Coach",V(8.2,6.06,26),C(0,2.51,z),snow)
		car("Skirt",V(7.86,.72,26),C(0,-.7,z),ink)
		car("Window",V(8.26,2.08,25.8),C(0,3.51,z),ink)
		car("Belt",V(8.3,.41,26),C(0,1.64,z),brass)
		car("Roof",V(7.7,.38,25),C(0,5.69,z),ice)
		for j=-3,3 do
			car("Pillar",V(.09,2.12,.25),C(4.135,3.51,z+j*3.44)*A(-.13,0,0),slate)
		end
	end
	car("Coupler",V(7,4.8,.72),C(0,2.25,-25.94),slate)
	car("Bonnet",V(8.2,3.02,5.75),C(0,1.01,3.07),snow)
	car("Glass nose",V(8.2,3.02,5.75),C(0,4.03,3.07)*A(0,pi,0),ink,"WedgePart")
	car("Brow",V(8.22,.31,5.75),C(0,2.26,3.07),brass)
	car("Fairing",V(8.16,1.76,4.3),C(0,1.64,8.09)*A(0,pi,0),snow,"WedgePart")
	car("Pilot",V(8.16,1.27,4.3),C(0,.125,8.09),ice)
	car("Running light",V(8.19,.17,4.31),C(0,.46,8.09),brass)
	for side=-1,1,2 do
		car("Headlight",V(2,.31,.14),C(side*2.77,.48,10.26),hot,nil,neon)
	end
end

-- Two lanterns share a single active insert. The dark backing and hot
-- center keep the signal distinct against either snow or a passing car.
local function lamp(add,place)
	local frame=add("Suspension",V(.058,3.67,.058),C(),slate)
	local rim=add("Recess",V(1.25,1.25,.21),C(),ink)
	local face=add("Iris",V(1.109,1.109,.247),C(),amber,nil,neon)
	local inset=add("Iris recess",V(.889,.889,.278),C(),brass)
	local hub=add("Hub",V(.764,.764,.305),C(),ink)
	local prism=add("Gold signal",V(.45,.45,.46),C(),hot,nil,neon)
	local eye=add("Solar core",V(.256,.256,.485),C(),amber,nil,neon)
	local trim,stitch,wire={},{},{}
	for i=1,4 do
		trim[i]=add("Index",V(.44,.066,.156),C(),amber,nil,neon)
		stitch[i]=add("Aperture",V(.081,.187,.14),C(),hot,nil,neon)
	end
	for i=1,2 do wire[i]=add("Live rail",V(.09,.016,49.9),C(),amber,nil,neon) end
	return function(s,t)
		local base=C(s.x,s.y,s.z)*A(0,-math.sign(s.x)*.72+.19*math.sin(t*2.4),0)
		local dial=base*A(0,0,pi*.25)
		place(frame,base*C(0,2.68,0))
		place(rim,dial)
		place(face,dial)
		place(inset,dial)
		place(hub,dial)
		local core=dial*A(0,0,t*2.65)
		place(prism,core)
		place(eye,core)
		for i=1,4 do
			local arm=dial*A(0,0,i*pi*.5)
			place(trim[i],arm*C(0,.706,0))
			local rotor=arm*A(0,0,t*1.63)
			place(stitch[i],rotor*C(0,.998+.058*math.sin(t*5),0))
		end
		for i=1,2 do place(wire[i],C(s.x+(2*i-3)*s.half,.024,-3)) end
	end
end

-- The leading edges line up with the simulation planes. Stagger the
-- trailing strokes in depth and leave the center of each sheet open.
local function pair(add,place,bounds,light)
	local half,height=light.half,light.y
	local fronts={}
	for sign=-1,1,2 do
		local bars={}
		local function bar(name,size,color,x,y,back,roll,fade)
			local p=add(name,size,C(),color,nil,neon)
			bars[#bars+1]={p=p,x=x,y=y,back=back,roll=roll,fade=fade}
		end
		bar("Rail pulse",V(2*half,.067,.157),hot,0,.12,0,0,.02)
		bar("Crest",V(2*half,.045,.064),teal,0,height,0,0,.17)
		bar("Reflected light",V(2*half,.018,1.34),blue,0,.026,.7,0,.53)
		for side=-1,1,2 do
			bar("Edge",V(.05,height-.04,.076),teal,side*half,height*.5+.02,0,0,.19)
			bar("Slipper",V(.084,.047,2.85),amber,side*half,.066,1.43,0,.04)
			bar("Flare",V(.096,1.96,.084),hot,side*(half-.64),.85,.2,side*.69,.09)
		end
		for i=-4,4 do
			local h=.57+((i+5)*23%11)*.126
			bar("Comb",V(.046,h,.053),if i%2==0 then teal else hot,i*.69,.07+h*.47,
				.24+((i+4)*7%5)*.23,.12*i,.17)
		end
		fronts[sign]=bars
	end
	return function(s,time,lean)
		local distance=(time-s.birth)*s.speed
		for sign,bars in fronts do
			local limit=if sign>0 then bounds.maxZ-s.z else s.z-bounds.minZ
			local z=s.z+math.clamp(distance,0,limit)*sign
			local fade=math.clamp((distance-limit)*.48,0,1)
			for i,bar in bars do
				local p=bar.p
				local off=distance<0 or distance-bar.back>limit or (lean and i>9)
				p.Transparency=if off then 1 else bar.fade+(1-bar.fade)*fade
				if not off then
					local depth=math.min(bar.back,distance)
					local flicker=if i>9 then .31*math.sin(i*1.13+distance*.79) else 0
					place(p,C(s.x+bar.x,bar.y+flicker,z-sign*depth)*A(0,0,bar.roll))
				end
			end
		end
	end
end

local function express(room,level,part)
	local deckModel=group(room,"Whiteout Express")
	local pass=group(room,"Alpine pass")
	local moving,frames,travel={},{},{}
	local function addTo(model)
		return function(name,size,cf,color,class,material)
			local p=part(model,name,size,cf,color,class,material)
			p.CastShadow=false
			return p
		end
	end
	local function place(p,cf)
		moving[#moving+1],frames[#frames+1]=p,cf
	end
	local function move(p,cf,track,offset)
		travel[#travel+1]={p=p,base=cf,track=track,z=offset}
	end
	valley(addTo(pass))
	deck(addTo(deckModel),level)
	line(addTo(pass),move)
	local lantern=group(deckModel,"Signal")
	local signal=lamp(addTo(lantern),place)
	local gust=group(pass,"Spindrift")
	local flecks={}
	local add=addTo(gust)
	for i=1,29 do
		flecks[i]=add("Snow",V(.04,.06,.16+i%7*.066),C(),snow,nil,neon)
	end
	local groups,used={},0
	local previous,oldLean,oldSignal
	local function update(t,sim,lean)
		if previous==t and oldLean==lean and oldSignal==sim.signal then
			local count,same=0,true
			if sim.surges then
				for _,lane in sim.surges do
					count+=1
					if not groups[count] or groups[count].lane~=lane then same=false break end
				end
			end
			if same and count==used then return end
		end
		previous,oldLean,oldSignal=t,lean,sim.signal
		table.clear(moving)
		table.clear(frames)
		local offset=29*t
		-- Move the seam outside the pass. Both ends are fully faded
		-- before the leading coach or a pier can wrap to the far side.
		local train=(-13+73*t+104)%260-104
		for _,entry in travel do
			local z=if entry.track==1 then (entry.z+offset+81)%162-81 else train
			local range=if entry.track==1 then math.abs(z)-61 else math.max(-z-84,z-136)
			local opacity=math.clamp(range/19,0,1)
			if opacity~=entry.fade then
				entry.p.Transparency,entry.fade=opacity,opacity
			end
			place(entry.p,entry.base+V(0,0,z))
		end
		if not lean then
			if not gust.Parent then gust.Parent=pass end
			for i,p in flecks do
				local x=(i*13%29)-14+1.15*math.sin(i*2+t*.63)
				local y=2+((i*17%37)*.243-2.3*t)%9
				local z=(i*29%61+offset*1.14)%61-33
				place(p,C(x,y,z)*A(.14,i*.014,.12*i))
			end
		elseif gust.Parent then gust.Parent=nil end
		if oldSignal and not lantern.Parent then lantern.Parent=deckModel
		elseif not oldSignal and lantern.Parent then lantern.Parent=nil end
		if sim.signal then signal(sim.signal,t) end
		local count=0
		if sim.surges then
			for _,s in sim.surges do
				count+=1
				local slot=groups[count]
				if not slot then
					local holder=group(deckModel,"Sweep")
					slot={root=holder,sample=pair(addTo(holder),place,level.bounds,s)}
					groups[count]=slot
				end
				slot.lane=s
				if not slot.root.Parent then slot.root.Parent=deckModel end
				slot.sample(s,t,lean)
			end
		end
		for i=count+1,used do groups[i].root.Parent=nil end
		used=count
		World:BulkMoveTo(moving,frames,Enum.BulkMoveMode.FireCFrameChanged)
	end
	local function destroy()
		lantern:Destroy()
		gust:Destroy()
		for _,slot in groups do slot.root:Destroy() end
	end
	return update,destroy
end

return express
