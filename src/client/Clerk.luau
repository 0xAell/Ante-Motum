-- The people on the public side of the glass have weight, colour and
-- little habits. The copy always performs the same action one beat late.
local Clerk={}
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local rgb=Color3.fromRGB
local dark,linen,brass=rgb(18,29,44),rgb(248,245,219),rgb(234,164,44)
local navy,black,auburn,silver=rgb(28,52,86),rgb(35,26,26),rgb(124,56,34),rgb(182,182,179)
local clay,ochre,sand,umber=rgb(180,112,81),rgb(216,153,101),rgb(232,184,145),rgb(113,67,55)
local styles={
	{sand,auburn,rgb(16,98,104),"bob"},
	{ochre,black,navy,"part"},
	{umber,black,rgb(90,55,101),"bun"},
	{clay,silver,rgb(35,66,74),"part"},
	{sand,black,rgb(50,75,125),"bob"},
	{umber,auburn,rgb(23,100,84),"curl"},
	{ochre,silver,rgb(80,86,94),"short"},
	{clay,black,navy,"bun"},
}
local function ease(u)
	u=math.clamp(u,0,1)
	return u*u*(3-2*u)
end

function Clerk.new(add,anchor,id,copy)
	local skin,hair,cloth,cut=table.unpack(styles[id])
	local shirt,trim,pin,eye=linen,dark,brass,dark
	if copy then
		skin,hair,cloth=rgb(239,36,25),rgb(156,9,21),rgb(202,11,24)
		shirt,trim,pin,eye=rgb(247,49,32),rgb(130,8,22),rgb(244,32,21),rgb(141,8,19)
	end
	local groups={body={},head={}}
	local function piece(group,name,f,w,h,d,color,round)
		local p=add(name,anchor*f,w,h,d,color)
		if round then p.Shape=Enum.PartType.Ball end
		p.CastShadow=false
		table.insert(groups[group],{p,f})
		return p
	end
	local function torso(...) return piece("body",...) end
	local function face(...) return piece("head",...) end
	torso("Work shirt",C(0,-.58,0),1.18,1.42,.65,cloth)
	torso("Yoke",C(0,.032,0),1.47,.36,.716,cloth,true)
	torso("Neck",C(0,.225,0),.39,.51,.39,skin)
	torso("Bib",C(0,-.205,.336),.377,.536,.04,shirt)
	torso("Tie",C(0,-.424,.369),.132,.732,.032,trim)
	torso("Clip",C(.381,-.29,.356),.235,.087,.036,pin)
	torso("Badge",C(.381,-.459,.357),.244,.222,.031,shirt)
	face("Cheek",C(0,.02,0),.781,.88,.73,skin,true)
	face("Chin",C(0,-.197,.04)*A(-.13,0,0),.58,.465,.532,skin)
	face("Nose",C(0,-.059,.357)*A(-.26,0,0),.105,.18,.098,skin)
	face("Lip",C(0,-.225,.32),.153,.019,.017,trim)
	face("Crown of hair",C(0,.291,-.045)*A(-.15,0,0),.871,.51,.832,hair,true)
	face("Nape",C(0,.037,-.247),.726,.62,.339,hair,true)
	local long=cut=="bob" or cut=="curl"
	if cut=="bun" then face("Knot",C(0,.456,-.285),.54,.5,.51,hair,true) end
	if cut=="part" or cut=="bob" then
		face("Fringe",C(-.134,.254,.242)*A(.15,0,.207),.56,.218,.288,hair,true)
	end
	local glasses=id==2 or id==5 or id==8
	if glasses then face("Bridge",C(0,.056,.383),.129,.033,.027,trim) end
	for s=-1,1,2 do
		torso("Collar",C(s*.155,-.035,.347)*A(.025,0,s*-.56),.197,.367,.069,shirt)
		face("Temple",C(s*.337,.139,-.047),.157,.43,.494,hair,true)
		face("Ear",C(s*.368,-.014,-.004),.113,.24,.192,skin,true)
		face("Eye",C(s*.153,.032,.342),.066,.056,.04,eye,true)
		face("Brow",C(s*.154,.129,.334)*A(.05,0,s*.049),.135,.023,.038,hair)
		if glasses then
			for j=-1,1,2 do
				face("Spectacle rim",C(s*.181,.035+j*.087,.38),.243,.022,.024,trim)
				face("Spectacle rim",C(s*.181+j*.119,.035,.38),.024,.18,.026,trim)
			end
		end
		if long then
			face("Lock",C(s*.333,-.068,-.075)*A(0,0,.065*s),.233,.889,.555,hair,true)
		end
		if cut=="curl" then
			for i=1,4 do
				face("Curl",C(s*(.108+.084*i),.498-.115*i,.016),.393,.34,.61,hair,true)
			end
		end
	end

	local limbs={}
	for i=-1,1,2 do
		local function segment(name,w,l,color,ball)
			local p=add(name,anchor,w,l,w,color)
			p.CastShadow=false
			if ball then p.Shape=Enum.PartType.Ball end
			return p
		end
		limbs[i]={
			upper=segment("Upper sleeve",.368,.787,cloth),
			lower=segment("Forearm",.327,.74,cloth),
			elbow=segment("Elbow",.365,.353,cloth,true),
			cuff=segment("Cuff",.333,.113,shirt),
			hand=segment("Knuckles",.274,.357,skin,true),
		}
	end
	local function attach(items,pose)
		for _,item in items do item[1].CFrame=pose*item[2] end
	end
	-- Reach a fixed spot on the counter with two rigid segments.
	-- Keep the bend on the outside of the body through the press.
	local function arm(joints,base,sign,wrist)
		local shoulder=base*V(sign*.643,.018,0)
		local reach=wrist-shoulder
		local axis=reach.Unit
		local pole=base:VectorToWorldSpace(V(.85*sign,-.55,-.58))
		local bend=(pole-axis*pole:Dot(axis)).Unit
		local along=(.787^2-.74^2+reach.Magnitude^2)/(2*reach.Magnitude)
		local elbow=shoulder+axis*along+bend*math.sqrt(math.max(0,.787^2-along^2))
		local function link(a,b) return CFrame.lookAt((a+b)*.5,b)*A(-math.pi/2,0,0) end
		joints.upper.CFrame=link(shoulder,elbow)
		joints.elbow.CFrame=C(elbow)
		local lower=link(elbow,wrist)
		joints.lower.CFrame=lower
		joints.cuff.CFrame=lower*C(0,.315,0)
		joints.hand.CFrame=lower*C(0,.477,0)
	end
	local last
	return function(stop)
		if last==stop.time then return end
		last=stop.time
		local delay=if copy then .28 else 0
		local t=stop.time-delay
		local elapsed=stop.elapsed-delay
		local depart=if copy and stop.platform then ease((elapsed-.65)*.81) else 0
		local side=if copy then -1 else 1
		local lift=ease(elapsed/.21)-ease((elapsed-.24)/.15)
		local offer=ease((elapsed-.4)/.38)
		local listening=.04*math.sin(2.1*t+id)
		local gesture=if stop.read then -lift*.08-.075*offer else listening*.38
		local root=anchor*C(1.84*depart,0,-.48*depart)*A(0,side*.67*depart,0)
		local body=root*C(0,3.827+.014*math.sin(t*2.1),0)*A(gesture,.067*side*offer,0)
		local angle=math.clamp(math.atan2(stop.x-root.X,stop.z-root.Z),-.64,.64)
		local head=body*C(0,.651,.054)*A(.055+listening+.256*lift,angle*.78,side*.034)
		attach(groups.body,body)
		attach(groups.head,head)
		for s=-1,1,2 do
			local active=s==side
			local x=if active then .61-.216*offer else .649
			local y=if active then 3.213+.39*lift-.05*offer else 3.142
			local z=if active then .974+.108*offer else .949
			arm(limbs[s],body,s,root*V(s*x,y,z))
		end
	end
end
return Clerk
