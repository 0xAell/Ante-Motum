-- The lift, skyline and the commuter line belong to the same complex.
-- Everything past the glazing is scenery. Distant forms are broad slabs,
-- with reveals and mechanical detail reserved for the nearest facades.
local Card=require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Timecard"))
local District={}
local C,A=CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local pi=math.pi
local moon,white=rgb(194,216,246),rgb(245,249,253)
local glass,ink=rgb(63,102,163),rgb(22,45,88)
local amber,indigo=rgb(255,172,9),rgb(14,72,202)
local neon=Enum.Material.Neon

-- A single surround avoids seams when the camera looks into two
-- different elevations at once. The horizon also covers the lift pit.
function District.sky(add,base,r,sky,horizon)
	local step=ColorSequenceKeypoint.new
	local air=ColorSequence.new({
		step(0,sky),step(.17,sky),step(.379,sky:Lerp(horizon,.31)),
		step(.51,horizon),step(1,horizon),
	})
	for i=1,4 do
		local wall=base*A(0,pi*i/2,0)*C(0,0,-r)
		local screen=add("Sky",wall,r*2+1,r*2+.5,.66,sky,neon)
		-- A small cached colour ramp covers the backdrop. The base
		-- still carries the sky colour while the surface is loading.
		local gui=Instance.new("SurfaceGui")
		gui.Name="Horizon"
		gui.Face=Enum.NormalId.Back
		gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize=Vector2.new(48,256)
		gui.LightInfluence=0
		gui.Active=false
		local fill=Instance.new("Frame")
		fill.Size=UDim2.fromScale(1,1)
		fill.BackgroundColor3=rgb(255,255,255)
		fill.BorderSizePixel=0
		local fade=Instance.new("UIGradient")
		fade.Color,fade.Rotation=air,90
		fade.Parent,fill.Parent,gui.Parent=fill,gui,screen
	end
	local cap=add("Zenith",base*C(0,r,0),r*2+.2,.74,r*2+.2,sky,neon)
	local top=Instance.new("SurfaceGui")
	top.Name="Zenith colour"
	top.Face=Enum.NormalId.Bottom
	top.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
	top.CanvasSize=Vector2.new(16,16)
	top.LightInfluence,top.Active=0,false
	local panel=Instance.new("Frame")
	panel.Size=UDim2.fromScale(1,1)
	panel.BackgroundColor3,panel.BorderSizePixel=sky,0
	panel.Parent,top.Parent=top,cap
	add("Street level",base*C(0,-r,0),r*2,.72,r*2,horizon)
end

function District.overtime(level)
	return (level.night or 0)>Card.size*Card.length
end

-- The dials measure seconds from 17:59. After the last departure the
-- office repeats 18:01, even when a door opens at the end of a set.
function District.seconds(t,exitTime,level)
	if level then
		if District.overtime(level) then return 120+t%60 end
		if level.case and level.floor~=Card.length then return t%60 end
	end
	if not exitTime or t<exitTime then return t%60 end
	local from=exitTime%60
	local u=math.min(1,(t-exitTime)/.38)
	return from+(60-from)*u*u*(3-2*u)
end

function District.readout(whole)
	if whole>=120 then return string.format("18:01:%02d",whole%60) end
	if whole==60 then return "18:00:00" end
	return string.format("17:59:%02d",whole)
end

-- The office seal is a pair of bars and a dot. The same silhouette
-- repeats at city scale as a pair of pylons carrying a suspended clock.
function District.tower(add,dial,r,face)
	local left,right=-.72*r,.72*r
	for _,x in {left,right} do
		local post=dial*C(x,-3.1*r,-.57*r)
		add("Spine",post,.61*r,8.58*r,1.3*r,white)
		add("Shaft",post*C(0,0,.66*r),.373*r,8.55*r,.04*r,ink)
		add("Pylon cap",post*C(0,4.14*r,0),.627*r,.28*r,1.315*r,amber)
		add("Radio mast",post*C(-.088*r,4.75*r,0),.026*r,1.56*r,.025*r,ink)
	end
	add("Clock bridge",dial*C(0,.08*r,-.39*r),2.18*r,.58*r,.36*r,indigo)
	local function circle(name,t,z,color,mat)
		local ring=add(name,dial*C(0,0,z*r)*A(0,pi/2,0),r*.066,t*r,t*r,color,mat)
		ring.Shape=Enum.PartType.Cylinder
	end
	circle("City dial",2.03,.202,ink)
	circle("City enamel",1.855,.241,face,neon)
	for i=1,12 do
		add("Index",dial*A(0,0,i*pi/6)*C(0,.817*r,.285*r),.041*r,.132*r,.03*r,ink)
	end
	circle("Axle",.145,.393,amber)
	local short=add("District hour",dial,r*.083,r*.603,.049*r,ink)
	local long=add("District minute",dial,r*.051,r*.97,.046*r,ink)
	-- Return transforms to let mobile rooms batch both hands with
	-- their existing BulkMoveTo. Both pick up the same final minute.
	local function pose(seconds)
		local minute=(59+seconds/60)*pi/30
		return dial*A(0,0,-5*pi/6-minute/12)*C(0,.2*r,.311*r),
			dial*A(0,0,-minute)*C(0,.365*r,.359*r)
	end
	short.CFrame,long.CFrame=pose(0)
	return pose,short,long
end

local function block(add,base,w,roof,i,dusk)
	local side=if dusk then rgb(115,99,130) else glass
	local wall=if dusk then rgb(247,203,164) else white
	local length=roof+26
	local plate=base*C(0,roof-length/2,0)
	local screen=i%3==1
	add("Office tower",plate,w,length,10,if screen then side else wall)
	local plant=base*C(-.11*w,roof+.772,0)
	add("Roof plant",plant,w*.6,1.54,6.9,moon)
	if roof<20 then
		add("Roof grille",plant*C(0,0,3.485),w*.531,1.116,.123,ink)
		for j=-1,1 do add("Intake rib",plant*C(w*.129*j,0,3.57),.078,1.18,.126,moon) end
		local fan=add("Roof exhaust",plant*C(.233*w,1.33,0),1.399,1.131,1.131,white)
		fan.Shape=Enum.PartType.Cylinder
		fan.CFrame*=A(0,0,pi*.5)
	end
	if screen then
		add("Solar glass",plate*C(0,0,5),w-.3,length-.6,.13,ink)
		for j=-2,2 do add("Blade",plate*C(w*.205*j,0,5.11),.236,length+.43,.36,moon) end
		for j=1,4 do
			add("Mullion",base*C(0,roof-j*4.46,5.11),w,.193,.11,glass)
		end
		add("Cornice",base*C(0,roof-.168,0),w+.28,.743,10.28,wall)
		add("Beacon",base*C(.34*w,roof+2.67,0),.165,5.43,.165,ink)
	else
		local pitch=if i%3==2 then 2.64 else 3.23
		for j=1,math.min(12,math.floor(length/pitch)) do
			add("Ribbon",base*C(0,roof-j*pitch+.87,0),w+.066,pitch*.49,10.1,
				if j%5==0 then side elseif i%3==2 then ink else glass)
		end
		add("Maintenance rail",base*C(0,roof+.076,5),w+.29,.257,.38,ink)
		add("Lift shaft",plate*C(w*.194,0,5.1),w*.157,length+.37,.47,wall)
	end
	if i%2==0 then
		add("Facade panel",plate*C(-w*.348,length*.31,5.29),w*.18,length*.355,.22,if i==2 then indigo else amber)
	end
end

-- The staff line outside the windows is the same service the player
-- boards in Shuttle. Its distance is a function of recorded room time.
local function tram(add,line,length)
	local moving,localFrames,frames={},{},{}
	local function piece(name,at,x,y,z,tint,material)
		local p=add(name,line*at,x,y,z,tint,material)
		table.insert(moving,p)
		table.insert(localFrames,at)
	end
	for car=-1,1,2 do
		local cf=C(5.19*car,2.231,0)
		piece("Staff carriage",cf,10.23,2.627,3.59,white)
		piece("Carriage glass",cf*C(0,.271,0),10.29,1.279,3.615,ink)
		piece("Saloon",cf*C(0,.551,0),8.814,.282,3.646,rgb(247,217,159),neon)
		piece("Boarding door",cf*C(-3.739*car,-.126,0),1.538,2.212,3.681,indigo)
		piece("Door glass",cf*C(-3.739*car,.197,0),1.251,1.076,3.713,ink)
		piece("Destination",cf*C(4.22*car,-.809,0),1.84,.246,3.65,amber,neon)
		piece("Carriage stripe",cf*C(0,-.526,0),10.285,.217,3.636,indigo)
		piece("Cab vent",cf*C(.76,1.47,0),4.33,.347,2.78,moon)
		for i=-1,1 do
			piece("Window divider",cf*C(i*2.657,.27,0),.126,1.288,3.669,white)
		end
		piece("Coupling",cf*C(5.133*car,-.903,0),.26,.266,2.1,ink)
	end
	local span=length/2+38
	local lastAlpha
	return function(t)
		local pos=(span-2.1+t*13.7)%(2*span)-span
		local alpha=math.clamp((math.abs(pos)-span+19)/5,0,1)
		if alpha~=lastAlpha then
			for _,p in moving do p.Transparency=alpha end
			lastAlpha=alpha
		end
		if alpha>=1 then return end
		local base=line*C(pos,0,0)
		for i,at in localFrames do frames[i]=base*at end
		workspace:BulkMoveTo(moving,frames,Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function District.build(make,base,w,d,scene)
	local function add(...)
		local p=make(...)
		p.CastShadow=false
		return p
	end
	local dusk=scene=="eclipse"
	local atrium=scene=="lightwell"
	local sky=if dusk then rgb(136,100,134) else rgb(6,55,194)
	local veil=if dusk then rgb(255,204,127) else rgb(146,205,255)
	District.sky(add,base,119,sky,veil)
	local front=base*C(0,0,-d*.5)
	local pose,hour,minute,commute
	if not dusk then
		local dial=front*C(if atrium then -14 else 16.5,if atrium then 27 else 24.3,-41)*A(0,if atrium then .16 else -.2,0)
		pose,hour,minute=District.tower(add,dial,if atrium then 7.74 else 6.681,white)
		for i=-2,2 do
			local p=front*C(i*21,0,-65+(i%2)*6)*A(0,-i*.094,0)
			local h=if i==0 then 18 elseif i%2==1 then 29 else 45
			block(add,p,17.6,h,i+3,false)
		end
	end
	for s=if atrium then -1 else 1,1,2 do
		local row=base*C(s*w*.5,0,0)*A(0,-s*pi/2,0)
		for j=-2,2 do
			local far=row*C(j*29+9,0,-64)
			local high=9+((j+s)*11)%19
			add("Neighbour",far*C(0,high-23,0),24,46,16,if dusk then rgb(212,159,133) else rgb(166,193,229))
			add("Setback",far*C(-4,high+1.966,0),13,4,11,moon)
			add("Stack",far*C(1,high+4.23,0),.657,7,1,glass)
			local h=({19,31,1.9,12,25})[j+3]
			local depth=if j%2==0 then 38 else 24
			block(add,row*C(j*16-3,0,-depth),13.66,h,(s+j)%6,dusk)
		end
		-- A single unbroken viaduct ties the interrupted elevations
		-- together. Its sunlit top edge sits below the window rail.
		local line=row*C(0,-.45,-10.93)
		add("Viaduct",line,d+70,1.34,4,moon)
		add("Parapet",line*C(0,.7,1.97),d+70,.39,.12,white)
		if s==1 then commute=tram(add,line,d) end
		for i=-2,2 do add("Viaduct leg",line*C(i*17,-8,0),1.1,15,2.72,ink) end
	end
	local previous
	return function(t,seconds)
		if t~=previous and commute then commute(t) end
		previous=t
		if not pose then return end
		hour.CFrame,minute.CFrame=pose(seconds)
	end
end

return District
