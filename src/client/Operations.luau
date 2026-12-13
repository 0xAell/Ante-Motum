-- The staff floors share a tile size and the same clock terminal.
-- Each department has its own continuous mechanical line above the
-- player's head, visible along the length of the room at eye level.
local Operations={}
local C,A=CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local porcelain,ice,steel=rgb(243,247,248),rgb(177,204,225),rgb(78,99,120)
local ink,navy=rgb(14,33,46),rgb(23,54,103)
local warm=rgb(255,234,162)
local neon=Enum.Material.Neon

local function printHall(add,roof,w,d,paint)
	-- A pair of pneumatic lines runs back to the master printer.
	add("Conduit well",roof*C(0,-.091,0),5.92,.376,d,ink)
	for s=-1,1,2 do
		local p=roof*C(s*1.01,-.736,0)
		local function pipe(name,z,length,width,color)
			local part=add(name,p*C(0,0,z)*A(0,math.pi/2,0),length,width,width,color)
			part.Shape=Enum.PartType.Cylinder
		end
		pipe("Delivery tube",0,d,.781,paint)
		for i=-2,2 do
			local z=d*.198*i
			pipe("Sleeve",z,.383,.899,steel)
			pipe("Seal ring",z+.31,.109,.81,porcelain)
			add("Pipe hanger",p*C(0,.144,z),.131,1.436,.152,ink)
		end
		local track=roof*C(s*w*.267,-.368,0)
		add("Lighting duct",track,2.123,.752,d,porcelain)
		add("Baffle",track*C(0,-.415,0),1.453,.124,d,ink)
		for i=-2,2 do
			add("Strip light",track*C(0,-.491,i*d*.2),1.22,.09,d*.191,porcelain,neon)
		end
	end
end

local function payroll(add,roof,w,d)
	-- Three light wells over the counters. Downstands separate
	-- the sorter from the luminous return panels.
	add("Cable trough",roof*C(0,-.233,0),w*.195,.548,d,navy)
	for i=-1,1,2 do
		local track=roof*C(i*w*.213,-.302,0)
		add("Return housing",track,5.19,.627,d,ink)
		add("Return light",track*C(0,-.339,0),4.62,.069,d-.38,ice,neon)
		for j=-4,4 do
			add("Return divider",track*C(0,-.412,j*d*.108),4.87,.132,.125,steel)
		end
		add("Duct",roof*C(w*.412*i,-.538,0),2.51,1.147,d,navy)
		add("Edge light",roof*C(w*.393*i,-1.12,0),.106,.082,d,porcelain,neon)
	end
end

function Operations.ceiling(add,base,w,d,scheme,scene)
	local roof=base*C(0,scheme.h,0)
	if scene=="press" then
		printHall(add,roof,w,d,scheme.paint)
	elseif scene=="loom" then
		payroll(add,roof,w,d)
	elseif scene=="eclipse" then
		local beam=roof*C(w*.341,-1.53,0)
		add("Valance",beam,2.36,3.09,d,ink)
		add("Slot",beam*C(-.86,-1.584,0),.62,.085,d,warm,neon)
		for j=-6,6 do
			add("Louvre",roof*C(w*.409,-1.224,j*d/13)*A(0,-.47,0),w*.182,2.407,.166,steel)
		end
	end
end

-- Colour and trim go on full walls beyond the playable space. Leave
-- the personnel desk on the opposite side visible behind plain glass.
function Operations.wall(add,letter,frame,length,scheme,scene,side)
	local h,paint=scheme.h,scheme.paint
	if scene=="bindery" then
		-- Alternating bays continue into the archive behind the returns.
		for j=-1,1,2 do
			local base=frame*C(j*length*.312,0,-.227)
			local panel=base*C(0,h*.5,0)
			local code=(if side<0 then "A" else "B")..(if j<0 then "1" else "2")
			add("Stack marker",panel,4.82,h,.541,paint)
			letter(add("Aisle",panel*C(0,.41,.288),4.085,2.89,.052,paint),code,ink)
			add("Aisle light",panel*C(0,-1.603,.302),3.55,.118,.131,warm,neon)
			for i=1,4 do add("Register",panel*C(-1.73+.473*i,-3.467,.28),.183,1.226,.052,ink) end
		end
		return
	end
	if scene=="gallery" or scene=="eclipse" then return end
	local public=scene=="loom"
	local shadow=if public then navy else rgb(39,64,60)
	local band=frame*C(0,(h+6.88)/2,.082)
	local height=h-6.88
	add("Colour wall",band,length,height,.218,paint)
	add("Frieze",band*C(0,-height/2,.066),length,.183,.307,ink)
	add("Cove light",band*C(0,-height/2-.097,.087),length-.1,.058,.27,porcelain,neon)
	if side<0 then
		letter(add("Office rule",band*C(0,0,.145),length*.45,1.49,.084,paint),
			scheme.notice,if public then porcelain else ink)
		return
	end
	local field=frame*C(0,0,-.231)
	local extent=length*.39
	add("Service core",field*C(0,3.414,0),extent,6.83,.78,paint)
	local shutter=field*C(-extent*.216,3.44,.409)
	add("Intake",shutter,extent*.489,6.89,.081,shadow)
	for i=1,11 do
		add("Shutter",shutter*C(0,.53*i-3.39,.045),extent*.439,.49,.077,steel)
	end
	local dispatch=field*C(extent*.245,3.82,.436)
	letter(add("Dispatch",dispatch,extent*.391,3.517,.102,paint),scheme.code,if public then porcelain else ink)
	letter(add("Service",dispatch*C(0,-1.982,.016),extent*.398,.708,.131,shadow),
		if public then "PAY ADVICE" else "ORIGINALS",porcelain)
end
return Operations
