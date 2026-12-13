-- A sixth hand on the face of Noon. The clock and the glove belong
-- to the viewmodel and only exist once Zenith has been chosen.
local Sleeve=require(script.Parent:WaitForChild("Sleeve"))
local Zenith={}
Zenith.__index=Zenith
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local tau=math.pi*2
local rubber,slate,carbon=rgb(17,17,17),rgb(41,41,41),rgb(12,12,12)
local graphite,edge,ivory=rgb(34,34,34),rgb(69,69,69),rgb(218,218,218)
local steel,nickel=rgb(47,47,47),rgb(136,136,136)
local function ease(t,a,b)
	local f=math.clamp((t-a)/(b-a),0,1)
	return f*f*(3-2*f)
end

-- Match the three detents in the 144-tick winding sequence.
function Zenith.pairs(wind)
	if wind<=50/144 then return 3 end
	if wind<=69/144 then return 2 end
	if wind<=88/144 then return 1 end
	return 0
end

-- Pivot from the wrist, sweep out to show the engraved flank, then
-- present the dial to the palm. End at the live pose, even during focus.
function Zenith.raise(camera,mount,width,wind)
	local t=1-wind
	local pivot=C(.029,-.494,.093)
	local turn=ease(t,.18,.51)
	local close=ease(t,.63,.81)
	local height=ease(t,.01,.21)*(1-ease(t,.78,1))
	local recoil=math.sin(math.pi*ease(t,.789,.93))
	local tip=C((.59-.14*turn+.13*close)*width,.16+.09*turn-.21*close-.09*recoil,
		-1.19-.22*turn-.28*(1-width)+.22*close+.086*recoil)
		*A(1.06-.73*turn+.16*close,.32+.435*turn-.57*close,-.4+.69*turn-.56*close)
	local raised=camera*tip*pivot
	return (mount*pivot):Lerp(raised,height)*pivot:Inverse()
end

local function wheel(puppet)
	local root,bone,add,place,commit=puppet(nil,"Zenith dial",false)
	local ring=bone()
	local function lamp(group,name,scale,cf,tint)
		local p=add(group,name,scale,cf,tint)
		p.Material=Enum.Material.Neon
		return p
	end
	local fins={}
	for j=1,6 do
		local disc=bone()
		local f=A(0,0,(j-.5)*tau/6)
		for k=-1,1 do
			local arc=f*A(0,0,k*tau/18)
			add(ring,"Rim",V(.051,.025,.029),arc*C(0,.139,0),rubber)
			add(ring,"Binding",V(.048,.006,.034),arc*C(0,.15,0),edge)
			add(ring,"Inside",V(.046,.005,.035),arc*C(0,.129,0),graphite)
		end
		add(disc,"Bridge",V(.038,.048,.03),C(0,.008,0),graphite)
		add(disc,"Cameo",V(.052,.067,.038),C(0,.022,0)*A(0,0,.7854),rubber)
		add(disc,"Claw",V(.043,.059,.041),C(0,.022,0)*A(0,0,.7854),edge)
		add(disc,"Enamel",V(.035,.045,.044),C(0,.022,0)*A(0,0,.7854),carbon)
		local lens=lamp(disc,"Hour "..j,V(.025,.034,.047),C(0,.022,0)*A(0,0,.7854),nickel)
		local shard=lamp(disc,"Ray",V(.014,.065,.021),C(0,.065,0)*A(.07,0,0),ivory)
		local ray=add(disc,"Ray tip",V(.025,.029,.019),C(0,.099,0)*A(0,0,.7854),edge)
		local dash=lamp(ring,"Index",V(.019,.007,.038),f*A(0,0,tau/18)*C(0,.139,0),nickel)
		fins[j]={bone=disc,base=f,lens=lens,tip=ray,shard=shard,dash=dash}
	end
	return {root=root,place=place,commit=commit,ring=ring,fins=fins}
end

-- Separate fingers wrap around the lower left edge of the ring. The
-- thumb stays on the near side and the fingertips on the far side.
local function glove(puppet)
	local root,bone,add,place,commit=puppet(nil,"Winding hand",false)
	local cuff,back=bone(),bone()
	local fingers={}
	local function cylinder(name,cf,h,d,color)
		local p=add(cuff,name,V(h,d,d),cf*A(0,0,math.pi*.5),color)
		p.Shape=Enum.PartType.Cylinder
	end
	cylinder("Sleeve",C(0,-.59,0),1.22,.274,carbon)
	for j=0,2 do
		cylinder("Guard",C(0,-.214-j*.15,0),.164,.33+j*.024,if j==1 then graphite else rubber)
		cylinder("Hem",C(0,-.155-j*.15,0),.028,.34+j*.024,if j==0 then ivory else edge)
	end
	for j=-2,2 do
		local f=A(0,j*.57,0)*C(0,-.267,.16)
		add(cuff,"Plate",V(.085,.226,.031),f,if j==0 then ivory else slate)
		add(cuff,"Channel",V(.054,.191,.014),f*C(0,0,.021),carbon)
		local c=add(cuff,"Glass",V(.018,.149,.016),f*C(0,0,.031),if j==0 then nickel else edge)
		c.Material=Enum.Material.Neon
	end
	add(back,"Palm",V(.221,.208,.114),C(),carbon)
	add(back,"Guard",V(.2,.13,.042),C(0,-.021,.065),slate)
	add(back,"Welt",V(.184,.018,.055),C(0,-.072,.063),edge)
	for j=-1,1 do
		add(back,"Ridge",V(.031,.055,.036),C(j*.041,.005,.09)*A(0,0,-.32),if j==0 then ivory else edge)
	end
	for j=1,4 do
		local finger,tip=bone(),bone()
		local h=.102-math.abs(j-2.5)*.012
		add(finger,"Finger",V(.051,h,.073),C(0,h*.5,0),carbon)
		add(finger,"Knuckle",V(.049,.068,.035),C(0,.038,.04),if j%2==1 then ivory else graphite)
		add(tip,"Pad",V(.049,.089,.064),C(0,.044,0),rubber)
		add(tip,"Band",V(.052,.024,.067),C(0,.028,0),slate)
		fingers[j]={finger,tip,h}
	end
	local thumb=bone()
	add(thumb,"Thumb",V(.073,.17,.083),C(0,.059,0),carbon)
	add(thumb,"Plate",V(.069,.087,.041),C(0,.065,.036),edge)
	add(thumb,"Ridge",V(.042,.048,.025),C(0,.056,.058),slate)
	return {root=root,back=back,cuff=cuff,thumb=thumb,fingers=fingers,place=place,commit=commit}
end

function Zenith.new(parent,puppet)
	return setmetatable({parent=parent,puppet=puppet,dial=wheel(puppet)},Zenith)
end

local function reach(self,t,camera,dial,width,world)
	if t<=.105 or t>=.967 then
		if self.hand then self.hand.root.Parent=nil end
		return
	end
	if not self.hand then self.hand=glove(self.puppet) end
	local h=self.hand
	if not h.root.Parent then h.root.Parent=self.parent end
	local grasp=ease(t,.22,.406)*(1-ease(t,.72,.858))
	local twist=ease(t,.315,.76)
	local wrist=dial*A(0,0,-.85+.52*twist)*C(-.015,-.282,-.035)*A(-.16,.13,-.17)
	local rest=camera*C(-.42*width,-1.14,-.74)*A(-.63,.14,-.54)
	local palm=rest:Lerp(wrist,ease(t,.107,.36)*(1-ease(t,.73,.965)))
	h.place(h.back,palm)
	local hand=camera:ToObjectSpace(palm)
	local sleeve=Sleeve.at(hand*V(0,-.084,0),V(-.83*width,-1.04,-.22),hand.RightVector)
	h.place(h.cuff,camera*sleeve*A(0,0,math.pi))
	for j,pair in h.fingers do
		local curve=(j-2.5)*.16
		local root=palm*C((j-2.5)*.055,.074-.006*math.abs(j-2.5),0)*A(-.56+.36*grasp,0,-curve*(1-grasp))
		h.place(pair[1],root)
		h.place(pair[2],root*C(0,pair[3],0)*A(-.42-.43*grasp,0,0))
	end
	h.place(h.thumb,palm*C(.11,-.005,.057)*A(.31,.13,-.65+.92*grasp))
	h.commit(nil,world)
end

function Zenith:pose(camera,hub,width,fx,world,focus)
	local d=self.dial
	if not d.root.Parent then d.root.Parent=self.parent end
	local wind=fx.winding
	local t=1-wind
	local slip=ease(t,.08,.345)*(1-ease(t,.608,.803))
	local lift=math.sin(math.pi*ease(t,.103,.789))
	local arc=-.29+.56*ease(t,.27,.71)
	local hold=camera*C(arc*width,-.077+.153*lift,-.846-.255*(1-width))*A(.16-.21*lift,.18-.37*lift,-.19)
	local dial=(hub*C(0,0,.009)):Lerp(hold,slip)
	reach(self,t,camera,dial,width,world)
	-- Three clicks align pairs, then the dial springs into its seat.
	local a=ease(t,25/144,56/144)+ease(t,56/144,75/144)+ease(t,75/144,94/144)
	local loadedCells=math.min(fx.zenith,Zenith.pairs(wind)*2)
	local set=ease(t,.69,.8)
	local spring=math.sin(math.pi*ease(t,.795,.926))
	local frame=dial*A(0,0,a*tau/3+set*tau/6+.149*spring+.16*fx.heat)
	d.place(d.ring,frame)
	local unfold=math.sin(math.pi*ease(t,.09,.8))
	local paint=self.loaded~=loadedCells or self.heat~=fx.heat
	self.loaded,self.heat=loadedCells,fx.heat
	for j,fin in d.fins do
		local loaded=j<=loadedCells
		if paint then
			local tint=if j%2==1 then nickel else ivory
			if loaded then tint=tint:Lerp(Color3.new(1,1,1),fx.heat) end
			fin.lens.Color=if loaded then tint else slate
			fin.dash.Color=if loaded then tint else graphite
			fin.shard.Color=if loaded then (if j%2==1 then steel else edge) else rubber
			fin.tip.Color=if loaded then tint else graphite
		end
		local extend=(if loaded then .012 else 0)+.057*unfold+.014*fx.heat
		-- Fold the rays down alongside the sight when it comes to the eye.
		local sweep=if loaded then -.46-.55*focus else -1.12
		d.place(fin.bone,frame*fin.base*C(0,.13+extend,.004)*A(0,0,sweep*(1-unfold)))
	end
	d.commit(nil,world)
end

function Zenith:hide()
	self.dial.root.Parent=nil
	if self.hand then self.hand.root.Parent=nil end
end

function Zenith:destroy()
	self.dial.root:Destroy()
	if self.hand then self.hand.root:Destroy() end
end

return Zenith
