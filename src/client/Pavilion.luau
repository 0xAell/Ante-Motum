-- Windows and overhead structure stay beyond the combat envelope.
-- A low canopy at the entrance frames the long view to the clock.
local Pavilion={}
local C,A=CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local pi=math.pi
local ink,blue=rgb(20,38,66),rgb(9,80,209)
local cream,white,shade=rgb(227,235,247),rgb(252,253,250),rgb(125,151,188)
local neon=Enum.Material.Neon

function Pavilion.window(add,frame,w,h,bottom)
	local y=(h+bottom)/2
	local length=h-bottom
	local bays=math.floor(w/(if bottom>0 then 12 else 6))
	local glass=add("Day glass",frame*C(0,y,0),w,length,.06,rgb(128,193,253))
	glass.Transparency,glass.CastShadow=.948,false
	for i=0,bays do
		local column=frame*C((i/bays-.5)*w,y,0)
		add("Curtain post",column,.126,length,.227,ink)
	end
	if bottom>0 then
		add("Head beam",frame*C(0,h-.208,0),w,.416,.39,white)
	else
		add("Window plinth",frame*C(0,.48,0),w,.96,.34,cream)
		add("Handrail",frame*C(0,2.061,.18),w,.099,.128,ink)
		add("Transom",frame*C(0,7.07,0),w,.134,.233,ink)
		add("Sill",frame*C(0,1.017,.03),w,.113,.598,white)
	end
end

local function banner(add,letter,at,code,paint)
	local fabric=at*C(0,-3.86,0)
	add("Suspension rod",at*C(0,-.18,0),3.225,.15,.17,ink)
	for i=-1,1,2 do
		add("Drop wire",at*C(1.28*i,-.634,0),.041,1.047,.041,ink)
	end
	add("Hanging flag",fabric,2.88,5.72,.088,paint)
	letter(add("Flag number",fabric*C(0,.159,.063),2.533,2.19,.067,paint),code,white)
	for i=0,1 do
		add("Time stroke",fabric*C(-.876+i*.42,2.06,.058)*A(0,0,-.284),.276,.857,.054,white)
	end
	add("Woven edge",fabric*C(0,-2.53,0),2.911,.128,.122,white)
end

local function gallery(add,letter,left,d,h,scheme)
	-- A single deep orange elevation frames the public entrance.
	-- The soffit returns over the glass offices below.
	local head=left*C(0,10.42,-.228)
	add("Mezzanine",head,d,1.16,3.26,white)
	add("Soffit reveal",head*C(0,-.58,.63),d,.118,.814,ink)
	add("Cove",head*C(0,-.647,.64),d-.3,.041,.26,cream,neon)
	local top=h-10.98
	add("Front desk wing",left*C(0,h-top/2,-.3),d,top,.63,scheme.paint)
	for i=-2,2 do
		add("Joint",left*C(d*.167*i,h-top/2,.028),.033,top,.048,rgb(186,90,11))
	end
	letter(add("Reception policy",left*C(-d*.186,14.4,.083),d*.454,1.284,.137,scheme.paint),scheme.notice,white)
	add("Flag bracket",left*C(d*.227,h-1.89,2.13),.226,.185,4.481,ink)
	banner(add,letter,left*C(d*.227,h-1.89,4.26),scheme.code,blue)
end

local function balcony(add,base,width,depth,y,side,paint)
	local x=side*(width*.5-2.52)
	local walk=base*C(x,y,0)
	add("Walkway",walk,5.04,.75,depth,white)
	local edge=walk*C(-2.47*side,0,0)
	add("Underpass",walk*C(0,-.41,0),4.85,.15,depth,shade)
	add("Enamel face",edge,.235,1.212,depth,paint)
	add("Railing",edge*C(0,2.328,0),.115,.131,depth,ink)
	add("Kick",edge*C(0,.681,0),.146,.103,depth,ink)
	for j=-3,3 do
		add("Baluster",edge*C(0,1.52,j*depth/6),.092,1.71,.092,ink)
	end
end

local function court(add,letter,base,w,d,h,scheme)
	-- The two galleries have different depths and the western side has
	-- an extra floor. A bridge meets both at the upper landing.
	for side=-1,1,2 do
		balcony(add,base,w,d,10.67,side,scheme.paint)
		for j=-1,1 do
			local x=side*(w/2-.737)
			add("Pier",base*C(x,(h+10.67)*.5,j*d*.37),1.47,h-10.67,1.02,white)
		end
	end
	balcony(add,base,w,d,19.14,-1,white)
	local bridge=base*C(0,19.14,d*.27)
	add("Upper crossing",bridge,w,.955,3.514,white)
	add("Crossing light",bridge*C(0,-.507,.8),w-.46,.144,.26,cream,neon)
	for i=-1,1,2 do
		add("Balustrade",bridge*C(0,.967,i*1.684),w,1.79,.178,scheme.paint)
	end
	local l=base*C(-w/2+5.13,10.718,-1.96)*A(0,pi/2,0)
	letter(add("Staff benefit",l,17.93,1.15,.14,scheme.paint),scheme.notice,ink)
	for j=0,1 do
		local flag=base*C(11.72+j*4.09,19.12,-d*.32)
		add("Flag cable",flag*C(0,3.87,0),.081,8.38,.081,ink)
		banner(add,letter,flag,if j==0 then scheme.code else "AM",if j==0 then blue else scheme.paint)
	end
end

function Pavilion.roof(add,letter,base,w,d,scheme,atrium)
	local h=scheme.h
	local roof=base*C(0,h,0)
	if atrium then
		court(add,letter,base,w,d,h,scheme)
	else
		gallery(add,letter,base*C(-w/2-.18,0,0)*A(0,pi/2,0),d,h,scheme)
		local porch=base*C(0,11.953,d*.394)
		add("Entrance canopy",porch,w,.47,d*.212,white)
		add("Entrance lip",porch*C(0,0,-d*.106),w,.539,.074,blue)
		add("Entrance light",porch*C(0,-.28,-d*.078),w,.088,.614,white,neon)
	end
	-- Open slots between the rafters expose the real skyline at the
	-- player camera height. No panel of solid blue at the ceiling.
	for j=-2,2 do
		local bay=roof*C(0,-.194,d*j*.23)
		add("Rafter",bay,w,.69,.456,white)
		add("Beam shadow",bay*C(0,-.35,0),w,.062,.34,shade)
		for i=-1,1,2 do
			add("Knee",bay*C(i*(w/2-1.696),-1.71,0)*A(0,0,-i*pi/4),4.83,.426,.373,white)
		end
	end
	for i=-1,1,2 do
		local track=roof*C(i*w*.254,.215,0)
		add("Roof rib",track,.311,.433,d,white)
		add("Cantrail",roof*C(i*(w*.5-.4),-.68,0),.84,1.512,d,white)
	end
end
return Pavilion
