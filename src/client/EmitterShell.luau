-- The origin of each shell is the middle of its glass. All six primaries share the
-- same animated attachments. A low-cost solid version works without mesh APIs.
local AssetService = game:GetService("AssetService")
local Origin = require(script.Parent:WaitForChild("Origin"))
local Noon = require(script.Parent:WaitForChild("Noon"))
local Cadence = require(script.Parent:WaitForChild("Cadence"))
local Shell = {}
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local soot, carbon, iron = rgb(15,20,28), rgb(33,43,55), rgb(67,78,87)
local nickel, brass, pearl = rgb(144,159,166),rgb(217,157,68),rgb(229,226,201)
local profiles = {
	[5]=Noon.style, [6]=Cadence.style,
	-- Shape, tint and framing are authored together. The apparent size of
	-- the window depends on both its dimensions and distance to the eye.
	[0]={name="Origin", paint=rgb(31,34,46), trim=rgb(162,33,39), glow=rgb(255,199,101),
		glass=rgb(75,19,86), width=.149, height=.14, curve=.48, flare=.015, body=.304, length=1.08,
		eye=1.39, carry=V(.767,.095,-1.738), cant=.041, seat=C(0,-.083,-.154)*A(.083,0,0)},
	{name="Spindle", paint=rgb(24,92,86), trim=rgb(171,223,199), glow=rgb(84,249,190),
		glass=rgb(45,107,134), width=.158, height=.124, curve=.32, flare=0, body=.218, length=.80,
		eye=1.28, carry=V(.65,.009,-1.52), cant=.112, seat=C(0,-.039,-.064)*A(.136,0,0)},
	{name="Meridian", paint=rgb(82,63,50), trim=rgb(234,186,109), glow=rgb(255,199,89),
		glass=rgb(17,108,85), width=.195, height=.195, curve=.51, flare=0, body=.257, length=1.26,
		eye=1.284, carry=V(.718,.019,-1.79), cant=.032, counter=C(0,-.063,0), seat=C(0,-.142,-.121)*A(.057,0,0)},
	{name="Vesper", paint=rgb(81,51,135), trim=rgb(199,185,246), glow=rgb(207,154,255),
		glass=rgb(66,70,150), width=.174, height=.114, curve=.57, flare=-.23, body=.307, length=.89,
		eye=1.39, carry=V(.692,.04,-1.63), cant=.082, seat=C(0,-.074,-.197)*A(.074,0,0)},
	{name="Eclipse", paint=rgb(94,38,35), trim=rgb(245,88,44), glow=rgb(255,110,49),
		glass=rgb(86,72,42), width=.155, height=.189, curve=.40, flare=-.12, body=.307, length=1.13,
		eye=1.365, carry=V(.725,.04,-1.78), cant=.033, counter=C(0,-.034,0), seat=C(0,-.116,-.18)*A(.065,0,0)},
}

function Shell.style(id)
	return profiles[id]
end

-- The side of Origin carries a four-cell Triptych indicator. Its local
-- X runs rearward along the case, +Z is the exposed enamel face.
function Shell.gauge()
	return C(-.189,-.248,.81) * A(0,-math.pi/2,0)
end

-- Each of the four sockets is shared by the baked shell and its live
-- light. Use the local face of the chosen fin, even on the solid model.
function Shell.indicator(id, j, solid)
	local x = -profiles[id].body * .5
	local flat = A(0, -math.pi/2, 0)
	if id == 0 then
		return Shell.gauge()*C(-.076+.066*j,0,.015)*A(0,0,-.33), V(.031,.058,.006)
	elseif id == 2 then
		local f = C(-.193,-.272,.815+j*.074) * flat
		return f * A(0,0,math.pi/4), V(.032,.032,.005)
	elseif id == 6 then
		local face=C(-.181,-.275,.501+.054*j)*flat
		return face*A(0,0,-.29),V(.023,.061,.008)
	elseif id == 3 then
		local face = C(if solid then -.17 else -.149, -.237,.775+j*.059) * flat
		return face*A(0,0,.42), V(.018,.082-.011*j,.006)
	end
	local fin
	if solid then
		fin = C(x*.98*1.15,-.273,.439+(j-1)*.114)*A(if id==1 then -.38 else .37,0,-.25)
	elseif id == 1 then
		fin = C(x*1.014,-.273,.435+j*.074)*A(-.44,0,.15)
	else
		fin = C(x*1.059,-.285,.402+(j-1)*.142)*A(.37,0,-.415)
	end
	if id == 1 then return fin*C(if solid then -.035 else -.046,.006,0)*flat,V(.018,.099,.006) end
	return fin*C(if solid then -.06 else -.066,.024,-.006)*flat*A(0,0,math.pi/4),V(.044,.044,.006)
end

local function curve(n, power)
	local u = math.abs(n)
	return if u < .00001 then 0 else math.sign(n)*u^power
end

-- Rounded, flared outlines with a slightly flatter seat under the glass.
local function lens(s, a, inset, z)
	-- Meridian has a round light path inside a rounded square casing.
	local shape = if s==profiles[2] and inset>=.018 then 1 else s.curve
	local u = curve(math.cos(a),shape)
	local v = curve(math.sin(a),shape)
	-- Tall clear panes run into a thin polished lip at the top. The
	-- tapered side pillars retain their full depth down to the saddle.
	local factor=if s==profiles[4] then .83 elseif s==profiles[1] then .61 else 0
	local lip=1-factor*math.clamp((math.sin(a)-.33)*2.8,0,1)
	inset*=lip
	z=.022+(z-.022)*lip
	local y = v * (s.height-inset)
	return V(u * (s.width-inset) * (1 - s.flare*v), y * (if v<0 and s~=profiles[2] then .88 else 1), z)
end

local cache
local function undersides(id)
	local grip = C(0,-.371,.227)*A(if id==2 then 1.10 else 1.23,0,0)
	local slant = if id==1 then 1.79 elseif id==4 then 1.38 else 1.99
	local depth = if id==1 then .452 elseif id==4 then .28 else .372
	return grip,C(0,-.353,-.218)*A(slant,0,0),depth
end

local function bezel(id,s,vertex,join,slab,rivet)
	-- Continuous hollow bezel with a dark inner wall and a bright inner lip.
	local function outline(cut,z)
		local r={}
		for i=1,36 do r[i]=vertex(lens(s,i*math.pi/18,cut,z)) end
		return r
	end
	local deep=id==2
	local front=if deep then -.346 else -.091
	local first=outline(.006,front)
	local row=first
	local function band(cut,z,tint,polish)
		local nextRing=outline(cut,z)
		join(row,nextRing,tint,polish)
		row=nextRing
	end
	if deep then
		band(0,-.334,brass,true)
		band(0,-.31,carbon)
		band(.004,-.306,s.trim,true)
		band(.004,-.154,soot)
		band(.009,-.14,nickel,true)
		band(.009,-.113,s.paint)
	end
	local bevel=if id==0 then brass elseif id==1 then iron else s.trim
	band(0,-.082,nickel,true)
	band(0,-.067,s.paint)
	band(.002,-.063,soot)
	band(.002,.037,carbon)
	band(0,.043,iron,true)
	band(0,.052,s.paint)
	band(.007,.063,bevel,true)
	band(.018,.063,carbon,true)
	band(.022,.059,soot)
	band(.022,.051,s.trim,true)
	band(.025,.049,brass,true)
	if deep then
		band(.025,-.147,rgb(15,47,55))
		band(.023,-.15,brass)
	end
	band(.025,front+.011,if deep then rgb(15,32,38) else soot)
	band(.021,front,iron)
	join(row,first,carbon)

	-- Each design has its own outer silhouette even if the chamber is
	-- dark. Keep every strut outside the clear part of the glass.
	for side=-1,1,2 do
		local sideFace=C(side*s.width,0,0)
		if id==0 then
			local tab=sideFace*C(.006*side,-.07,.002)*A(0,0,-.074*side)
			slab(tab,.023,.081,.091,carbon,.008)
			slab(tab*C(0,0,.044),.016,.063,.006,iron,.003,.001)
			slab(tab*C(0,-.019,.048),.009,.018,.004,s.trim,.002,0)
		elseif id==1 then
			local ear=sideFace*C(.011*side,-.045,.003)*A(0,0,-side*.138)
			slab(ear,.044,.162,.13,soot,.014,.008)
			slab(ear*C(.003*side,0,.067),.026,.149,.015,s.paint,.009,.002)
			for j=1,3 do
				slab(ear*C(0,-.055+.016*j,.077)*A(0,0,.28*side),.019,.007,.005,s.trim,.002,0)
			end
		elseif id==2 then
			local crown=sideFace*C(0,0,-.043)*A(0,side*math.pi*.5,0)
			slab(crown,.09,.09,.05,carbon,0,.005,14)
			slab(crown*C(0,0,.026),.067,.067,.01,brass,0,.002,12)
		elseif id==3 then
			local swept=sideFace*C(.021*side,.033,-.009)*A(0,0,-.55*side)
			slab(swept,.038,.151,.101,carbon,.009)
			slab(swept*C(0,.011,.052),.023,.128,.016,s.paint,.008)
			slab(swept*C(0,.014,.061),.006,.106,.005,s.trim,.001,0)
		else
			local upright=sideFace*C(.023*side,-.018,0)*A(0,0,-.11*side)
			slab(upright,.046,.327,.122,carbon,.011,.006)
			slab(upright*C(0,-.002,.057),.031,.314,.017,soot,.011,.003)
			slab(upright*C(0,.077,.067),.006,.154,.005,s.trim,.003,0)
			for j=1,3 do
				slab(upright*C(0,-.124+.018*j,.069)*A(0,0,side*.59),.029,.007,.006,s.trim,.002,0)
			end
		end
	end
end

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
	local mount = C()
	local low, high = V(4,4,4),V(-4,-4,-4)
	local function vertex(v)
		v=mount*v
		low, high = low:Min(v), high:Max(v)
		table.insert(verts,v)
		step(#verts)
		return #verts
	end
	local function tri(a,b,c,tint)
		table.insert(faces,{a,b,c,tint})
	end
	-- Connect ordered contours. Endpoints are shared even at color seams.
	local function join(a,b,tint,polish)
		for i=1,#a do
			local j=i%#a+1
			local color=tint
			if polish then
				local angle=(i+.5)*math.pi/18
				local highlight=math.max(0,math.cos(angle-2.31))^8+.72*math.max(0,math.cos(angle+.55))^13
				color=tint:Lerp(soot,.32):Lerp(pearl,.39*highlight)
			end
			tri(a[i],a[j],b[j],color)
			tri(b[j],b[i],a[i],color)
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

	-- Flat, faceted ribbons along the upper edges catch grazing light
	-- even in rooms that have very little directional contrast.
	local function rail(cf,sections)
		local prev
		for i,p in sections do
			local z,x,y,tint,offset=p[1],p[2]*.5,p[3]*.5,p[4],p[5] or 0
			local q=math.min(x,y)*.42
			local row={}
			for _,xy in {{x,y-q},{x-q,y},{-x+q,y},{-x,y-q},{-x,-y+q},{-x+q,-y},{x-q,-y},{x,-y+q}} do
				table.insert(row,vertex(cf*V(xy[1],offset+xy[2],z)))
			end
			if i==1 then
				cap(row,true,tint)
			else
				for j=1,8 do
					local k=j%8+1
					local shade=if j==1 or j==3 then tint:Lerp(nickel,.28)
						elseif j==2 then tint elseif j>=5 and j<=7 then tint:Lerp(soot,.5)
						else tint:Lerp(soot,.25)
					tri(prev[j],prev[k],row[k],shade)
					tri(row[k],row[j],prev[j],shade)
				end
			end
			prev=row
		end
		cap(prev,false,sections[#sections][4])
	end
	local function finish()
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
	if id==5 then
		Noon.sculpt(slab,rail,rivet)
		return finish()
	end
	if id==6 then Cadence.bezel(slab,rivet)
	else bezel(id,s,vertex,join,slab,rivet) end

	-- Define the hood and the display in the sight plane. The case
	-- pitches down behind it. The same transform is used by both rigs.
	mount = s.counter or CFrame.identity
	slab(C(0,-.195,-.008),.171,.165,.187,soot,.023,.009)
	slab(C(0,-.132,-.007),.207,.046,.149,carbon,.013)
	slab(C(0,-.164,.093),.138,.103,.04,iron,.012,.006)
	slab(C(0,-.163,.112),.116,.076,.016,soot,.013,.003)
	local collar=if id==0 then s.trim else s.paint
	slab(C(0,-.226,.042),.25,.068,.177,collar,.013,.007)
	slab(C(0,-.231,.125),.181,.048,.023,collar:Lerp(soot,.42),.009)
	slab(C(0,-.236,.138),.128,.017,.008,soot,.003)
	for _,side in {-1,1} do
		rivet(C(.085*side,-.145,.089),.013)
		rivet(C(.105*side,-.222,.132),.011)
	end
	mount=s.seat

	local w,len = s.body,s.length
	slab(C(0,-.33,.043),w,.172,1.16,soot,.047,.014)
	rail(C(0,-.321,.01),{
		{.22,w*.86,.147,soot},{.32,w*.95,.193,carbon},{.73,w*.92,.226,s.paint},
		{1.12,w*.91,.195,carbon},{1.24,w,.21,soot}
	})
	-- The stepped foot is visible under the counter in focus. Leave a
	-- channel down the spine for the moving, illuminated charge plate.
	slab(C(0,-.277,.18),w*.94,.115,.154,carbon,.021)
	slab(C(0,-.248,.191),.253,.073,.123,if id==0 then s.trim else s.paint,.016)
	slab(C(0,-.258,.256),.231,.022,.012,if id==0 then rgb(104,34,43) else soot,.004,.002)
	slab(C(0,-.21,.196),.156,.008,.084,iron,.002,0)
	for j=1,4 do
		slab(C(0,-.223,.237+j*.029),.169,.023,.018,carbon,.004,.001)
	end
	local bright=if id==0 then rgb(241,88,75) else s.trim
	for _,side in {-1,1} do
		local x=side*w*.5
		local dock=C(x*.67,-.20,.034)*A(0,side*.24,0)
		slab(dock,.042,.061,.113,iron,.014)
		for j=1,3 do
			slab(dock*C(0,.026,-.046+.026*j),.033,.016,.012,soot,.001,0)
		end
		-- Deep setbacks and separate surface panels give each silhouette
		-- a different outline in profile, on the shoulder and during a turn.
		if id==0 then
			rail(C(x*.68,-.252,0),{
				{.262,.077,.083,soot},{.351,.122,.136,s.paint},{.385,.124,.143,iron},
				{.41,.12,.14,soot},{.504,.138,.159,s.paint},{.591,.143,.157,s.paint},{.673,.137,.149,carbon,-.014},
				{1.17,.149,.151,s.paint,-.021},{1.2,.144,.145,carbon,-.021},
			})
			local cheek=C(x*1.139,-.248,.806)
			slab(cheek,.022,.124,.64,iron,.01,.005)
			slab(cheek*C(side*.006,0,0),.019,.115,.632,carbon,.008,.004)
			if side == -1 then
				local face = Shell.gauge()
				slab(face*C(.002,0,.002),.591,.098,.008,soot,.014,.002)
				-- A set of chamfered sockets behind the four live inlays.
				for j=1,4 do
					local slot=face*C(-.076+.066*j,0,.007)*A(0,0,-.33)
					slab(slot,.053,.081,.009,iron,.011,.002)
					slab(slot*C(0,0,.005),.041,.068,.005,soot,.007,.001)
				end
				local crest=face*C(-.161,0,.008)
				slab(crest,.17,.092,.013,s.paint,.023,.002)
				slab(crest*C(0,0,.006),.154,.081,.01,carbon,.021,.002)
				slab(crest*C(0,0,.013)*A(0,0,.785),.053,.053,.006,brass,.006,.001)
				slab(crest*C(0,0,.017)*A(0,0,.785),.04,.04,.004,soot,.004,0)
				for _,sign in {-1,1} do
					slab(crest*C(.05*sign,0,.014),.044,.005,.003,brass,.001,0)
					rivet(face*C(.268*sign,0,.006),.029)
					slab(face*C(-.016,.052*sign,.002),.491,.004,.004,if sign==1 then s.trim else iron,.001,0)
				end
				for i=1,3 do
					slab(face*C(-.061+(i-2)*.012,0,.008)*A(0,0,-.33),.005,.06,.005,nickel,.001,0)
				end
			end
			slab(C(x*.72,-.165,.811),.035,.013,.654,soot,.004,.002)
			slab(C(x*.72,-.158,.808),.008,.003,.643,nickel,.001,0)
			slab(C(x*.864,-.364,.641),.055,.055,.653,soot,.014)
			slab(C(x*.95,-.359,.54),.041,.04,.431,rgb(92,74,58),.009)
			for j=1,3 do
				slab(C(x*1.102,-.36,.52+.062*j)*A(.26,0,0),.008,.046,.013,carbon,.002,0)
			end
			slab(C(side*.09,-.244,.254),.025,.045,.007,bright,.006,0)
			slab(C(side*.097,-.236,.263),.009,.028,.004,s.trim,.002,0)
		elseif id==1 then
			rail(C(x*.78,-.271,0),{
				{.264,.056,.096,carbon},{.43,.113,.181,iron},{.54,.119,.201,soot},
				{.68,.085,.142,s.paint},{.97,.122,.196,s.paint},{1.02,.109,.18,s.trim},
			})
			for i=1,6 do
				local fin=C(x*1.014,-.273,.435+(i-1)*.074)*A(-.44,0,-side*.15)
				slab(fin,.071,.212,.043,if i==1 then s.trim else s.paint,.02,.006)
				slab(fin*C(side*.004,.085,0),.061,.043,.047,if i==1 then iron else carbon,.011,.003)
			end
			-- A dark grille runs under the moving louvers.
			local vent=C(x*1.11,-.255,.921)
			slab(vent,.06,.152,.274,carbon,.023,.006)
			slab(vent*C(side*.023,0,0),.024,.132,.241,soot,.01,.004)
			for j=-2,2 do
				slab(vent*C(side*.031,.003,.041*j)*A(-.28,0,0),.013,.096,.009,s.glow,.004,0)
			end
			slab(vent*C(0,.063,.049),.057,.024,.301,s.trim,.009,.003)
			for j=1,5 do
				local slat=C(side*.066,-.187,.376+.069*j)*A(.22,0,-side*.24)
				slab(slat,.04,.051,.048,iron,.008,.004)
				slab(slat*C(0,.026,.004),.032,.004,.025,carbon,.002,0)
			end
			slab(C(x*.97,-.266,.061),.054,.085,.367,s.trim,.015)
			slab(C(x,-.275,.053),.051,.068,.372,s.paint,.01)
		elseif id==2 then
			rail(C(x*.69,-.273,0),{
				{.26,.072,.134,soot},{.34,.113,.178,brass},{.39,.117,.177,carbon},
				{.695,.088,.135,iron},{.736,.121,.17,brass},{.769,.124,.185,s.trim},
				{1.188,.123,.174,pearl},{1.21,.094,.157,brass},
			})
			for i=1,4 do
				local f=C(x*.905,-.278,.361+i*.082)*A(0,0,-side*.19)
				slab(f,.055,.191,.024,if i%2==0 then s.trim else s.paint,.018,.004)
				slab(f*C(0,.102,0),.018,.024,.019,soot,.008,0)
			end
			slab(C(x*1.093,-.244,.616),.015,.023,.602,s.trim,.006,.001)
			slab(C(x*.81,-.209,.071),.045,.078,.183,pearl,.017)
			local line = C(x*.663,-.181,.985)
			slab(line,.045,.018,.397,brass,.007,.002)
			slab(line*C(0,.009,0),.03,.004,.371,soot,.002,0)
			for j=-2,2 do
				slab(line*C(0,.013,.067*j)*A(0,.785,0),.018,.003,.018,s.trim,.002,0)
			end
		elseif id==3 then
			local wing=C(x*.792,-.259,0)*A(.078,side*.121,-side*.47)
			rail(wing,{
				{.217,.06,.065,soot},{.299,.12,.111,s.trim},{.386,.133,.158,s.paint},
				{.702,.119,.217,s.paint,.013},{.857,.076,.162,carbon,.012},{.968,.032,.046,s.trim,-.004},
			})
			-- Inlaid feathers follow the flare of the violet vanes.
			local edge=wing*C(0,.096,.555)*A(-.132,0,0)
			slab(edge,.074,.032,.378,carbon,.013,.006)
			slab(edge*C(0,.014,.011),.044,.013,.348,s.trim,.005,.003)
			slab(edge*C(0,.022,.026),.016,.005,.261,s.paint,.002,0)
			for j=1,5 do
				local quill=wing*C(side*.061,.012,.366+.062*j)*A(-.47,0,0)
				slab(quill,.014,.147,.048,carbon,.006,.003)
				slab(quill*C(side*.009,.014,.004),.008,.105,.018,if j%2==1 then s.trim else s.paint,.003,.001)
			end
			slab(C(x*.66,-.176,.576)*A(-.061,0,-side*.12),.032,.021,.433,iron,.006,.003)
			slab(C(x*.66,-.164,.57)*A(-.061,0,-side*.12),.014,.009,.398,s.trim,.004,0)
			slab(wing*C(0,-.084,.62),.064,.044,.479,carbon,.018)
			rail(C(x*.56,-.248,0),{
				{.21,.068,.083,carbon},{.46,.111,.157,s.paint},{.692,.095,.142,s.trim},
				{1.166,.076,.119,carbon}
			})
		elseif id==6 then
			Cadence.side(side,slab,rail,rivet)
		else
			rail(C(x*.693,-.248,0),{
				{.238,.08,.083,soot},{.314,.126,.163,s.paint},{.363,.117,.145,iron},
				{.86,.109,.161,carbon},{1.121,.173,.178,soot}
			})
			local back=C(x*1.152,-.268,1.031)*A(0,side*math.pi/2,0)
			slab(back,.332,.139,.034,s.paint,.028,.007)
			slab(back*C(0,0,.017),.31,.108,.02,soot,.021,.004)
			slab(back*C(0,.061,.012),.277,.008,.014,s.trim,.002,0)
			for j=-2,2 do
				local vent=back*C(.049*j,0,.027)*A(0,0,-side*.38)
				slab(vent,.029,.084,.011,iron,.006,.002)
				slab(vent*C(0,0,.006),.014,.069,.005,s.trim,.002,0)
			end
			local fin=C(side*.097,-.176,.775)*A(-.112,0,side*.14)
			slab(fin,.088,.039,.709,s.paint,.018,.007)
			slab(fin*C(0,.018,.02),.061,.017,.629,soot,.007,.002)
			slab(fin*C(0,.027,.014),.014,.004,.576,s.trim,.002,0)
			for j=0,3 do
				local f=C(x*1.059,-.285,.402+j*.142)*A(.37,0,side*.415)
				slab(f,.11,.232,.117,if j==0 then iron else s.paint,.028,.008)
				slab(f*C(0,.03,.056),.101,.161,.021,soot,.021,.002)
				slab(f*C(0,.091,.068),.066,.014,.007,s.trim,.004,0)
			end
		end
	end
	if id > 0 then
		if id == 3 then
			local face=C(-.127,-.237,.926)*A(0,-math.pi/2,0)
			slab(face,.307,.106,.03,soot,.023,.004)
			slab(face*C(0,.047,.013),.238,.005,.008,s.trim,.003,.001)
		elseif id == 2 then
			local face = C(-.181,-.272,.996)*A(0,-math.pi/2,0)
			slab(face,.374,.105,.016,brass,.021,.002)
			slab(face*C(0,0,.006),.361,.093,.006,soot,.018,.001)
			for _,side in {-1,1} do
				rivet(face*C(side*.161,0,.012),.018)
				slab(face*C(0,side*.035,.01),.284,.003,.002,s.trim,.001,0)
			end
		end
		for j=1,4 do
			local f,size=Shell.indicator(id,j,false)
			local edge = if id==2 then brass elseif id==4 then s.trim else iron
			slab(f*C(0,0,-.009),size.X+.018,size.Y+.02,.014,edge,.007,.001)
			slab(f*C(0,0,-.004),size.X+.011,size.Y+.012,.007,soot,.005,.001)
		end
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
		for j=0,3 do
			slab(C(.111*side,-.316,(-.793-j*.042)*len)*A(-.24,0,0),.019,.069,.02,iron,.006,.001)
		end
		slab(C(.097*side,-.211,-.338),.031,.09,.261,carbon,.012)
	end
	-- The hourglass-shaped grip meets the right palm. A return band
	-- and a different pendant under each frame break up the profile.
	local grip,pendant,depth = undersides(id)
	rail(grip,{
		{0,.181,.234,carbon},{.081,.202,.21,s.paint},{.118,.176,.192,iron},
		{.171,.159,.18,soot},{.347,.151,.168,carbon,-.028},
		{.396,.166,.181,soot,-.029},{.409,.188,.213,s.trim,-.022},
		{.468,.189,.206,s.paint,-.022},{.487,.137,.168,carbon,-.018},
	})
	for _,side in {-1,1} do
		local face=grip*C(side*.078,-.013,.26)*A(0,side*math.pi*.5,side*.075)
		slab(face,.251,.113,.017,iron,.03,.005)
		slab(face*C(0,0,.007),.235,.098,.01,carbon,.026,.002)
		for j=-2,2 do
			slab(face*C(.035*j,0,.014)*A(0,0,-.35),.013,.083,.004,if j==2 then s.trim else soot,.003,0)
		end
	end
	rail(C(0,-.386,0),{
		{-.086,.144,.104,iron},{-.042,.138,.101,carbon},{.042,.123,.053,carbon,-.115},
		{.25,.104,.042,iron,-.157},{.321,.092,.063,s.paint,-.134},
	})
	rail(C(0,-.37,0),{
		{.431,.168,.057,soot},{.57,.135,.109,carbon,-.01},{.956,w*.64,.173,iron,-.036},
		{1.062,w*.83,.248,s.paint,-.073},{1.186,w*.94,.288,s.paint,-.103},
		{1.209,w*.96,.291,s.trim,-.106},{1.267,w*.94,.273,soot,-.115},
	})
	if id==0 then
		Origin.sculpt(slab,rail,rivet)
	elseif id==2 or id==3 then
		-- Brass sun wheel and three violet petals, respectively.
		local axis=C(0,-.457,-.213)*A(0,math.pi*.5,0)
		slab(axis,.329,.329,.242,carbon,0,.014,16)
		for _,side in {-1,1} do
			local face=axis*A(0,if side==1 then 0 else math.pi,0)*C(0,0,.124)
			slab(face,.298,.298,.035,s.paint,0,.01,16)
			slab(face*C(0,0,.021),.221,.221,.024,soot,0,.012,16)
			slab(face*C(0,0,.034),.097,.097,.019,s.glow,0,.006,8)
			local n=if id==2 then 9 else 3
			for k=1,n do
				local a=face*A(0,0,k*math.pi*2/n)*C(0,-.114,.027)*A(0,0,.42)
				slab(a,if id==2 then .012 else .059,if id==2 then .056 else .103,.014,s.trim,.004,0)
			end
		end
	else
		rail(pendant,{
			{0,.211,.26,carbon},{.11,.207,.249,iron},{.134,.169,.221,s.trim},
			{depth*.75,.149,.216,carbon,-.019},{depth-.059,.161,.198,s.paint,-.044},
			{depth-.041,.188,.231,s.trim,-.051},{depth,.184,.226,soot,-.054},
		})
		for _,side in {-1,1} do
			local face=pendant*C(.086*side,-.019,depth*.5)*A(0,side*math.pi*.5,0)
			slab(face,depth*.64,.151,.026,s.paint,.019,.008)
			for k=-1,1 do
				slab(face*C(0,.039*k,.014),depth*.46,.015,.008,if k==0 then s.glow else carbon,.003,0)
			end
		end
	end
	-- A clock face sits on the long brass frame. The other receivers
	-- have a clear ledge, so the index stays visible in motion.
	if id==2 then
		local dial=C(w*.39,-.163,.46)*A(-math.pi/2,0,0)
		slab(dial,.103,.103,.061,carbon,0,.004,20)
		slab(dial*C(0,0,.031),.092,.092,.011,s.trim,0,.002,20)
		slab(dial*C(0,0,.04),.069,.069,.012,soot,0,0,16)
		for j=0,11 do
			local d=dial*A(0,0,j*math.pi/6)*C(.032,0,.047)
			slab(d,.009,.004,.004,if j%3==0 then nickel else brass,.0006,0)
		end
		slab(dial*C(.01,0,.048)*A(0,0,.41),.042,.007,.005,s.trim,.002,0)
	end

	return finish()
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
			p.Material=Enum.Material.Metal
			p.Reflectance=.025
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
	if id==5 then
		Noon.solid(group,add)
		return
	end
	local s=profiles[id]
	local w,len=s.body,s.length
	local mount=C()
	local function pad(name,cf,x,y,z,tint)
		return add(group,name,V(x,y,z),mount*cf,tint)
	end
	local function ring(z,r,d,tint)
		local p=pad("Band",C(0,-.315,z*len)*A(0,math.pi*.5,0),d*len,r,r,tint)
		p.Shape=Enum.PartType.Cylinder
	end
	if id==6 then Cadence.solidSight(pad) end
	local n=if id==6 then 0 elseif id==0 then 14 else 16
	for i=1,n do
		local a,b=lens(s,(i-1)*2*math.pi/n,.012,0),lens(s,i*2*math.pi/n,.012,0)
		local v=b-a
		local f=C((a+b)*.5)*A(0,0,math.atan2(v.Y,v.X))
		local thin=(id==1 or id==4) and f.Y>s.height*.72
		local depth=if id==2 then .405 elseif thin then .016 else .122
		pad("Arch",f*C(0,0,.061-depth*.5),(v.Magnitude+.006),if thin then .007 else .026,depth,carbon)
		pad("Rim",f*C(0,if thin then -.002 else -.009,.062),v.Magnitude+.001,.004,.004,if id==0 then brass else s.trim)
	end
	mount = s.counter or CFrame.identity
	pad("Seat",C(0,-.194,0),.166,.165,.169,carbon)
	pad("Display backing",C(0,-.163,.104),.14,.097,.033,soot)
	pad("Gorget",C(0,-.226,.042),.25,.068,.177,if id==0 then s.trim else s.paint)
	pad("Notch",C(0,-.236,.132),.128,.017,.008,soot)
	mount=s.seat
	local grip,pendant,depth=undersides(id)
	pad("Stem",grip*C(0,-.015,.224),.164,.177,.442,carbon)
	pad("Heel",grip*C(0,-.022,.443),.189,.213,.078,s.trim)
	pad("Band",C(0,-.5,.095)*A(.19,0,0),.117,.05,.384,iron)
	pad("Return",C(0,-.433,.965)*A(.29,0,0),w*.83,.16,.57,s.paint)
	pad("Return",C(0,-.482,1.206),w*.94,.27,.111,soot)
	if id==2 or id==3 then
		local p=pad("Sun",C(0,-.457,-.213),.278,.321,.321,s.paint)
		p.Shape=Enum.PartType.Cylinder
		p=pad("Sun",p.CFrame,.297,.181,.181,s.trim)
		p.Shape=Enum.PartType.Cylinder
	elseif id~=0 then
		pad("Pendant",pendant*C(0,-.02,depth*.5),.188,.226,depth,s.paint)
		pad("Edge",pendant*C(0,-.02,depth-.052),.195,.241,.036,s.trim)
	end
	pad("Keel",C(0,-.326,.232),w,.178,1.561,soot)
	pad("Mantle",C(0,-.293,.804),w,.194,.909,s.paint)
	pad("Badge",C(0,-.248,.191),.235,.06,.115,if id==0 then s.trim else s.paint)
	pad("Arch",C(0,-.218,.793),w*.65,.08,.719,carbon)
	pad("Inlay",C(0,-.179,.769),w*.38,.025,.635,s.paint)
	pad("Bridge",C(0,-.295,.16),w*.94,.127,.11,carbon)
	if id~=0 then
		for i=1,3 do pad("Land",C(0,-.232,.16+.04*i),.163,.016,.022,iron) end
	end
	for _,side in {-1,1} do
		local x=side*w*.49
		pad("Relief",C(x,-.298,.021),.061,.174,.688,s.paint)
		pad("Rim",C(x*1.19,-.257,.04),.035,.028,.556,s.trim)
		pad("Flange",C(x*.83,-.23,.751)*A(0,0,-side*.56),.078,.088,.768,iron)
		pad("Edge",C(x*.76,-.186,.767),.039,.015,.64,if id==0 then iron else s.trim)
		if id==0 then
			pad("Inset",C(x*1.088,-.242,.795),.041,.105,.637,iron)
			if side == -1 then
				pad("Enamel",Shell.gauge(),.607,.11,.024,soot)
				pad("Crest",Shell.gauge()*C(-.161,0,.014)*A(0,0,.785),.053,.053,.006,brass)
			end
		elseif id==1 or id==4 then
			for i=0,3 do
				local f=C(x*1.15,-.273,.439+i*.114)*A(if id==1 then -.38 else .37,0,side*.25)
				pad("Fin",f,if id==1 then .065 else .115,.205,if id==1 then .046 else .088,s.paint)
			end
		elseif id==6 then
			Cadence.solidSide(side,pad)
		elseif id==2 then
			pad("Ivory",C(x,-.261,.964),.106,.192,.43,pearl)
			pad("Relief",C(x,-.245,.734),.121,.182,.036,s.trim)
		else
			local f=C(x*1.57,-.228,.636)*A(0,side*.18,-side*.54)
			pad("Wing",f,.111,.204,.576,s.paint)
			pad("Ridge",f*C(0,.096,0),.032,.036,.483,s.trim)
		end
	end
	-- On the fast models the lights sit directly on the four fins.
	if id==2 or id==3 or id==6 then
		for j=1,4 do
			local f,size=Shell.indicator(id,j,true)
			pad("Socket",f*C(0,0,-.009),size.X+.017,size.Y+.022,.015,soot)
		end
	end
	ring(-.747,.224,.737,carbon)
	ring(-1.065,.238,.119,s.paint)
	ring(-1.009,.245,.027,s.trim)
	ring(-.74,.256,.07,s.paint)
	ring(-.506,.274,.404,iron)
end

return Shell
