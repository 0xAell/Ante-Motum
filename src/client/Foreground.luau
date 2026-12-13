-- The wall behind the sight still stops a pulse. When it would also
-- cut the model in half, move the existing arms into a separate depth
-- buffer under the HUD. Leave it disabled in open space.
local Combat=require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Combat"))
local Lighting=game:GetService("Lighting")
local V=Vector3.new
local Foreground={}
Foreground.__index=Foreground

function Foreground.new(level,gui,folder)
	return setmetatable({level=level,gui=gui,folder=folder,active=false},Foreground)
end

local function create(self)
	local canvas=Instance.new("ScreenGui")
	canvas.Name="AnteMotumHands"
	canvas.ResetOnSpawn=false
	canvas.DisplayOrder=0
	canvas.IgnoreGuiInset=true
	canvas.ScreenInsets=Enum.ScreenInsets.None
	canvas.Enabled=false
	local layer=Instance.new("ViewportFrame")
	layer.Name="Near"
	layer.BackgroundTransparency=1
	layer.BorderSizePixel=0
	layer.Size=UDim2.fromScale(1,1)
	layer.Active=false
	layer.Ambient=Lighting.Ambient:Lerp(Lighting.OutdoorAmbient,.45)
	layer.LightColor=Color3.fromRGB(179,173,157)
	layer.LightDirection=V(.28,-.91,.35).Unit
	layer.Parent=canvas
	local lens=Instance.new("Camera")
	lens.Name,lens.Parent="Lens",layer
	layer.CurrentCamera=lens
	self.lens=lens
	local world=Instance.new("WorldModel")
	world.Name="Foreground"
	world.Parent=layer
	canvas.Parent=self.gui
	self.canvas,self.layer,self.world=canvas,layer,world
end

-- Test the full grip and the outer edges of the leading hand against
-- the same solid silhouettes as gameplay. A longer release distance
-- keeps a small camera bob from alternating between layers.
function Foreground:covered(pose,focus,enemies,frame)
	local start=pose.Position
	-- The rifle reaches furthest mid-lift in portrait. The pistols
	-- move forward during focus. Allow a small margin for camera sway.
	local reach=if frame==2 then 2.32+.39*focus elseif frame==5 then 2.65+.29*focus else 3.52-.11*focus
	if self.active then reach+=.29 end
	local offset=.34*(1-focus)
	local tip=start+pose.LookVector*reach+pose.RightVector*offset-pose.UpVector*.37
	if not Combat.clearView(self,start,tip)
		or not Combat.clearView(self,start,tip+pose.RightVector*.36-pose.UpVector*.38)
		or not Combat.clearView(self,start,tip-pose.RightVector*.52+pose.UpVector*.31) then
		return true
	end
	for _,enemy in enemies do
		local p=pose:PointToObjectSpace(V(enemy.x,2.35,enemy.z))
		if p.Z<0 and p.Z> -reach-.4 and math.abs(p.X-offset)<1.4 and math.abs(p.Y+.37)<2.38 then
			return true
		end
	end
	return false
end

function Foreground:bind(camera,hands,focus,enemies,shown,rig,discharge,inspecting)
	-- The long axis sweeps sideways during an inspection. A forward
	-- ray alone cannot exclude a nearby column or suspended figure.
	local use=shown and (inspecting or self:covered(hands,focus,enemies,rig.frame)) or false
	if use and not self.canvas then create(self) end
	if use then
		if self.lens.CFrame~=camera.CFrame then self.lens.CFrame=camera.CFrame end
		if self.lens.FieldOfView~=camera.FieldOfView then self.lens.FieldOfView=camera.FieldOfView end
	end
	local world=if use then self.world else nil
	local parent=world or self.folder
	if self.active~=use then
		self.active=use
		self.canvas.Enabled=use
		discharge:reparent(parent)
	end
	if rig.model.Parent~=parent then rig.model.Parent=parent end
	rig.world=world
	return world
end

function Foreground:destroy()
	if self.canvas then self.canvas:Destroy() end
end
return Foreground
