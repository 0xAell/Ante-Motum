-- A copy shares its clerk's habits. Once the bell rings the two
-- performances diverge, down to who is doing the listening.
local Gestures=require(script.Parent:WaitForChild("Gestures"))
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
	local mouth=face("Lip",C(0,-.225,.321),.168,.021,.034,trim)
	local features={}
	face("Hair",C(0,.291,-.045)*A(-.15,0,0),.871,.51,.832,hair,true)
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
		features[s]={
			eye=add("Eye",anchor*C(s*.153,.032,.345),.079,.079,.044,eye),
			brow=add("Brow",anchor,.149,.032,.037,hair),
			corner=add("Smile",anchor,.058,.024,.026,trim),
		}
		features[s].eye.Shape=Enum.PartType.Ball
		features[s].eye.CastShadow=false
		if id==5 then
			face("Headset",C(s*.392,.014,-.02),.129,.349,.317,trim,true)
			if (s>0)==copy then
				face("Headset arm",C(s*.381,-.064,.213)*A(.481,0,0),.032,.037,.479,trim)
				face("Microphone",C(s*.336,-.166,.414),.161,.089,.117,trim,true)
			end
		end
		if id==7 then
			face("Moustache",C(s*.075,-.143,.338)*A(0,0,-s*.113),.177,.075,.063,hair,true)
			torso("Scarf",C(s*.19,.107,.331)*A(0,0,s*.236),.434,.176,.145,pin)
		end
		if id==3 or id==6 then
			face("Stud",C(s*.372,-.114,.096),.091,.091,.091,pin,true)
		end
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
			thumb=segment("Thumb",.123,.196,skin,true),
			fingers={},
			watch=if id==1 and (i>0)==copy then segment("Watch band",.354,.115,trim) else nil,
			dial=if id==1 and (i>0)==copy then segment("Watch face",.163,.159,pin) else nil,
		}
		for n=1,4 do
			limbs[i].fingers[n]=segment("Finger",.072,.212-.014*math.abs(n-2),skin,true)
		end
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
		wrist=shoulder+axis*math.clamp(reach.Magnitude,.12,1.526)
		reach=wrist-shoulder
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
		joints.thumb.CFrame=lower*C(-sign*.121,.441,-.035)*A(0,0,.382*sign)
		-- Open the palm as the hand rises above the desk.
		local spread=math.clamp((wrist.Y-3.46)*1.29,0,1)
		for n,finger in joints.fingers do
			finger.Transparency=if spread<.08 then 1 else 0
			if spread>=.08 then
				local slot=sign*(n-2.5)
				finger.CFrame=lower*C(.067*slot,.572,0)*A((1-spread)*1.34,0,-.13*slot*spread)*C(0,.095,0)
			end
		end
		if joints.watch then
			joints.watch.CFrame=lower*C(0,.228,0)
			joints.dial.CFrame=lower*C(0,.235,.146)
		end
	end
	local state=Gestures.new()
	local last,lastCue
	local side=if copy then -1 else 1
	return function(stop)
		if last==stop.time and lastCue==stop.cue then return end
		Gestures.sample(state,stop,id,copy,if last then stop.time-last else nil)
		last,lastCue=stop.time,stop.cue
		local depart=state.depart
		local root=anchor*C(1.84*depart,0,-.48*depart)*A(0,side*.67*depart,0)
		local body=root*C(0,state.height,0)*A(state.lean,state.turn,0)
		local follow=math.clamp(math.atan2(stop.x-root.X,stop.z-root.Z),-.72,.72)
		local glance=follow*.78*(1-state.attention)+side*state.look
		local head=body*C(0,.651,.054)*A(state.pitch+state.nod,glance,side*state.tilt)
		attach(groups.body,body)
		attach(groups.head,head)
		mouth.Size=V(.168+.063*state.smile,.021+.085*state.mouth,.034)
		for s=-1,1,2 do
			local expression=features[s]
			local rise=state.brow*(if s==side then 1 else .38)
			-- Follow the curve of each cheek under the spectacle rims.
			expression.eye.CFrame=head*C(s*.153+state.eyeX,.032+state.eyeY,.345-s*.34*state.eyeX)
			expression.eye.Size=V(.079,.015+.064*(1-state.blink),.044)
			expression.brow.CFrame=head*C(s*.153,.146+rise,.346)*A(.05,0,s*(.044+rise))
			expression.corner.CFrame=head*C(s*(.093+.023*state.smile),-.224+.021*state.smile,.318)
				*A(0,0,s*(.049+.53*state.smile))
			local wrist=if s==side then state.inner else state.outer
			arm(limbs[s],body,s,root*V(wrist.X*side,wrist.Y,wrist.Z))
		end
	end
end
return Clerk
