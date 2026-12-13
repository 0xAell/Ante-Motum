-- Rewind red wing loss and swap the same fins across both sights.
local roblox=require("@lune/roblox")
local C=roblox.CFrame

return function(workspace,scripts,loadModule)
	local cantor=loadModule(scripts.Cantor)
	local shell=loadModule(scripts.EmitterShell)
	local holder=roblox.Instance.new("Folder")
	holder.Parent=workspace
	local art=cantor.new(holder)
	local figure={cantor=true,armor=600,windup=.3}
	local actors={{rig={joints={Chest={frame=C.new(0,3,0)}}}}}
	local sim={enemies={figure}}
	art:update(sim,actors,0,false)
	local wing=art.wings[1][1]
	local count=#holder:GetDescendants()
	local rest=wing.light.CFrame
	assert(#holder:GetChildren()==6 and count<=72)
	art:update(sim,actors,.09,true)
	assert(wing.light.CFrame~=rest and #holder:GetDescendants()<count)
	figure.armor=400
	art:update(sim,actors,.13,false)
	assert(not wing.root.Parent and #holder:GetChildren()==4)
	assert(not holder:FindFirstChild("Hanging chime"))
	local live=art.wings[2][1]
	local frozen=live.light.CFrame
	art:update(sim,actors,.13,false)
	assert(live.light.CFrame==frozen)
	figure.armor=200
	art:update(sim,actors,.8,false)
	assert(not live.root.Parent and #holder:GetChildren()==2)
	figure.armor=400
	art:update(sim,actors,.13,false)
	assert(live.light.CFrame==frozen)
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
		assert(locked==notch.CFrame and #art.models==12)
	end
	art:update(sim,actors,0,true)
	art:attune(C.identity,shell.style(0),3,0,.3,1)
	assert(#holder:GetDescendants()<=66)
	art:destroy()
	assert(#holder:GetChildren()==0)
	holder:Destroy()
	print("Cantor rewind, ring alignment, reused marks and light mode passed for both primaries")
end
