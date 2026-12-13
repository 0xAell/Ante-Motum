-- Origin's exposed clock. The arc is just over a quarter turn. A link
-- enters behind the wheel and disappears inside the receiver on each pulse.
local Origin={}
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local ink,steel,shadow=rgb(14,16,25),rgb(64,69,82),rgb(22,24,34)
local gilt,bronze,ivory=rgb(235,172,78),rgb(141,82,33),rgb(255,233,165)
local hub=C(-.223,-.585,.12)
Origin.hub=hub
Origin.dial=hub*C(0,0,.222)
local axis=C(-.135,-.554,.244)
local step=math.pi/11

function Origin.sculpt(slab,rail,rivet)
	-- A recessed dark wheel behind the links, with a sunken gold dial.
	local face=hub*C(0,0,.171)
	slab(hub,.416,.416,.274,shadow,0,.016,24)
	slab(hub*C(0,0,.101),.43,.43,.029,steel,0,.006,24)
	slab(hub*C(0,0,.137),.408,.408,.061,ink,0,.008,24)
	slab(face,.351,.351,.014,bronze,0,.003,24)
	slab(face*C(0,0,.009),.337,.337,.02,shadow,0,.004,24)
	slab(face*C(0,0,.018),.232,.232,.012,steel,0,.002,20)
	slab(face*C(0,0,.025),.216,.216,.011,ink,0,.001,20)
	for i=1,12 do
		local notch=face*A(0,0,i*math.pi/6)
		slab(notch*C(0,.14,.02),.012,if i%3==0 then .043 else .021,.006,if i%3==0 then gilt else steel,.001,0)
	end
	for side=-1,1,2 do
		rivet(face*C(.065*side,0,.031),.024)
		slab(face*C(.022*side,.014,.033)*A(0,0,.59*side),.009,.092,.009,gilt,.003,0)
	end
	-- The stepped bridge is deliberately low-contrast against the case.
	rail(C(-.149,-.25,0),{
		{.122,.089,.106,ink},{.158,.119,.112,steel},{.192,.142,.13,shadow},
		{.297,.141,.127,shadow},{.312,.113,.12,ink},
	})
	for j=1,5 do
		local r=axis*A(0,0,j*step)*C(0,.332,-.044)
		slab(r,.118,.068,.074,ink,.011,.004)
	end
end

function Origin.attach(detailed,bone,add,place)
	local drum
	if not detailed then
		drum=bone()
		local function disc(z,width,depth,color)
			local p=add(drum,"Drum",V(depth,width,width),hub*C(0,0,z)*A(0,math.pi*.5,0),color)
			p.Shape=Enum.PartType.Cylinder
		end
		disc(0,.42,.281,ink)
		disc(.143,.348,.014,bronze)
		disc(.151,.33,.012,shadow)
	end
	local links={}
	for i=1,7 do
		local b=bone()
		local cap=add(b,"Link",V(.078,.074,.086),C(),gilt)
		local core=add(b,"Inset jewel",V(.018,.052,.052),C(0,0,.043)*A(0,math.pi*.5,0),ink)
		core.Shape=Enum.PartType.Cylinder
		if detailed then
			add(b,"Joint",V(.104,.037,.067),C(0,-.004,-.006),bronze)
			add(b,"Catchlight",V(.064,.006,.006),C(0,.035,.042),ivory)
		end
		links[i]={bone=b,cap=cap,core=core}
	end
	local previousHeat,previousCore
	return function(cf,age,progress,cells,heat,endless)
		if drum then place(drum,cf) end
		local t=math.clamp(age/.073,0,1)
		local wind=math.clamp((progress-.27)/.49,0,1)
		local u=(t*t*(3-2*t)-5*wind*wind*(3-2*wind))%1
		local dial=cf*axis
		local core=if endless then ivory elseif cells==0 then bronze else ink
		for i,link in links do
			local index=i-u
			local fold=math.clamp(math.min(index-.28,6.46-index)*1.46,0,1)
			local f=dial*A(0,0,index*step)*C(0,.248+.091*fold,-.101*(1-fold))
			place(link.bone,f)
			if heat~=previousHeat then
				local hot=math.max(0,2.5-index)*heat
				link.cap.Color=gilt:Lerp(ivory,math.min(1,hot))
			end
			if core~=previousCore then link.core.Color=core end
		end
		previousHeat,previousCore=heat,core
	end
end

return Origin
