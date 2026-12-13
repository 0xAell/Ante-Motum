-- Original first-person silhouettes. Both render paths use these contours.
-- Values are grey levels. Only narrow edges pick up the brightest reflections.
local Shapes = {}
local C,A,V = CFrame.new,CFrame.Angles,Vector3.new
local half=math.pi/2
local black,rubber,body,steel,edge = 12,22,35,48,67

-- The dominant line of Origin is a long, uninterrupted upper edge.
-- Keep a little daylight between the stock and its lower brace.
local function rifle(box,rich)
	local function panel(x,y,z,w,h,d,tone,cut)
		box(C(x,y,z),w,h,d,tone,cut)
	end
	local function round(y,z,r,len,tone,n)
		box(C(0,y,z),r,r,len,tone,0,.005,n or 16)
	end
	round(-.319,-1.386,.115,.49,body)
	round(-.319,-1.343,.143,.077,steel)
	round(-.319,-1.6,.146,.189,rubber)
	round(-.319,-1.539,.155,.039,steel)
	round(-.319,-1.691,.152,.031,body)
	round(-.319,-1.705,.107,.015,7)
	if rich then
		for j=1,3 do round(-.319,-1.383-j*.027,.127,.012,black) end
		round(-.319,-1.714,.073,.004,steel)
		round(-.319,-1.717,.061,.004,5)
	end
	-- Sculpted forebody and dark swells along the two long flats.
	panel(0,-.319,-.847,.203,.238,.924,body,.053)
	panel(0,-.315,-1.282,.216,.254,.044,rubber,.05)
	panel(0,-.42,-.886,.152,.043,.78,rubber)
	panel(0,-.317,-.433,.245,.275,.079,black,.049)
	panel(0,-.307,.029,.255,.237,.891,steel,.046)
	panel(0,-.39,.055,.239,.154,.792,body,.028)
	panel(0,-.306,.431,.26,.24,.093,rubber,.064)
	panel(0,-.295,.496,.228,.208,.093,body,.066)
	panel(0,-.203,-.388,.12,.051,1.758,rubber,.01)
	panel(0,-.179,-.376,.166,.033,1.763,body,.01)
	if rich then
		for i=0,26 do
			local z=.453-.064*i
			if z>.15 or z<-.19 then
				box(C(0,-.157,z),.151,.024,.039,steel,.007,.003)
			end
		end
		for _,z in {-.28,-1.16} do
			box(C(0,-.129,z),.115,.031,.139,black)
			box(C(0,-.109,z-.023),.072,.019,.073,steel,.005)
		end
	end

	-- Hunched shoulder line and a rubber end panel.
	round(-.313,.876,.154,.82,black)
	round(-.313,.571,.187,.11,body)
	panel(0,-.326,1.011,.217,.207,.662,body,.047)
	panel(0,-.251,1.002,.204,.097,.662,steel,.044)
	panel(0,-.307,.715,.23,.209,.048,rubber,.042)
	box(C(0,-.419,1.244)*A(-.24,0,0),.17,.313,.185,rubber,.039)
	box(C(0,-.405,1.327)*A(-.15,0,0),.194,.431,.141,body,.023)
	box(C(0,-.402,1.408)*A(-.15,0,0),.206,.447,.057,black,.022)
	box(C(0,-.481,1.013)*A(.39,0,0),.115,.071,.529,rubber,.017)
	box(C(0,-.39,.844)*A(-.51,0,0),.122,.157,.087,body)
	if rich then
		for i=-4,4 do
			box(C(0,-.402,1.408)*A(-.15,0,0)*C(0,i*.041,.029),.177,.013,.009,body,.004,0)
		end
	end
	-- Lower silhouettes, intentionally broad and readable in motion.
	panel(0,-.451,-.164,.224,.135,.418,rubber)
	box(C(0,-.488,-.181)*A(.086,0,0),.24,.049,.404,body,.014)
	local handle=C(0,-.594,.317)*A(-.367,0,0)
	box(handle,.166,.406,.186,rubber,.029)
	box(handle*C(0,-.196,0),.18,.039,.208,black,.015)
	panel(0,-.572,.15,.083,.026,.237,rubber)
	box(C(0,-.512,.053)*A(.14,0,0),.09,.139,.034,rubber,.008)
	box(C(0,-.501,.153)*A(.26,0,0),.032,.076,.04,black,.008)
	for side=-1,1,2 do
		local function face(x,y,z)
			return C(side*x,y,z)*A(0,side*half,0)
		end
		local function pin(x,y,z,size)
			local f=face(x,y,z)
			box(f,size,size,.012,edge,0,0,10)
			box(f*C(0,0,.007),size*.58,size*.58,.004,black,0,0,6)
		end
		box(face(.102,-.31,-.87),.768,.117,.02,rubber,.019)
		box(face(.112,-.349,-.87),.697,.011,.006,steel,.003,0)
		for j=0,5 do
			local z=-1.176+.12*j
			box(face(.113,-.301,z),.081,.036,.006,7,.012,0)
			if rich then
				box(face(.114,-.32,z),.066,.004,.004,61,.001,0)
				box(face(.098,-.239,z)*A(0,0,-side*.29),.07,.022,.012,13,.006,0)
			end
		end
		box(face(.127,-.294,.064),.562,.118,.018,body,.021)
		box(face(.136,-.29,.041),.37,.064,.007,black,.015,0)
		box(face(.137,-.256,.038),.339,.005,.005,edge,.001,0)
		box(face(.119,-.408,.155),.476,.065,.016,rubber,.015)
		box(face(.128,-.4,.148)*A(0,0,.14*side),.119,.023,.018,steel,.008)
		box(face(.109,-.331,1.024),.442,.078,.012,rubber,.019)
		box(face(.112,-.281,1),.531,.011,.009,edge,.004,0)
		if rich then
			pin(.109,-.318,-1.276,.034)
			pin(.132,-.341,-.324,.04)
			pin(.129,-.41,.297,.034)
			pin(.132,-.324,.387,.037)
			pin(.118,-.331,1.22,.038)
			for i=-3,3 do
				box(handle*C(side*.084,.039*i+.008,0)*A(0,side*half,0),.131,.017,.009,body,.005,0)
			end
			for j=0,2 do box(face(.116,-.335,.843+.034*j)*A(0,0,.22*side),.012,.045,.006,steel,.002,0) end
			-- Three small stamped ticks. No painted emblems.
			for j=0,2 do box(face(.13,-.371,-.267+j*.032),.014,.012,.009,74,.001,0) end
			box(face(.097,-.373,1.322)*A(0,0,-side*.15),.074,.284,.012,rubber,.014,0)
		end
	end

	-- A flat-topped open window with an uninterrupted centre.
	panel(0,-.139,0,.242,.06,.321,black,.016)
	panel(0,-.109,0,.279,.043,.29,steel,.012)
	panel(0,-.087,.008,.246,.021,.235,rubber,.01)
	for side=-1,1,2 do
		local f=C(side*.121,-.015,.037)
		box(f,.029,.155,.134,body,.009)
		box(C(.102*side,.075,.037)*A(0,0,side*.66),.027,.065,.134,body,.006)
		box(C(.121*side,-.02,.105),.012,.121,.005,edge,.002,0)
		box(C(.139*side,-.047,-.006)*A(0,side*half,0),.066,.066,.044,black,0,.005,14)
		if rich then
			local cog=C(.162*side,-.047,-.006)*A(0,side*half,0)
			box(cog,.051,.051,.006,steel,0,0,12)
			box(cog*C(0,0,.003)*A(0,0,.61),.032,.009,.004,black,.002,0)
		end
	end
	panel(0,.101,.037,.19,.023,.134,body,.007)
	panel(0,.097,.105,.175,.006,.006,edge,.002)
end

-- The short pistol has an unbroken top and a clipped rear. The reserve
-- silhouette is longer, with a stepped upper flat and a heavier front.
local function pistol(box,rich,heavy)
	local w=if heavy then .224 else .184
	local height=if heavy then .213 else .166
	local length=if heavy then 1.13 else .896
	local y=-.066-height*.5
	local rear=.095
	local mid=rear-length*.5
	local front=rear-length
	box(C(0,y,mid),w,height,length,43,.029,.013)
	box(C(0,y-.013,rear),w*.91,height*.79,.035,25,.024,.006)
	box(C(0,y-.017,rear+.02),w*.63,height*.61,.016,16,.016,.004)
	box(C(0,y-.019,rear+.03),w*.47,height*.49,.01,36,.013,.003)
	box(C(0,y+.019,front),w*.72,w*.72,.061,15,0,.006,20)
	box(C(0,y+.019,front-.031),w*.62,w*.62,.012,55,0,.003,20)
	box(C(0,y+.019,front-.039),w*.51,w*.51,.009,6,0,0,20)
	box(C(0,y-height*.5,mid+.021),w*.94,.017,length-.06,9,.006)
	box(C(0,-.067,mid),w*.62,.009,length-.033,35,.003)
	local step=if heavy then .039 else .031
	for side=-1,1,2 do
		local function face(y0,z,dx)
			return C(side*(w*.5+dx),y0,z)*A(0,side*half,0)
		end
		box(face(y-.045,mid,0),length-.027,.021,.008,24,.004,0)
		box(face(y+.042,mid,.001),length-.066,.006,.006,68,.002,0)
		for j=0,if heavy then 5 else 6 do
			local z=.048-step*j
			local f=face(y,z,.002)*A(0,0,-.24*side)
			box(f,step*.53,height*.714,.009,15,.004,0)
			if rich then box(f*C(step*.23,0,.005),.004,height*.678,.004,66,.001,0) end
		end
		if rich then
			for j=0,3 do
				local f=face(y,front+.085+j*.032,.001)*A(0,0,-.24*side)
				box(f,.015,height*.54,.006,22,.004,0)
			end
			local patch=face(y,mid+.056,.002)
			box(patch,.158,.03,.004,32,.006,0)
			box(patch*C(0,.005,.003),.094,.004,.002,75,0,0)
			box(patch*C(.014,-.006,.003),.066,.003,.002,63,0,0)
		end
		if heavy then
			box(face(y-.008,front+.29,.004),.232,.084,.014,18,.019)
			for j=0,2 do
				box(face(y-.008,front+.224+.069*j,.013)*A(0,0,side*.39),.039,.068,.01,41,.009)
			end
		end
		-- Squared near posts leave the projected crosshair in clear air.
		box(C(side*w*.326,-.033,.032),w*.238,.068,.078,18,.01,.005)
		box(C(side*w*.326,-.035,.073),w*.182,.049,.006,38,.006,0)
	end
	box(C(0,-.055,.032),w*.936,.029,.09,23,.007)
	box(C(0,-.044,front+.07),.025,.053,.057,14,.004)
	box(C(0,-.024,front+.101),.015,.017,.005,162,.003,0)
	if heavy then
		box(C(0,-.062,front+.343),.121,.028,.418,25,.009)
		for j=1,6 do box(C(0,-.046,front+.106+j*.056),.096,.006,.026,12,.004,0) end
	end
	if rich then
		for j=1,5 do box(C(0,y+.019-.014*j,.131),.069,.006,.006,18,.002,0) end
		local f=C(0,-.06,-.252)
		box(f,.116,.012,.223,19,.004,.003)
		box(f*C(0,.006,0),.102,.006,.207,63,.002,0)
		box(f*C(-.044,.004,-.054),.009,.014,.099,12,.003,0)
	end
end

-- Origin and Meridian carry a removable clock cell. Geometry is local
-- to the underside of the cell, also the contact frame for the palm.
local spine=C(0,-.675,-.213)*A(.244,0,0)
local foot=spine*C(0,-.193,-.017)*A(.167,0,0)
local short=C(0,-.24,.08)*C(0,-.464*.57,-.049)*A(-.28,0,0)
Shapes.seat={
	[0]=foot*C(0,-.086,0),
	[2]=short*C(0,-.464*.523-.0205,0),
}

Shapes.window={
	[0]=Shapes.seat[0]:ToObjectSpace(spine)*C(0,.128,0),
	[2]=C(0,.284,0),
}

function Shapes.cell(id,box,rich)
	if id==0 then
		local bottom=Shapes.seat[0]:ToObjectSpace(spine)
		box(bottom,.178,.367,.314,body,.021)
		box(C(0,.086,0),.181,.137,.321,body,.021)
		box(C(0,.026,0),.202,.052,.342,black,.013)
		box(bottom*C(0,.204,0),.138,.045,.245,rubber,.012)
		if rich then
			for side=-1,1,2 do
				for i=0,3 do
					local plane=bottom*C(side*.089,-.016,-.103+.068*i)*A(0,side*half,0)
					box(plane,.032,.206,.009,rubber,.009,0)
					box(plane*C(0,.008,.005),.017,.177,.004,black,.004,0)
				end
			end
			local back=bottom*C(0,-.036,.157)
			box(back,.123,.202,.008,black,.009,0)
			box(back*C(0,0,.006),.095,.176,.007,rubber,.006,0)
			for i=-1,1 do box(back*C(.03*i,.016,.01),.009,.104,.005,steel,.002,0) end
			box(bottom*C(0,.229,0),.119,.012,.211,edge,.006,0)
			box(C(0,.048,.171),.09,.017,.003,steel,.004,0)
		end
	else
		box(C(0,.0205,0),.196,.041,.274,black,.013,.012)
		box(C(0,.203,0),.132,.326,.177,body,.018)
		box(C(0,.366,0),.129,.03,.174,black,.011)
		if rich then
			box(C(0,.382,0),.103,.008,.136,edge,.005,0)
			for side=-1,1,2 do
				local f=C(side*.066,.187,0)*A(0,side*half,0)
				box(f,.123,.239,.006,black,.013,0)
				for j=-1,1 do
					box(f*C(.037*j,0,.004),.021,.206,.006,rubber,.005,0)
				end
			end
			box(C(0,.141,.088),.111,.175,.007,black,.019,.002)
			for i=-1,1 do box(C(0,.133+.029*i,.093),.076,.013,.005,steel,.003,0) end
			box(C(0,.019,.137),.105,.014,.004,steel,.004,0)
		end
	end
end

function Shapes.draw(id,box,rich)
	if id==0 then rifle(box,rich) else pistol(box,rich,id==5) end
end

-- The grip stays with the wrist while the top moves. In the exhibit,
-- the same moving and fixed groups are sampled at their rest pose.
function Shapes.lower(id,box,rich)
	local heavy=id==5
	local width=if heavy then .208 else .173
	local y=if heavy then -.287 else -.24
	local len=if heavy then 1.082 else .805
	local h=if heavy then .515 else .464
	local head=C(0,y,.08)
	box(head*C(0,-.046,-.5*len),width,.103,len,24,.022,.012)
	box(head*C(0,-.032,-.469*len),width+.014,.044,.961*len,35,.012,.008)
	box(head*C(0,-.061,-.116),width+.009,.101,.298,27,.026,.009)
	box(head*C(0,-.021,.015)*A(.14,0,0),width-.015,.047,.096,20)
	local handle=head*C(0,-h*.57,-.049)*A(-.28,0,0)
	box(handle,width,h,.234,23,.043,.016)
	box(handle*C(0,-h*.46,0),width+.009,.04,.254,31,.015)
	if heavy then box(handle*C(0,-h*.523,0),width+.023,.041,.274,15,.013,.012) end
	box(handle*C(0,.005,.111),width*.71,h*.762,.053,16)
	box(head*C(0,-.258,-.221)*A(.027,0,0),.087,.027,.278,24,.008)
	box(head*C(0,-.157,-.382)*A(-.064,0,0),.084,.145,.029,25,.008)
	box(head*C(0,-.235,-.362)*A(-.683,0,0),.084,.07,.028,24,.006)
	box(head*C(0,-.15,-.237)*A(-.37,0,0),.035,.098,.042,16,.012)
	box(head*C(0,-.205,-.226)*A(.148,0,0),.035,.047,.029,14,.009)
	box(head*C(0,-.106,-.299),.109,.053,.191,17)
	for side=-1,1,2 do
		local f=handle*C(side*width*.5,-.032,0)*A(0,side*half,0)
		box(f,.203,h*.605,.016,36,.032,.004)
		box(f*C(0,0,.009),.177,h*.555,.014,17,.029,.003)
		box(head*C((width*.5+.01)*side,-.051,-.174),.025,.041,.169,15)
		box(head*C((width*.5+.024)*side,-.048,-.12),.012,.029,.071,50)
		if rich then
			local fixed=head*C(side*(width*.5+.009),-.061,-.326)*A(0,side*half,0)
			box(fixed,.044,.044,.011,49,0,.002,12)
			box(fixed*C(0,0,.006),.027,.027,.012,14,0,0,12)
			box(f*C(0,h*.365,.002),.046,.046,.016,49,0,.003,12)
			box(f*C(0,h*.365,.011),.034,.034,.008,13,0,0,12)
			local front=head*C(side*width*.5,-.062,-len+.166)*A(0,side*half,0)
			box(front,.238,.022,.009,14,.007,0)
			box(front*C(0,-.011,.006),.204,.004,.003,46,.001,0)
			for j=-4,4 do
				box(f*C(0,j*.025,.016)*A(0,0,.14*side),.131,.007,.005,30,.002,0)
			end
		end
	end
end

return Shapes
