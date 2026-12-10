local stages=require(game.ServerScriptService.Game.Stages)
local serialization=game:GetService("SerializationService")
local warnings=0
for _, mode in {"Story", "Professional", "Endless"} do
    for index=1,5 do
        local s=stages.build(index,mode, index+7)
        assert(s.model.Parent==workspace, "missing parent")
        local collision=OverlapParams.new()
        collision.FilterType=Enum.RaycastFilterType.Include
        collision.FilterDescendantsInstances={s.model}
        collision.RespectCanCollide=true
        local function clear(point, name, radius)
            local center=Vector3.new(point.X,2.4,point.Z)
            local hits=workspace:GetPartBoundsInBox(CFrame.new(center), Vector3.new(radius,4.0,radius),collision)
            if #hits>0 then
                warnings+=1
                print("STAGE_OBSTRUCTION",index,mode,name,point,hits[1]:GetFullName())
            end
        end
        clear(s.spawn.Position,"spawn",2)
        for j,entry in s.enemies do clear(entry.position,"enemy"..j,2.3) end
        for j,entry in s.drops do clear(entry.position,"drop"..j,1.1) end
        for j,pos in s.waypoints do clear(pos,"waypoint"..j,2) end
        clear(s.exit.Position + Vector3.new(0,0,2), "exit", 2)
        local grid, queue, visited = {}, {}, {}
        local function key(x,z) return tostring(x)..":"..tostring(z) end
        for x=-34,34,2 do
            for z=-28,28,2 do
                local cast=RaycastParams.new()
                cast.FilterType=Enum.RaycastFilterType.Include
                cast.FilterDescendantsInstances={s.model:FindFirstChild("Terrazzo floor")}
                local hasFloor=workspace:Raycast(Vector3.new(x,2,z),Vector3.new(0,-3,0),cast)
                local free=#workspace:GetPartBoundsInBox(CFrame.new(x,2.55,z),Vector3.new(2,5,2),collision)==0
                if free and hasFloor then grid[key(x,z)]=true end
            end
        end
        local function nearest(pos)
            local result, best=nil,100
            for x=-34,34,2 do for z=-28,28,2 do
                if grid[key(x,z)] then
                    local len=(Vector2.new(pos.X,pos.Z)-Vector2.new(x,z)).Magnitude
                    if len<best then best=len;result=Vector2.new(x,z) end
                end
            end end
            assert(best<4, "No cell close to target")
            return result
        end
        local first=nearest(s.spawn.Position)
        table.insert(queue,first)
        visited[key(first.X,first.Y)]=true
        local head=1
        while head<=#queue do
            local cur=queue[head]
            head+=1
            for _,step in {Vector2.new(0,2),Vector2.new(2,0),Vector2.new(-2,0),Vector2.new(0,-2)} do
                local nxt=cur+step
                local k=key(nxt.X,nxt.Y)
                if grid[k] and not visited[k] then visited[k]=true;table.insert(queue,nxt) end
            end
        end
        local function accessible(pos,kind)
            local c=nearest(pos)
            assert(visited[key(c.X,c.Y)], "Unreachable "..kind..": "..mode.." "..index)
        end
        for _, off in {Vector3.zero, Vector3.new(-2.6,0,1.6), Vector3.new(2.6,0,1.6), Vector3.new(0,0,3.2)} do
            local start=s.spawn:PointToWorldSpace(off)
            clear(start,"squad spawn",2.2)
            accessible(start,"squad spawn")
        end
        accessible(s.exit.Position +Vector3.new(0,0,2),"exit")
        for _,e in s.enemies do accessible(e.position,"enemy") end
        for _,e in s.drops do accessible(e.position,"drop") end
        local dir=s.enemies[1].position+Vector3.new(0,3,0)-s.spawn.Position
        if index==1 and mode=="Story" then
            local radar=RaycastParams.new()
            radar.FilterType=Enum.RaycastFilterType.Include
            radar.FilterDescendantsInstances={s.model}
            assert(not workspace:Raycast(s.spawn.Position,dir,radar),"opening enemy is occluded")
            print("STAGE_OPENING",dir.Magnitude)
        end
        print("STAGE_SCENE",mode,index,#s.model:GetDescendants(),#s.enemies,#s.drops)
        s.model:Destroy()
    end
end
print("STAGE_QA_FINISHED",warnings)
