-- Reproduce a turn into cover. The room keeps its depth and the same
-- first-person model changes parent without cloning or losing its trim.
local roblox=require("@lune/roblox")
local C,V=roblox.CFrame,roblox.Vector3
return function(workspace,scripts,loadModule)
	local function folder()
		local result=roblox.Instance.new("Folder")
		result.Parent=workspace
		return result
	end
	local gui,scene=folder(),folder()
	local wall={x=0,z=-3.65,w=8,h=5,d=1}
	local level={bounds={minX=-10,minZ=-10,maxX=10,maxZ=10},walls={wall}}
	local controller=loadModule(scripts.Foreground).new(level,gui,scene)
	local art=loadModule(scripts.Art)
	local style=loadModule(scripts.EmitterShell).style
	local fins=loadModule(scripts.Cantor).new(scene)
	local lamp=loadModule(scripts.Discharge).new(scene)
	local camera=roblox.Instance.new("Camera")
	local function bind(rig,z,focus,show)
		local cf=C.new(0,3.35,z)
		camera.CFrame,camera.FieldOfView=cf,76-22*focus
		local world=controller:bind(camera,cf,focus,{},show,rig,lamp)
		local kind=if rig.frame==5 then "noon" else "pulse"
		local mount=rig:pose(cf,kind,0,0,0,0,false,1,0,3,false,focus,0,0,false,0,lamp)
		fins:attune(if kind=="pulse" then mount else nil,style(rig.frame),3,focus,0,0,world)
		if world then
			assert(rig.model.Parent==world and world:FindFirstChild("Spent light"))
			assert(controller.canvas.Enabled and controller.lens.CFrame==camera.CFrame and controller.lens.FieldOfView==camera.FieldOfView)
			assert(not scene:FindFirstChild("First person"))
			assert((world:FindFirstChild("Chorus 3")~=nil)==(kind=="pulse"))
		else
			assert(not controller.canvas or not controller.canvas.Enabled)
			assert(rig.model.Parent==scene and scene:FindFirstChild("Spent light"))
		end
		return world
	end
	local first=art.hands(scene,0)
	assert(not bind(first,4,0,true) and not controller.canvas)
	assert(controller:covered(C.new(0,3.35,4),1,{{x=.3,z=2}}))
	assert(not controller:covered(C.new(0,3.35,4),1,{{x=.3,z=6}}))
	local world=assert(bind(first,0,0,true))
	-- In between the two thresholds, preserve the previous decision.
	assert(bind(first,.48,0,true)==world)
	assert(not bind(first,1,0,true) and not bind(first,.48,0,true))
	-- The short pistol should only incur the extra viewport cost close up.
	assert(not controller:covered(C.new(0,3.35,0),0,{},2))
	assert(controller:covered(C.new(0,3.35,0),.5,{},0))
	for _,id in {0,2,5} do
		local rig=if id==0 then first else art.hands(scene,id)
		assert(bind(rig,-2,1,true)==world)
		local count=#world:GetDescendants()
		assert(bind(rig,-2,0,true)==world and #world:GetDescendants()==count)
		assert(not bind(rig,-2,1,false))
		assert(bind(rig,-2,1,true)==world)
		rig:destroy()
	end
	fins:destroy()
	controller:destroy()
	assert(not gui:FindFirstChild("AnteMotumHands"))
	scene:Destroy()
	gui:Destroy()
	camera:Destroy()
	print("Near cover, focus, sidearms, trim and a single reusable foreground across the rifle and both pistols verified")
end
