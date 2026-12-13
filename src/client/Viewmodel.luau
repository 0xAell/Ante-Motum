-- First-person art for the five light emitters. Everything moves from the
-- glass center, so a new silhouette can't change the direction of a shot.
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
local function digits(group,add)
	local strips={}
	for n=1,2 do
		for j,xy in paths do
			local size=if xy[1]==0 then V(.018,.0035,.002) else V(.0035,.014,.002)
			local cf=C((n-1.5)*.034+xy[1]*.010,-.16+xy[2]*.016,.122)
			local part=add(group,"Readout",size,cf,slate)
			part.Material=Enum.Material.Neon
			table.insert(strips,part)
		end
	end
	return function(amount,color)
		for i,p in strips do
			local num=if i<=7 then math.floor(amount/10) else amount%10
			p.Color=if string.byte(patterns[num],(i-1)%7+1)==49 then color else black
		end
	end
end

local function ease(t,low,high)
	local u=math.clamp((t-low)/(high-low),0,1)
	return u*u*(3-2*u)
end

function Viewmodel.new(id,bone,add,bind,place)
	local s=Shell.style(id)
	local body,rotor=bone(),bone()
	Shell.attach(id,body,add,bind)
	local lights,leaves,wings,glass,glyph={},{},{},{},{}
	local function lamp(group,name,size,cf)
		local p=add(group,name,size,cf,s.glow)
		p.Material=Enum.Material.Neon
		table.insert(lights,p)
		return p
	end
	local show=digits(body,add)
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
		local hash=add(body,"Etching",V(.004,.004,.003),C(side*.067,-.048,.038),ivory)
		hash.Material=Enum.Material.Neon
		local p=lamp(body,"Insignia",V(.018,.035,.003),C(.024*side,.002,.029)*A(0,0,-side*.46))
		table.insert(glyph,p)
		local wing,leaf=bone(),bone()
		wings[side],leaves[side]=wing,leaf
		add(leaf,"Enamel",V(.052,.099,.539),C(),s.paint,"WedgePart")
		add(leaf,"Underline",V(.057,.041,.562),C(0,-.05,0),black)
		lamp(leaf,"Light seam",V(.015,.014,.462),C(side*.026,-.035,.015))
		for j=1,3 do
			add(leaf,"Score",V(.01,.042,.015),C(side*.027,-.037,.132+j*.033)*A(-.36,0,0),s.trim)
		end
		add(wing,"Foil",V(.039,.13,.457),C(),ivory,"WedgePart")
		lamp(wing,"Overprint",V(.043,.017,.432),C(0,-.06,0))
		lamp(body,"Channel",V(.011,.012,.336),C(side*.613*s.body,-.281,.053))
		lamp(body,"Index",V(.015,.006,.145),C(side*s.body*.26,-.178,.524))
	end
	table.insert(glyph,lamp(body,"Insignia",V(.01,.023,.002),C(0,-.011,.031)))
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
	local rig={frame=id,shell=Shell.get(id),tip=tip}
	function rig:pose(camera,mode,focus,width,kick,roll,change,reload,ammo,charged)
		local bank,fan = mode=="bank",mode=="prism"
		charged=charged and mode=="pulse"
		local color = if ammo==0 then rgb(253,88,28) elseif charged then mint
			elseif bank then gold elseif fan then rgb(198,157,255) else s.glow
		if self.tint~=color or self.amount~=ammo then
			for _,strip in lights do strip.Color=color end
			show(ammo,color)
			self.tint,self.amount=color,ammo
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
		if self.glass~=tint then
			self.glass=tint
			for i,p in glass do
				p.Transparency=.62+.235*tint-.087*(math.abs(i-5)/4)^2
			end
			for _,p in glyph do p.Transparency=ease(tint,.02,.48) end
		end
		local shift=V(.565*width,-.043-.115*(1-width),-1.595)
		local eye=s.eye+.26*(1-width)
		-- Cross the screen before the last part of the push toward the eye.
		-- This compensates for the changing projection as the FOV narrows.
		local offset = V(shift.X*hip^2.17,shift.Y*hip,shift.Z+(-eye-shift.Z)*zoom^1.24)
			+ V(-.012*settle*width, -.019*settle-.054*change, -.019*settle)
			+ V(roll*(.029*hip+.004), kick*(.076*hip+.010), kick*(.099*hip+.016))
			+ V(.231*width*lift,-.049*lift-.019*latch,-.13*lift)
		local pitch=.019*hip+kick*(.126*hip+.014)+.137*lift-.028*latch
		local aim = camera*C(offset)*A(pitch,.073*hip+.094*lift+.034*roll*hip,
			-.043*hip-.082*settle-.56*lift-.105*change+roll*(.072*hip+.014))
		place(body,aim)
		local spin = ease(progress,.14,.84)*2*math.pi
		place(rotor,aim*center*C(0,0,.196*draw+.017*kick)*A(0,0,spin+.5*kick))
		for side,leaf in leaves do
			local open=if fan then .111 elseif bank then .06 else 0
			place(leaf,aim*C(side*(.132+open+.045*lift),-.26+.014*kick,-.47*s.length+.081*kick)
				*A(0,side*open*2,side*(if bank then .8 elseif fan then -.57 else -.18)))
			place(wings[side],if charged then aim*C(side*.173,-.192,-.402)*A(.12,side*.14,side*.55) else C(0,-25,0))
		end
		-- A support palm follows the front guard. During recharge it crosses
		-- to the moving dial and follows the last few degrees of the latch.
		local rest=C(-.079,-.442,-.562*s.length)*A(.29,.16,-.55)
		local catch=C(-s.body*.59-.111-.19*draw,-.375,.18)*A(.14,-.72,-.33+.28*draw)
		local reach = ease(progress,.02,.4)*(1-ease(progress,.72,.99))
		local left=aim*rest:Lerp(catch,reach)
		local right=aim*C(.063,-.485,.298)*A(-.25,.1,-.19)
		return aim,left,right
	end
	return rig
end

return Viewmodel
