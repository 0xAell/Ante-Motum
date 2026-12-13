-- Exercise the actual pane triangulation and bounded fragment pool.
local roblox=require("@lune/roblox")
local V=roblox.Vector3
local eye=V.new(0,3.35,8)
local room={bounds={minX=-14,maxX=14,minZ=-18,maxZ=18},walls={}}
local function sample(id,side,x,y,crossing)
	return {time=0,id=id,kind="glass",x=if side then 0 else x,y=y,z=if side then x else 0,
		dx=if side then 1 else 0,dz=if side then 0 else -1,crossing=crossing}
end

return function(workspace,scripts,loadModule)
	local glass=loadModule(scripts.Glass)
	local fragments=loadModule(scripts.Fragments)
	local host=roblox.Instance.new("Folder")
	host.Parent=workspace
	local count=0
	local fx=fragments.new(room,host,{land=function() end,spill=function() count+=1 end})
	local pane={x=0,z=0,w=8,d=.08,h=5}
	local function pour(hit)
		fx.born=hit.time
		glass.breakAt(fx,pane,hit)
		assert(#host:GetChildren()==fx.count-#fx.spare and #host:GetChildren()<=fx.limit)
	end
	local function checkSheet(side,x,y)
		pour(sample(3,side,x,y))
		local area,visible,total=0,0,0
		local openings,far=0,0
		for _,f in fx.active do
			local tile=f.sheet
			if tile then
				for _,point in {tile.a,tile.b,tile.c} do
					local p=f.origin*point
					assert(math.abs(p.X)<=pane.w/2+.0001 and math.abs(p.Z)<=pane.d/2+.0001)
					assert(p.Y>=-.0001 and p.Y<=pane.h+.0001)
				end
				total+=1
				if tile.core then openings+=1 elseif tile.delay>.09 then far+=1 end
				area+=(tile.a-tile.b):Cross(tile.c-tile.b).Magnitude*.5
				visible+=f.part.Size.Y*f.part.Size.Z*.5
				if f.mate then visible+=f.mate.Size.Y*f.mate.Size.Z*.5 end
			end
		end
		-- Whole sheet, no missing faces at a corner or very narrow
		-- halves under the engine's minimum wedge size.
		local target=math.max(pane.w,pane.d)*pane.h
		assert(math.abs(area-target)<.0002 and math.abs(visible-target)<.12)
		assert(openings>=3 and far>=2 and total<=(if fx.limit==320 then 52 else 32))
		fx:reset()
	end
	local function frame(t,silent)
		fx:render(t,silent,eye)
		local poses={}
		for _,f in fx.active do
			if not f.sheet then continue end
			local tile=f.sheet
			local cf=f.part.CFrame*tile.first:Inverse()
			for _,v in {tile.a,tile.b,tile.c} do assert((cf*v).Y>-.0001,"tip below the floor") end
			local edge=cf*tile.line.localFrame
			local back=edge*V.new(0,0,-tile.line.length*.5)
			local actual=f.edge.CFrame*V.new(0,0,-f.edge.Size.Z*.5)
			if f.edge.Size.Z>.0051 then assert((actual-back).Magnitude<.0002,"lost bevel") end
			if f.mate then assert((f.mate.Position-f.part.CFrame*f.offset.Position).Magnitude<.0002) end
			table.insert(poses,{f.part.CFrame,f.edge.CFrame,f.part.Transparency,f.edge.Color})
		end
		return poses
	end
	local function same(first,second)
		assert(#first==#second and #first>10)
		for i,pose in first do
			for j,value in pose do assert(value==second[i][j],"pane changed after seek") end
		end
	end
	for _,limit in {320,184} do
		fx.limit=limit
		for _,side in {false,true} do
			pane.w,pane.d=if side then .08 else 8,if side then 8 else .08
			for _,point in {{0,2.5},{-4,0},{4,5},{-3.92,3.6},{1,1.23}} do
				checkSheet(side,point[1],point[2])
			end
		end
		pane.w,pane.d=8,.08
		local hit=sample(1,false,-.32,2.97)
		pour(hit)
		count=0
		frame(0)
		local frozen=frame(.041)
		local closed,open=0,0
		for _,f in fx.active do
			if not f.sheet then continue end
			if f.sheet.core then
				assert(f.part.Position.Z<-.03)
				open+=1
			elseif f.sheet.delay>.05 then
				assert(math.abs(f.part.Position.Z)<.0001)
				closed+=1
			end
		end
		assert(closed>10 and open>=3)
		same(frozen,frame(.041))
		assert(count==0)
		for i=6,84 do frame(i/120) end
		local fallen=frame(.72)
		assert(count==1)
		fx:reset()
		pour(hit)
		same(frozen,frame(.041,true))
		same(fallen,frame(.72,true))
		same(fallen,frame(.72))
		assert(count==1,"silent jump played a cascade")
		fx:reset()
		-- The fracture must actually close again. Compare the flight
		-- and the earlier suspended front across every floor contact.
		fx.cut=0
		pour(hit)
		fx.cut=nil
		same(fallen,frame(.72,true))
		for i=83,6,-1 do frame(i/120,true) end
		same(frozen,frame(.041,true))
		fx:render(-.001,true,eye)
		assert(count==1 and #host:GetChildren()==0 and #fx.spare==fx.count)
		fx:reset()
		for i=1,8 do pour(sample(i,false,-3+i*.72,2.9,i%2==0)) end
		frame(.3,true)
		fx:render(1.18)
		assert(#host:GetChildren()==0 and #fx.spare==fx.count)
		for _,part in fx.spare do assert(part.Material==roblox.Enum.Material.SmoothPlastic) end
	end
	fx:destroy()
	host:Destroy()
	print("Glass | two planes, five contact sites, attached edges, suspended fronts, one cascade, both budgets and silent seeks passed")
end
