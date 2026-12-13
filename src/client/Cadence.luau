-- White enamel over a blue frame. The open fork and the three moving
-- keys are visible from the shoulder and in the rotating Vault exhibit.
local Cadence={}
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local enamel,blue,indigo=rgb(232,237,230),rgb(43,92,175),rgb(18,37,78)
local ink,steel,gold=rgb(16,23,38),rgb(97,124,148),rgb(246,173,57)
local glow=rgb(118,232,255)

Cadence.style={
	name="Cadence",paint=blue,trim=enamel,glow=glow,glass=rgb(20,81,122),
	width=.164,height=.161,curve=.43,flare=-.118,body=.266,length=1.11,
	eye=1.36,carry=V(.717,.03,-1.715),cant=.065,counter=C(0,-.01,0),
	seat=C(0,-.092,-.135)*A(.082,0,0),
}

-- Each side of the fork slopes out from the foot of the window.
local function fork(side)
	return C(side*.157,.018,-.029)*A(0,0,-side*.122)
end

function Cadence.bezel(slab,rivet)
	slab(C(0,-.133,0),.285,.048,.167,indigo,.018)
	slab(C(0,-.115,.076),.247,.009,.021,steel,.004,.002)
	for side=-1,1,2 do
		local leg=fork(side)
		slab(leg,.044,.343,.187,ink,.015,.009)
		slab(leg*C(side*.021,-.043,-.029),.054,.242,.212,blue,.016,.007)
		slab(leg*C(side*.004,.043,.091),.039,.25,.028,enamel,.012,.006)
		slab(leg*C(-side*.012,.039,.106),.006,.217,.004,gold,.001,0)
		slab(leg*C(side*.017,.041,.104),.009,.228,.009,steel,.003,.001)
		slab(leg*C(side*.005,.147,.103),.035,.015,.009,indigo,.004,0)
		local knee=C(.124*side,-.104,.012)*A(0,0,side*.65)
		slab(knee,.065,.112,.149,ink,.015,.006)
		slab(knee*C(0,0,.076),.048,.093,.012,enamel,.011,.002)
		rivet(knee*C(0,-.026,.084),.018)
		local pin=leg*C(side*.045,-.109,-.021)*A(0,side*math.pi/2,0)
		slab(pin,.103,.103,.036,steel,0,.004,12)
		slab(pin*C(0,0,.02),.084,.084,.009,ink,0,.002,12)
		slab(pin*C(0,0,.025),.042,.042,.011,gold,0,.002,6)
		for j=0,2 do
			slab(leg*C(side*.022,-.123+j*.024,.082)*A(0,0,side*.39),.029,.011,.007,gold,.002,0)
		end
	end
end

function Cadence.side(side,slab,rail,rivet)
	-- A separate white shoulder sits above each bank of blue inlays.
	rail(C(.105*side,-.238,0),{
		{.247,.07,.063,ink},{.336,.115,.105,blue},{.39,.107,.138,enamel},
		{.415,.104,.14,gold},{.432,.105,.14,ink},{.993,.12,.158,indigo},
		{1.025,.126,.174,enamel},{1.16,.14,.205,enamel,-.017},
	})
	local top=C(.107*side,-.158,.73)*A(-.033,0,-side*.115)
	slab(top,.117,.043,.67,enamel,.016,.008)
	slab(top*C(0,.012,0),.081,.031,.626,ink,.012,.005)
	slab(top*C(side*.047,.021,0),.008,.005,.532,gold,.001,0)
	local face=C(side*.16,-.277,.726)*A(0,side*math.pi/2,0)
	slab(face,.627,.136,.027,blue,.03,.008)
	slab(face*C(0,.051,.016),.544,.012,.008,enamel,.003,.002)
	slab(face*C(0,-.051,.016),.526,.006,.008,indigo,.002,0)
	for j=1,3 do
		local n=face*C(.055+.046*j,0,.016)*A(0,0,.41)
		slab(n,.033,.078,.011,ink,.005,.002)
		slab(n*C(0,0,.006),.013,.064,.005,if j==3 then gold else enamel,.002,0)
	end
	for sign=-1,1,2 do
		rivet(face*C(.269*sign,0,.017),.023)
	end
	-- The hooked return is separate from the three sliding keys.
	local hook=C(.114*side,-.158,1.141)*A(.178,0,-side*.17)
	slab(hook,.131,.084,.176,ink,.022,.008)
	slab(hook*C(0,.007,.003),.116,.091,.121,enamel,.019,.006)
	slab(hook*C(.01*side,.054,.003),.013,.005,.088,blue,.002,0)
end

function Cadence.solidSight(pad)
	pad("Saddle",C(0,-.132,0),.294,.041,.146,indigo)
	for side=-1,1,2 do
		local leg=fork(side)
		pad("Fork",leg,.046,.343,.186,ink)
		pad("Inlay",leg*C(0,.038,.096),.036,.26,.014,enamel)
		pad("Wire",leg*C(-.012*side,.038,.104),.005,.21,.004,gold)
		pad("Foot",C(.124*side,-.104,.012)*A(0,0,side*.65),.061,.115,.151,indigo)
	end
end

function Cadence.solidSide(side,pad)
	pad("Shoulder",C(.105*side,-.209,.721),.117,.137,.684,enamel)
	pad("Well",C(.107*side,-.145,.721),.08,.021,.632,ink)
	pad("Inlay",C(.161*side,-.267,.712),.029,.126,.615,blue)
	pad("Return",C(.116*side,-.149,1.135)*A(.16,0,0),.123,.084,.153,enamel)
end

-- Three paired keys play in launch order. Each has its own hand time,
-- so a second pulse cannot rewind the first one. The six lamps remain
-- on the glass when the moving housing is hidden behind the sight.
function Cadence.keys(body,bone,add,place)
	local rows={}
	for j=1,3 do
		local track=bone()
		local lamps={}
		for side=-1,1,2 do
			local key=C(side*.106,0,0)*A(.12,0,-side*.11)
			add(track,"Key",V(.068,.038,.145),key,if j==3 then gold else blue)
			add(track,"Cap",V(.056,.011,.083),key*C(0,.02,-.017),enamel)
			local lamp=add(track,"Pulse",V(.054,.012,.023),key*C(0,.021,.038),glow)
			local dot=add(body,"Measure",V(.018,.004,.003),C(side*(.099+.005*j),-.071+j*.016,.042)*A(0,0,side*.24),glow)
			lamp.Material,dot.Material=Enum.Material.Neon,Enum.Material.Neon
			table.insert(lamps,lamp)
			table.insert(lamps,dot)
		end
		rows[j]={track=track,lamps=lamps}
	end
	return function(cf,discharge,ammo,progress,endless)
		for j,row in rows do
			local age=if discharge and discharge.keys then discharge.keys[j] or 1 else 1
			local lift=if age<.21 then math.exp(-age*16)*(.6+.68*math.sin(36*age)) else 0
			local ready=endless or ammo>=j or (ammo==0 and progress>.16+j*.19)
			local tint=if lift>.14 then gold elseif ready then glow else indigo
			if tint~=row.tint then
				row.tint=tint
				for _,p in row.lamps do p.Color=tint end
			end
			local z=.36+j*.179
			place(row.track,cf*C(0,-.129+.006*j+.047*lift,z+.019*lift)*A(.27*lift,0,0))
		end
	end
end

return Cadence
