-- First-person art for the five light emitters. Everything moves from the
-- glass center, so a new silhouette can't change the direction of a shot.
local Noon = require(script.Parent:WaitForChild("Noon"))
local Shell = require(script.Parent:WaitForChild("EmitterShell"))
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local black, slate = rgb(12,18,26),rgb(47,61,72)
local ivory = rgb(228,231,217)
local gold, mint = rgb(255,164,55),rgb(101,255,207)
local Viewmodel = {}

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
		return function(cf,travel,heat)
			for _,v in vents do
				local side,j=v[2],v[3]
				local angle=.13+.68*math.max(0,heat*1.2-j*.10)+.27*travel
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
		return function(cf,travel,heat,ammo)
			local tick=(ammo+heat-.18*travel)*math.pi/6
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
		return function(cf,travel,heat,_,fan)
			for _,v in fins do
				local side,i=v[2],v[3]
				local spread=.18*travel+.07*heat+(if fan then .14 else 0)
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
		return function(cf,travel,heat,_,_,charged)
			for side,arch in fins do
				local lift=.22*travel+.09*heat+(if charged then .116 else 0)
				place(arch,cf*C(.105*side,-.166,.371)*A(-lift,side*lift*.62,side*.29))
			end
		end
	end
	return nil
end

-- Kick about the shoulder, lift at the glass, focused lift, travel back.
local response = {
	[0]={.119,.066,.033,.117},
	{.095,.047,.021,.085},
	{.219,.105,.066,.152},
	{.141,.076,.041,.116},
	{.182,.085,.055,.145},
}

function Viewmodel.new(id,bone,add,bind,place)
	if id==5 then return Noon.new(Shell,bone,add,bind,place) end
	local s=Shell.style(id)
	local body,rotor,plate=bone(),bone(),bone()
	Shell.attach(id,body,add,bind)
	local lights,leaves,wings,glass,glyph={},{},{},{},{}
	local casings={}
	local function lamp(group,name,size,cf)
		local p=add(group,name,size,cf,s.glow)
		p.Material=Enum.Material.Neon
		table.insert(lights,p)
		return p
	end
	-- The open circle on the near face resolves to the HUD's center point
	-- on approach. Keep the two far-face scales visible through the travel.
	local scaleColor=if id==0 then rgb(255,153,233) else s.glow
	for j=1,10 do
		local f=A(0,0,j*math.pi*.2)*C(0,.024,.039)
		local p=add(body,"Insignia",V(.016,.0025,.002),f,scaleColor)
		p.Material=Enum.Material.Neon
		table.insert(glyph,p)
	end
	local counterFace=bone()
	local show=digits(counterFace,add)
	local tip=lamp(body,"Pulse core",V(.04,.158,.158),C(0,-.315,-1.125*s.length)*A(0,math.pi/2,0))
	tip.Shape=Enum.PartType.Cylinder
	local halo=lamp(body,"Arc light",V(.027,.249,.249),C(0,-.315,-.991*s.length)*A(0,math.pi/2,0))
	halo.Shape=Enum.PartType.Cylinder
	-- Narrow tinted panes fit behind the bezel. The middle stays optically
	-- clear enough to read a red figure against white concrete.
	for i=-4,4 do
		local h=(s.height-.019)*1.87/9
		local v=math.abs(i/4.5)
		local w=(s.width-.017)*(1-v^(2/s.curve))^(s.curve*.5)*(1-i/4.5*s.flare)
		local p=add(body,"Glass",V(2*w,h,.001),C(0,i*h+.006,.022),s.glass)
		p.Material=Enum.Material.SmoothPlastic
		table.insert(glass,p)
	end
	for _,side in {-1,1} do
		local lead=lamp(body,"Sightline",V(.013,.003,.005),C(side*(s.width-.029),0,.054))
		lead.Transparency=.09
		local hash=add(body,"Etching",V(.004,.004,.003),C(side*.055,-.042,.038),ivory)
		hash.Material=Enum.Material.Neon
		for j=1,3 do
			local h=-.016-.009*j
			local length=s.width-.068-(j-1)*.007
			local stripe=add(body,"Scale",V(length,.002,.001),
				C((.034+.5*length)*side,h,.038),scaleColor)
			stripe.Material=Enum.Material.Neon
			stripe.Transparency=.28
		end
		local wing,leaf=bone(),bone()
		wings[side],leaves[side]=wing,leaf
		casings[side]=add(leaf,"Enamel",V(.052,.099,.539),C(),s.paint,"WedgePart")
		add(leaf,"Underline",V(.057,.041,.562),C(0,-.05,0),black)
		lamp(leaf,"Light seam",V(.015,.014,.462),C(side*.026,-.035,.015))
		for j=1,3 do
			add(leaf,"Score",V(.01,.042,.015),C(side*.027,-.037,.132+j*.033)*A(-.36,0,0),s.trim)
		end
		add(wing,"Foil",V(.039,.13,.457),C(),ivory,"WedgePart")
		lamp(wing,"Overprint",V(.043,.017,.432),C(0,-.06,0))
		lamp(body,"Channel",V(.011,.012,.336),C(side*.613*s.body,-.281,.053))
		lamp(plate,"Index",V(.009,.008,.171),C(side*.033,.016,-.015))
		lamp(body,"Thread",V(.007,.027,.119),C(side*s.body*.561,-.359,.417))
	end
	add(body,"Track",V(.097,.048,.542),C(0,-.199,.633),black)
	local carriage=add(plate,"Pulse plate",V(.089,.035,.312),C(),slate)
	add(plate,"Spine",V(.047,.009,.225),C(0,.016,-.028),black)
	for j=1,3 do
		add(plate,"Vent",V(.039,.009,.012),C(0,.02,.033*j-.101)*A(0,-.22,0),s.trim)
	end
	local line=lamp(plate,"Counter light",V(.042,.007,.012),C(0,.018,.113))
	local center=C(-s.body*.54,-.309,.23)*A(0,-math.pi*.5,0)
	local disk=add(rotor,"Flux dial",V(.039,.158,.158),A(0,math.pi*.5,0),s.trim)
	disk.Shape=Enum.PartType.Cylinder
	local well=add(rotor,"Well",V(.043,.138,.138),A(0,math.pi*.5,0),black)
	well.Shape=Enum.PartType.Cylinder
	for j=1,6 do
		lamp(rotor,"Petal",V(.008,.027,.006),A(0,0,j*math.pi/3)*C(0,.052,.023))
	end
	local hub=lamp(rotor,"Flux",V(.039,.039,.007),C(0,0,.024)*A(0,0,math.pi/4))
	hub.Transparency=.15
	local cells={}
	for j=1,4 do
		local cf,size=Shell.indicator(id,j,not Shell.get(id))
		cells[j]=add(body,"Reservoir "..j,size,cf,slate)
	end
	if id == 0 then
		local face=Shell.gauge()
		lamp(body,"Pendulum",V(.021,.021,.004),face*C(-.161,0,.02)*A(0,0,math.pi/4))
	end
	local rig={frame=id,shell=Shell.get(id),tip=tip}
	local gear=if rig.shell then mechanism(id,s,bone,add,place) else nil
	local r=response[id]
	function rig:pose(camera,mode,focus,width,kick,roll,change,reload,ammo,charged,counter,charge,discharge)
		local bank,fan = mode=="bank",mode=="prism"
		charged=charged and mode=="pulse"
		local endless=discharge and discharge.chorus==true or false
		local color = if ammo==0 then rgb(253,88,28) elseif charged then (if counter then gold else mint)
			elseif bank or endless then gold elseif fan then rgb(198,157,255) else s.glow
		if self.tint~=color or self.amount~=ammo or self.endless~=endless then
			for _,strip in lights do strip.Color=color end
			show(ammo,if ammo>0 and ammo<=2 then gold else color,endless)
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
		local draw = ease(progress,.2,.51)*(1-ease(progress,.57,.8))
		local latch = math.sin(math.pi*ease(progress,.74,.94))
		local settle = math.sin(focus*math.pi)
		local zoom = focus * (1-lift)
		local hip = 1-zoom
		local tint=math.floor(zoom*36+.5)/36
		-- Reflected light belongs to the gun's clock. The lower glass
		-- catches it first. Keep the central aiming band clear throughout.
		local heat=if discharge then discharge.heat else 0
		local hue=discharge and discharge.hue or s.glow
		if self.glass~=tint or self.heat~=heat or self.hue~=hue then
			self.heat,self.hue=heat,hue
			local light=hue:Lerp(ivory,.36)
			for i,p in glass do
				local edge=math.abs(i-5)/4
				local reflection=heat*edge*edge*(if i<5 then 1 else .37)
				p.Transparency=.49+.368*tint-.106*edge^2-.25*reflection
				p.Color=s.glass:Lerp(light,math.min(1,reflection*1.27))
			end
			for _,piece in casings do piece.Color=s.paint:Lerp(light,.53*heat) end
			carriage.Color=slate:Lerp(hue,heat*.42)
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
			+ V(roll*(.029*hip+.004), kick*(r[2]*hip+r[3]*zoom), kick*r[4]*(1-.67*zoom))
			+ V(.231*width*lift,-.049*lift-.019*latch,-.13*lift)
		local pitch=.06*hip+kick*(r[1]*hip+r[3]*1.25*zoom)+.137*lift-.028*latch
		local aim = camera*C(offset)*A(pitch,.105*hip+.094*lift+.034*roll*hip,
			s.cant*hip-.121*settle-.56*lift-.105*change+roll*(.072*hip+.014))
		place(body,aim)
		place(counterFace,aim,if endless then loopPose else nil)
		-- A shorter return on the insert makes the pulse read separately
		-- from the motion of the wrist. It stays on the real-time clock.
		local travel=math.clamp(kick*1.84,0,1)
		if gear then gear(aim,travel,heat,ammo,fan,charged) end
		line.Transparency=.61*(1-travel)
		place(plate,aim*C(0,-.184+.014*travel,.52+.119*travel+.147*draw))
		local spin = ease(progress,.14,.84)*2*math.pi
		place(rotor,aim*center*C(0,0,.196*draw+.017*kick)*A(0,0,spin+.5*kick))
		for side,leaf in leaves do
			local open=if fan then .111 elseif bank then .06 else 0
			place(leaf,aim*C(side*(.132+open+.045*lift),-.26+.014*kick,-.47*s.length+.081*kick)
				*A(0,side*open*2,side*(if bank then .8 elseif fan then -.57 else -.18)))
			place(wings[side],if charged then aim*C(side*(if counter then .203 else .173),-.192,-.402)*A(.12,side*.14,side*.55) else C(0,-25,0))
		end
		-- A support palm follows the front guard. During recharge it crosses
		-- to the moving dial and follows the last few degrees of the latch.
		local rest=C(-.112,-.433,-.551*s.length)*A(.21,.02,-.32)
		local catch=C(-s.body*.59-.111-.19*draw,-.375,.18)*A(.14,-.72,-.33+.28*draw)
		local reach = ease(progress,.02,.4)*(1-ease(progress,.72,.99))
		local left=aim*rest:Lerp(catch,reach)
		local right=aim*C(.063,-.485,.298)*A(-.25,.1,-.19)
		return aim,left,right
	end
	return rig
end

return Viewmodel
