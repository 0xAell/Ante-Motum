-- One mesh per rigid group. The same shapes can draw
-- immediately as solid parts while a mesh is pending or unavailable.
local AssetService=game:GetService("AssetService")
local Shapes=require(script.Parent:WaitForChild("GunShapes"))
local Shell={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local cache
local tones={}
local function shade(value)
	if not tones[value] then tones[value]=Color3.fromRGB(value,value,value) end
	return tones[value]
end
Shell.shade=shade

-- All offsets are relative to the centre of the sight picture.
local profiles={
	[0]={name="Origin",kind="ASSAULT RIFLE",width=.121,height=.101,eye=1.389,
		carry=V(.682,-.207,-1.66),cant=.025,tip=V(0,-.319,-1.728),port=V(.138,-.29,.038),
		display=V(0,-.418,-.112),distance=3.84},
	[2]={name="Meridian",kind="PISTOL",width=.06,height=.06,eye=1.586,
		carry=V(.452,-.281,-1.297),cant=.049,tip=V(0,-.13,-.856),port=V(.096,-.142,-.29),
		display=V(0,-.411,-.328),distance=2.56},
	[5]={name="Noon",kind="HEAVY PISTOL",width=.073,height=.06,eye=1.558,
		carry=V(.552,-.238,-1.409),cant=.093,tip=V(0,-.151,-1.089),port=V(.115,-.161,-.29),
		display=V(0,-.44,-.424),distance=2.97},
}
for id,s in profiles do
	s.seat,s.window=Shapes.seat[id],Shapes.window[id]
	s.paint,s.trim,s.glow=shade(32),shade(60),shade(231)
end
function Shell.style(id)
	return profiles[id]
end

local function sculpt(mesh,id,owner,group)
	-- Spread the initial geometry work across frames. Leave the current
	-- solid model in place until the complete shell can take its place.
	local deadline=os.clock()+.0015
	local function step(i)
		if i%128~=0 or os.clock()<deadline then return end
		task.wait()
		if cache~=owner then error("retired shell") end
		deadline=os.clock()+.0015
	end
	local verts, faces, colors = {}, {}, {}
	local low, high = V(4,4,4),V(-4,-4,-4)
	local function vertex(v)
		low, high = low:Min(v), high:Max(v)
		table.insert(verts,v)
		step(#verts)
		return #verts
	end
	local function tri(a,b,c,tone)
		table.insert(faces,{a,b,c,shade(tone)})
	end
	local function join(a,b,tone,edge)
		for i=1,#a do
			local j=i%#a+1
			-- A shallow bevel catches more of the room light than the flat.
			local lit=if edge then tone+math.floor(14+13*math.max(0,math.sin((i-.5)*2*math.pi/#a))) else tone
			tri(a[i],a[j],b[j],lit)
			tri(b[j],b[i],a[i],lit)
		end
	end
	local function cap(ring, back, tint)
		for i=2,#ring-1 do
			if back then tri(ring[1],ring[i+1],ring[i],tint)
			else tri(ring[1],ring[i],ring[i+1],tint) end
		end
	end
	local function slab(cf,w,h,d,tint,chamfer,bevel,sides)
		local b = math.min(bevel or .004,w*.16,h*.16,d*.22)
		local function contour(z, cut)
			local r,x,y = {},w*.5-cut,h*.5-cut
			if sides then
				for k=1,sides do
					local a=k*math.pi*2/sides
					r[k]=vertex(cf*V(x*math.cos(a),y*math.sin(a),z))
				end
			else
				local q=math.min(math.max(.0005,chamfer or .018),x*.76,y*.76)
				for _,p in {V(x,y-q,z),V(x-q,y,z),V(-x+q,y,z),V(-x,y-q,z),
					V(-x,-y+q,z),V(-x+q,-y,z),V(x-q,-y,z),V(x,-y+q,z)} do
					table.insert(r,vertex(cf*p))
				end
			end
			return r
		end
		local front=contour(-d*.5,b)
		local back=contour(d*.5,b)
		if b>0 then
			local a,z=contour(-d*.5+b,0),contour(d*.5-b,0)
			join(front,a,tint,true)
			join(a,z,tint)
			join(z,back,tint,true)
		else
			join(front,back,tint)
		end
		cap(front,true,tint)
		cap(back,false,tint)
	end
	if group=="cell" then Shapes.cell(id,slab,true)
	elseif group=="grip" then Shapes.lower(id,slab,true)
	else Shapes.draw(id,slab,true) end
	local center=(low+high)*.5
	local handles={}
	for i,v in verts do
		step(i)
		handles[i]=mesh:AddVertex(v-center)
	end
	local normals={}
	for i,face in faces do
		step(i)
		local a,b,c,tint=face[1],face[2],face[3],face[4]
		local dir=(verts[b]-verts[a]):Cross(verts[c]-verts[a]).Unit
		local n=normals[dir] or mesh:AddNormal(dir)
		normals[dir]=n
		local t=colors[tint] or mesh:AddColor(tint,1)
		colors[tint]=t
		local f=mesh:AddTriangle(handles[a],handles[b],handles[c])
		mesh:SetFaceNormals(f,{n,n,n})
		mesh:SetFaceColors(f,{t,t,t})
	end
	return C(center),high-low,#faces
end

local function release(record)
	if record.lower then release(record.lower) end
	if record.cell then release(record.cell) end
	if record.part then record.part:Destroy() end
	if record.mesh then record.mesh:Destroy() end
end

local function bake(record,id,owner,group)
	local mesh = assert(AssetService:CreateEditableMesh(),"no mesh memory")
	record.mesh=mesh
	local cf,size,faces=sculpt(mesh,id,owner,group)
	record.offset,record.faces=cf,faces
	local p=AssetService:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
	record.part=p
	p.Name,p.Size,p.Color=profiles[id].name.." "..group,size,Color3.new(1,1,1)
	p.Material=if group=="grip" then Enum.Material.SmoothPlastic else Enum.Material.Metal
	p.Reflectance=.006
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
end

-- A first equip can draw immediately with the solid shell. Only the
-- requested designs occupy mesh memory and only a complete bake is published.
function Shell.request(id)
	if not profiles[id] then return end
	if not cache then cache={} end
	local owner=cache
	if owner[id]~=nil then return end
	owner[id]=false
	task.defer(function()
		if owner~=cache then return end
		local record={faces=0}
		local ok,problem=pcall(function()
			-- All rigid pieces share a lifetime. Keep the solid fallback
			-- intact until every group is ready, even across deferred yields.
			bake(record,id,owner,"shell")
			if id~=0 and cache==owner then
				record.lower={faces=0}
				bake(record.lower,id,owner,"grip")
				record.faces+=record.lower.faces
			end
			if profiles[id].seat and cache==owner then
				record.cell={faces=0}
				bake(record.cell,id,owner,"cell")
				record.faces+=record.cell.faces
			end
		end)
		if not ok or cache~=owner then
			release(record)
			if cache==owner then warn("Using solid gun model: "..tostring(problem)) end
			return
		end
		owner[id]=record
	end)
end

function Shell.clear()
	if cache then
		for _,record in cache do if record then release(record) end end
		cache=nil
	end
end

function Shell.get(id)
	return cache and cache[id] or nil
end

local function solid(group,add)
	return function(cf,w,h,d,tone,_cut,_bevel,sides)
		local size=V(w,h,d)
		if sides then
			size=V(d,h,w)
			cf*=A(0,math.pi*.5,0)
		end
		local p=add(group,"Casing",size,cf,shade(tone))
		if sides then p.Shape=Enum.PartType.Cylinder end
		if tone>37 then p.Material=Enum.Material.Metal end
	end
end

function Shell.attach(id,group,base,cell,add,bind)
	local record=Shell.get(id)
	if record then
		bind(group,record.part:Clone(),record.offset)
		if record.lower then bind(base,record.lower.part:Clone(),record.lower.offset) end
		if record.cell then bind(cell,record.cell.part:Clone(),record.cell.offset) end
	else
		Shapes.draw(id,solid(group,add),false)
		if id~=0 then Shapes.lower(id,solid(base,add),false) end
		if cell then Shapes.cell(id,solid(cell,add),false) end
	end
end
return Shell
