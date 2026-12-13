-- Eight punched tickets on the staff route. The roster supplies the desk
-- numbers on the glass. Only the cosmetic seat mask can dispatch the bus.
local Card=require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Timecard"))
local LastBus={}
local C,A=CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local pi=math.pi
local ivory,cream,steel=rgb(247,239,211),rgb(255,251,234),rgb(152,171,180)
local blue,navy,glass=rgb(21,70,184),rgb(15,37,67),rgb(56,92,125)
local rubber,asphalt,shade=rgb(19,26,37),rgb(79,99,119),rgb(46,61,76)
local amber,glow,tail=rgb(255,173,26),rgb(255,219,136),rgb(235,60,31)
local neon=Enum.Material.Neon
local radius=1.17
-- Looking left from the desk, local +X runs forward along the lane and
-- local +Z faces the hall. The curb stays beyond the window at X = -12.
local origin=C(-20.52,.06,4.42)*A(0,pi/2,0)
local disc=A(0,-pi/2,0)

local function smooth(u)
	u=math.clamp(u,0,1)
	return u*u*(3-2*u)
end

-- Integrate a short ramp into gentle acceleration, then coast. Evaluate
-- from the visit clock so a frame skip can't add distance or wheel slip.
local function travel(t)
	local ramp,a,speed=.76,3.8,12.6
	if t<=0 then return 0 end
	if t<ramp then return a*t*t*t/(6*ramp) end
	local u=math.min(t,speed/a+ramp/2)
	return math.min(46,.5*a*(u*u-u*ramp+ramp*ramp/3)+speed*(t-u))
end

function LastBus.build(add,letter,stop)
	local function part(name,cf,w,h,d,color,material)
		local p=add(name,origin*cf,w,h,d,color,material)
		p.CastShadow=false
		return p
	end
	-- The lane is a separate deck from the tram viaduct on the right.
	part("Staff lane",C(10,-.45,1.05),107,.9,14,asphalt)
	part("Layover curb",C(10,.015,7.25),107,.36,1.41,steel)
	part("Bus stop line",C(0,.008,5.34),32,.015,.202,amber)
	part("Parapet",C(10,.48,-5.57),107,1.22,.73,steel)
	part("Parapet cap",C(10,1.12,-5.57),107,.095,.74,ivory)
	for i=-4,6 do part("Lane divider",C(9*i,.008,-4.49),4.45,.015,.12,ivory) end

	local moving,localFrames,frames={},{},{}
	local function piece(name,cf,w,h,d,color,material)
		local p=part(name,cf,w,h,d,color,material)
		table.insert(moving,p)
		table.insert(localFrames,cf)
		return p
	end
	piece("Bus contact",C(0,.018,0),27.5,.02,6.94,shade)
	piece("Bus underframe",C(0,.87,0),26.9,.91,5.23,rubber)
	piece("Last bus",C(0,3.94,0),28.12,6.05,5.92,ivory)
	piece("Apron",C(0,1.892,0),28.24,2.068,6.02,blue)
	piece("Sill stripe",C(0,3.106,0),28.26,.224,6.042,amber)
	piece("Window gasket",C(0,4.973,0),28.18,3.16,6.011,navy)
	piece("Bus roof",C(0,7.041,0),28.015,.407,5.897,cream)
	piece("Rain gutter",C(0,6.869,3.018),28.17,.096,.106,steel)
	piece("Roof crown",C(-.023,7.316,0),27.624,.195,5.427,ivory)
	piece("Ventilator",C(-5.33,7.578,0),9.01,.491,4.471,steel)
	piece("Vent lid",C(-5.33,7.844,0),9.104,.081,4.544,cream)
	for i=-2,2 do piece("Cooling slot",C(i*1.56-5.33,7.607,2.24),1.247,.177,.058,navy) end
	-- Stepped front and rear caps carry wraparound glass, bumpers and
	-- reflectors for the long view down the lane from the call line.
	for _,side in {-1,1} do
		local front=side==1
		local tip=14.11*side
		piece("Coach glass",C(tip,4.966,0),.09,2.736,5.51,glass)
		piece("Screen post",C(14.18*side,4.966,0),.081,2.903,.093,navy)
		piece("Bus bumper",C(14.143*side,.964,0),.327,.4,6.064,rubber)
		piece("Bumper trim",C(14.313*side,1.044,0),.04,.082,5.963,steel)
		piece("Registration",C(14.143*side,1.827,0),.074,.421,1.61,amber)
		for _,s in {-1,1} do
			piece("Running light",C(tip,6.73,2.56*s),.078,.167,.383,amber,neon)
			piece("Lamp housing",C(14.14*side,2.108,2.129*s),.14,.628,1.194,navy)
			piece("Coach light",C(14.238*side,2.108,2.129*s),.096,.376,.936,if front then cream else tail,neon)
		end
		piece("Reflector",C(13.697*side,1.857,3.049),.267,.454,.087,if front then amber else tail,neon)
	end
	for j=0,4 do piece("Engine vent",C(-12.37,1.381+j*.219,3.032),2.23,.101,.042,navy) end
	piece("Rear quarter",C(-13.106,4.989,3.019),1.144,2.749,.073,glass)
	piece("Cab window",C(12.922,4.97,3.022),1.73,2.734,.076,glass)
	piece("Driver mirror arm",C(13.5,6.4,3.56),.107,.104,1.045,navy)
	piece("Driver mirror",C(13.5,6.063,4.042),.33,.811,.223,navy)

	-- The black route blind sits above a pair of sliding boarding doors.
	local blind=piece("Route blind",C(9.14,6.801,3.114),9.013,1.268,.188,navy)
	letter(blind,"18:02   LAST BUS",glow)
	local brand=piece("Staff service",C(-3.697,6.801,3.114),16.5,1.268,.188,blue)
	letter(brand,"OFFICE OF HOURS",cream)
	for _,x in {-5.615,-5.154} do
		piece("Hour mark",C(x,2.021,3.048)*A(0,0,-.306),.292,1.042,.086,cream)
	end
	piece("Period",C(-4.67,1.697,3.048),.253,.258,.086,amber)
	piece("Stepwell",C(10.332,3.352,3.07),2.79,5.712,.176,rubber)
	for i=0,2 do piece("Bus step",C(10.332,.708+.43*i,3.162),2.573,.109,.049,glow,neon) end
	piece("Entrance",C(10.332,4.197,3.165),2.547,3.808,.048,glow)
	local leaves={}
	for _,side in {-1,1} do
		local x=10.332+side*1.793
		local first=#moving+1
		piece("Boarding door",C(x,3.331,3.232),1.255,5.592,.152,ivory)
		piece("Door glass",C(x,4.427,3.32),1.019,2.987,.061,glass)
		piece("Door kick",C(x,1.647,3.32),1.044,1.631,.063,navy)
		piece("Door seal",C(x-side*.592,3.331,3.33),.08,5.58,.057,rubber)
		table.insert(leaves,{first=first,side=side})
	end

	-- Desk order never depends on who connected or finished first. Dark
	-- seat backs break up the light from each occupied window.
	local windows={}
	for id=1,Card.size do
		local x=-11.159+(id-1)*2.532
		local desk=Card.file(id).desk
		local pane=piece("Seat "..desk,C(x,4.956,3.018),2.333,2.77,.083,glass)
		local strip=piece("Reading light",C(x,6.046,3.074),1.88,.09,.049,steel)
		piece("Seat back",C(x-.674,3.951,3.084)*A(0,0,.083),.788,.835,.073,navy)
		piece("Headrest",C(x-.713,4.441,3.09),.583,.299,.085,navy)
		local tag=piece("Seat number",C(x+.606,3.967,3.084),.877,.477,.074,navy)
		local number=letter(tag,desk,steel)
		windows[id]={pane=pane,strip=strip,number=number}
	end
	local wheels={}
	for _,x in {-8.91,7.354} do
		local center=C(x,radius,3.016)
		piece("Wheel well",center*C(0,.058,.028)*disc,.142,2.452,2.452,navy).Shape=Enum.PartType.Cylinder
		local first=#moving+1
		piece("Bus tyre",center*C(0,0,.124)*disc,.416,2*radius,2*radius,rubber).Shape=Enum.PartType.Cylinder
		piece("Steel rim",center*C(0,0,.339)*disc,.067,1.596,1.596,steel).Shape=Enum.PartType.Cylinder
		piece("Axle",center*C(0,0,.399)*disc,.106,.827,.827,navy).Shape=Enum.PartType.Cylinder
		for j=0,4 do
			piece("Hub slot",center*A(0,0,j*pi*.4)*C(0,.595,.389),.18,.164,.053,rubber)
		end
		piece("Wheel stripe",center*C(0,.209,.47),.103,.354,.051,amber)
		table.insert(wheels,{at=center,inv=center:Inverse(),first=first,last=#moving})
	end

	local lit,departure,priorDoor,priorTravel=0,nil,0,0
	return function(time,mask,journey)
		local gained=bit32.band(mask or 0,255,bit32.bnot(lit))
		if gained~=0 then
			lit=bit32.bor(lit,gained)
			for id,w in windows do
				if not bit32.btest(gained,bit32.lshift(1,id-1)) then continue end
				w.pane.Color,w.strip.Color,w.number.TextColor3=glow,cream,glow
				w.strip.Material=neon
			end
			if lit==255 then departure=time end
		end
		if not departure then return end
		local elapsed=journey or time-departure
		local door=smooth((elapsed-.83)/.81)
		local distance=travel(elapsed-1.92)
		if door==priorDoor and distance==priorTravel then return end
		priorDoor,priorTravel=door,distance
		local body=origin*C(distance,0,0)
		for i,cf in localFrames do frames[i]=body*cf end
		for _,leaf in leaves do
			local slide=body*C(-1.158*door*leaf.side,0,0)
			for i=leaf.first,leaf.first+3 do frames[i]=slide*localFrames[i] end
		end
		for _,wheel in wheels do
			local spin=body*wheel.at*A(0,0,-distance/radius)*wheel.inv
			for i=wheel.first,wheel.last do frames[i]=spin*localFrames[i] end
		end
		workspace:BulkMoveTo(moving,frames,Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return LastBus
