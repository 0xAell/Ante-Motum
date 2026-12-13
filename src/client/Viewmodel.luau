-- The sight is the reference for the entire pose. Only the visible prop
-- recoils. The simulation owns aim, timing, impacts and the two clocks.
local Shell=require(script.Parent:WaitForChild("EmitterShell"))
local Zenith=require(script.Parent:WaitForChild("Zenith"))
local Viewmodel={}
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local shade=Shell.shade

local function ease(t,a,b)
	local u=math.clamp((t-a)/(b-a),0,1)
	return u*u*(3-2*u)
end

-- A brief dip and a return under the palm. All motion is sampled from
-- the progress value, so paused and scrubbed frames agree exactly.
local function refill(rig,root,progress,rest,width)
	local reach=ease(progress,.014,.307)*(1-ease(progress,.664,.974))
	local take=ease(progress,.205,.411)*(1-ease(progress,.573,.714))
	local arc=4*reach*(1-reach)
	rig.reach=reach
	rig.grasp=ease(progress,.21,.338)*(1-ease(progress,.641,.78))
	local under=if rig.frame==0 then C(-.052,-.897-.29*take,-.28)*A(.19,.34,-.044)
		else C(-.074,-.733-.271*take,.017)*A(.19,.05,-.131)
	return root*(rest:Lerp(under,reach)+V(-.128*width*arc,-.097*arc,.05*arc))
end

function Viewmodel.new(id,bone,add,bind,place)
	local style=assert(Shell.style(id))
	local rifle,noon=id==0,id==5
	local base,moving=bone(),bone()
	local shell=if rifle then base else moving
	Shell.attach(id,shell,base,add,bind)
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
	local lamps={}
	if noon then
		for j=1,3 do
			lamps[j]=mark(moving,"Sun "..j,V(.014,.014,.004),C((j-2)*.028,-.219,.134),21)
		end
	end
	-- An invisible point anchors the flash. It belongs to the rigid base
	-- so the trim can move without moving the trail's release position.
	rig.tip=mark(base,"Flash anchor",V(.012,.012,.012),C(style.tip),0)
	rig.tip.Transparency=1
	local rest=if rifle then C(-.07,-.464,-.745)*A(.118,.042,-.392)
		else C(-.107,-.482,.018)*A(-.09,-.24,-.125)
	local main=if rifle then C(.052,-.565,.307)*A(-.281,.13,-.18)
		elseif noon then C(.051,-.52,-.055)*A(-.221,.097,-.101)
		else C(.041,-.461,-.044)*A(-.234,.088,-.13)

	function rig:pose(camera,_mode,focus,width,kick,roll,change,reload,ammo,_primed,_counter,_charge,fx)
		local t=1-reload
		local wind=if noon and fx then fx.winding or 0 else 0
		local lift=ease(t,.021,.278)*(1-ease(t,.666,.99))
		local bounce=math.sin(math.pi*ease(t,.647,.863))
		local settle=math.sin(focus*math.pi)
		local zoom=math.min(focus,1-lift)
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
		local offset=V(x+roll*.05+width*.109*lift,y+kick*rise+.021*bounce-.029*lift,z+retreat*kick-.064*lift)
		local turn=(if rifle then .219 else .164)*hip+roll*(.043-.025*zoom)
		local cant=style.cant*hip-.093*settle+.071*roll-.094*change
		if noon then
			offset+=V(power*(.067*hip+.168*zoom)*width,0,0)
			turn+=power*.045*zoom
			cant+=power*.192*zoom
		end
		local root=camera*C(offset)*A(pitch+.129*lift-.051*bounce,turn+.162*lift,cant-.431*lift+.039*bounce)
		if wind>0 then root=Zenith.raise(camera,root,width,wind) end

		local heat=if fx then fx.heat or 0 else 0
		local stroke=math.clamp(.62*heat+power*1.37,0,1)
		if not rifle and not noon and ammo==0 then
			stroke=math.max(stroke,.84*(1-ease(t,.624,.732)))
		end
		place(base,root)
		place(moving,root*C(0,0,stroke*(if rifle then .079 elseif noon then .129 else .098)))
		if glass then glass.Transparency=.879+.092*zoom-.047*heat end
		if noon then
			local count=if fx and fx.zenith then math.min(math.ceil(fx.zenith/2),Zenith.pairs(wind)) else ammo
			if self.count~=count then
				self.count=count
				for j,p in lamps do
					p.Material=if j<=count then Enum.Material.Neon else Enum.Material.SmoothPlastic
					p.Color=shade(if j<=count then 159 else 13)
				end
			end
			self.hub=root*C(0,-.341,.164)
		end
		local left=if reload>0 then refill(self,root,t,rest,width) else root*rest
		if reload==0 then self.reach,self.grasp=0,0 end
		return root,left,root*main
	end
	return rig
end
return Viewmodel
