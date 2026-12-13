-- The sight is the reference for the entire pose. Only the visible prop
-- recoils. The simulation owns aim, timing, impacts and the two clocks.
local Shell=require(script.Parent:WaitForChild("EmitterShell"))
local Zenith=require(script.Parent:WaitForChild("Zenith"))
local Cell=require(script.Parent:WaitForChild("Cell"))
local Viewmodel={}
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local shade=Shell.shade

local function ease(t,a,b)
	local u=math.clamp((t-a)/(b-a),0,1)
	return u*u*(3-2*u)
end

function Viewmodel.new(id,bone,add,bind,place)
	local style=assert(Shell.style(id))
	local rifle,noon=id==0,id==5
	local base,moving=bone(),bone()
	local shell=if rifle then base else moving
	local core=if style.seat then bone() else nil
	Shell.attach(id,shell,base,core,add,bind)
	local recharge=if core then Cell.new(id,core,style,add,place) else nil
	local rig={frame=id,shell=Shell.get(id),reach=0,grasp=0}
	local glass
	local function mark(parent,name,size,cf,value)
		return add(parent,name,size,cf,shade(value))
	end
	if rifle then
		glass=mark(base,"Glass",V(.201,.147,.003),C(0,-.003,.052),66)
		glass.Transparency=.89
		for side=-1,1,2 do
			mark(moving,"Return",V(.019,.049,.187),C(side*.138,-.291,.002),52)
			mark(moving,"Cut",V(.022,.007,.103),C(side*.138,-.296,.027),17)
		end
	end
	for side=-1,1,2 do
		local f=if rifle then C(side*.117,0,.11) else C(side*style.width,-.018,.078)
		mark(shell,"Sightline",if rifle then V(.014,.004,.004) else V(.014,.014,.004),f,175)
	end
	local lamps,vents={},{}
	if noon then
		for j=1,3 do
			lamps[j]=mark(moving,"Sun "..j,V(.016,.016,.004),C((j-2)*.029,-.219,.134),21)
			local socket=C(.004,-.048,-.24+.051*(j-2))*A(0,-.24,0)
			local plate=bone()
			local strip=mark(moving,"Reserve "..j,V(.072,.005,.014),socket,18)
			mark(plate,"Shutter "..j,V(.076,.011,.027),C(0,0,-.014),23)
			mark(plate,"Bevel",V(.069,.003,.005),C(0,.005,-.024),51)
			vents[j]={socket=socket,plate=plate,strip=strip}
		end
	end
	-- An invisible point anchors the flash. It belongs to the rigid base
	-- so the trim can move without moving the trail's release position.
	rig.tip=mark(base,"Flash anchor",V(.012,.012,.012),C(style.tip),0)
	rig.tip.Transparency=1
	local rest=if rifle then C(-.07,-.464,-.745)*A(.118,.042,-.392)
		else C(-.107,-.482,.018)*A(-.09,-.24,-.125)
	local handle=if rifle then C(0,-.594,.317)*A(-.367,0,0)
		elseif noon then C(0,-.581,.031)*A(-.28,0,0)
		else C(0,-.505,.031)*A(-.28,0,0)
	local main=handle*C(.057,0,.046)

	function rig:pose(camera,_mode,focus,width,kick,roll,change,reload,ammo,_primed,_counter,_charge,fx,viewing)
		local t=1-reload
		local wind=if noon and fx then fx.winding or 0 else 0
		local settle=math.sin(focus*math.pi)
		local zoom=focus
		local hip=1-zoom
		local carry=style.carry
		local eye=style.eye+.258*(1-width)
		local x=carry.X*width*hip^1.76-.014*settle
		local y=(carry.Y-.167*(1-width))*hip-.043*settle-.073*change
		local z=carry.Z+(-eye-carry.Z)*zoom^1.54-.031*settle
		local power=math.max(0,kick)
		local pitch=if rifle then .078*hip+kick*(.168*hip+.046*zoom)
			elseif noon then .102*hip+kick*(.524*hip+.86*zoom)
			else .087*hip+kick*(.343*hip+.199*zoom)
		local rise=if rifle then .072*hip+.036*zoom elseif noon then .079*hip-.154*zoom else .119*hip+.031*zoom
		local retreat=if rifle then .166-.09*zoom else .205-.069*zoom
		local offset=V(x+roll*.05,y+kick*rise,z+retreat*kick)
		local turn=(if rifle then .219 else .164)*hip+roll*(.043-.025*zoom)
		local cant=style.cant*hip-.093*settle+.071*roll-.094*change
		if noon then
			offset+=V(power*(.067*hip+.168*zoom)*width,0,0)
			turn+=power*.045*zoom
			cant+=power*.192*zoom
		end
		local root=camera*C(offset)*A(pitch,turn,cant)
		if viewing then
			local w=viewing.weight
			local dip=4*w*(1-w)
			-- Travel between the two wrist anchors so the fingers and the
			-- handle turn together, even when a shot cuts the inspection short.
			local wrist=(root*main):Lerp(camera*viewing.target*main,w)
			root=(wrist+camera:VectorToWorldSpace(V(0,-.063*dip,-.13*dip)))*main:Inverse()
		end
		local left
		if recharge then root,left=recharge(self,camera,root,rest,t,width)
		else left=root*rest end
		if viewing and not noon then
			local w=viewing.weight
			if rifle then
				left*=C(-.027*w,-.016*w,-.082*w*viewing.flex)*A(0,0,-.21*w)
			else
				left=left:Lerp(camera*C(-.55*width,-1.28,-.701)*A(-.46,-.23,-.11),ease(w,0,.84))
			end
		end
		if wind>0 then root=Zenith.raise(camera,root,width,wind) end

		local heat=if fx then fx.heat or 0 else 0
		local stroke=math.clamp(.62*heat+power*1.37,0,1)
		if not rifle and not noon and ammo==0 then
			stroke=math.max(stroke,.84*(1-ease(t,.624,.732)))
		end
		place(base,root)
		local slide=root*C(0,0,stroke*(if rifle then .079 elseif noon then .129 else .098))
		place(moving,slide)
		if glass then glass.Transparency=.879+.092*zoom-.047*heat end
		if noon then
			local count=if fx and fx.zenith then math.min(math.ceil(fx.zenith/2),Zenith.pairs(wind)) else ammo
			if self.count~=count then
				self.count=count
				for j,p in lamps do
					p.Material=if j<=count then Enum.Material.Neon else Enum.Material.SmoothPlastic
					p.Color=shade(if j<=count then 159 else 13)
					vents[j].strip.Color=shade(if j<=count then 169 else 13)
				end
			end
			-- The three shutters share the rear indicators' state. The spent
			-- one settles just behind its neighbors as the case rocks back.
			for j,v in vents do
				local spent=if j==count+1 then stroke else 0
				local raised=if j<=count then 1 else spent
				local at=v.socket*C(0,.006+.005*stroke,.006-.011*raised)
				place(v.plate,slide*at*A(.36*raised+.371*stroke*(.7+.1*j),0,0))
			end
			self.hub=root*C(0,-.341,.164)
		end
		return root,left,root*main
	end
	return rig
end
return Viewmodel
