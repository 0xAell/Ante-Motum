-- Noon uses an open sight and a three-step sun wheel. Its body is short
-- enough for a single wrist to carry the weight. All coordinates are in
-- the space of the gap between the two illuminated sight tips.
local Zenith = require(script.Parent:WaitForChild("Zenith"))
local Noon = {}
local V,C,A,rgb = Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local ink,graphite,steel = rgb(15,18,29),rgb(27,31,42),rgb(67,74,86)
local ceramic,brass,edge = rgb(222,222,195),rgb(146,85,36),rgb(232,166,66)
local flame,heat,coal = rgb(255,106,19),rgb(255,233,135),rgb(104,39,26)
local half = math.pi*.5
-- Keep a full figure's shoulders in the gap at medium distance.
local clear = .031
local disc = C(0,-.207,.086)
local grip = C(0,-.282,.021)*A(1.197,0,0)

Noon.style = {
	name="Noon",paint=graphite,trim=edge,glow=flame,body=.312,eye=1.558,
	carry=V(.632,-.079+clear,-1.49),cant=.101,
}

function Noon.sculpt(slab,rail,rivet)
	rail(C(0,-.163,0),{
		{-.997,.169,.177,ink},{-.979,.233,.247,brass},{-.951,.248,.261,edge},
		{-.932,.245,.26,graphite},{-.867,.249,.265,ink},{-.846,.254,.271,brass},
		{-.226,.273,.268,graphite},{-.19,.268,.273,steel},{-.167,.267,.264,ink},
		{-.097,.299,.297,brass},{.015,.287,.307,graphite},{.081,.267,.293,ink},
	})
	slab(C(0,-.163,-.997),.153,.153,.044,ink,0,.004,16)
	slab(C(0,-.163,-1.019),.139,.139,.008,brass,0,.002,16)
	-- A dark gutter through the center leaves the front bead distinct.
	slab(C(0,-.035,-.55),.079,.028,.693,ink,.008)
	slab(C(0,-.021,-.549),.019,.004,.662,brass,.002,0)
	slab(C(0,-.292,-.584),.13,.042,.638,ink,.012)
	slab(C(0,-.323,-.474),.079,.03,.439,brass,.009)
	for _,side in {-1,1} do
		local x=side*.13
		local flank=C(x,-.151,-.507)
		slab(flank,.058,.171,.654,ceramic,.022,.009)
		slab(flank*C(side*.027,0,-.011),.026,.142,.588,brass,.012,.004)
		slab(flank*C(side*.036,0,-.011),.022,.121,.573,ink,.01,.003)
		for k=1,5 do
			local rib=flank*C(side*.043,0,.126-k*.066)*A(-.36,0,0)
			slab(rib,.013,.095,.039,steel,.005,.003)
			slab(rib*C(side*.005,.009,0),.012,.068,.022,coal,.004,0)
		end
		local brow=C(.089*side,-.065,-.52)*A(0,0,-side*.55)
		slab(brow,.089,.046,.673,ceramic,.013,.007)
		slab(brow*C(0,.023,.007),.052,.007,.531,brass,.003,.001)
		slab(brow*C(0,.029,-.011),.038,.006,.438,ink,.002,0)
		for k=1,4 do
			slab(brow*C(0,.035,k*.064-.159)*A(0,side*.34,0),.042,.008,.012,edge,.002,0)
		end
		rail(C(.097*side,-.08,0)*A(0,0,-side*.285),{
			{-.245,.039,.069,ink},{-.193,.091,.116,brass},{-.167,.102,.128,ceramic},
			{.035,.082,.105,ceramic,.034},{.072,.096,.154,graphite,.046},
			{.097,.09,.165,brass,.053},{.112,.081,.162,edge,.056},
			{.119,.072,.151,ink,.055},
		})
		for k=0,2 do
			local fin=C(side*.162,-.19,-.137+.073*k)*A(-.37,0,side*.19)
			slab(fin,.044,.196,.054,if k==0 then brass else graphite,.017,.005)
			slab(fin*C(side*.019,.015,0),.014,.118,.022,edge,.005,.001)
		end
		local out=A(0,side*half,0)
		for _,z in {-.769,-.268} do rivet(C(side*.179,-.156,z)*out,.038) end
		slab(C(side*.132,-.307,-.043)*A(.21,0,side*.19),.046,.078,.224,brass,.019,.006)
	end
	-- Golden spokes around the rotating wheel and the three sockets.
	slab(disc,.294,.294,.109,graphite,0,.014,24)
	slab(disc*C(0,0,.052),.275,.275,.035,brass,0,.005,24)
	slab(disc*C(0,0,.067),.253,.253,.019,ink,0,.003,24)
	slab(disc*C(0,0,.078),.219,.219,.014,steel,0,.002,24)
	slab(disc*C(0,0,.085),.199,.199,.012,ink,0,.001,24)
	for i=1,30 do
		local mark=disc*A(0,0,i*math.pi/15)*C(0,.117,.078)
		slab(mark,.008,if i%5==0 then .038 else .016,.007,if i%5==0 then ceramic else edge,.002,0)
	end
	rail(grip,{
		{0,.189,.251,graphite},{.059,.204,.249,brass},{.084,.207,.261,edge},
		{.138,.183,.221,ink},{.303,.154,.191,graphite,-.034},{.388,.179,.248,ink,-.041},
		{.414,.198,.282,brass,-.04},{.427,.202,.282,edge,-.039},{.46,.175,.238,ink,-.036},
	})
	for _,side in {-1,1} do
		local plate=grip*C(side*.083,-.016,.244)*A(0,side*half,.11*side)
		slab(plate,.264,.145,.026,brass,.043,.005)
		slab(plate*C(0,0,.011),.242,.123,.022,graphite,.04,.005)
		for k=-2,2 do
			slab(plate*C(.035*k,0,.024)*A(0,0,.54),.014,.096,.008,if k==0 then edge else steel,.003,0)
		end
	end
end

-- Closed boxes and cylinders are also available while the mesh bakes.
function Noon.solid(group,add)
	local function pad(cf,x,y,z,color)
		return add(group,"Noon",V(x,y,z),cf,color)
	end
	pad(C(0,-.166,-.451),.241,.244,1.086,graphite)
	pad(C(0,-.164,-.948),.253,.253,.047,edge)
	pad(C(0,-.048,-.502),.211,.04,.693,ceramic)
	pad(C(0,-.028,-.51),.032,.007,.657,brass)
	for _,side in {-1,1} do
		local flange=C(side*.128,-.154,-.521)
		pad(flange,.051,.166,.625,ceramic)
		pad(flange*C(side*.021,0,0),.021,.127,.563,ink)
		for i=1,5 do
			pad(flange*C(side*.035,0,.117-i*.063)*A(-.36,0,0),.024,.091,.035,brass)
		end
		local horn=C(.117*side,-.044,.031)*A(0,0,-side*.285)
		pad(horn,.093,.184,.145,brass)
		pad(horn*C(0,0,.075),.071,.162,.024,ink)
		pad(C(side*.147,-.167,-.043),.046,.174,.249,graphite)
	end
	for i,color in {graphite,edge,ink,steel,ink} do
		local r=.314-.023*i
		local p=pad(disc*C(0,0,-.04+i*.025)*A(0,half,0),.028,r,r,color)
		p.Shape=Enum.PartType.Cylinder
	end
	pad(grip*C(0,-.013,.208),.182,.223,.422,ink)
	pad(grip*C(0,-.039,.422),.196,.276,.044,brass)
end

function Noon.new(shell,bone,add,bind,place)
	local body,rotor,shutter=bone(),bone(),bone()
	shell.attach(5,body,add,bind)
	local function lit(group,name,size,cf,tint)
		local p=add(group,name,size,cf,tint)
		p.Material=Enum.Material.Neon
		return p
	end
	local tip=lit(body,"Solar core",V(.046,.109,.109),C(0,-.163,-1.021)*A(0,half,0),heat)
	tip.Shape=Enum.PartType.Cylinder
	local trim={}
	for _,side in {-1,1} do
		local rear=C(.118*side,clear-.021,.125)*A(0,0,-side*.29)
		add(body,"Socket",V(.044,.092,.007),rear*C(0,-.014,-.004),steel)
		add(body,"Enamel",V(.037,.086,.007),rear*C(0,-.014,-.002),graphite)
		lit(body,"Tail",V(.022,.004,.01),rear*C(0,-.042,0),flame)
		lit(body,"Sightline",V(.018,.053,.008),rear,flame)
		lit(body,"Ivory",V(.036,.009,.01),rear*C(0,.021,0),heat)
		lit(body,"Limb",V(.013,.012,.593),C(.163*side,-.096,-.529),flame)
		trim[side]=add(shutter,"Porcelain",V(.047,.123,.192),C(.15*side,-.147,0)*A(.23,0,0),ceramic,"WedgePart")
		lit(shutter,"Vent",V(.013,.027,.152),C(.172*side,-.17,.022),flame)
	end
	add(body,"Fin",V(.023,.043,.043),C(0,clear-.037,-.888),ink)
	lit(body,"Bead",V(.012,.013,.016),C(0,clear-.009,-.888),heat)
	for i=0,11 do
		local arm=A(0,0,i*math.pi/6)*C(0,.072,0)
		local long=i%4==0
		add(rotor,"Star",V(if long then .012 else .006,if long then .045 else .021,.008),arm,if long then ceramic else brass)
	end
	local spine=lit(rotor,"Pointer",V(.009,.07,.011),C(0,.034,.004),heat)
	lit(rotor,"Gnomon",V(.031,.031,.013),C(0,0,.011)*A(0,0,math.pi/4),flame)
	local cells={}
	for j=1,3 do
		local bezel=disc*A(0,0,(j-2)*.672)*C(0,-.115,.096)
		add(body,"Setting",V(.077,.048,.022),bezel,ink)
		cells[j]=lit(body,"Sun "..j,V(.057,.029,.013),bezel*C(0,0,.013),heat)
	end
	-- A three-stroke gnomon sits on a dark facet above the hour wheel.
	local mark=C(0,-.056,.12)
	add(body,"Obsidian",V(.083,.086,.036),mark*A(0,0,.785),ink)
	local crest={}
	for k=0,2 do
		local axis=mark*A(0,0,k*math.pi*2/3)
		crest[k+1]=lit(body,"Crest",V(.062,.007,.004),axis*C(0,-.017,.022),heat)
		lit(body,"Echo",V(.033,.003,.004),axis*C(0,-.009,.022),ceramic)
	end
	local rig={frame=5,shell=shell.get(5),tip=tip}
	function rig:pose(camera,_mode,focus,width,kick,roll,change,_reload,ammo,_primed,_counter,_charge,discharge)
		local glow=if discharge then discharge.heat else 0
		local energy=discharge and discharge.energy or 0
		local settle=discharge and discharge.sweep or 0
		local wind=discharge and discharge.winding or 0
		if discharge and discharge.zenith then ammo=math.min(math.ceil(discharge.zenith/2),Zenith.pairs(wind)) end
		local collect=discharge and discharge.collect or 0
		if self.cells~=ammo or self.glow~=glow or self.energy~=energy or self.collect~=collect then
			self.collect=collect
			self.energy=energy
			self.cells,self.glow=ammo,glow
			for j,light in cells do
				light.Color=if ammo>=j then heat:Lerp(ceramic,glow) else coal
				light.Material=if ammo>=j then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
			-- The primary receives the cell. Keep Noon's three reserve lights exact.
			spine.Color=heat:Lerp(flame,math.max(glow,energy*(1-settle),1-math.abs(collect-.22)*5))
			for j,bar in crest do
				local lit=math.max(0,1-math.abs(collect-1+j*.18)*4.5)
				bar.Color=(if ammo==0 then coal else heat:Lerp(ceramic,glow)):Lerp(flame,lit)
			end
			for _,p in trim do p.Color=ceramic:Lerp(flame,.68*math.max(glow,energy*(1-settle))) end
		end
		local base=Noon.style.carry
		local hip=1-focus
		local pos=V(base.X*width*hip^1.68, (base.Y-.127*(1-width))*hip,
			base.Z+( -Noon.style.eye-base.Z-.214*(1-width))*focus)
		local lift=math.max(0,kick)
		-- The rear sight arcs to the right. Pivot the long axis upward
		-- and bring it back through the aiming line without steering the eye.
		local drift=width*(.063*roll*hip+lift*(.063*hip+.175*focus))
		local mount=camera*C(pos+V(drift,kick*(.076*hip-.158*focus)-.049*change,kick*(.22*hip+.187*focus)))
			*A(.063*hip+kick*(.518*hip+.854*focus),.12*hip+.032*roll+.047*focus*lift,
				.127*hip-.079*math.sin(focus*math.pi)+.09*roll+.199*focus*lift-.09*change)
		if wind>0 then mount=Zenith.raise(camera,mount,width,wind) end
		local cf=mount*C(0,-clear,0)
		place(body,cf)
		place(shutter,cf*C(0,0,-.25+.116*lift+.038*glow+.065*energy*(1-settle)))
		local turn=(ammo+glow-.21*lift)*math.pi*2/3-math.pi*4*wind
		self.hub=cf*disc*C(0,0,.099)
		place(rotor,self.hub*A(0,0,turn))
		local right=cf*C(.026,-.537,.071)*A(-.19,.09,-.115)
		local left=camera*C(-.42*width,-1.34,-.73)*A(-.76,-.33,-.69)
		return mount,left,right
	end
	return rig
end

return Noon
