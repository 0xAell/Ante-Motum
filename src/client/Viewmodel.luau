-- First-person art for the six primary emitters. Everything moves from the
-- glass center, so a new silhouette can't change the direction of a shot.
local Origin = require(script.Parent:WaitForChild("Origin"))
local Noon = require(script.Parent:WaitForChild("Noon"))
local Cadence = require(script.Parent:WaitForChild("Cadence"))
local Shell = require(script.Parent:WaitForChild("EmitterShell"))
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local black, slate = rgb(12,18,26),rgb(47,61,72)
local ivory = rgb(228,231,217)
local gold, mint = rgb(255,164,55),rgb(101,255,207)
local Viewmodel = {}

-- Recut the six side notches on Vault frames as three metal inlays on
-- either side of the counter. The number of lit pairs carries the grade
-- even in grayscale. All six stay outside the digits and the lens.
local finishes={
	{metal=rgb(131,167,186),light=rgb(144,224,255)},
	{metal=rgb(170,136,198),light=rgb(223,182,255)},
	{metal=rgb(230,157,57),light=rgb(255,211,96)},
}
local function engraving(s,body,add)
	local rays={}
	local panel=s.counter or CFrame.identity
	for i=1,3 do
		local x,y=.075+.014*(i-1),-.182-.01*(i-1)
		local pair={}
		for side=-1,1,2 do
			local cf=panel*C(side*x,y,.127+.005*i)*A(-.09,0,-side*(.24+.23*i))
			pair[side]=add(body,"Inlay "..i,V(.009,.082-.012*i,.014),cf,slate)
		end
		rays[i]=pair
	end
	local last
	return function(rank,heat,energy,sweep,collect)
		local finish=finishes[rank]
		local wave=math.max(heat,energy*(1-sweep),collect)
		if last==rank and wave==0 then return end
		last=if wave==0 then rank else nil
		for i,pair in rays do
			local lit=i<=rank
			local flash=math.max(heat,energy*math.max(0,1-math.abs(sweep*4-i)),collect*math.max(0,1-math.abs(collect*5-i)))
			local color=if lit then finish.light:Lerp(ivory,math.min(1,flash)) else slate
			local material=if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
			for _,p in pair do p.Color,p.Material=color,material end
		end
	end
end

local patterns = {
	[0]="1111110", "0110000", "1101101", "1111001", "0110011",
	"1011011", "1011111", "1110000", "1111111", "1111011",
}
local paths = {{0,1},{1,.5},{1,-.5},{0,-1},{-1,-.5},{-1,.5},{0,0}}
-- Reuse the fourteen lit segments for the two loops on Chorus. The
-- visible reserve and the HUD change on exactly the same hand tick.
local loops={}
local curve={{0,0},{.012,.011},{.022,.011},{.028,.006},{.028,-.006},{.022,-.011},{.012,-.011},{0,0}}
for sign=-1,1,2 do
	for j=1,7 do
		local a,b=curve[j],curve[j+1]
		local x,y=sign*(b[1]-a[1]),b[2]-a[2]
		local roll=math.atan2(y,x)
		local length=math.sqrt(x*x+y*y)+.001
		table.insert(loops,{
			frame=C(sign*(a[1]+b[1])*.5,-.16+(a[2]+b[2])*.5,.122)*A(0,0,roll),
			size=V(length,.0045,.002),
		})
	end
end
local loopPose={}
for i,segment in loops do loopPose[i]=segment.frame end
local function digits(group,add)
	local strips,sizes={},{}
	for n=1,2 do
		for j,xy in paths do
			local size=if xy[1]==0 then V(.018,.0035,.002) else V(.0035,.014,.002)
			local cf=C((n-1.5)*.034+xy[1]*.010,-.16+xy[2]*.016,.122)
			local part=add(group,"Readout",size,cf,slate)
			part.Material=Enum.Material.Neon
			table.insert(strips,part)
			table.insert(sizes,size)
		end
	end
	local active=false
	return function(amount,color,endless)
		for i,p in strips do
			if endless~=active then p.Size=if endless then loops[i].size else sizes[i] end
			if endless then
				p.Color=color
				continue
			end
			local num=if i<=7 then math.floor(amount/10) else amount%10
			p.Color=if string.byte(patterns[num],(i-1)%7+1)==49 then color else black
		end
		active=endless
	end
end

local function ease(t,low,high)
	local u=math.clamp((t-low)/(high-low),0,1)
	return u*u*(3-2*u)
end

-- The two crescents sit on the rear glass. The dark tunnel behind
-- them moves with the model independently of the small center mark.
local function aperture(group,add)
	local arcs={}
	local sea=rgb(108,255,218)
	for side=-1,1,2 do
		local function point(j)
			local a=.04+(math.pi-.08)*j/12
			local r=.119-.021*math.abs(math.cos(a))^27
			return V(r*math.cos(a),side*r*math.sin(a),.032)
		end
		for j=1,12 do
			local a,b=point(j-1),point(j)
			local d=b-a
			local lip=(j==1 or j==12)
			local cf=C((a+b)*.5)*A(0,0,math.atan2(d.Y,d.X))
			local p=add(group,"Crescent",V(d.Magnitude+.0004,if lip then .0028 else .0019,.001),cf,sea)
			p.Material=Enum.Material.Neon
			arcs[#arcs+1]={p, math.min(j,13-j)}
		end
	end
	return function(zoom,heat,hue)
		-- Paint in from the tips. An afterimage sweeps toward the
		-- poles as the flash recedes. No parts are rebuilt on a shot.
		for _,pair in arcs do
			local p,j=pair[1],pair[2]
			local amount=ease(zoom,(j-1)*.07,.59+j*.065)
			local gleam=math.max(0,1-math.abs((1-heat^.4)*8-j)*.67)
			p.Transparency=1-amount*(.72+.28*gleam)
			p.Color=sea:Lerp(hue:Lerp(ivory,.58),gleam)
		end
	end
end

-- Keep the glass open around the flight. Spindle counts its last six
-- cells along the edges, Vesper has two swept corners and Eclipse lifts
-- an amber needle on the far side of the window.
local function markings(id,s,body,bone,add,place,lamp)
	if id==2 or id==6 then return nil end
	if id==4 then
		local point=bone()
		add(point,"Pillar",V(.063,.069,.06),C(0,-.123,0),black)
		add(point,"Spire",V(.019,.072,.019),C(0,-.066,0),slate)
		for side=-1,1,2 do
			add(point,"Flank",V(.005,.069,.021),C(.011*side,-.066,0)*A(0,0,.138*side),black)
		end
		lamp(point,"Star",V(.008,.008,.006),C(0,-.031,.011)*A(0,0,math.pi/4))
		return function(mount,kick)
			-- Sink into the lower rim during the upswing to leave both
			-- the point of aim and the contact marker visible.
			place(point,mount*C(0,-.081*math.max(0,kick),-.093))
		end
	end
	local pips={}
	for side=-1,1,2 do
		for j=1,3 do
			local h=-.016-.009*j
			local length=s.width-.068-(j-1)*.007
			local cf=C((.034+.5*length)*side,h,.038)
			local size=V(length,.002,.001)
			if id==1 then
				cf=C(side*(.109-.003*j),-.009-.018*j,.037)*A(0,0,.18*side)
				size=V(.028,.005,.001)
			elseif id==3 then
				cf=C(side*(.097-.007*j),-.006-.013*j,.038)*A(0,0,-.78*side)
				size=V(.015,.002,.001)
			end
			local p=add(body,"Scale",size,cf,if id==0 then rgb(255,153,233) else s.glow)
			p.Material,p.Transparency=Enum.Material.Neon,.28
			if id==1 then pips[if side<0 then j else 7-j]=p end
		end
		if id==0 then
			local hash=add(body,"Etching",V(.004,.004,.003),C(side*.055,-.042,.038),ivory)
			hash.Material=Enum.Material.Neon
		end
	end
	if id~=1 then return nil end
	local last
	return function(_,_,ammo,progress)
		local n=if ammo>0 then math.min(ammo,6) else math.floor(6*ease(progress,.27,.768))
		local color=if ammo>6 or ammo==0 then s.glow else gold
		local state=if ammo>6 then 7 elseif ammo==0 then -n else n
		if last==state then return end
		last=state
		for i,p in pips do
			p.Color=if i<=n then color else black
			p.Transparency=if i>n or ammo>6 then .39 else .035
		end
	end
end

-- Secondary motion for the detailed shells. Every attachment is baked
-- once. Phase is sampled from the same spring and cooling curve as the
-- hands, including on the frame of a release.
local function mechanism(id,s,bone,add,place)
	if id==1 then
		local vents={}
		for side=-1,1,2 do
			for j=1,3 do
				local vane=bone()
				add(vane,"Louver",V(.028,.126,.043),C(0,-.052,0),s.paint)
				add(vane,"Lip",V(.034,.022,.049),C(0,-.112,0),s.trim)
				table.insert(vents,{vane,side,j})
			end
		end
		return function(cf,travel,heat,_,_,_,lift)
			for _,v in vents do
				local side,j=v[2],v[3]
				local angle=.13+.68*math.max(0,heat*1.2-j*.10)+.27*travel+.73*lift
				place(v[1],cf*C(side*.155,-.202,.793+.062*j)*A(-.31,0,side*angle))
			end
		end
	elseif id==2 then
		local wheel=bone()
		local axis=C(s.body*.39,-.163,.46)*A(-math.pi/2,0,0)
		add(wheel,"Second hand",V(.004,.037,.005),C(0,.012,.051),ivory)
		local jewel=add(wheel,"Sun",V(.011,.011,.008),C(0,0,.053)*A(0,0,.785),s.glow)
		jewel.Material=Enum.Material.Neon
		for i=1,3 do
			add(wheel,"Counterweight",V(.011,.005,.004),A(0,0,i*.31-.62)*C(0,-.022,.05),s.paint)
		end
		return function(cf,travel,heat,ammo,_,_,_,progress)
			local tick=(ammo+heat-.18*travel)*math.pi/6-2*math.pi*ease(progress,.34,.763)
			place(wheel,cf*axis*A(0,0,tick))
		end
	elseif id==3 then
		local fins={}
		for _,side in {-1,1} do
			for i=1,3 do
				local fin=bone()
				add(fin,"Feather",V(.057,.052,.234),C(0,0,.067),s.trim,"WedgePart")
				add(fin,"Inlay",V(.039,.005,.174),C(0,.002,.068)*A(-.218,0,0),slate)
				add(fin,"Barb",V(.012,.006,.139),C(0,.006,.068)*A(-.218,0,0),s.paint)
				local edge=add(fin,"Vein",V(.021,.012,.193),C(0,-.02,.069),s.glow)
				edge.Material=Enum.Material.Neon
				table.insert(fins,{fin,side,i})
			end
		end
		return function(cf,travel,heat,_,fan,_,lift)
			for _,v in fins do
				local side,i=v[2],v[3]
				local spread=.18*travel+.07*heat+.42*lift+(if fan then .14 else 0)
				local feather=cf*C(side*(.142+.015*i),-.184+.012*i,.312+.089*i)
				place(v[1],feather*A(-.09-spread*(1.3-.21*i),side*(.27+spread),-side*.53))
			end
		end
	elseif id==4 then
		local fins={}
		for _,side in {-1,1} do
			local arch=bone()
			local tab=add(arch,"Corona",V(.038,.04,.383),C(0,0,.156),s.trim,"WedgePart")
			tab.Material=Enum.Material.Neon
			for j=1,5 do
				add(arch,"Tooth",V(.061,.041,.027),C(0,.006,j*.061-.025)*A(.56,0,0),black)
			end
			fins[side]=arch
		end
		return function(cf,travel,heat,_,_,charged,open)
			for side,arch in fins do
				local lift=.22*travel+.09*heat+.49*open+(if charged then .116 else 0)
				place(arch,cf*C(.105*side,-.166,.371)*A(-lift,side*lift*.62,side*.29))
			end
		end
	end
	return nil
end

-- Kick about the shoulder, lift at the glass, focused lift, travel back.
local response = {
	[0]={.156,.078,.042,.162},
	{.119,.052,.027,.124},
	{.248,.127,.078,.201},
	{.168,.098,.053,.141},
	{.198,.116,.064,.182},
	[6]={.142,.075,.036,.158},
}

-- Tilt, yaw, roll and side travel of the frame while the left hand
-- catches the dial. Each dial follows its own arc in camera space.
local cycles = {
	[0]={pitch=.23,yaw=.15,roll=-.51,x=.22, hand=V(.055,-.147,-.995),bow=.126,turn=1},
	{pitch=.12,yaw=.38,roll=-.73,x=.23, hand=V(-.074,-.171,-.946),bow=.078,turn=-2},
	{pitch=.37,yaw=.09,roll=-.32,x=.16, hand=V(.139,-.086,-1.086),bow=-.068,turn=1},
	{pitch=.24,yaw=.23,roll=-.64,x=.19, hand=V(-.103,-.209,-.932),bow=.096,turn=-1},
	{pitch=.3,yaw=.31,roll=-.41,x=.22, hand=V(.055,-.132,-.975),bow=.011,turn=2},
	[6]={pitch=.27,yaw=.27,roll=-.48,x=.206, hand=V(.025,-.121,-.968),bow=.043,turn=-1},
}

-- The empty frame swings past the sight before the palm takes its
-- weight. Keep the center lane open while the dial is off its seat.
-- Sample each movement in absolute phase for pause and replay seeks.
local poses={
	{near=V(.834,.134,-1.14),rot=V(.53,.55,-.79),dip=.244},
	{near=V(.835,.426,-1.055),rot=V(1.09,.36,-.25),dip=.398},
	{near=V(1.067,.106,-1.323),rot=V(.33,.7,-1.04),dip=.12},
	{near=V(.827,.267,-1.13),rot=V(.743,.483,-.54),dip=.31},
	[6]={near=V(.857,.204,-1.159),rot=V(.659,.43,-.66),dip=.27},
}

local function shoulder(camera,optic,id,width,t)
	local pose=poses[id]
	local swing=ease(t,.117,.374)*(1-ease(t,.61,.874))
	local bump=math.sin(math.pi*ease(t,.704,.845))
	local check=math.sin(math.pi*ease(t,.25,.498))
	local slide=math.sin(math.pi*ease(t,.24,.77))
	local v,r=pose.near,pose.rot
	local rest=camera*C((v.X+.036*check-.065*slide)*width,v.Y+.037*check-.03*slide-.121*(1-width),v.Z-.23*(1-width))
		*A(r.X+.055*check-.075*slide,r.Y*width+.026*check,r.Z+.095*slide)
	local result=optic:Lerp(rest,swing)
	if bump>0 then
		result*=C(.023*bump,.031*bump,-.025*bump)*A(.031*bump,.015*bump,.062*bump)
	end
	return result
end

local function liftDial(camera,socket,cycle,width,progress,draw,id)
	if draw<=0 then return socket end
	local t=ease(progress,.18,.83)
	local bend=math.sin(math.pi*t)
	local sweep=(t-.5)*.38*math.sign(cycle.turn)
	local rail=cycle.hand
	local dip=if poses[id] then poses[id].dip else 0
	local sink=dip*math.sin(math.pi*ease(progress,.286,.534))
	local gather=dip*math.sin(math.pi*ease(progress,.505,.711))
	-- Keep space between Spindle's short case and the palm on portrait.
	local shift=if id==1 then .114*(1-width) else 0
	local hold=camera*C((rail.X+sweep-.51*sink+.29*gather)*width-shift,rail.Y+bend*cycle.bow-.093-sink+.165*gather,
		rail.Z+.108*bend-.22*(1-width)+.32*sink)*A(.25-.37*t-.85*sink,.24-.52*t+gather,-sweep*2-.92*sink)
	return socket:Lerp(hold,draw)
end

-- A short stem pushes the winding disk out past the side panels.
-- Recess the entire stem when the disk clicks back on the collar.
local function bearing(style,center,detailed,bone,add,place)
	local stem=bone()
	local axis=A(0,math.pi*.5,0)
	local function ring(label,z,r,d,tint)
		local p=add(stem,label,V(d,r,r),C(0,0,z)*axis,tint)
		p.Shape=Enum.PartType.Cylinder
		return p
	end
	ring("Spindle stem",-.105,.099,.18,slate)
	if detailed then
		ring("Keyway",-.026,.127,.021,style.trim)
		ring("Seal",-.049,.112,.017,black)
		for i=1,4 do
			local strip=add(stem,"Glow",V(.017,.01,.102),A(0,0,i*math.pi*.5)*C(0,.049,-.115),style.glow)
			strip.Material=Enum.Material.Neon
		end
	end
	return function(cf,compress)
		local base=cf*center*C(0,0,compress)
		place(stem,base)
		return base
	end
end

function Viewmodel.new(id,bone,add,bind,place)
	if id==5 then return Noon.new(Shell,bone,add,bind,place) end
	local s=Shell.style(id)
	local body,case,rotor,plate=bone(),bone(),bone(),bone()
	Shell.attach(id,body,add,bind)
	local lights,leaves,wings,glass,glyph={},{},{},{},{}
	local casings={}
	local function lamp(group,name,size,cf)
		local p=add(group,name,size,cf,s.glow)
		p.Material=Enum.Material.Neon
		table.insert(lights,p)
		return p
	end
	local mark=markings(id,s,body,bone,add,place,lamp)
	local keys=if id==6 then Cadence.keys(body,bone,add,place) else nil
	-- The open circle disappears as the projected marks come into focus.
	local scaleColor=if id==0 then rgb(255,153,233) else s.glow
	local crescent=if id==2 then aperture(body,add) else nil
	for j=1,if crescent or id==4 or keys then 0 else 10 do
		local f=A(0,0,j*math.pi*.2)*C(0,.024,.039)
		local p=add(body,"Insignia",V(.016,.0025,.002),f,scaleColor)
		p.Material=Enum.Material.Neon
		table.insert(glyph,p)
	end
	local counterFace=bone()
	local show=digits(counterFace,add)
	local inlay=if id>0 then engraving(s,body,add) else nil
	local tip=lamp(case,"Pulse core",V(.04,.158,.158),C(0,-.315,-1.125*s.length)*A(0,math.pi/2,0))
	tip.Shape=Enum.PartType.Cylinder
	local halo=lamp(case,"Arc light",V(.027,.249,.249),C(0,-.315,-.991*s.length)*A(0,math.pi/2,0))
	halo.Shape=Enum.PartType.Cylinder
	-- Narrow tinted panes fit behind the bezel. The middle stays optically
	-- clear enough to read a red figure against white concrete.
	for i=-4,4 do
		local h=(s.height-.019)*1.87/9
		local v=math.abs(i/4.5)
		local curve=if crescent then 1 else s.curve
		local w=(s.width-.017)*(1-v^(2/curve))^(curve*.5)*(1-i/4.5*s.flare)
		local p=add(body,"Glass",V(2*w,h,.001),C(0,i*h+.006,.022),s.glass)
		p.Material=Enum.Material.SmoothPlastic
		table.insert(glass,p)
	end
	for _,side in {-1,1} do
		local lead=lamp(body,"Sightline",V(.013,.003,.005),C(side*(s.width-.029),0,.054))
		lead.Transparency=.09
		local wing,leaf=bone(),bone()
		wings[side],leaves[side]=wing,leaf
		casings[side]=add(leaf,"Enamel",V(.052,.099,.539),C(),s.paint,"WedgePart")
		add(leaf,"Underline",V(.057,.041,.562),C(0,-.05,0),black)
		lamp(leaf,"Light seam",V(.015,.014,.462),C(side*.026,-.035,.015))
		if id==0 then
			for j=1,3 do
				add(leaf,"Score",V(.01,.042,.015),C(side*.027,-.037,.132+j*.033)*A(-.36,0,0),s.trim)
			end
		end
		add(wing,"Foil",V(.039,.13,.457),C(),ivory,"WedgePart")
		lamp(wing,"Overprint",V(.043,.017,.432),C(0,-.06,0))
		lamp(case,"Channel",V(.011,.012,.336),C(side*.613*s.body,-.281,.053))
		lamp(plate,"Index",V(.009,.008,.171),C(side*.033,.016,-.015))
		lamp(case,"Thread",V(.007,.027,.119),C(side*s.body*.561,-.359,.417))
	end
	add(case,"Track",V(.097,.048,.542),C(0,-.199,.633),black)
	local carriage=add(plate,"Pulse plate",V(.089,.035,.312),C(),slate)
	add(plate,"Spine",V(.047,.009,.225),C(0,.016,-.028),black)
	local vents,rails={},{}
	for j=1,3 do
		vents[j]=add(plate,"Vent",V(.041,.01,.014),C(0,.02,.043*j-.144)*A(0,-.22,0),s.trim)
	end
	if Shell.get(id) then
		for side=-1,1,2 do
			for j=1,3 do
				-- Flush chevrons travel away from the sight along the moving carriage.
				local cf=C(side*.034,.018,.051+j*.032)*A(0,side*.48,0)
				rails[#rails+1]=add(plate,"Return",V(.022,.006,.014),cf,black)
			end
		end
	end
	local line=lamp(plate,"Counter light",V(.042,.007,.012),C(0,.018,.113))
	local center=if id==0 then Origin.dial else C(-s.body*.63-.022,-.309,.23)*A(0,-math.pi*.5,0)
	local stem=if id>0 then bearing(s,center,Shell.get(id)~=nil,bone,add,place) else nil
	local disk=add(rotor,"Flux dial",V(.039,.158,.158),A(0,math.pi*.5,0),s.trim)
	disk.Shape=Enum.PartType.Cylinder
	local well=add(rotor,"Well",V(.043,.138,.138),A(0,math.pi*.5,0),black)
	well.Shape=Enum.PartType.Cylinder
	local petals={}
	for j=1,6 do
		local f=A(0,0,j*math.pi/3)
		local bulb=lamp(rotor,"Petal",V(.011,.028,.006),f*C(0,.05,.023))
		petals[j]=bulb
		if Shell.get(id) then
			local edge=f*A(0,0,math.pi/6)
			add(rotor,"Flute",V(.022,.058,.046),edge*C(0,.062,0)*A(0,0,.26),s.paint)
			add(rotor,"Pin",V(.009,.017,.048),edge*C(0,.076,0),s.trim)
			add(rotor,"Index",V(.012,.011,.045),f*C(0,.079,0),ivory)
		end
	end
	local hub=lamp(rotor,"Flux",V(.039,.039,.007),C(0,0,.024)*A(0,0,math.pi/4))
	hub.Transparency=.15
	local cells={}
	for j=1,4 do
		local cf,size=Shell.indicator(id,j,not Shell.get(id))
		cells[j]=add(case,"Reservoir "..j,size,cf,slate)
	end
	if id == 0 then
		local face=Shell.gauge()
		lamp(case,"Pendulum",V(.021,.021,.004),face*C(-.161,0,.02)*A(0,0,math.pi/4))
	end
	local rig={frame=id,shell=Shell.get(id),tip=tip}
	local feed=if id==0 then Origin.attach(rig.shell~=nil,bone,add,place) else nil
	local gear=if rig.shell then mechanism(id,s,bone,add,place) else nil
	local r,cycle=response[id],cycles[id]
	function rig:pose(camera,mode,focus,width,kick,roll,change,reload,ammo,charged,counter,charge,discharge,grade)
		local bank,fan = mode=="bank",mode=="prism"
		charged=charged and (mode=="pulse" or fan)
		local endless=discharge and discharge.chorus==true or false
		local color = if ammo==0 then rgb(253,88,28) elseif charged then (if fan then rgb(224,163,255) elseif counter then gold else mint)
			elseif bank or endless then gold elseif fan then rgb(198,157,255) else s.glow
		local collect=discharge and discharge.collect or 0
		local returning=self.collect~=collect
		self.collect=collect
		if self.tint~=color or self.amount~=ammo or self.endless~=endless or returning then
			for _,strip in lights do strip.Color=color end
			local number=if ammo>0 and ammo<=2 then gold else color
			local pulse=math.max(0,1-math.abs(collect-.39)*3)
			show(ammo,number:Lerp(gold,pulse),endless)
			self.tint,self.amount,self.endless=color,ammo,endless
		end
		if self.energy~=(charge or 0) then
			self.energy=charge or 0
			for index,cell in cells do
				cell.Material=if index<=self.energy then Enum.Material.Neon else Enum.Material.SmoothPlastic
				cell.Color=if index<=self.energy then (if self.energy==4 then ivory else gold) else slate
			end
		end
		-- The empty cell briefly leaves its seat, spins and locks back in.
		local progress = 1-reload
		local lift = ease(progress,.045,.31)*(1-ease(progress,.66,1))
		local draw = ease(progress,.218,.495)*(1-ease(progress,.545,.79))
		local latch = math.sin(math.pi*ease(progress,.74,.94))
		local settle = math.sin(focus*math.pi)
		local zoom = math.min(focus,1-lift)
		local hip = 1-zoom
		local tint=math.floor(zoom*36+.5)/36
		-- Reflected light belongs to the gun's clock. The lower glass
		-- catches it first. Keep the central aiming band clear throughout.
		local heat=if discharge then discharge.heat else 0
		local hue=discharge and discharge.hue or s.glow
		local energy=if discharge then discharge.energy or 0 else 0
		local sweep=if discharge then discharge.sweep or 0 else 0
		local rank=if inlay then math.max(1,grade or 1) else 0
		local changeGrade=self.rank~=rank
		if changeGrade then
			self.rank=rank
			local metal=if rank>1 then finishes[rank].metal else s.trim
			self.edge=metal
			self.coat=if rank>1 then s.paint:Lerp(metal,.49) else s.paint
			self.back=if rank>1 then metal:Lerp(black,.27) else slate
			disk.Color=metal
		end
		if inlay then inlay(rank,heat,energy,sweep,collect) end
		if changeGrade or returning or self.residue~=energy or self.heat~=heat or self.hue~=hue then
			self.residue=energy
			local hot=hue:Lerp(ivory,.52)
			for j=1,3 do
				local vent=vents[j]
				local forward=math.min(1,heat+energy*1.35*(1-ease(sweep,(j-1)*.22,.44+j*.18)))
				local caught=math.max(0,1-math.abs(collect*6-5+j)*.96)
				vent.Color=self.edge:Lerp(hot,forward):Lerp(gold,caught)
				vent.Material=if math.max(forward,caught)>.25 then Enum.Material.Neon else Enum.Material.SmoothPlastic
				if not rails[j] then continue end
				local u=math.clamp(1-math.abs(sweep*4-j),0,1)
				local back=math.min(1,(.35+u*1.7)*energy*(1-sweep)+heat*.4)
				local enamel=black:Lerp(hot,back)
				local finish=if back>.17 then Enum.Material.Neon else Enum.Material.SmoothPlastic
				rails[j].Color,rails[j+3].Color=enamel,enamel
				rails[j].Material,rails[j+3].Material=finish,finish
			end
		end
		if changeGrade or returning or self.glass~=tint or self.heat~=heat or self.hue~=hue then
			self.heat,self.hue=heat,hue
			if crescent then crescent(tint,heat,hue) end
			local light=hue:Lerp(ivory,.36)
			for i,p in glass do
				local edge=math.abs(i-5)/4
				local reflection=heat*edge*edge*(if i<5 then 1 else .37)
				-- Gold runs from the top of the lens into the readout.
				-- Leave the central three strips completely clear of this effect.
				local glint=if math.abs(i-5)>1 then math.max(0,1-math.abs(collect*16-7-i)*.48)*edge else 0
				p.Transparency=.52+.371*tint-.212*edge^2-.276*reflection-.22*glint
				local prism=if i<5 then s.glass:Lerp(s.glow,.25*edge^2) else s.glass
				p.Color=prism:Lerp(light,math.min(1,reflection*1.39)):Lerp(gold,glint)
			end
			for _,piece in casings do piece.Color=self.coat:Lerp(light,.53*heat) end
			carriage.Color=self.back:Lerp(hue,heat*.42)
			if self.glass~=tint then
				for _,p in glyph do p.Transparency=ease(tint,.02,.48) end
				self.glass=tint
			end
		end
		local shift=V(s.carry.X*width,s.carry.Y-.136*(1-width),s.carry.Z)
		local eye=s.eye+.26*(1-width)
		-- Cross the screen before the last part of the push toward the eye.
		-- This compensates for the changing projection as the FOV narrows.
		local offset = V(shift.X*hip^1.80,shift.Y*hip,shift.Z+(-eye-shift.Z)*zoom^1.64)
			+ V(-.008*settle*width, -.035*settle-.061*change, -.019*settle)
			+ V(roll*(.048*hip+.018), kick*(r[2]*hip+r[3]*zoom), kick*r[4]*(1-.53*zoom))
			+ V((cycle.x*lift-.12*draw)*width,-.049*lift-.026*latch+.081*draw,-.102*lift+.098*draw)
		local pitch=.06*hip+kick*(r[1]*hip+r[3]*1.25*zoom)+cycle.pitch*lift+.1*draw-.045*latch
		local optic = camera*C(offset)*A(pitch,.174*hip+cycle.yaw*lift-.105*draw+.051*roll*(1-.65*zoom),
			s.cant*hip-.121*settle+cycle.roll*lift+.24*draw-.105*change+roll*(.083*hip+.033))
		if id>0 and reload>0 then optic=shoulder(camera,optic,id,width,progress) end
		place(body,optic)
		if mark then mark(optic,kick,ammo,progress) end
		place(counterFace,if s.counter then optic*s.counter else optic,if endless then loopPose else nil)
		local aim=optic*s.seat
		place(case,aim)
		-- A shorter return on the insert makes the pulse read separately
		-- from the motion of the wrist. It stays on the real-time clock.
		local travel=math.clamp(kick*1.84,0,1)
		if feed then feed(aim,if discharge then discharge.age or 1 else 1,progress,ammo,heat,endless) end
		if gear then gear(aim,travel,heat,ammo,fan,charged,lift,progress) end
		if keys then keys(aim,discharge,ammo,progress,endless) end
		local held=energy*(1-ease(sweep,0,.5))*(1-lift)
		line.Transparency=.61*(1-travel)*(1-held)
		place(plate,aim*C(0,-.184+.014*travel+.008*held,.52+.119*travel+.147*draw+.047*held))
		local spin=ease(progress,.15,.83)*2*math.pi*cycle.turn
		local eject=ease(progress,.048,.214)*(1-ease(progress,.824,.959))
		local socket=if stem then stem(aim,.017*kick+.15*eject) else aim*center*C(0,0,.017*kick+.271*eject)
		local dial=liftDial(camera,socket,cycle,width,progress,draw,id)
		place(rotor,dial*A(0,0,spin+.5*kick))
		if self.petalReload~=reload or returning then
			self.petalReload=reload
			if reload>0 then
				local fill=ease(progress,.27,.768)*6
				for j,p in petals do
					p.Color=if j<=fill then s.glow elseif j<=fill+1 then ivory else slate
				end
				hub.Color=gold:Lerp(s.glow,fill/6)
				well.Color=black:Lerp(s.paint,.52*draw)
			else
				well.Color=black
				for j,p in petals do
					local caught=math.max(0,1-math.abs(collect-.085*math.abs(j-3)-.13)*8)
					p.Color=color:Lerp(gold,caught)
				end
				hub.Color=color:Lerp(gold,math.max(0,1-math.abs(collect-.16)*6.25))
			end
		end
		for side,leaf in leaves do
			local open=if fan and charged then .133 elseif fan then .111 elseif bank then .06 else 0
			place(leaf,aim*C(side*(.132+open+.045*lift),-.26+.014*kick,-.47*s.length+.081*kick)
				*A(0,side*open*2,side*(if bank then .8 elseif fan then -.57 else -.18)))
			place(wings[side],if charged and fan then aim*C(side*.207,-.185,-.42)*A(-.13,side*.37,-side*.82)
				elseif charged then aim*C(side*(if counter then .203 else .173),-.192,-.402)*A(.12,side*.14,side*.55)
				else C(0,-25,0))
		end
		-- A support palm follows the front guard. During recharge it crosses
		-- to the moving dial and follows the last few degrees of the latch.
		local rest=C(-.112,if id==0 then -.433 else -.508,-.551*s.length)*A(.21,.02,-.32)
		local left=aim*rest
		self.reach,self.grasp=0,0
		if reload>0 then
			self.reach=ease(progress,.018,.275)*(1-ease(progress,.758,.987))
			self.grasp=ease(progress,.182,.342)*(1-ease(progress,.694,.838))
			local catch=dial*C(-.051,-.143,-.038)*A(1.46,-.14,-.13)
			left=left:Lerp(catch,self.reach)
			-- Reach under the case, then curl around the extended dial.
			-- The exposed wheel on Origin needs a wider arc.
			local sweep=4*self.reach*(1-self.reach)
			local arc=if id==0 then V(-.51,-.327,.19*self.reach) else V(-.287,-.21,0)
			left+=aim:VectorToWorldSpace(arc)*sweep
		end
		local right=aim*C(.063,-.485,.298)*A(-.25,.1,-.19)
		return optic,left,right
	end
	return rig
end

return Viewmodel
