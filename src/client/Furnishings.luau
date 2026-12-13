-- All playable furniture fits the existing collision prisms. Full chairs,
-- plants and open desks belong behind the perimeter glazing, out of play.
local Furniture={}
local C,A=CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local ivory,linen,dust=rgb(244,243,232),rgb(214,216,203),rgb(162,175,168)
local graphite,ink,steel=rgb(47,61,63),rgb(22,37,40),rgb(84,104,103)
local manila,tobacco=rgb(237,188,100),rgb(152,100,67)
local screen,signal=rgb(13,71,72),rgb(139,255,202)
local neon=Enum.Material.Neon

local function terminal(add,f,light)
	-- The deep case, projecting bezel and recessed phosphor read even
	-- when the faces of the small terminal are only a few pixels across.
	add("Computer",f*C(0,.18,0),1.69,.36,1.28,linen)
	add("Disk slot",f*C(.36,.21,.647),.69,.074,.017,ink)
	add("Pilot light",f*C(-.65,.19,.65),.096,.059,.024,light,neon)
	local g=f*C(0,1.03,.03)*A(-.078,0,0)
	add("CRT",g,1.56,1.24,1.19,ivory)
	add("Bezel",g*C(0,.04,.597),1.36,.982,.024,graphite)
	add("Phosphor",g*C(0,.04,.616),1.24,.865,.027,screen)
	for i=1,3 do
		local n=.35+.13*(i%3)
		add("Register line",g*C(-.51+n/2,.39-i*.127,.634),n,.036,.012,light,neon)
	end
	add("Cursor",g*C(-.464,-.13,.635),.083,.04,.015,light,neon)
	add("Keyboard",f*C(0,.076,1.012)*A(.09,0,0),1.68,.114,.56,linen)
	add("Keys",f*C(-.115,.144,1)*A(.09,0,0),1.317,.04,.425,steel)
	add("Number pad",f*C(.657,.144,1)*A(.09,0,0),.204,.04,.425,dust)
end

local function files(add,f,depth)
	add("Folder",f,1.25,.044,.94,manila)
	add("Forms",f*C(.046,.042,-.01)*A(0,-.09,0),1.086,.047,.83,ivory)
	add("Heading",f*C(-.188,.069,-.272),.47,.009,.065,steel)
	if depth then
		add("Stapler",f*C(.68,.12,.18)*A(.14,.41,0),.18,.204,.59,graphite)
	end
end

local function phone(add,f,accent)
	local desk=f*A(.223,0,0)
	add("Telephone",f*C(0,.117,0),1.18,.218,.9,graphite)
	add("Keypad",desk*C(.168,.226,.115),.68,.097,.439,dust)
	for i=-1,1 do add("Dial",desk*C(.168,.285,.12+i*.118),.55,.026,.072,ink) end
	local cradle=f*C(-.37,.29,0)*A(-.038,.06,0)
	add("Handset",cradle,.23,.137,.959,accent)
	for j=-1,1,2 do add("Earpiece",cradle*C(0,.019,j*.408),.323,.201,.253,ink) end
	add("Line light",desk*C(.133,.306,-.273),.453,.038,.082,signal,neon)
end

function Furniture.chair(add,f)
	add("Caster",f*C(0,.18,0),1.64,.134,.25,graphite)
	add("Caster",f*C(0,.18,0),.25,.134,1.64,graphite)
	add("Chair post",f*C(0,.76,0),.28,1.15,.28,steel)
	add("Seat pad",f*C(0,1.23,0),1.72,.33,1.65,graphite)
	add("Back support",f*C(0,1.96,.746),.37,1.51,.178,ink)
	add("Chair back",f*C(0,2.73,.82)*A(.114,0,0),1.74,1.28,.31,steel)
end

-- A single desk behind the interior partition is still in use.
-- The object is part of the furniture, outside the collision boundary.
function Furniture.personal(add,desk,seat,prop)
	local f=desk*C(1.976,2.074,.29)*A(0,-.23,0)
	local function round(name,at,h,d,color)
		local p=add(name,at*A(0,0,math.pi/2),h,d,d,color)
		p.Shape=Enum.PartType.Cylinder
	end
	if prop=="coat" then
		local g=seat*C(0,3.19,.85)
		add("Overcoat",g*C(-.124,-.77,.233)*A(.09,0,.042),1.433,1.886,.175,manila)
		add("Collar",g*C(-.118,.217,.009)*A(-.094,0,.071),1.528,.263,.645,manila)
		for _,side in {-1,1} do
			add("Sleeve",g*C(-.134+side*.865,-.636,.344)*A(.167,0,.129*side),.387,1.747,.365,manila)
		end
		add("Seam",g*C(-.136,-.763,.338)*A(.09,0,.042),.025,1.723,.015,tobacco)
		return g
	elseif prop=="cake" then
		round("Box",f*C(0,.223,0),.438,1.397,ivory)
		round("Icing",f*C(0,.419,0),.105,1.423,manila)
		for i=1,7 do
			add("Birthday candle",f*A(0,i*math.pi*2/7,0)*C(0,.684,.453),.074,.426,.072,ivory)
		end
		local flower=f*C(.212,.486,.043)
		for i=1,5 do
			local petal=flower*A(0,i*math.pi*.4,0)*C(0,0,.127)
			add("Sugar petal",petal,.137,.087,.219,ivory).Shape=Enum.PartType.Ball
		end
		round("Sugar centre",flower*C(0,.036,0),.08,.155,tobacco)
	elseif prop=="radio" then
		add("Radio",f*C(0,.461,0),1.49,.915,.655,tobacco)
		add("Speaker",f*C(-.256,.461,.341),.814,.708,.044,ink)
		add("Tuner",f*C(.445,.646,.344),.438,.169,.043,manila)
		add("Aerial",f*C(-.334,1.513,0)*A(0,0,-.292),.039,1.351,.039,steel)
	elseif prop=="mug" then
		round("Mug",f*C(0,.402,0),.803,.724,manila)
		round("Coffee",f*C(0,.806,0),.012,.606,tobacco)
		for i=-1,1,2 do add("Handle",f*C(.436,.41+i*.2,0),.285,.08,.109,manila) end
		add("Handle",f*C(.586,.41,0),.088,.48,.109,manila)
	elseif prop=="key" then
		add("Tag",f*C(-.33,.047,0),.586,.079,.489,manila)
		add("Key",f*C(.31,.042,0),.71,.077,.117,steel)
		for i=1,2 do add("Tooth",f*C(.317+i*.146,.042,.097),.079,.079,.14,steel) end
	else
		for i=1,if prop=="card" then 1 else 2 do
			local g=f*C(.226*i-.32,i*.046,.273*i-.41)*A(0,i*.237,0)
			add("Ticket",g,1.15,.044,.719,ivory)
			add("Validity",g*C(.336,.029,0),.123,.018,.71,if prop=="rail" then steel else manila)
			add("Seat number",g*C(-.21,.029,.091),.47,.019,.138,ink)
		end
	end
	return nil
end

function Furniture.bay(add,f,i,prop)
	add("Desk",f*C(0,2,0),5.94,.13,2.7,ivory)
	add("Pedestal",f*C(-2.19,1,0),1.42,1.93,2.56,dust)
	add("Modesty",f*C(0,1.26,-1.19),5.87,1.38,.1,linen)
	add("Leg",f*C(2.82,1,0),.12,1.92,2.61,steel)
	terminal(add,f*C(.27,2.068,-.512),if i%2==1 then signal else manila)
	local seat=f*C(.28,0,2.38)*A(0,if i%2==0 then -.48 else .18,0)
	Furniture.chair(add,seat)
	if prop then Furniture.personal(add,f,seat,prop) end
	add("Desk tidy",f*C(-1.94,2.28,-.54),1.21,.418,1.11,linen)
	add("Receiver",f*C(-1.94,2.59,-.62)*A(-.21,.16,0),1.39,.24,.316,graphite)
end

function Furniture.plant(add,f)
	add("Planter",f*C(0,.637,0),1.41,1.274,1.41,linen)
	add("Soil",f*C(0,1.285,0),1.21,.052,1.21,graphite)
	for i=1,9 do
		local a=i*2.4
		local branch=f*A(0,a,0)*C(0,1.28,0)*A(0,0,.12+(i%4)*.12)
		local h=1.16+i%3*.48
		local tone=({rgb(43,83,74),rgb(39,110,88),rgb(88,131,95)})[1+i%3]
		add("Stem",branch*C(0,h/2,0),.044,h,.044,tone)
		add("Leaf",branch*C(0,h+.43,0)*A(.28,.32,.26),.41,1.34,.075,tone)
	end
end

local function filing(add,f,w,h,d,tone)
	add("Cabinet",f*C(0,h/2,0),w-.061,h-.05,d-.079,steel)
	local count=math.max(2,math.floor(h/1.15))
	for j=1,count do
		local rise=(h-.25)/count
		local face=f*C(0,.141+(j-.5)*rise,d/2-.057)
		add("File drawer",face,w-.104,rise-.042,.113,tone)
		add("Chrome pull",face*C(0,.067,.067),math.min(w*.34,1.25),.086,.052,graphite)
		add("Index tab",face*C(-w*.335,.19,.06),.454,.228,.03,if j==2 then manila else ivory)
	end
	add("Cabinet top",f*C(0,h-.047,0),w,.094,d,linen)
end

local function copier(add,f,w,h,d,accent)
	local top=f*C(0,h,0)
	add("Duplicator",f*C(0,h*.39,0),w-.12,h*.78,d-.11,linen)
	add("Copier output",top*C(0,-h*.239,0),w-.08,h*.219,d,graphite)
	for j=1,3 do
		local tray=f*C(0,h*(.122+.192*(j-1)),d/2-.076)
		add("Paper tray",tray,w-.2,h*.175,.16,ivory)
		add("Recess",tray*C(0,.18,.097),1.27,.17,.053,steel)
	end
	add("Scanner",top*C(0,-h*.117,0),w,.137*h,d,ivory)
	add("Scanner seam",top*C(0,-h*.049,0),w-.04,.063,d-.065,graphite)
	add("Feeder",top*C(-w*.08,-h*.026,0),w*.76,h*.052,d-.33,dust)
	local panel=top*C(.255*w,-h*.115,d/2)
	add("Console",panel,1.62,.46,.042,graphite)
	add("Counter",panel*C(-.302,0,.03),.727,.28,.02,signal,neon)
	for i=0,2 do add("Button",panel*C(.19+i*.206,0,.037),.128,.128,.035,if i==2 then accent else ivory) end
	add("Fax",top*C(-w*.203,-h*.339,d*.27),w*.392,.076,d*.44,ivory)
end

local function counter(add,f,w,h,d,accent,wood)
	local top=f*C(0,h,0)
	add("Worktop",top*C(0,-.09,0),w,.18,d,ivory)
	add("Counter front",f*C(0,h/2,0),w-.094,h-.36,d-.065,if wood then tobacco else linen)
	add("Shadow gap",top*C(0,-.215,0),w-.057,.08,d-.02,graphite)
	local strips=math.min(12,math.floor(w/.65))
	for j=1,strips do
		local x=(j-.5)/strips-.5
		add("Flute",f*C(x*(w-.14),h*.477,d/2-.011),.032,h-.476,.026,if wood then graphite else dust)
	end
	add("Identification",f*C(-.32*w,h*.65,d/2),math.min(1.25,w*.26),.276,.036,accent)
end

function Furniture.cover(add,level,w,index,accent)
	local f=C(w.x,0,w.z)
	local width,h,d=w.w,w.h,w.d
	local low=h<3.6
	local seat=level.seal
	local stamped=seat and w.x==seat.x and w.z==seat.z
	for i,margin in {.51,.175} do
		local edge=add("Contact band",f*C(0,-.011+i*.003,0),width+margin,.002,d+margin,ink)
		edge.Transparency,edge.CastShadow=if i==1 then .91 else .8,false
	end
	add("Kick plate",f*C(0,.104,0),width-.19,.208,d-.19,graphite)
	local scene=level.scene
	if d>width and not low then
		f*=A(0,-math.sign(w.x)*math.pi/2,0)
		width,d=d,width
	end
	if low then
		counter(add,f,width,h,d,accent,scene=="eclipse")
		if width>3.1 and not stamped then
			-- Loose forms on the counter are drawn by Looseleaf.
			if width>5 then add("Stapler",f*C(-.61,h+.119,.457)*A(.14,.32,0),.18,.204,.59,graphite) end
			if width>6 and (scene=="gallery" or scene=="loom" or scene=="bindery") then
				phone(add,f*C(width*.319,h,0)*A(0,-.357,0),accent)
			elseif width>7 then files(add,f*C(width*.347,h+.023,.18)*A(0,-.36,0)) end
		end
		if stamped then
			local stand=f*C(0,h+.037,0)
			add("Punch plate",stand,1.75,.068,1.36,steel)
			add("Time slot",stand*C(0,.036,.436),1.24,.021,.096,ink)
			add("Card stock",stand*C(0,.106,.462),.93,.231,.042,ivory)
			for j=-1,1 do add("Punch",stand*C(.247*j,.154,.487),.116,.083,.016,accent) end
		end
	elseif scene=="press" and w.finish=="press" then
		copier(add,f,width,h,d,accent)
	elseif scene=="eclipse" then
		add("Walnut",f*C(0,h*.5,0),width,h-.16,d,tobacco)
		for i=-3,3 do add("Slat",f*C(width*i/8,h*.5,d*.5),.079,h-.23,.053,graphite) end
		add("Top",f*C(0,h-.077,0),width,.154,d,graphite)
		add("Division light",f*C(0,h*.71,0),width+.012,.054,d+.014,manila,neon)
	elseif scene=="loom" or (scene=="gallery" and index~=4 and d>=2.8) then
		-- Desk and chair are at a cubicle. Opaque dividers, the back
		-- and the raised terminal fill the high section of the prism.
		local side=if w.x<0 then 1 else -1
		local base=f*C(0,.176,0)
		local height=h-.176
		counter(add,base,width,2.03,d,accent,false)
		local rise=height-2.03
		local back=base*C(0,2.03+rise/2,-d*.5+.103)
		add("Partition",back,width,rise,.206,if index%3==0 then accent else dust)
		add("Partition cap",back*C(0,rise/2-.05,0),width+.018,.1,.22,graphite)
		add("Divider",base*C((width/2-.113)*side,2.03+rise/2,0),.226,rise,d,linen)
		add("Note",back*C(-width*.31,.17,.107)*A(0,0,.13),.52,.64,.02,ivory)
		add("Note",back*C(-width*.21,-.33,.126)*A(0,0,-.16),.33,.36,.025,manila)
		terminal(add,base*C(.14,2.035,-.062),signal)
		local divider=base*C(0,2.03+rise/2,d/2-.032)
		local panel=add("Privacy screen",divider,width-.053,rise,.062,rgb(152,189,187))
		panel.Transparency,panel.CastShadow=.67,false
		add("Partition cap",divider*C(0,rise/2-.05,0),width,.1,.082,graphite)
		add("Privacy band",divider*C(0,rise*.183,.04),width,.126,.023,ivory)
		if width>4.65 then files(add,base*C(-width*.291,2.065,.35)*A(0,.1,0)) end
	elseif scene=="lightwell" then
		add("Column",f*C(0,h/2,0),width,h,d,ivory)
		add("Enamel",f*C(0,h*.719,0),width+.018,.52,d+.018,accent)
		add("Post light",f*C(0,h-.063,0),width+.02,.115,d+.02,ivory,neon)
	else
		filing(add,f,width,h,d,if index%2==0 then linen else dust)
	end
end
return Furniture
