-- A sightline into the following floor. Only the wall behind the door
-- is cut. The crossing plane, loot, route posts and destination stay put.
local Passage={}
local C,V=CFrame.new,Vector3.new
local rgb=Color3.fromRGB
local dark,steel,porcelain=rgb(23,35,57),rgb(74,93,123),rgb(243,247,252)
local glow=Enum.Material.Neon
local half,top=2.832,6.39

-- Gates are issued west to east. This cut also applies to the coloured
-- facing and the Shuttle cab, so there is no solid wall in the aperture.
function Passage.bays(level,emit)
	local left=level.bounds.minX
	local function band(right)
		local w=right-left
		if w>.005 then emit(left+w/2,w) end
	end
	for _,gate in level.gates or {level.exit} do
		band(gate.x-half)
		left=gate.x+half
	end
	band(level.bounds.maxX)
end

function Passage.wall(add,level,name,base,width,height,depth,color)
	local origin=(level.bounds.minX+level.bounds.maxX)/2
	Passage.bays(level,function(x,w)
		add(name,base*C(x-origin,top/2,0),w,top,depth,color)
	end)
	if height>top then
		add(name,base*C(0,(height+top)*.5,0),width,height-top,depth,color)
	end
end

function Passage.new(room,part,letter,base,route)
	local function add(name,x,y,z,w,h,d,color,material)
		local p=part(room,name,V(w,h,d),base*C(x,y,z),color,nil,material)
		p.CastShadow=false
		return p
	end
	local tint=route.paint
	local bounce=tint:Lerp(porcelain,.64)
	local depth=5.39
	add("Transfer wall",0,3.215,-depth,6.08,6.53,.22,dark)
	add("Transfer floor",0,-.076,-depth/2,6.04,.133,depth,steel)
	add("Transfer ceiling",0,6.537,-depth/2,6.04,.31,depth,dark)
	local lamp=add("Transfer light",0,6.342,-depth*.47,3.76,.098,3.63,bounce,glow)
	add("Door head",0,6.56,.066,6.25,.349,.156,dark)
	for side=-1,1,2 do
		add("Door return",side*2.988,3.191,.066,.337,6.383,.136,dark)
		add("Lift lining",side*2.919,3.185,-depth/2,.208,6.445,depth,tint)
		add("Rail",side*2.743,2.3,-depth/2,.174,.094,depth,porcelain)
		add("Light well",side*2.35,3.216,-depth+.162,.72,6.424,.151,bounce,glow)
		add("Floor wash",side*1.866,.12,-depth/2,.101,.146,depth,bounce,glow)
		for i=1,3 do
			add("Lining joint",side*2.794,3.188,-i*depth/4,.06,6.386,.033,dark)
		end
	end
	-- Keep the bright reveals to the sides. The reward and its target
	-- float in front of the middle, so keep that area free of lettering.
	add("Enamel return",0,3.181,-depth+.123,3.94,6.382,.069,steel)
	for i=-1,1,2 do
		add("Dispatch light",i*1.507,3.182,-depth+.174,.756,6.331,.105,porcelain,glow)
		add("Door gasket",i*.998,3.182,-depth+.18,.048,6.331,.105,dark)
	end
	add("Call light",0,5.92,-depth+.211,1.756,.156,.073,tint,glow)
	letter(add("Next floor",0,6.54,.158,1.102,.281,.052,dark),route.code,porcelain)
	local light=Instance.new("PointLight")
	light.Name="Threshold light"
	light.Shadows=false
	light.Range,light.Brightness,light.Color=11.6,0,bounce
	light.Enabled=false
	light.Parent=lamp
	local spill={}
	for i=1,4 do
		local p=add("Light spill",0,.001,1.06+(i-1)*2.16,5.84,.008,2.16,bounce,glow)
		p.Transparency=1
		spill[i]=p
	end
	return function(opening)
		-- Grow the patch outwards with the aperture, never with wall
		-- time. Rewinding and Retake can close it in a single frame.
		local t=opening*(2-opening)
		light.Enabled=t>0
		light.Brightness=t*1.68
		for i,p in spill do
			local u=math.clamp((t-.052*(i-1))*1.23,0,1)
			p.Size=V(math.max(.012,(4.972+.683*i)*t),.008,2.16)
			p.Transparency=1-u*(.61-.131*i)
		end
	end
end
return Passage
