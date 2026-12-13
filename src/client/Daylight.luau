-- Light enters from the same side as the glazed facade. Broad casts
-- are part of the architecture, including on devices without shadows.
local Art=require(script.Parent:WaitForChild("Art"))
local Daylight={}
local C,V=CFrame.new,Vector3.new
local rgb=Color3.fromRGB

local day=rgb(250,253,255)
local amber=rgb(255,246,228)
-- The clock on the wall belongs to the simulation. The lighting clock
-- sets sun direction only. Never drive exposure from the camera pitch.
local profiles={
	gallery={ambient=rgb(135,154,183),haze=rgb(176,213,252),tint=day,far=228,sun=14.7},
	lightwell={ambient=rgb(144,161,186),haze=rgb(184,220,255),tint=day,far=255,sun=15.1},
	skyline={ambient=rgb(126,151,184),haze=rgb(175,212,254),tint=day,far=285,sun=15.5},
	express={ambient=rgb(107,134,170),haze=rgb(65,109,186),tint=rgb(236,246,255),far=252,sun=17.5},
	press={ambient=rgb(151,166,166),haze=rgb(203,221,207),tint=rgb(250,255,247),far=128,sun=12.4},
	loom={ambient=rgb(130,146,169),haze=rgb(190,214,244),tint=day,far=132,sun=13},
	bindery={ambient=rgb(177,163,126),haze=rgb(255,233,175),tint=amber,far=92,sun=13.4},
	eclipse={ambient=rgb(137,128,145),haze=rgb(255,218,171),tint=amber,far=206,sun=16.9},
}

function Daylight.apply(light,scene)
	local p=profiles[scene] or profiles.gallery
	local dusk=scene=="express"
	local warm=scene=="eclipse"
	light.FogColor=p.haze
	light.FogStart=if p.far>150 then 30 else 16
	light.FogEnd=p.far
	light.Ambient=p.ambient
	light.OutdoorAmbient=p.ambient:Lerp(p.haze,.48)
	light.ClockTime=p.sun
	light.Brightness=if dusk then 1.46 elseif warm then 1.76 else 2.19
	light.ExposureCompensation=if dusk then -.05 elseif warm then .045 else .085
	local bloom=Instance.new("BloomEffect")
	bloom.Name="Skylight"
	bloom.Intensity,bloom.Size,bloom.Threshold=.158,21,.957
	bloom.Parent=light
	local grade=Instance.new("ColorCorrectionEffect")
	grade.Name="Office light"
	grade.Contrast=if dusk then .082 else .093
	grade.Saturation=.072
	grade.TintColor=p.tint
	grade.Parent=light
	return bloom,grade
end

-- Each band is a clipped parallelogram. Its two endpoints coincide
-- with adjacent window bays. The slope is shared by the furniture.
local function panel(add,base,name,a,b,c,d,tint,alpha,e)
	local function wedge(size,frame)
		local p=add(name,base*frame,.01,size.Y,size.Z,tint,nil,"WedgePart")
		p.Transparency,p.CastShadow=alpha,false
	end
	Art.triangle(a,b,c,wedge)
	Art.triangle(c,d,a,wedge)
	if e then Art.triangle(d,e,a,wedge) end
end

local casts={
	-- span, skew, amount of glass left unshaded and sunlit floor colour
	gallery={span=.76,skew=.34,glass=.895,sun=rgb(239,242,243)},
	lightwell={span=.75,skew=.29,glass=.932,sun=rgb(248,246,232)},
	eclipse={span=.91,skew=.44,glass=.81,sun=rgb(255,201,123)},
	skyline={span=.71,skew=.31,glass=.927,sun=rgb(229,236,247)},
}

function Daylight.floor(add,base,w,d,level)
	local cast=casts[level.scene]
	if not cast then return end
	local reach,slope=w*cast.span,cast.skew
	local x=w/2
	local n=math.floor(d/6)
	local pitch=d/n
	for j=0,n-1 do
		local z=(j-n/2)*pitch
		local edge=z+cast.glass*pitch
		-- Shorten the last panes at the rear wall. Clip both far
		-- corners separately so no light appears beyond the slab.
		local stop=math.min(reach,(d*.5-z)/slope)
		local endStop=math.min(reach,(d*.5-edge)/slope)
		local function v(dx,y) return V(x-dx,-.035,y+dx*slope) end
		local a,b=v(0,z),v(0,edge)
		local c,e=v(endStop,edge),v(stop,z)
		local cut=endStop<reach and stop==reach
		local f=if cut then V(x-reach,-.035,d/2) else e
		panel(add,base,"Window light",a,b,c,f,cast.sun,0,if cut then e else nil)
	end
	-- Cast from the two trailing edges of each desk. Use one flat
	-- layer under the joints and contact bands, clear of the player.
	for _,block in level.walls do
		local x0,z0=block.x-block.w/2,block.z+block.d/2
		local length=math.min(block.h*1.24,x0-level.bounds.minX,(level.bounds.maxZ-z0)/slope)
		if length<.03 then continue end
		local dir=V(-length,0,length*slope)
		local corner=V(x0,-.021,z0)
		local a,b=corner-V(0,0,block.d),corner+V(block.w,0,0)
		local function shade(u,v)
			panel(add,C(),"Cast shade",u,v,v+dir,u+dir,rgb(38,68,110),.56)
		end
		shade(a,corner)
		shade(corner,b)
	end
end

return Daylight
