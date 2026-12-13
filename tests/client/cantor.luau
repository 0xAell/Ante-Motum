-- Rewind a moving chime and swap the same fins across all six sights.
local roblox=require("@lune/roblox")
local C,V=roblox.CFrame,roblox.Vector3

return function(workspace,scripts,loadModule)
	local cantor=loadModule(scripts.Cantor)
	local shell=loadModule(scripts.EmitterShell)
	local holder=roblox.Instance.new("Folder")
	holder.Parent=workspace
	local art=cantor.new(holder)
	local figure={cantor=true,armor=600,windup=.3}
	local actors={{rig={joints={Chest={frame=C.new(0,3,0)}}}}}
	local sim={enemies={figure},chimes={}}
	art:update(sim,actors,0,false)
	local wing=art.wings[1][1]
	local count=#holder:GetDescendants()
	local rest=wing.light.CFrame
	assert(#holder:GetChildren()==6 and count<=72)
	art:update(sim,actors,.09,true)
	assert(wing.light.CFrame~=rest and #holder:GetDescendants()<count)
	figure.armor=400
	local note={x=-2.6,y=5.14,z=0,ox=-1,oy=4,oz=0,tier=1,yaw=.15,birth=.03}
	sim.chimes[1]=note
	art:update(sim,actors,.13,false)
	local heart=art.notes[1].root.Heart
	local flight=heart.CFrame
	assert(heart.Position.Y>4 and not wing.root.Parent)
	art:update(sim,actors,.8,false)
	assert((heart.Position-V.new(-2.6,5.14,0)).Magnitude<.0001)
	sim.chimes[1]=nil
	art:update(sim,actors,.83,false)
	assert(not art.notes[1].root.Parent)
	sim.chimes[1]=note
	art:update(sim,actors,.13,false)
	assert(heart.CFrame==flight)
	sim.chimes[1]=nil
	figure.armor=600
	art:update(sim,actors,0,false)
	assert(wing.light.CFrame==rest and #holder:GetDescendants()==count)
	for _,frame in {0,2} do
		local style=shell.style(frame)
		art.opening[3]=0
		art:attune(C.identity,style,3,1,0,0)
		local notch=art.trim[3][1].light
		local folded=notch.CFrame
		assert(not art:advance(0) and art:advance(.12))
		art:attune(C.identity,style,3,1,0,0)
		assert(folded~=notch.CFrame and art:advance(.13) and not art:advance(.13))
		art:attune(C.identity,style,3,1,0,0)
		local locked=notch.CFrame
		assert(notch.Position.X>0 and notch.Position.X<style.width and notch.Position.Y<-.05)
		art:attune(nil,nil,0,0,0,0)
		assert(not art.trim[3][1].root.Parent)
		art:attune(C.identity,style,3,1,0,0)
		assert(locked==notch.CFrame and #art.models==13)
	end
	art:update(sim,actors,0,true)
	art:attune(C.identity,shell.style(0),3,0,.3,1)
	assert(#holder:GetDescendants()<=66)
	art:destroy()
	assert(#holder:GetChildren()==0)
	holder:Destroy()
	print("Cantor rewind, ring alignment, reused marks and light mode passed for both primaries")
end
