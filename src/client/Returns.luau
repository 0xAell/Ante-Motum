-- The public entrance, service platform and the last departure share
-- one address. Leave the lane from the blue line to the lift entirely clear.
local District=require(script.Parent:WaitForChild("District"))
local LastBus=require(script.Parent:WaitForChild("LastBus"))
local Clerk=require(script.Parent:WaitForChild("Clerk"))
local Furniture=require(script.Parent:WaitForChild("Furnishings"))
local Card=require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Timecard"))
local Returns={}
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local rgb=Color3.fromRGB
local pi=math.pi
local porcelain,stock,linen=rgb(242,243,240),rgb(255,251,220),rgb(226,228,209)
local daylight,steel,rubber=rgb(182,207,228),rgb(107,139,161),rgb(22,34,53)
local cobalt,night,indigo=rgb(12,74,203),rgb(14,43,77),rgb(20,40,105)
local butter,carbon=rgb(255,215,98),rgb(202,29,32)
local mint,pine,slate=rgb(113,254,207),rgb(13,87,81),rgb(60,81,94)
local neon=Enum.Material.Neon

local function ease(x)
	x=math.clamp(x,0,1)
	return x*x*(3-2*x)
end
local function glazing(add,frame,width,height)
	local pane=add("Laminated glass",frame,width,height,.055,daylight)
	pane.Transparency,pane.CastShadow=.868,false
	for s=-1,1,2 do
		add("Glazing bar",frame*C(s*width/2,0,0),.132,height,.202,rubber)
	end
end

local function hall(add,letter,stop,tone)
	local platform=stop.platform or stop.final
	local outside=District.build(add,C(0,0,5),24,32,if platform then "eclipse" else "gallery")
	-- The landmark seen on arrival reappears above the platform.
	-- The final crossing is the only one that takes it past six.
	if platform then
		local pose,hour,minute=District.tower(add,C(16.5,24.3,-52)*A(0,-.2,0),6.681,stock)
		hour.CFrame,minute.CFrame=pose(if stop.final then 120 else 0)
	end
	local ground=if platform then rgb(115,126,142) else daylight
	add("Concourse slab",C(0,-.19,4.5),24,.36,33,ground)
	for j=-3,4 do
		add("Concourse joint",C(0,.002,j*4),24,.01,.023,steel)
	end
	for j=-2,2 do
		add("Concourse joint",C(j*4,.004,4.5),.027,.009,33,steel)
	end
	for side=-1,1,2 do
		local wall=C(12*side,0,5)*A(0,-side*pi/2,0)
		add("Skirting",wall*C(0,.72,0),32,1.44,.38,linen)
		add("Window stool",wall*C(0,1.4,.047),32,.118,.67,steel)
		for i=-3,3 do
			glazing(add,wall*C(i*4.57,7.9,0),4.57,13)
		end
		add("Cross rail",wall*C(0,10.8,.008),32,.152,.227,rubber)
		add("Name band",wall*C(0,11.71,.178),32,1.675,.092,tone)
		letter(add("Window policy",wall*C(0,11.71,.235),25,1.18,.05,tone),
			if stop.final then "SERVICES RESUMED" elseif platform then "MIND THE DUPLICATE" else "A REPLACEMENT FOR EVERY SHIFT",porcelain)
		add("Edge guide",C(side*2.73,.019,1.1),.084,.015,21,if platform then butter else cobalt)
		for j=0,3 do
			add("Way arrow",C(side*.287,.034,8.38+j*.87)*A(0,-side*.978,0),.117,.012,.748,tone)
		end
		-- A low bank of lockers separates the route from the moving track.
		local bank=C(side*7.24,0,10.28)*A(0,-side*pi/2,0)
		add("Baggage base",bank*C(0,1.295,0),8.35,2.59,1.49,night)
		for j=-2,2 do
			local door=bank*C(j*1.637,1.303,.768)
			add("Locker",door,1.578,2.328,.091,porcelain)
			add("Latch",door*C(.485,.175,.066),.108,.428,.084,steel)
			letter(add("Locker plate",door*C(-.27,.694,.068),.811,.358,.059,tone),string.format("%02d",j+3+(if side<0 then 0 else 5)),porcelain)
			for i=0,2 do add("Locker slot",door*C(0,-.597-.14*i,.06),.745,.038,.042,slate) end
		end
		add("Bank lid",bank*C(0,2.644,.032),8.45,.123,1.719,linen)
		Furniture.plant(add,C(side*8.83,0,16.88))
		for i=0,2 do
			local foot=C(side*9.76,0,3.5*i-2.4)
			add("Bench",foot*C(0,1.28,0),2.31,.229,3.42,if i==1 then tone else pine)
			add("Bench back",foot*C(side*1.095,2.067,0)*A(0,0,-side*.1),.283,1.77,3.42,indigo)
			add("Bench frame",foot*C(0,.661,0),.844,1.231,.406,slate)
		end
	end
	local line=C(0,.018,4.55)
	add("Call line",line,13.1,.018,.237,if platform then butter else cobalt)
	for s=-1,1,2 do add("Threshold edge",line*C(s*6.252,0,.633),.583,.02,1.437,tone) end
	-- A deep canopy over the board leaves the front clerestory open.
	add("Rear panel",C(0,7.19,20),24,14.4,.58,porcelain)
	for j=-2,2 do
		local f=C(j*4.68,4.38,19.56)*A(0,pi,0)
		add("Service spine",f,4.555,8.761,.386,if j==0 then tone else linen)
		if j==0 then
			letter(add("Way back",f*C(0,.3,.23),3.48,1.15,.074,tone),"ARRIVALS",porcelain)
		else
			add("Reveal",f*C(0,1.27,.23),2.835,3.46,.159,night)
			add("Clerical glass",f*C(0,1.28,.31),2.59,3.27,.08,steel)
			add("Grab rail",f*C(0,-.81,.41),2.47,.101,.112,rubber)
		end
	end
	add("Canopy",C(0,14.57,12.2),24,.58,16,linen)
	add("Canopy fascia",C(0,14.14,4.31),24,1.084,.271,tone)
	for i=-3,3 do
		add("Transom",C(0,14.12,i*4+3),24,.234,.147,porcelain)
		for s=-1,1,2 do
			add("Light rail",C(s*7.66,13.98,i*4+3),6.33,.11,.356,stock,neon)
		end
	end
	for i=-2,2 do add("Rafter",C(i*5.37,14.3,4.5),.17,.32,31,porcelain) end
	for j=-2,2 do glazing(add,C(j*4.8,12.1,-9.7),4.8,4.66) end
	-- Two paper screens break up the long sightline to the next tower.
	for s=-1,1,2 do
		local flag=C(10.32*s,9.81,2.58)
		add("Screen",flag,2.94,6.416,.064,tone)
		letter(add("Bank",flag*C(0,1.12,.058),2.32,1.481,.041,tone),
			if stop.final then "OUT" elseif platform then "B" else "A",porcelain)
		letter(add("Direction",flag*C(0,-1.018,.058),2.27,.746,.041,tone),if platform then "PLATFORM" else "RETURNS",porcelain)
		add("Weight",flag*C(0,-3.2,0),3.016,.104,.095,night)
		for i=-1,1,2 do add("Cord",flag*C(i*1.356,3.773,0),.044,1.218,.044,steel) end
	end
	return outside
end

local function punch(add,letter,stop,sign,tone)
	local copy=sign>0
	local paint=if copy then carbon else tone
	local base=C(3.795*sign,0,-6.354)
	local hi=if copy then rgb(255,139,102) else mint
	add("Punch pedestal",base*C(0,1.314,0),1.56,2.627,.927,rubber)
	add("Clocking machine",base*C(0,2.571,.055),1.814,1.845,1.063,paint)
	add("Feed",base*C(0,3.537,.053),1.66,.084,.617,rubber)
	for i=-1,1,2 do add("Card guide",base*C(i*.709,3.685,.053),.114,.363,.53,steel) end
	local ready=add("Punch lamp",base*C(0,3.21,.603),1.423,.071,.106,butter,neon)
	letter(add("Machine label",base*C(0,2.74,.609),1.46,.403,.049,paint),if copy then "COPY" else "ORIGINAL",porcelain)
	add("Tray",base*C(0,2.213,.623),1.415,.409,.203,rubber)
	local roller=add("Roller",base*C(0,2.132,.728),1.202,.146,.146,porcelain)
	roller.Shape=Enum.PartType.Cylinder
	local stack={}
	local function paper(name,f,w,h,d,color)
		local p=add(name,base*f,w,h,d,color)
		p.CastShadow=false
		table.insert(stack,{p,f})
		return p
	end
	local sheet=if copy then carbon else stock
	local ink=if copy then porcelain else night
	paper("Carbon paper",C(),1.238,1.773,.049,sheet)
	paper("Card band",C(0,.647,.032),1.208,.196,.025,ink)
	letter(paper("Staff number",C(0,.25,.038),1.071,.463,.031,sheet),
		if stop.final or stop.id==8 and stop.platform then "—" else stop.file.desk,ink)
	for i=1,3 do paper("Entry",C(0,-.029-.142*i,.033),.878,.033,.018,ink) end
	for i=-2,2 do paper("Perforation",C(i*.21,-.641,.034),.087,.101,.022,ink) end
	return function()
		local t=stop.elapsed-(if copy then .28 else 0)
		local press=ease((t-.014)/.201)-ease((t-.26)/.32)
		local silent=copy and (stop.final or (stop.platform and stop.id==8))
		local rise=if silent then 0 else ease((t-.24)/.464)
		local loss=if stop.platform and not silent then ease((t-.79)/.47) else 0
		local y=if copy then 2.649+1.764*rise-1.755*loss else 4.058-.929*press+.355*rise
		local pose=base*C(0,y,.281)*A(-.064*rise,0,0)
		for _,piece in stack do piece[1].CFrame=pose*piece[2] end
		ready.Color=if silent or loss>.5 then night elseif t<=0 then butter else hi
	end
end

-- On the second visit, the employee has pinned up what they found.
-- Keep the whole board inside the bay, clear of the moving hands.
local function dispatch(add,letter,stop,f)
	local board=f*C(0,0,.58)
	add("Dispatch board",board,3.42,2.925,.154,pine)
	local paper=board*C(0,.019,.11)
	add("Notice",paper,3.14,2.584,.062,stock)
	local function ink(name,x,y,w,h,color,angle)
		return add(name,paper*C(x,y,.044)*A(0,0,angle or 0),w,h,.026,color)
	end
	local function label(x,y,w,h,s,fg,bg)
		letter(ink("Dispatch print",x,y,w,h,bg or stock),s,fg or night)
	end
	local id=stop.id
	if id==1 then
		label(0,.754,2.827,.633,"LAST BUS",stock,night)
		label(0,-.093,2.652,.789,"18:02")
		label(0,-.861,2.283,.403,"HOLD FOR 8",pine)
	elseif id==2 then
		for k=-1,1,2 do
			label(0,k*.563,2.85,.872,"  04    /    16 A  ",stock,if k==1 then night else carbon)
			ink("Ticket stub",.69,k*.563,.03,.967,stock)
		end
		local mark=add("Coffee stain",paper*C(-1.072,.797,.076)*A(0,pi/2,0),.026,.469,.469,rgb(141,84,44))
		mark.Shape=Enum.PartType.Cylinder
	elseif id==3 then
		-- Two figures in wax crayon, with a child's little sun.
		for s=-1,1,2 do
			local paint=if s<0 then cobalt else carbon
			local x=.552*s
			ink("Head",x,.473,.408,.421,paint,.081*s)
			ink("Drawing",x,-.094,.149,.856,paint,.048*s)
			for i=-1,1,2 do
				ink("Drawing",x+.214*i,-.755,.103,.85,paint,.555*i)
				ink("Drawing",x+.263*i,.149,.112,.833,paint,-.957*i)
			end
		end
		ink("Sun",-1.094,.869,.555,.567,butter,.464)
	elseif id==4 then
		label(0,.807,2.786,.511,"EXCHANGE",stock,night)
		for i=-1,1 do
			local x=i*1.053
			ink("Junction",x,.176,.419,.398,night)
			ink("Cable",x/2,-.235,.093,1.4,carbon,-.865*i)
		end
		label(0,-.889,1.603,.469,"B1",stock,carbon)
	elseif id==5 then
		label(0,.824,2.59,.566,"INCOMING")
		label(0,-.047,2.8,1.048,"000",mint,night)
		label(0,-.926,2.45,.379,"LINE OPEN",pine)
	elseif id==6 then
		ink("Film strip",0,.044,3.012,2.329,night)
		for i=-4,4 do
			for s=-1,1,2 do
				add("Sprocket",paper*C(i*.318,.047+.978*s,.069),.184,.139,.021,stock)
			end
		end
		letter(add("Film leader",paper*C(0,0,.078),2.62,.782,.022,night),"A. PIKE",stock)
	elseif id==7 then
		for i=1,7 do
			local x=(i-4)*.39
			ink("Roll call",x,.149,.107,.54+.48*(i%2),if i==7 then carbon else pine,-.118)
		end
		label(0,-.843,2.721,.532,"6   +   1",stock,night)
	else
		label(0,.798,2.819,.563,"NEXT CLERK",stock,night)
		ink("Unsigned",0,-.454,2.56,.057,night)
		label(0,-.928,2.77,.318,"SIGNATURE")
	end
	add("Pin",paper*C(0,1.204,.091),.161,.145,.104,butter)
end

-- A portrait of the new employee. When Payroll gets to the end of the
-- sentence the badge drops from a clip at the collar, then swings to rest.
local function staffPass(add,letter,coat,stop)
	local frame=coat*C(-.132,.213,.489)
	add("Badge clip",frame,.241,.138,.185,rubber)
	local pieces={}
	local function piece(name,at,w,h,d,color)
		local p=add(name,frame*at,w,h,d,color)
		p.Transparency=1
		p.CastShadow=false
		table.insert(pieces,{p,at})
		return p
	end
	piece("Coat pass",C(0,-.47,0),1.134,.918,.075,night)
	local name=letter(piece("New hire",C(0,-.261,.052),1.004,.31,.042,night),"STAFF",porcelain)
	name.Visible=false
	piece("Photo",C(-.265,-.624,.049),.421,.399,.041,porcelain)
	piece("Portrait",C(-.265,-.641,.082),.184,.285,.024,butter)
	for s=-1,1,2 do
		piece("Portrait sleeve",C(-.265+s*.116,-.617,.081)*A(0,0,.19*s),.052,.23,.024,butter)
	end
	for i=1,3 do
		piece("Print",C(.237,-.389-i*.109,.059),if i==1 then .447 else .34,.043,.026,porcelain)
	end
	local final=false
	return function()
		if final or not stop.hiredAt then return end
		local t=stop.time-stop.hiredAt-.326
		if t<0 then return end
		local roll=.058+.227*math.sin(13*t)*math.exp(-4*t)
		local swing=-1.46*math.cos(10*t)^2*math.exp(-6*t)
		local pose=frame*A(swing,0,roll)
		for _,q in pieces do
			q[1].CFrame=pose*q[2]
			q[1].Transparency=0
		end
		name.Visible=true
		final=t>2
	end
end

local function kiosk(add,letter,stop,sign,tone)
	local copy=sign==1
	local f=C(sign*7.41,0,-6.85)
	local tint=if copy then night else tone
	add("Counter front",f*C(0,1.4,0),9.079,2.8,1.07,porcelain)
	add("Service strip",f*C(0,2.442,.594),8.99,.616,.149,tint)
	add("Countertop",f*C(0,2.816,-.193),9.104,.177,1.953,linen)
	add("Window",f*C(0,7.13,0),9.11,1.268,.404,tint)
	local title=if copy then "RELIEF" elseif stop.platform then "DISPATCH" else "RETURNS"
	local window=letter(add("Window sign",f*C(0,7.12,.241),7.23,.782,.081,tint),title,porcelain)
	for j=-1,1,2 do add("Jamb",f*C(j*4.416,4.62,0),.198,5.376,.245,steel) end
	glazing(add,f*C(0,5.207,.318),8.816,2.556)
	add("Transom",f*C(0,3.663,.325),8.869,.064,.085,night)
	local back=C(sign*7.475,0,-13.54)
	add("Back",back*C(0,4.024,0),9.015,8.17,.363,if copy then slate else linen)
	add("Clerk floor",back*C(0,-.093,3.17),8.96,.183,7.89,rubber)
	add("Clerk ceiling",back*C(0,7.661,3.17),9.141,.183,7.89,porcelain)
	for side=-1,1,2 do
		add("Bay side",back*C(4.461*side,3.83,3.31),.26,7.69,6.75,if copy then rubber else daylight)
	end
	local list=C(sign*9.253,4.781,-9.835)
	if stop.platform and not copy then
		dispatch(add,letter,stop,list)
	else
		add("Mail case",list,3.5,3.13,1.006,rubber)
		for j=-1,1 do
			for i=-2,2 do
				local item=list*C(j*1.131,i*.588,.518)
				add("Pigeonhole",item,1.06,.539,.035,slate)
				if (i+j+stop.id)%3~=0 then
					add("Mail",item*C(.025,-.128,.063),.901,.163,.146,if (i+j)%2==0 then stock else linen)
				end
			end
		end
	end
	add("Service lamp",C(sign*6.391,6.251,-8.72),5.239,.197,.818,stock,neon)
	add("Hanging cord",C(sign*5.331,7.03,-8.72),.04,1.62,.038,rubber)
	add("Hanging cord",C(sign*7.452,7.03,-8.72),.04,1.62,.038,rubber)
	local working=not stop.final and (not copy or not stop.platform or stop.id~=8)
	local person=if working then Clerk.new(add,C(sign*6.274,0,-8.05),stop.id,copy) else nil
	local badge
	local desk=C(sign*8.587,.842,-7.092)*A(0,if copy then -.037 else .037,0)
	if not copy and not stop.final then
		local seat=C(if stop.platform then -10.52 else -8.994,1.153,-8.292)*A(0,.318,0)
		if stop.file.prop=="coat" then Furniture.chair(add,seat) end
		if not (stop.platform and stop.file.prop=="coat") then
			local coat=Furniture.personal(add,desk*C(-1.979,0,-.041),seat,stop.file.prop)
			if coat then badge=staffPass(add,letter,coat,stop) end
		end
	end
	local pressAt=C(sign*5.713,2.957,-6.995)
	add("Stamp bed",pressAt,1.01,.119,.765,rubber)
	local press=add("Stamp key",pressAt*C(0,.092,0),.608,.155,.584,if copy then carbon else butter)
	local light=add("Service light",C(sign*6.391,6.14,-8.635),4.803,.035,.645,stock,neon)
	if not person then Furniture.chair(add,C(sign*6.25,1.295,-8.647)*A(0,-.42*sign,0)) end
	local machine=punch(add,letter,stop,sign,tone)
	local shutter=add("Shutter",f*C(0,6.395,.193),8.742,.064,.116,steel)
	local edge=add("Shutter rail",f*C(0,6.354,.195),8.741,.118,.164,night)
	local slats={}
	if copy then
		for i=1,9 do
			slats[i]=add("Blind",f,8.74,.044,.069,slate)
		end
	end
	local last
	return function()
		if person then person(stop) end
		if badge then badge() end
		machine()
		local time=stop.elapsed-(if copy then .28 else 0)
		local down=ease((time-.26)/.12)-ease((time-.432)/.199)
		press.CFrame=pressAt*C(0,.108-.082*down,0)
		local p=0
		if copy and not stop.final then
			if stop.platform then
				p=if working then ease((stop.elapsed-1.18)*.85) else 1
			else
				p=1-ease((stop.elapsed-.418)/.52)
			end
		end
		light.Color=if p>.65 then slate else stock
		shutter.Size=V(8.742,.064+3.406*p,.116)
		shutter.CFrame=f*C(0,6.395-1.703*p,.193)
		edge.CFrame=f*C(0,6.354-3.406*p,.195)
		for i,slat in slats do slat.CFrame=f*C(0,6.38-3.375*p*i/10,.263) end
		local changed=stop.final or p>.89 or not working
		if changed~=last then window.Text=if changed then (if stop.kind=="arrival" then "VACANT" else "CLOSED") else title end
		last=changed
	end
end

local function lift(add,letter,stop,tone)
	local core=C(0,0,-7.46)
	add("Lift floor",core*C(0,-.038,-3),5.941,.064,6.42,steel)
	add("Lift mirror",core*C(0,3.6,-5.704),5.93,7.8,.27,night)
	add("Lift cove",core*C(0,7.661,-2.439),5.953,.29,6,stock,neon)
	for s=-1,1,2 do
		add("Lift wall",core*C(2.952*s,3.845,-2.438),.167,7.736,6.731,indigo)
		add("Strip light",core*C(s*2.729,3.78,-5.381),.211,7.6,.096,mint,neon)
		add("Lift rail",core*C(s*2.74,2.38,-2.774),.194,.136,5.388,porcelain)
		add("Frame",core*C(s*2.939,3.8,.584),.282,7.636,1.096,rubber)
	end
	local doors={}
	for side=-1,1,2 do
		local g=core*C(side*1.39,3.58,0)
		for _,pair in {
			{add("Car door",g,2.777,7.16,.229,porcelain),g},
			{add("Return stripe",g*C(0,.211,.134),2.776,.357,.067,tone),g*C(0,.211,.134)},
			{add("Sight glass",g*C(.672*side,.918,.128),.566,1.966,.074,night),g*C(.672*side,.918,.128)},
			{add("Footplate",g*C(0,-3.338,.138),2.775,.482,.057,steel),g*C(0,-3.338,.138)},
		} do table.insert(doors,{pair[1],pair[2],side,pair[1].Size}) end
	end
	add("Counterweight",core*C(0,7.488,0),5.777,.792,.581,night)
	local signal=letter(add("Waiting",core*C(-.465,7.393,.315),4.103,.619,.03,night),"WAIT",butter)
	letter(add("Clock",core*C(0,4.334,-5.518),4.466,1.737,.094,night),if stop.final then "18:01" else "17:59",mint)
	letter(add("Desk",core*C(0,2.931,-5.511),4.371,.629,.087,night),if stop.final then "SERVICE ENDS" else "DESK "..stop.file.desk,porcelain)
	-- The same eight windows stay visible from both sides of the case.
	local board=C(0,8.853,-6.9)
	add("Roster",board,24.035,2.132,1.277,rubber)
	local lights,desks={},{}
	local rail=board*C(0,1.637,0)
	add("Departure board",rail,24.035,1.143,1.277,night)
	letter(add("Coach stop",rail*C(-7.67,0,.657),7.14,.766,.067,night),"‹   LAST BUS",butter)
	local count=letter(add("Seats",rail*C(.818,0,.657),7.23,.724,.067,night),"",mint)
	letter(add("Timetable",rail*C(8.726,0,.657),4.126,.794,.067,night),"18:02",porcelain)
	for i=1,Card.size do
		local ticket=board*C((i-4.5)*2.887,0,.661)
		lights[i]=add("Attendance lamp",ticket*C(0,-.585,0),2.24,.164,.101,steel)
		desks[i]=letter(add("Desk number",ticket*C(0,.225,0),2.163,.817,.133,rubber),Card.file(i).desk,steel)
	end
	local previous,roster,gone
	return function(mask,departed)
		-- The number in amber is the current counter. Only a completed
		-- case can light its bar, even when a code jumps to a later desk.
		if roster~=mask or gone~=departed then
			roster,gone=mask,departed
			local total=0
			for i,p in lights do
				local aboard=Card.has(mask,i)
				if aboard then total+=1 end
				p.Color=if aboard then mint else slate
				p.Material=if aboard then neon else Enum.Material.SmoothPlastic
				desks[i].TextColor3=if i==stop.id and not stop.final then butter elseif aboard then mint else steel
			end
			count.Text=if departed then "DEPARTED" elseif total==Card.size then "ALL ABOARD" else string.format("%d / %d ABOARD",total,Card.size)
		end
		local u=ease((stop.elapsed-.102)/.534)
		if previous~=u then
			-- Crop the panels at the pocket behind each jamb. Moving a
			-- whole door sideways here cuts straight through the clerk.
			for _,q in doors do
				local p,frame,side,size=table.unpack(q)
				local edge=side*frame.X-size.X*.5+2.842*u
				local width=math.clamp(3.02-edge,.01,size.X)
				p.Size=V(width,size.Y,size.Z)
				p.CFrame=C(side*math.min(3.025,edge+width*.5),frame.Y,frame.Z)
				p.Transparency=if edge>=2.8 then 1 else 0
			end
			previous=u
		end
		signal.Text=if stop.read then (if stop.final then "LAST TRAIN" else "ENTER") else stop.task
	end
end

-- A real striker and three separate indicator lights identify the
-- speaker even when the game is muted. The receiver over the lift is
-- still staffed after both booths close.
local function service(add,stop)
	local brass=rgb(244,159,37)
	local base=C(-7.301,2.904,-6.486)
	local function disc(name,y,h,d,tone)
		local p=add(name,base*C(0,y,0)*A(0,0,pi/2),h,d,d,tone)
		p.Shape=Enum.PartType.Cylinder
		return p
	end
	disc("Bell base",.055,.108,.778,night)
	disc("Brass rim",.123,.063,.686,brass)
	add("Service bell",base*C(0,.158,0),.654,.489,.654,butter).Shape=Enum.PartType.Ball
	disc("Bell shaft",.428,.139,.08,steel)
	local key=disc("Bell button",.512,.089,.234,brass)
	local button=key.CFrame
	local panel=C(-7.301,2.418,-6.134)
	add("Call panel",panel,.828,.354,.102,rubber)
	local ready=add("Bell ready",panel*C(0,0,.061),.605,.149,.037,slate,neon)
	local lamps={}
	for sign=-1,1,2 do
		local f=C(sign*6.092,2.422,-6.105)
		add("Desk microphone",f,1.387,.387,.141,night)
		for i=-1,1 do add("Microphone slot",f*C(sign*.202,i*.078,.081),.741,.034,.043,rubber) end
		local name=if sign<0 then "clerk" else "copy"
		lamps[name]=add("Desk lamp",f*C(-sign*.414,0,.08),.263,.195,.035,slate,neon)
	end
	local horn=C(2.164,7.418,-7.076)
	add("Staff line",horn,1.073,.596,.144,rubber)
	for i=-1,1 do add("Speaker slot",horn*C(.166,i*.127,.08),.693,.047,.032,steel) end
	lamps.wire=add("Line lamp",horn*C(-.372,0,.083),.223,.31,.036,slate,neon)
	local signal={clerk=mint,copy=rgb(255,123,98),wire=butter}
	local lit,prior
	return function()
		local age=stop.time-stop.cueAt
		local active=if age<stop.talkFor then stop.voice else nil
		if active~=lit then
			if lit then lamps[lit].Color=slate end
			if active then lamps[active].Color=signal[active] end
			lit=active
		end
		local off=not stop.bell or stop.turn~=0
		if prior~=off then ready.Color=if off then slate else butter end
		prior=off
		if stop.bellAt then
			local t=stop.time-stop.bellAt
			local press=ease(t/.062)-ease((t-.086)/.121)
			key.CFrame=button*C(-press*.097,0,0)
		end
	end
end

function Returns.build(add,letter,stop)
	local tone=if stop.final then pine elseif stop.platform then indigo else cobalt
	local outside=hall(add,letter,stop,tone)
	local bus=LastBus.build(add,letter,stop)
	local last,roster
	local left=kiosk(add,letter,stop,-1,tone)
	local right=kiosk(add,letter,stop,1,tone)
	local open=lift(add,letter,stop,tone)
	local call=service(add,stop)
	return function(mask,elapsed,departed)
		mask=mask or 0
		if last==stop.time and mask==roster then return end
		roster=mask
		last=stop.time
		left()
		right()
		open(mask,departed)
		bus(stop.time,mask,elapsed)
		call()
		outside(stop.time,0)
	end
end
return Returns
