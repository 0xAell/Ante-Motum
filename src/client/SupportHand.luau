-- The fingers flex independently on a swap or a recharge.
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local black,slate,steel=rgb(15,15,15),rgb(31,31,31),rgb(45,45,45)
local SupportHand={cuff=C(0,-.013,.14)*A(.16,math.pi/2,0)}

function SupportHand.new(style,detail,palm,bone,add,place,rifle)
	local sleeve=SupportHand.cuff
	local cuff=add(palm,"Cuff",V(.128,.216,.216),sleeve,black)
	cuff.Shape=Enum.PartType.Cylinder
	add(palm,"Palm",V(.198,.112,.199),C(),slate)
	if detail then
		local band=add(palm,"Ribbon",V(.021,.219,.219),sleeve*C(.027,0,0),style.trim)
		band.Shape=Enum.PartType.Cylinder
		for j=-1,1 do
			local f=C(.062*j,.057,.018)*A(-.11,0,-.27*j)
			add(palm,"Brace",V(.067,.03,.148),f,style.paint)
			add(palm,"Inset",V(.048,.011,.127),f*C(0,.018,0),black)
			add(palm,"Stitch",V(.016,.006,.083),f*C(0,.026,.006),steel)
		end
	end
	local fingers={}
	for i=1,4 do
		local joint,pad=bone(),bone()
		local h=({.072,.085,.096,.088})[i]
		add(joint,"Knuckle",V(.048,.069,h+.014),C(0,0,-.5*h),black)
		add(pad,"Finger",V(.046,.057,.082),C(0,0,-.035),slate)
		if detail then
			add(joint,"Guard",V(.044,.024,.06),C(0,.032,-.038)*A(.12,0,0),steel)
			add(joint,"Stitch",V(.042,.026,.012),C(0,.031,-.026),style.trim)
			add(pad,"Grip",V(.047,.058,.019),C(0,0,-.012),black)
		end
		fingers[i]={joint,pad,h}
	end
	local thumb,tip=bone(),bone()
	add(thumb,"Thumb",V(.081,.08,.102),C(0,0,-.037),slate)
	add(tip,"Thumb tip",V(.072,.073,.099),C(0,0,-.037),black)
	if detail then
		add(thumb,"Shield",V(.078,.029,.097),C(0,.037,-.036),style.paint)
		add(tip,"Grip",V(.073,.075,.021),C(0,0,-.024),steel)
		add(tip,"Inlay",V(.046,.02,.045),C(0,.033,-.045),style.trim)
	end
	local opposed=C(.076,-.006,if rifle then .108 else .048)*A(.26,-.115,0)*A(0,math.pi,0)
	local fold=A(-.955,.127,0)
	return function(hand,reach,grasp,travel)
		local release=reach-grasp
		for i,pair in fingers do
			local x=i-2.5
			local turn=.2+.06*x+.39*grasp-.27*release
			local joint=hand*C(.049*x,0,-.083)*A(-turn,-.067*x*release,0)
			place(pair[1],joint)
			place(pair[2],joint*C(0,0,-pair[3])*A(-.89+.52*release,0,0))
		end
		-- Begin turning the thumb with the wrist. Waiting for the fingers
		-- to close would squeeze this entire sweep into a few frames.
		local root,bend=opposed,fold
		if travel<1 then
			local open=C(.078,.011,-.016)*A(.38,-.38-.28*release,-.14)
			root=open:Lerp(opposed,travel)
			bend=A(-.48,.18+.19*release,0):Lerp(fold,travel)
		end
		place(thumb,hand*root)
		place(tip,hand*root*C(0,0,-.079)*bend)
	end
end

return SupportHand
