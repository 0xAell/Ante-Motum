local Lens = {}
local STEP, EPS = 1/120, 1e-7

-- Travel is in hand ticks. Power describes the change in projected
-- size at screen center, independent of aspect ratio and initial FOV.
local optics = {
	[0]={up=24,down=18,power=1.52}, -- Origin
	{up=14,down=12,power=1.43}, -- Spindle
	{up=26,down=22,power=2.59}, -- Meridian
	{up=18,down=14,power=1.56}, -- Vesper
	{up=22,down=18,power=1.78}, -- Eclipse
	{up=18,down=14,power=1.70}, -- Noon
	{up=20,down=16,power=1.88}, -- Cadence
}

local function ease(u: number): number
	return u*u*(3-2*u)
end

-- One optical scale for the camera, input and recorded views. A swap
-- blends both prescriptions as the old hand drops and the new one rises.
function Lens.magnification(sim): number
	local u=sim.zoom or 0
	if u==0 then return 1 end
	local primary=optics[if sim.item then sim.item.frame else 0].power
	local noon=sim.weapon=="noon"
	local current=if noon then optics[5].power else primary
	local draw=sim.handDraw or sim.draw or 0
	if draw>0 then
		local previous=if sim.exchange then optics[sim.exchange.frame].power elseif noon then primary else optics[5].power
		current+=(previous-current)*ease(draw)
		-- Let the field open as the two grips pass below the camera.
		if sim.exchange then current-=.52*(current-1)*math.sin(math.pi*draw)^2 end
	end
	return 1+(current-1)*ease(u)
end

type SightInput = {
	weapon:string, aiming:boolean, item:{frame:number}?, zoom:number, winding:number,
	ammo:number, refill:number, refillLength:number, marks:{unknown}?, chord:number,
}
function Lens.sample(self: SightInput, dt: number, past: number): number
	local zoom=self.zoom
	local noon=self.weapon=="noon"
	local lens=optics[if noon then 5 elseif self.item then self.item.frame else 0]
	local rise,fall=lens.up*STEP,lens.down*STEP
	local lift=self.aiming and self.winding<=.125
	-- The camera opens with the empty frame and meets it on its way
	-- back. A refund can interrupt the turn without snapping the zoom.
	if not noon and self.ammo==0 and self.refill>0 and not self.marks
		and not (self.chord==3 and self.weapon=="pulse") then
		local length=self.refillLength
		fall=math.min(fall,length*.27)
		rise=length*.34
		local lowering=math.clamp(self.refill-past-rise,0,dt)
		zoom=math.max(0,zoom-lowering/fall)
		dt-=lowering
	end
	local v=zoom+(if lift then dt/rise else -dt/fall)
	return if v<EPS then 0 elseif v>1-EPS then 1 else v
end

function Lens.fanAngle(frame: number, zoom: number): number
	return if frame==2 or frame==3 then .145-.093*zoom else .145
end

function Lens.splay(x: number, z: number, angle: number): (number,number)
	local c,s=math.cos(angle),math.sin(angle)
	return x*c-z*s,z*c+x*s
end

-- Reuse the two direction tables owned by the projected sight.
function Lens.fanRay(self, dir, side: number, ray)
	local angle=side*Lens.fanAngle(if self.item then self.item.frame else 0,self.zoom)
	ray.x,ray.z=Lens.splay(dir.x,dir.z,angle)
	ray.y=dir.y
end

return Lens
