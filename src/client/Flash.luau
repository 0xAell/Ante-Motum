-- The light at release belongs to the moving case. Each jet opens,
-- breaks at the root and cools from white to the colour of its trail.
-- The bright part must leave a window around the projected aim point.
local Flash = {}
local V, rgb = Vector3.new, Color3.fromRGB
local white = rgb(255,251,226)
local hot = rgb(255,213,123)

-- Reach and height are measured at 720p. Apply them in the plane
-- perpendicular to the original aim, accounting for depth and lens.
local profiles = {
	[0] = {length=91, width=13, peak=.27, split=.64, life=.044},
	[2] = {length=104, width=13, peak=.045, split=.39, life=.049},
	[5] = {length=134, width=18, peak=.15, split=.51, life=.063},
}

function Flash.emit(scene, event, mount, tint, obtain)
	local profile=profiles[event.frame] or profiles[0]
	local seed=event.id*2.399963
	local boost=if event.overprint then 1.21 elseif event.gun=="prism" then 1.1 else 1
	local focus=event.focus or 0
	local duration=profile.life*math.min(1.17,boost)
	local lit=false
	local function jet(side,angle,span,width,depth,life,heat)
		local f=obtain(scene,not lit)
		if not f then return end
		lit=true
		local p=f.part
		p.Color=if heat then white else tint
		if f.light then
			f.light.Color=tint:Lerp(white,.43)
			f.light.Range=if event.frame==5 then 5.6 else 4.2
		end
		f.remaining,f.duration=life,life
		f.mount,f.jet=mount,true
		f.sx,f.sy=side*math.cos(angle),math.sin(angle)
		f.span,f.width,f.depth=span,width,depth
		f.heat,f.tint,f.focus=heat,tint,focus
		p.Parent=scene.fx
		table.insert(scene.flares,f)
	end
	for side=-1,1,2 do
		local k=math.sin(seed+side*1.41)
		local spread=if event.frame==0 then .76 elseif event.frame==2 then .4 else .14
		local span=profile.length*boost*(1+.125*k)*(1+spread*focus)
		local width=profile.width*(1-.12*focus)
		local angle=profile.peak+.097*math.sin(seed*1.83+side)
		local reach=profile.split+.082*k
		local power=duration*(.965+.035*k)
		-- An outer, tilted veil, the hotter filament beneath it,
		-- then the two shorter tongues above and below the jet.
		jet(side,angle,span,width*1.65,.46,power,false)
		jet(side,angle+.024,span*.79,width*.86,.24,power*.79,true)
		jet(side,angle+reach,span*.69,width*1.19,.66,power*.88,false)
		jet(side,angle+reach+.046,span*.53,width*.54,.34,power*.66,true)
		if not scene.lean and not scene.steady then
			jet(side,angle-reach*.93,span*.73,width*.59,.54,power*.73,false)
			jet(side,angle-.09,span*1.18,width*.28,.81,power*.91,true)
			jet(side,angle+reach*1.64,span*.45,width*.33,.27,power*.62,true)
		end
	end
end

-- A tapered wedge has its tall edge at +Z. Let that edge leave the
-- hand as pressure falls. Reconstruct each pose from absolute age,
-- so pausing and sampling the same motion at a higher rate agree.
local function draw(f,tip,axis,x,y,unit,offset,aspect,steady)
	local u=1-f.remaining/f.duration
	local out=x*f.sx+y*f.sy
	local side=axis:Cross(out)
	local span=f.span*aspect
	local width=f.width*(1-u*u*.86)*aspect
	local head=span*(.89+.38*(1-(1-u)^5))
	local foot=span*(.018+.18*u+.69*u*u)+f.focus*19*aspect
	local strength=(1-u)^1.36
	local guard=15+9*f.focus
	local along=offset:Dot(out)
	local gap=math.max(0,math.abs(offset:Dot(side))-width-.8)
	-- The plane of the jet may cross the sight on an inward stroke.
	-- Trim to the near edge, or start outside the opening when raised.
	if gap<guard then
		local edge=math.sqrt(guard*guard-gap*gap)
		if along < -guard then
			head=math.min(head,-edge-along)
		else
			foot=math.max(foot,edge-along)
		end
	end
	local length=head-foot
	local p=f.part
	if f.light then f.light.Brightness=if steady then 0 else 1.38*strength*strength end
	if length<1 then
		p.Transparency=1
		if f.light then p.CFrame=CFrame.new(tip) end
		return
	end
	strength*=math.min(1,length/24)*(if steady then .31 else .84)
	local flight=out+axis*f.depth
	local line=flight.Unit
	local root=tip+axis*.043+flight*(unit*foot)
	local center=root+flight*(unit*.5*length)
	-- The thin white layer faces the viewer, lifted off the coloured
	-- plane to avoid nearly coincident faces during a turn.
	if f.heat then center-=axis*.016 end
	local up=if f.sx>0 then side else -side
	p.Size=V(.008,math.max(.004,width*unit),flight.Magnitude*unit*length)
	p.CFrame=CFrame.fromMatrix(center,up:Cross(-line),up,-line)
	p.Color=if f.heat then white:Lerp(f.tint,u*u) else f.tint:Lerp(hot,(1-u)*.22)
	p.Transparency=1-strength*(if f.heat then .99 else .68)
end

function Flash.update(flares,tip,camera,axis,grip,steady)
	local delta=tip-camera.CFrame.Position
	local unit=math.max(.5,delta:Dot(axis))*math.tan(math.rad(camera.FieldOfView*.5))/360
	local y=grip.RightVector:Cross(axis)
	if y.Magnitude<.01 then return end
	y=y.Unit
	local x=axis:Cross(y)
	local offset=delta/unit
	local aspect=math.clamp(camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y),.67,1)
	for _,f in flares do
		if f.jet then
			f.mount=tip
			draw(f,tip,axis,x,y,unit,offset,aspect,steady)
		end
	end
end

return Flash
