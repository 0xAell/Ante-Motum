-- The origin of each shell is the middle of its glass. All five share the
-- same animated attachments. A low-cost solid version works without mesh APIs.
local AssetService = game:GetService("AssetService")
local Shell = {}
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local soot, carbon, iron = rgb(15,20,28), rgb(33,43,55), rgb(67,78,87)
local nickel, brass, pearl = rgb(144,159,166),rgb(217,157,68),rgb(229,226,201)
local profiles = {
	[0]={name="Origin", paint=rgb(39,107,138), trim=rgb(230,161,69), glow=rgb(76,224,255),
		glass=rgb(123,47,78), width=.154, height=.112, curve=.63, flare=.14, body=.245, length=1, eye=.79},
	{name="Spindle", paint=rgb(47,97,90), trim=rgb(220,236,215), glow=rgb(84,249,190),
		glass=rgb(49,103,126), width=.153, height=.104, curve=.41, flare=0, body=.218, length=.83, eye=.83},
	{name="Meridian", paint=rgb(187,128,52), trim=rgb(243,209,132), glow=rgb(255,199,89),
		glass=rgb(104,36,66), width=.147, height=.133, curve=.93, flare=.025, body=.236, length=1.22, eye=.745},
	{name="Vesper", paint=rgb(117,88,153), trim=rgb(221,211,239), glow=rgb(207,154,255),
		glass=rgb(66,70,150), width=.17, height=.098, curve=.59, flare=-.18, body=.305, length=.91, eye=.82},
	{name="Eclipse", paint=rgb(170,63,39), trim=rgb(233,174,95), glow=rgb(255,121,68),
		glass=rgb(160,69,34), width=.15, height=.124, curve=.73, flare=.27, body=.283, length=1.11, eye=.79},
}

function Shell.style(id)
	return profiles[id]
end

local function curve(n, power)
	local u = math.abs(n)
	return if u < .00001 then 0 else math.sign(n)*u^power
end

-- Rounded, flared outlines with a slightly flatter seat under the glass.
local function lens(s, a, inset, z)
	local u = curve(math.cos(a),s.curve)
	local v = curve(math.sin(a),s.curve)
	local y = v * (s.height-inset)
	return V(u * (s.width-inset) * (1 - s.flare*v), y * (if v<0 then .88 else 1), z)
end

local cache
local function sculpt(mesh, id, owner)
	-- Spread the initial geometry work across frames. Leave the current
	-- solid model in place until the complete shell can take its place.
	local deadline=os.clock()+.0015
	local function step(i)
		if i%128~=0 or os.clock()<deadline then return end
		task.wait()
		if cache~=owner then error("retired shell") end
		deadline=os.clock()+.0015
	end
	local s = profiles[id]
	local verts, faces, colors = {}, {}, {}
	local low, high = V(4,4,4),V(-4,-4,-4)
	local function vertex(v)
		low, high = low:Min(v), high:Max(v)
		table.insert(verts,v)
		step(#verts)
		return #verts
	end
	local function tri(a,b,c,tint)
		table.insert(faces,{a,b,c,tint})
	end
	-- Connect ordered contours. Endpoints are shared even at color seams.
	local function join(a,b,tint)
		for i=1,#a do
			local j=i%#a+1
			tri(a[i],a[j],b[j],tint)
			tri(b[j],b[i],a[i],tint)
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
				local q=math.min(chamfer or .024,x*.76,y*.76)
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
			join(front,a,tint:Lerp(iron,.28))
			join(a,z,tint)
			join(z,back,tint:Lerp(pearl,.27))
		else
			join(front,back,tint)
		end
		cap(front,true,tint)
		cap(back,false,tint)
	end
	local function rivet(cf,r)
		slab(cf,r,r,.008,nickel,0,0,10)
		slab(cf*C(0,0,.004),r*.57,r*.57,.004,soot,0,0,6)
	end

	-- Continuous hollow bezel with a dark inner wall and a bright inner lip.
	local function outline(cut,z)
		local r={}
		for i=1,36 do r[i]=vertex(lens(s,i*math.pi/18,cut,z)) end
		return r
	end
	local first=outline(.006,-.091)
	local row=first
	for _,section in {
		{0,-.082,nickel},{0,-.067,s.paint},{.002,-.063,soot},{.002,.037,carbon},
		{0,.043,iron},{0,.052,s.paint},{.008,.063,s.trim},{.019,.063,carbon},
		{.023,.059,soot},{.023,.051,s.trim},{.025,.049,brass},{.025,-.08,soot},
		{.021,-.091,iron}
	} do
		local nextRing=outline(section[1],section[2])
		join(row,nextRing,section[3])
		row=nextRing
	end
	join(row,first,carbon)

	local w,len = s.body,s.length
	-- Layered enamel, a recessed index panel and a toothed spine.
	slab(C(0,-.325,.03),w,.164,1.16,soot,.047,.014)
	slab(C(0,-.295,.761),w*.93,.21,.94,s.paint,.046,.013)
	slab(C(0,-.257,.761),w*.71,.131,.694,carbon,.029,.011)
	slab(C(0,-.196,.776),w*.39,.033,.615,s.paint,.013,.005)
	slab(C(0,-.175,.85),.037,.015,.36,iron)
	slab(C(0,-.181,.60),.057,.014,.127,soot)
	slab(C(0,-.319,1.19),w*1.05,.216,.174,carbon,.044,.012)
	slab(C(0,-.244,1.04),w*.68,.095,.25,s.paint,.02,.009)
	-- A closed, stepped back extends below the viewport even when the
	-- camera clips the long enamel panels during the last part of focus.
	slab(C(0,-.295,.16),w*.94,.127,.11,carbon,.013)
	slab(C(0,-.268,.259),.153,.061,.288,iron,.009)
	for j=1,7 do
		slab(C(0,-.232,.198+j*.029),.169,.023,.018,carbon,.004,.001)
	end
	slab(C(0,-.175,0),.171,.141,.18,soot,.023,.009)
	slab(C(0,-.115,-.007),.232,.056,.149,s.paint,.013)
	slab(C(0,-.164,.093),.138,.103,.04,iron,.012,.006)
	slab(C(0,-.163,.112),.116,.076,.016,soot,.013,.003)
	slab(C(0,-.236,.113),.109,.026,.023,s.paint,.009)
	for _,side in {-1,1} do
		rivet(C(.085*side,-.118,.069),.013)
		rivet(C(.041*side,-.234,.127),.011)
	end

	-- The forward silhouette extends down and away from the aiming point.
	local function hoop(z,r,d,tint)
		slab(C(0,-.315,z*len),r,r,d*len,tint,0,.007,16)
	end
	hoop(-.768,.196,.652,carbon)
	hoop(-1.065,.235,.119,s.paint)
	hoop(-1.009,.242,.023,s.trim)
	hoop(-.861,.24,.249,soot)
	hoop(-.732,.263,.064,s.paint)
	hoop(-.506,.279,.402,iron)
	if id==2 then hoop(-.54,.304,.14,brass) end
	slab(C(0,-.226,-.475*len),.174,.095,.51*len,s.paint,.029,.011)
	for j=1,5 do
		slab(C(0,-.18,-(.48+.036*j)*len),.131,.018,.021,carbon,.007,.002)
	end
	for _,side in {-1,1} do
		local x=w*.5*side
		local out=A(0,side*math.pi*.5,0)
		slab(C(x,-.32,.042),.046,.214,.68,s.paint,.019,.008)
		slab(C(x*1.14,-.271,.038),.041,.087,.578,soot,.015,.007)
		slab(C(x*1.26,-.252,.014),.016,.031,.468,s.trim,.006)
		slab(C(x*1.09,-.347,.149),.043,.042,.35,iron,.01,.004)
		for k=1,5 do
			slab(C(x*1.22,-.348,-.023-.04*k)*A(-.4,0,0),.016,.075,.019,carbon,.006,.002)
		end
		for _,z in {-.224,.233} do rivet(C(x*1.33,-.273,z)*out,.024) end
		for _,z in {.53,.95} do
			slab(C(x*.79,-.241,z),.071,.093,.378,iron,.022,.007)
			slab(C(x*.81,-.234,z),.061,.081,.352,s.paint,.025,.005)
			slab(C(x*.84,-.247,z+ .008)*A(0,0,-side*.59),.049,.119,.027,s.trim,.01)
			rivet(C(x*.78,-.19,z-.064)*A(-math.pi*.5,0,0),.022)
		end
		for j=0,3 do
			slab(C(.111*side,-.316,(-.793-j*.042)*len)*A(-.24,0,0),.019,.069,.02,iron,.006,.001)
		end
		slab(C(.097*side,-.211,-.338),.031,.09,.261,carbon,.012)
		-- Embedded light conduits curve around the two long enamel panels.
		for k=1,10 do
			local z=.295+(k-.5)*.078
			local a,b=(k-1)*math.pi/10,k*math.pi/10
			local y1,y2=-.316-.062*math.sin(a),-.316-.062*math.sin(b)
			local v=math.sqrt(.078^2+(y2-y1)^2)
			local path=C(x*1.103,(y1+y2)*.5,z)*A(-math.atan2(y2-y1,.078),0,0)
			slab(path,.038,.045,v+.009,soot,.012,0)
			slab(path*C(side*.014,0,0),.029,.028,v+.005,s.trim,.009,0)
			slab(path*C(side*.027,.005,0),.006,.007,v+.005,pearl,.001,0)
		end
		for j=1,5 do
			local f=C(x*.81,-.183,.721+.024*j)*A(.11,0,.31*side)
			slab(f,.042,.014,.011,iron,.004,.001)
		end
		for j=1,3 do
			local f=C(side*.035,-.168,.812+j*.036)*A(0,-side*.45,0)
			slab(f,.046,.007,.012,s.trim,.002,.001)
		end
		-- Shape and material break up the outline even with every lamp dark.
		if id==1 then
			for i=0,3 do
				slab(C(x*1.18,-.292,.473+i*.079)*A(-.28,0,0),.063,.157,.046,s.paint,.02,.005)
			end
		elseif id==2 then
			slab(C(x*1.11,-.259,.588)*A(0,0,-side*.34),.08,.165,.644,s.paint,.022,.008)
			slab(C(x*1.28,-.202,.582),.02,.021,.59,s.trim,.005)
		elseif id==3 then
			slab(C(x*1.15,-.27,.565)*A(0,side*.14,-side*.41),.127,.178,.56,s.paint,.037,.012)
			slab(C(x*1.25,-.182,.557)*A(0,side*.14,-side*.41),.046,.05,.478,s.trim,.018)
		elseif id==4 then
			for j=0,2 do
				slab(C(x*1.14,-.283,.41+j*.165)*A(.23,0,side*.39),.087,.217,.131,s.paint,.024,.009)
			end
		end
	end
	-- A dial and tiny etched ticks live on the off-center shoulder.
	local dial=C(w*.45,-.167,.46)*A(-math.pi/2,0,0)
	slab(dial,.093,.093,.061,carbon,0,.004,20)
	slab(dial*C(0,0,.031),.081,.081,.011,nickel,0,.002,20)
	slab(dial*C(0,0,.04),.051,.051,.012,soot,0,0,16)
	for j=0,9 do
		local d=dial*A(0,0,j*math.pi/5)*C(.035,0,.038)
		slab(d,.009,.004,.004,if j==0 then brass else iron,.0006,0)
	end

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
	if record.part then record.part:Destroy() end
	if record.mesh then record.mesh:Destroy() end
end

-- A first equip can draw immediately with the solid shell. Only the
-- requested designs occupy mesh memory and only a complete bake is published.
function Shell.request(id)
	if not cache then cache={} end
	local owner=cache
	if owner[id]~=nil then return end
	owner[id]=false
	task.defer(function()
		if owner~=cache then return end
		local record={}
		local ok,problem=pcall(function()
			local mesh = assert(AssetService:CreateEditableMesh(),"no mesh memory")
			record.mesh=mesh
			local cf,size,faces=sculpt(mesh,id,owner)
			record.offset,record.faces=cf,faces
			local p=AssetService:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
			record.part=p
			p.Name,p.Size,p.Color=profiles[id].name.." shell",size,Color3.new(1,1,1)
			p.Material=Enum.Material.SmoothPlastic
			p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
		end)
		if not ok or cache~=owner then
			release(record)
			if cache==owner then warn("Emitter using solid detail: "..tostring(problem)) end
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

-- A matching outer profile without external IDs or editable geometry.
function Shell.attach(id, group, add, bind)
	local record=Shell.get(id)
	if record then
		bind(group,record.part:Clone(),record.offset)
		return
	end
	local s=profiles[id]
	local w,len=s.body,s.length
	local function pad(name,cf,x,y,z,tint)
		return add(group,name,V(x,y,z),cf,tint)
	end
	local function ring(z,r,d,tint)
		local p=pad("Band",C(0,-.315,z*len)*A(0,math.pi*.5,0),d*len,r,r,tint)
		p.Shape=Enum.PartType.Cylinder
	end
	local n=22
	for i=1,n do
		local a,b=lens(s,(i-1)*2*math.pi/n,.012,0),lens(s,i*2*math.pi/n,.012,0)
		local v=b-a
		local f=C((a+b)*.5)*A(0,0,math.atan2(v.Y,v.X))
		pad("Arch",f,(v.Magnitude+.006),.026,.122,carbon)
		pad("Rim",f*C(0,-.009,.062),v.Magnitude+.001,.004,.004,s.trim)
	end
	pad("Seat",C(0,-.148,0),.166,.111,.169,s.paint)
	pad("Display backing",C(0,-.163,.104),.14,.097,.033,soot)
	pad("Keel",C(0,-.326,.232),w,.178,1.561,soot)
	pad("Mantle",C(0,-.293,.804),w,.194,.909,s.paint)
	pad("Arch",C(0,-.218,.793),w*.65,.08,.719,carbon)
	pad("Inlay",C(0,-.179,.769),w*.38,.025,.635,s.paint)
	pad("Bridge",C(0,-.295,.16),w*.94,.127,.11,carbon)
	pad("Crown",C(0,-.268,.24),.147,.074,.291,carbon)
	for i=1,5 do pad("Land",C(0,-.232,.16+.04*i),.163,.016,.022,iron) end
	for _,side in {-1,1} do
		local x=side*w*.49
		pad("Relief",C(x,-.298,.021),.061,.174,.688,s.paint)
		pad("Rim",C(x*1.19,-.257,.04),.035,.028,.556,s.trim)
		pad("Flange",C(x*.83,-.23,.751)*A(0,0,-side*.56),.078,.088,.768,iron)
		pad("Edge",C(x*.76,-.186,.767),.039,.015,.64,s.trim)
	end
	ring(-.747,.224,.737,carbon)
	ring(-1.065,.238,.119,s.paint)
	ring(-1.009,.245,.027,s.trim)
	ring(-.74,.256,.07,s.paint)
	ring(-.506,.274,.404,iron)
end

return Shell
