-- The pane is a continuous sheet until impact. Seed the break at the
-- contact, then fill the remaining space with larger, irregular faces.
-- Work in the plane, in doubles, including for a hit on a corner.
local Art = require(script.Parent:WaitForChild("Art"))
local Glass = {}
local V, C, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local clear, frost, shadow = rgb(151,213,229), rgb(239,254,255), rgb(64,129,164)
local white, steel = rgb(255,255,255), rgb(45,101,127)

-- Incremental Delaunay triangulation. Every site is in the initial
-- rectangle. The boundary of the removed faces stays in insertion
-- order so the seeded flights also agree after a replay cut.
local function join(faces, a, b, c)
	local x,y = b.u-a.u,b.v-a.v
	local s,t = c.u-a.u,c.v-a.v
	local d = 2*(x*t-y*s)
	if math.abs(d)<1e-9 then return end
	local p,q = x*x+y*y,s*s+t*t
	local u,v = (p*t-q*y)/d,(q*x-p*s)/d
	table.insert(faces,{a,b,c,x=a.u+u,y=a.v+v,r2=u*u+v*v})
end

local function insert(faces, site)
	local edges, used = {}, {}
	local function boundary(a,b)
		local key=math.min(a.id,b.id)*128+math.max(a.id,b.id)
		if used[key] then
			edges[used[key]]=false
		else
			table.insert(edges,{a,b})
			used[key]=#edges
		end
	end
	for i=#faces,1,-1 do
		local f=faces[i]
		if (site.u-f.x)^2+(site.v-f.y)^2 <= f.r2+1e-9 then
			boundary(f[1],f[2])
			boundary(f[2],f[3])
			boundary(f[3],f[1])
			faces[i]=faces[#faces]
			faces[#faces]=nil
		end
	end
	for _,edge in edges do
		if edge then join(faces,edge[1],edge[2],site) end
	end
end

local function cut(pane, event, rng, lean)
	local origin = V(pane.x,0,pane.z)
	local across = if pane.w>pane.d then Vector3.xAxis else Vector3.zAxis
	local w,h = math.max(pane.w,pane.d),pane.h
	local u = math.clamp((V(event.x,0,event.z)-origin):Dot(across)+w/2,.064,w-.064)
	local v = math.clamp(event.y,.064,h-.064)
	local points,faces = {},{}
	local function add(x,y)
		local site={u=x,v=y,id=#points+1,p=origin+across*(x-w/2)+Vector3.yAxis*y,
			d=math.sqrt((x-u)^2+(y-v)^2)}
		table.insert(points,site)
		if #points>4 then insert(faces,site) end
		return site
	end
	local a,b,c,d=add(0,0),add(w,0),add(w,h),add(0,h)
	join(faces,a,b,c)
	join(faces,a,c,d)
	local nx,ny=if lean then 3 else 4,if lean then 2 else 3
	for _,i in {0,1} do
		for j=1,nx-1 do add((j+rng:NextNumber(-.29,.29))*w/nx,h*i) end
		for j=1,ny-1 do add(w*i,(j+rng:NextNumber(-.29,.29))*h/ny) end
	end
	local hit=add(u,v)
	local phase,count=rng:NextNumber(0,1),if lean then 6 else 9
	for i=1,count do
		local turn=phase+(i+rng:NextNumber(-.21,.21))*2*math.pi/count
		local r=rng:NextNumber(.46,1.09)
		local x,y=u+math.cos(turn)*r,v+math.sin(turn)*r
		if x>.12 and x<w-.12 and y>.12 and y<h-.12 then add(x,y) end
	end
	-- Favor the emptiest patch. A near-edge strike should not throw a
	-- shard as long as the window all the way across the room.
	for _=1,if lean then 5 else 10 do
		local best,x,y=-1,0,0
		for _=1,10 do
			local s,t=rng:NextNumber(.28,w-.28),rng:NextNumber(.28,h-.28)
			local dist=math.huge
			for _,p in points do
				dist=math.min(dist,(p.u-s)^2+(p.v-t)^2)
				if dist<best then break end
			end
			if dist>best then best,x,y=dist,s,t end
		end
		if best>.15 then add(x,y) end
	end
	return faces,hit
end

-- Choose the outgoing edge of the closest vertex. Two adjacent
-- faces have opposite winding along their common edge, so only one
-- can draw it from the near end.
local function leading(face)
	local a,b,c=face[1],face[2],face[3]
	if b.d<a.d and b.d<c.d then return b,c end
	if c.d<a.d then return c,a end
	return a,b
end

local function edge(a,b,normal)
	local path=b.p-a.p
	local axis=path.Unit
	local cf=CFrame.fromMatrix((a.p+b.p)*.5,normal,axis:Cross(normal),axis)
	local reveal=math.min(.103,a.d*.018)-.011
	local span=math.max(.008,math.min(.059,path.Magnitude*.018))
	return {frame=cf, length=path.Magnitude, reveal=reveal, span=span}
end

-- Slivers depart slightly ahead of the broad faces. They use the
-- same pool, with the lowest priority when a figure also breaks.
local function chips(debris,hit,normal,direction,rng,crossing,lean)
	local count=if lean then 7 else 16
	local side=normal:Cross(Vector3.yAxis)
	local speed=if crossing then 12.5 else 4.8
	local born=debris.born
	for i=1,count do
		local angle=(i+rng:NextNumber(-.39,.39))*2*math.pi/count
		local out=side*math.cos(angle)+Vector3.yAxis*math.sin(angle)
		local velocity=out*rng:NextNumber(6.8,17.2)+direction*(speed+rng:NextNumber(-3,4))
		local width=rng:NextNumber(.019,.062)
		local cf=CFrame.fromMatrix(hit.p,normal,out:Cross(normal),out)
		local size=V(width*.43,width,rng:NextNumber(.052,.20))
		local spin=V(rng:NextNumber(-18,18),rng:NextNumber(-20,20),rng:NextNumber(-8,8))
		debris.born=born-rng:NextNumber(.006,.029)
		local chip=debris:add(cf,size,if i%3==0 then frost else shadow,velocity,spin,rng:NextNumber(.19,.39),.21)
		chip.priority=born+.021
		if i%2==1 then chip.hot,chip.tint=white,steel end
	end
	debris.born=born
end

function Glass.breakAt(debris, pane, event)
	local lean=debris.limit<320
	local rng=Random.new(1751+event.id*39)
	local faces,hit=cut(pane,event,rng,lean)
	local normal=if pane.w>pane.d then Vector3.zAxis else Vector3.xAxis
	local direction=V(event.dx,0,event.dz)
	if direction.Magnitude>.00001 then direction=direction.Unit else direction=normal end
	if direction:Dot(normal)<0 then normal=-normal end
	local cue={time=if event.crossing then .036 else .082,point=hit.p,heard=false}
	for _,face in faces do
		local a,b,c=face[1].p,face[2].p,face[3].p
		local center=(a+b+c)/3
		local offset=center-hit.p
		local radius=offset.Magnitude
		local radial=offset/math.max(.04,radius)
		local first,last=leading(face)
		local core=first==hit
		local energy=1/(1+.49*radius^2)
		local scatter=radial*(1.09+energy*8.7)+direction*(1.1+energy*6.5)
		if event.crossing then scatter+=radial*3.1+direction*2.5 end
		local velocity=scatter+V(rng:NextNumber(-1,1),rng:NextNumber(-.39,2.8),rng:NextNumber(-1,1))
		-- Curl the center out of the sight picture. The far corners
		-- still carry the crack while the first chips are already loose.
		local spin=radial:Cross(normal)*rng:NextNumber(2.9,6.1)+normal*rng:NextNumber(-3,3)
		spin*=.71+energy*rng:NextNumber(.72,1.48)
		local line=edge(first,last,normal)
		local delay=if core then -.009 else math.min(.154,.016+radius*.029+rng:NextNumber(-.008,.014))
		if event.crossing then
			delay*=.43
			line.reveal*=.43
			line.span*=.43
		end
		line.span=math.min(line.span,math.max(.006,delay+.021-line.reveal))
		local tone=rng:NextNumber(0,1)
		local tint=shadow:Lerp(frost,tone)
		local life=rng:NextNumber(.83,1.18)
		local pieces={}
		Art.triangle(a,b,c,function(size,cf) table.insert(pieces,{size=size,cf=cf}) end)
		if #pieces==0 then continue end
		local pivot=pieces[1].cf.Rotation+center
		local sheet={line=line,cue=cue,tint=tint,tone=tone,delay=delay,core=core,
			a=pivot:PointToObjectSpace(a),b=pivot:PointToObjectSpace(b),c=pivot:PointToObjectSpace(c)}
		debris:facet(sheet,pieces,pivot,velocity,spin,life,clear)
	end
	chips(debris,hit,normal,direction,rng,event.crossing,lean)
end

local function ease(t)
	t=math.clamp(t,0,1)
	return t*t*(3-2*t)
end

-- Keep every tip above the supporting surface while the sharp edge
-- rolls onto its broad side. The analytical path belongs to the
-- centroid, independent of which half of the triangle was built first.
local function support(f,cf)
	if cf.Position.Y>f.sheet.radius+(f.floor or 0)+.009 then return cf end
	local h=f.floor or 0
	local tile=f.sheet
	local localUp=cf:VectorToObjectSpace(Vector3.yAxis)
	local low=math.min(localUp:Dot(tile.a),localUp:Dot(tile.b),localUp:Dot(tile.c))
	local raise=h+.009-cf.Position.Y-low
	if raise>0 then return cf+Vector3.yAxis*raise end
	return cf
end

local light=V(-.36,.78,.49).Unit
function Glass.draw(f, cf, age, eye)
	local tile=f.sheet
	if age>tile.delay then cf=support(f,cf) end
	local line=tile.line
	local t=math.max(0,age-tile.delay)
	local turn=ease(t/.083)
	local reveal=ease((age-line.reveal)/line.span)
	local fade=1-ease((age/f.life-.63)/.37)
	-- A nearby piece must not become a full-screen blue rectangle
	-- when a player runs through or a replay camera swings past it.
	local shine=0
	if eye then
		local delta=eye-cf.Position
		local d=delta.Magnitude
		fade*=ease((d-.39*tile.radius-.28)/1.33)
		if d>.001 and turn>0 and fade>0 then
			local half=delta/d+light
			local cosine=math.min(1,math.abs(half:Dot(cf.RightVector))/math.max(.001,half.Magnitude))
			shine=math.round(cosine^16*turn*255)/255
		end
	end
	-- Most of the time a flying shard only changes transform. Don't
	-- dirty its geometry and material on every camera sample.
	if tile.turn~=turn or tile.shine~=shine then
		local intensity=turn*(if tile.core then .52 else 1)
		local tint=clear:Lerp(tile.tint,intensity):Lerp(frost,shine)
		tile.alpha=.21+intensity*(.14-.09*tile.tone)+shine*.19
		f.part.Color=tint
		if f.mate then f.mate.Color=tint end
		tile.turn,tile.shine=turn,shine
	end
	local transparency=1-fade*tile.alpha
	if tile.transparency~=transparency then
		f.part.Transparency=transparency
		if f.mate then f.mate.Transparency=transparency end
		tile.transparency=transparency
	end
	local lead=1-ease((age-line.reveal-line.span)/.074)
	local flash=math.max(shine,lead)
	local edgeFade=1-reveal*fade*(.75+.24*flash)
	if line.transparency~=edgeFade then
		f.edge.Transparency=edgeFade
		line.transparency=edgeFade
	end
	if line.revealAt~=reveal or line.flash~=flash then
		f.edge.Color=steel:Lerp(white,flash)
		local width=.018+.011*flash
		f.edge.Size=V(.024,width,math.max(.005,reveal*line.length))
		line.revealAt,line.flash=reveal,flash
	end
	local edgeFrame=cf*line.localFrame
	if reveal<1 then edgeFrame*=C(0,0,(reveal-1)*line.length*.5) end
	return cf*tile.first,edgeFrame
end

return Glass
