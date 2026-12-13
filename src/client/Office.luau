-- Every floor belongs to the same building. A recessed band carries
-- the department colour, door numbers and the two bars of the office seal.
local Furniture=require(script.Parent:WaitForChild("Furnishings"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local pi=math.pi
local ink,slate,teal=rgb(16,44,47),rgb(68,92,98),rgb(0,103,100)
local ivory,paper,mist=rgb(240,242,232),rgb(253,252,240),rgb(181,201,206)
local warm,gold,mint=rgb(255,245,198),rgb(254,181,43),rgb(143,255,205)
local luminous=Enum.Material.Neon
local Office={}
local floors={
	gallery={code="01",h=12.6,paint=rgb(2,73,164),floor=rgb(223,230,225),notice="VISITORS MUST SIGN OUT"},
	press={code="02",h=10.9,paint=rgb(16,103,108),floor=rgb(164,192,184),notice="DESTROY ALL DUPLICATES"},
	lightwell={code="03",h=19.6,paint=rgb(9,102,195),floor=ivory,notice="THE SKY IS A STAFF BENEFIT"},
	eclipse={code="04",h=13.8,paint=rgb(21,68,60),floor=rgb(89,127,117),notice="MEETING ENDS AT SIX"},
	bindery={code="05",h=10.7,paint=rgb(156,106,32),floor=rgb(202,185,132),notice="NO RECORD OF YOUR ARRIVAL"},
	skyline={code="06",h=13,paint=rgb(16,76,173),floor=rgb(215,224,220),notice="GROUND FLOOR UNAVAILABLE"},
	express={code="07",h=12.7,paint=teal,floor=rgb(173,195,196),notice="NEXT STOP    /    OFFICE OF HOURS"},
	loom={code="08",h=11.4,paint=teal,floor=rgb(96,150,139),notice="ALL OVERTIME IS VOLUNTARY"},
}

function Office.palette(scene)
	return floors[scene] or floors.gallery
end

local function insignia(add,base,s,color)
	for j=-1,1,2 do
		add("Hour mark",base*C(j*.22*s,0,0)*A(0,0,-.306),.27*s,.94*s,.052,color)
	end
	add("Period",base*C(.637*s,-.316*s,0),.245*s,.245*s,.05,gold)
end

-- The hands point at 17:59 on first entry. The second hand stays fixed
-- while the room is frozen. The face advances to six on clock-out.
local function clock(add,base,r,primary)
	local function disc(name,z,ratio,color)
		local p=add(name,base*C(0,0,z)*A(0,pi/2,0),.083,r*ratio,r*ratio,color)
		p.Shape=Enum.PartType.Cylinder
		return p
	end
	disc("Clock rim",0,2.04,ink)
	disc("Clock face",.057,1.903,paper)
	for i=1,12 do
		add("Hour",base*A(0,0,i*pi/6)*C(0,.796*r,.113),r*.046,r*(if i%3==0 then .197 else .109),.014,ink)
	end
	local minute=add("Minute",base,.068*r,.83*r,.03,ink)
	local hour=add("Hour hand",base,.117*r,.566*r,.04,ink)
	local second=add("Second hand",base,.035*r,1.06*r,.026,primary)
	disc("Pin",.256,.143,ink)
	return function(t,close)
		local minutes=59+close
		minute.CFrame=base*A(0,0,-minutes*pi/30)*C(0,.363*r,.156)
		hour.CFrame=base*A(0,0,-(5+minutes/60)*pi/6)*C(0,.219*r,.127)
		second.CFrame=base*A(0,0,-(t%60)*pi/30)*C(0,.34*r,.199)
	end
end

local function tiles(add,base,w,d,height,scene)
	local atrium=scene=="lightwell"
	local board=scene=="eclipse"
	local records=scene=="bindery"
	local roof=base*C(0,height,0)
	local roofColor=if records then rgb(226,212,157) elseif board then slate else rgb(215,224,215)
	local glow=if board or records then warm else paper
	add("Suspended ceiling",roof*C(0,.165,0),w+.2,.33,d+.21,if atrium then rgb(169,225,255) else roofColor,if atrium then luminous else nil)
	local nx=math.floor(w/4.1)
	local nz=math.floor(d/4.2)
	for i=1,nx-1 do
		add("Tee",roof*C((i/nx-.5)*w,-.013,0),if atrium then .26 else .053,.057,d,if atrium then paper else mist)
	end
	for i=1,nz-1 do
		add("Tee",roof*C(0,-.013,(i/nz-.5)*d),w,.059,if atrium then .26 else .055,if atrium then paper else mist)
	end
	if atrium then
		for i=-2,2 do
			add("Sky beam",roof*C(0,-.43,i*8),w,.93,.49,ivory)
		end
		return
	end
	if board then
		for i=-1,1 do
			local center=roof*C(0,-1.18,i*d*.293)
			for j=-1,1,2 do
				add("Wire",center*C(j*w*.24,.579,0),.046,1.16,.046,ink)
				add("Diffuser",center*C(0,-.096,j*.642),w*.6,.13,.22,warm,luminous)
			end
			add("Suspended lamp",center,w*.617,.139,1.64,ink)
		end
		return
	end
	-- Repeated fixtures pick out long lanes without per-light shadows.
	for ix=1,nx,2 do
		for iz=1,nz,if records then 2 else 3 do
			local p=roof*C(((ix-.5)/nx-.5)*w,-.053,((iz-.5)/nz-.5)*d)
			add("Troffer",p,2.13,.103,3.98,slate)
			add("Diffuser",p*C(0,-.061,0),1.98,.056,3.81,glow,luminous)
			add("Divider",p*C(0,-.094,0),.063,.035,3.86,mist)
		end
	end
end

local function city(add,frame,length,roof)
	-- White structural fins, sky-blue glass and an enclosed aerial walk.
	-- All edges remain outside the playable box, including the near sill.
	add("Daylight",frame*C(0,7,-64),length+158,91,1,rgb(91,185,246),luminous)
	for i=-4,4 do
		local h=11+(i*19)%24
		local p=frame*C(i*14-6,h*.5-9,-(20+(i*7)%30))
		add("Office tower",p,12.4,h,10,ivory)
		add("Curtain wall",p*C(-1,0,5.018),8.75,h-.79,.065,rgb(97,157,187))
		for j=1,4 do
			add("Spandrel",p*C(-1,-h/2+j*h/5,5.085),9.02,.291,.147,ivory)
		end
		add("Plant room",p*C(1,h*.5+.538,0),7.4,1.08,7,mist)
		if i%3==0 then add("Mast",p*C(1,h*.5+2.51,0),.16,5,.16,slate) end
	end
	local walk=frame*C(0,7.2,-10)
	add("Aerial walk",walk,length+7,2.82,2.85,ivory)
	add("Tinted strip",walk*C(0,.174,1.44),length+6,1.7,.061,teal)
	for i=-2,2 do add("Fin",walk*C(i*8,.14,1.48),.16,2.12,.157,ivory) end
	add("Window head",frame*C(0,roof-1,0),length,2,.46,paper)
	add("Day sill",frame*C(0,.64,0),length,1.28,.37,ivory)
end

local function corridor(add,frame,length,roof,scheme,index,prop)
	-- Successive door frames and vanishing strips imply another office
	-- of the exact same dimensions beyond the frosted glass.
	local records=index=="bindery"
	local back=if records then rgb(232,211,139) elseif index=="eclipse" then rgb(127,88,61) else ivory
	local h=math.min(roof,10.6)
	add("Annex ceiling",frame*C(0,h+.13,-13),length,.26,26,back)
	add("Annex carpet",frame*C(0,-.138,-13),length,.25,26,scheme.floor)
	add("Far wall",frame*C(0,h/2,-25),length,h,.42,back)
	for j=-1,1,2 do
		add("Return",frame*C(j*length/2,h/2,-12),.18,h,26,back)
		for k=1,4 do
			local x=j*(length*.258)
			local z=-5*k
			add("Office wall",frame*C(x,h/2,z),length*.316,h,.38,back)
			add("End trim",frame*C(x,.358,z+.203),length*.316,.717,.055,scheme.paint)
			add("Blind light",frame*C(x,h-.052,z+2.4),1.66,.068,3.83,if records then warm else ivory,luminous)
		end
	end
	for j=1,4 do
		add("Endless light",frame*C(0,h-.064,-j*5.5),1.9,.089,3.1,warm,luminous)
	end
	add("Fire door",frame*C(0,3.65,-24.71),4.1,7.3,.24,scheme.paint)
	add("Architrave",frame*C(0,(h+roof)/2-.28,0),length,roof-h+.6,.36,back)
	add("Lower wall",frame*C(0,.451,0),length,.9,.25,back)
	if records then return end
	for i=-1,1,2 do
		local g=frame*C(length*.26*i,0,-3.888)
		Furniture.bay(add,g,i+1,if i==1 then prop else nil)
	end
end

local function glazing(add,frame,length,h,paint,day)
	local count=math.floor(length/6)
	local glass=add("Wired glass",frame*C(0,h/2,0),length,h,.056,rgb(135,213,207))
	glass.Transparency,glass.CastShadow=if day then .929 else .826,false
	for i=0,count do
		local x=length*(i/count-.5)
		add("Mullion",frame*C(x,h/2,0),.181,h,.308,if day then ivory else slate)
	end
	for _,y in {1.04,6.74} do
		add("Transom",frame*C(0,y,0),length,.112,.19,if day then paper else ink)
	end
	if not day then
		for j=0,1 do
			add("Privacy strip",frame*C(0,3.46+j*.26,.054),length,if j==0 then .28 else .073,.042,ivory).Transparency=.36
		end
	end
	for i=-1,1,2 do
		local bay=frame*C(i*length*.427,0,0)
		add("Pier",bay*C(0,h/2,0),2.76,h,.5,ivory)
		add("Wayfinding",bay*C(0,4.89,.252),2.766,.753,.033,paint)
	end
end

local function floor(add,base,w,d,style)
	add("Ground",base*C(0,-.21,0),w+.24,.4,d+.24,style.floor)
	for x=-w/2+4,w/2-.1,4 do
		add("Tile joint",base*C(x,-.009,0),.017,.012,d,slate).Transparency=.76
	end
	for z=-d/2+4,d/2-.1,4 do
		add("Tile joint",base*C(0,-.009,z),w,.013,.016,slate).Transparency=.75
	end
	for _,side in {-1,1} do
		local x=side*(w/2-.972)
		add("Perimeter",base*C(x,-.005,0),.226,.018,d,style.paint)
		for i=1,6 do
			add("Department tick",base*C(x-side*.31,-.001,(i/7-.5)*d),.37,.016,.096,paper)
		end
	end
end

local function landing(add,sign,frame,level,w,h,scheme)
	local paint=scheme.paint
	local entry=frame*C(0,0,.032)
	local cream=if level.scene=="bindery" then rgb(237,219,159) else ivory
	add("Core",frame*C(0,h/2,-.316),w,h,.58,cream)
	add("Lift lobby",entry*C(0,4,-.011),w,8,.041,if level.scene=="eclipse" then ink else mist)
	for i=-1,1,2 do
		if level.gates and w<36 then
			local edge=w/2-math.abs(level.gates[1].x)-3.42
			add("Lift return",entry*C(i*(w-edge)/2,h*.5,.1),edge,h,.17,paint)
			continue
		end
		local bay=entry*C(i*(w*.5-3.31),0,.122)
		add("Service bay",bay*C(0,h/2,0),6.69,h,.16,paint)
		for j=0,4 do
			add("Vent",bay*C(0,1.08+.177*j,.09),4.69,.057,.027,ink)
		end
		if i==-1 then
			sign(add("Floor code",bay*C(0,4.95,.089),4.69,3.61,.033,paint),scheme.code,paper)
			insignia(add,bay*C(-.48,8.46,.103),1.26,paper)
		else
			add("Service door",bay*C(0,3.63,.109),4.07,7.26,.07,ink)
			add("Personnel door",bay*C(0,3.56,.164),3.78,7.12,.054,paint)
			add("Push bar",bay*C(0,3.51,.251),3.42,.137,.14,ivory)
			add("Door light",bay*C(0,7.68,.264),1.82,.314,.124,paper,luminous)
		end
	end
	local middle=entry*C(0,h-.824,.16)
	add("Lintel",middle,w,1.648,.3,paint)
	add("Lintel light",middle*C(0,-.817,.179),w-.24,.046,.122,warm,luminous)
	return sign(add("Identity",middle*C(0,0,.183),math.min(18,w-.25),.96,.082,paint),"OFFICE OF HOURS",paper)
end

-- Open-plan floors, enclosed offices and perimeter windows share the
-- same feature at the start of each run. Status is a function of the
-- sampled tape so a rewind can switch the wall display back to 17:59.
function Office.build(room,level,part,letter,model)
	local scene,scheme=level.scene,Office.palette(level.scene)
	local h,paint=scheme.h,scheme.paint
	local b=level.bounds
	local w,d=b.maxX-b.minX,b.maxZ-b.minZ
	local base=C((b.maxX+b.minX)/2,0,(b.maxZ+b.minZ)/2)
	local function factory(parent)
		return function(name,cf,x,y,z,color,material,shape)
			return part(parent,name,V(x,y,z),cf,color,shape,material)
		end
	end
	local add=factory(room)
	floor(add,base,w,d,scheme)
	local mobile=scene=="skyline" or scene=="express"
	local records,board=scene=="bindery",scene=="eclipse"
	local high=scene=="lightwell"
	local front,back=base*C(0,0,-d/2),base*C(0,0,d/2)*A(0,pi,0)
	local header
	if not mobile then
		tiles(add,base,w,d,h,scene)
		for _,side in {-1,1} do
			local frame=base*C(side*(w*.5+.18),0,0)*A(0,-side*pi/2,0)
			local day=high or (side==1 and (scene=="gallery" or board))
			if day then
				city(add,frame,d,h)
			else
				corridor(add,frame,d,h,scheme,scene,if side==-1 and level.case then level.case.prop else nil)
			end
			glazing(add,frame,d,h,paint,day)
			if not records then Furniture.plant(add,frame*C(-d*.329,0,-1.9)) end
		end
		if high or scene=="gallery" or board then
			-- The mullions cast long, still stripes even at low graphics settings.
			local wide=if high then w*.66 else w*.438
			for i=-2,2 do
				local origin=base*C(if high then 1 else w*.253,-.003,i*d*.164)*A(0,.247,0)
				local band=add("Window light",origin,wide,.012,d*.114,warm,luminous)
				band.Transparency,band.CastShadow=if board then .887 elseif high then .764 else .672,false
			end
		end
		header=landing(add,letter,front,level,w,h,scheme)
		-- The rear wall carries the time office and the current file.
		local rear=if records then rgb(237,218,163) else ivory
		add("Personnel",back*C(0,h/2,-.399),w,h,.74,rear)
		add("Office band",back*C(0,4.81,.027),w,2.69,.078,paint)
		insignia(add,back*C(-w*.325,4.81,.102),1.68,ivory)
		letter(add("Policy",back*C(0,4.81,.079),math.min(19,w*.68),.98,.037,paint),scheme.notice,paper)
		for i=-1,1,2 do
			local door=back*C(w*.377*i,0,.158)
			add("Staff door",door*C(0,3.62,0),4.42,7.24,.174,ink)
			add("Staff inset",door*C(0,3.52,.105),4.23,7.04,.064,ivory)
			add("Staff window",door*C(.93,4.92,.151),1.07,2.12,.068,slate)
			add("Handle",door*C(1.47,3.35,.27),.56,.126,.22,slate)
		end
		if high then
			local sign=front*C(0,13.473,.313)
			insignia(add,sign*C(-11.39,0,0),4.348,paint)
			letter(add("Staff benefit",sign*C(3.346,0,0),21.944,1.875,.056,ivory),scheme.notice,paint)
			for _,side in {-1,1} do
				for j=1,7 do
					add("Fascia",sign*C(side*(w/2-9.8+.47*j),0,.129),.236,6.78,.39,paper)
				end
			end
			for _,side in {-1,1} do
				add("Balcony",base*C(side*(w/2-2.36),10,0),4.72,.61,d,paper)
				add("Balcony rim",base*C(side*(w/2-4.63),10.61,0),.22,1.84,d,paint)
				for j=-2,2 do
					add("Rib",base*C(side*(w/2-2.44),14.84,j*7),.54,9.28,1.15,paper)
				end
			end
		end
	elseif level.case then
		local ridge=front*C(0,11.04,.268)
		add("Route board",ridge,21.19,1.636,.224,ink)
		for j=-1,1,2 do add("Route post",ridge*C(j*10.23,-5.5,0),.256,11,.184,ink) end
		header=letter(add("Identity",ridge*C(0,0,.14),18,1.17,.094,paint),"OFFICE OF HOURS",paper)
	end
	for i,wall in level.walls do Furniture.cover(add,level,wall,i,paint) end
	local position=if level.gates then 0 elseif level.exit.x>2 then -4.25 else -math.min(8.56,w*.283)
	local machine=front*C(position,4.56,.418)
	local slab=if mobile then 9.4 else 8.7
	add("Recorder",machine*C(0,-.24,0),5.23,slab,.337,ink)
	local clockAt=machine*C(0,.149,.207)
	local animate=clock(add,clockAt,1.923,paint)
	local readout=letter(add("Clock display",machine*C(0,-2.53,.192),4.18,.81,.06,ink),"17:59",mint)
	local case=level.case
	local punches={}
	local tag=letter(add("Desk record",machine*C(0,2.96,.191),4.93,.705,.071,paint),
		if case then "DESK "..case.desk else "TIME OFFICE",paper)
	if case then
		for i=1,5 do
			local led=machine*C((i-3)*.798,-1.952,.201)
			punches[i]=add("Card position",led,.644,.145,.072,if i<level.floor then mint else slate)
		end
		-- The passing doors keep the same personnel record for all five stops.
		letter(add("Staff name",machine*C(0,-3.434,.198),4.82,.576,.061,ink),case.name,ivory)
	end
	if not level.gates then
		local marker=front*C(if position<0 and level.exit.x<=2 then -position else w*.32,0,.41)
		if level.exit.x>2 then marker=back*C(0,0,.31) end
		add("Office sign",marker*C(0,4.18,0),5.37,8.36,.26,paint)
		insignia(add,marker*C(-.276,5.81,.17),2.84,ivory)
		letter(add("No overtime",marker*C(0,2.81,.153),4.73,.804,.045,paint),scheme.code.."   /   AM",paper)
	end
	local sort,fold,watch
	if scene=="loom" then
		add("Postal rail",front*C(0,9.58,6),w,.195,.285,slate)
		sort=add("Sorter",C(),2.67,.985,1.01,paint)
	elseif records then
		local files=model(room,"Unfiled")
		fold=factory(files)("Timesheet",C(),1.23,.033,1.68,paper)
	elseif board then
		watch=add("Meeting light",front*C(0,9.379,.422),11.44,.32,.134,warm,luminous)
	end
	local last,complete,credited
	return function(t,sim)
		local clear=sim.exitTime~=nil
		local stamped=sim.sealed==true
		if last==t and complete==clear and credited==stamped and not watch then return end
		last=t
		local six=clear and (not case or level.floor==5)
		local close=if six then math.clamp((t-sim.exitTime)*3,0,1) else 0
		animate(t,close)
		if complete~=clear or credited~=stamped then
			readout.Text=if six then "18:00" else "17:59"
			readout.TextColor3=if clear then gold else mint
			if case then
				punches[level.floor].Color=if stamped then gold elseif clear then mint else ivory
				header.Text=if clear then level.notice else "OFFICE OF HOURS"
				header.TextColor3=if clear then warm else paper
				tag.Text=if clear and level.floor==5 then "CLOCKED OUT" elseif stamped then "STAMPED" else "DESK "..case.desk
				tag.TextColor3=if stamped then gold else paper
			end
			complete,credited=clear,stamped
		end
		if sort then sort.CFrame=front*C((w/2-2)*math.sin(t*1.37),9.23,6) end
		if fold then fold.CFrame=base*C(2.4*math.sin(t),7.54+.53*math.cos(t*2.3),-2.1)*A(.46*math.sin(2*t),t,.313*t) end
		if watch then watch.Color=if (sim.bestFan or 0)>=2 then mint else warm end
	end
end
return Office
