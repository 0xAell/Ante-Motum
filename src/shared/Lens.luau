--!strict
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

function Lens.focus(sim): number
	return sim.handFocus or ease(sim.zoom or 0)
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
	return 1+(current-1)*Lens.focus(sim)
end

type Curve = {a:number,b:number,c:number,d:number,time:number,span:number}
type SightInput = {
	focusRate:number?,focusCurve:Curve?,handFocus:number?,
	gateShot:{time:number,duration:number}?, worldTime:number?,
	weapon:string, aiming:boolean, item:{frame:number}?, zoom:number, winding:number,
	ammo:number, refill:number, refillLength:number, marks:{unknown}?, chord:number,
}
-- A partial lift used to reverse the speed of both wrists in one
-- frame. Preserve the incoming tangent over a short cubic turn. End
-- on the usual trajectory at its usual speed, even on repeated taps.
-- The shot clock and the pattern spread still use the exact lift.
local function slope(u:number,rate:number): number
	return 6*u*(1-u)*rate
end

local function sample(curve:Curve): (number,number)
	local t=curve.time/curve.span
	local s=1-t
	local a,b,c,d=curve.a,curve.b,curve.c,curve.d
	return s*s*s*a+3*s*t*(s*b+t*c)+t*t*t*d,
		3*(s*s*(b-a)+2*s*t*(c-b)+t*t*(d-c))/curve.span
end

local function travel(self:SightInput,u:number,rate:number,dt:number): number
	if dt<=0 then return u end
	local v=u+dt*rate
	if v<EPS or v>1-EPS then
		self.focusRate,self.focusCurve,self.handFocus=nil,nil,nil
		return if v<EPS then 0 else 1
	end
	local curve=self.focusCurve
	local prev=self.focusRate
	if prev and prev~=rate then
		local x,speed=ease(u),slope(u,prev)
		if curve then x,speed=sample(curve) end
		local span=math.min(.075,(if rate>0 then 1-u else -u)/rate)
		local goal=math.clamp(u+span*rate,0,1)
		local y=ease(goal)
		curve={a=x,b=math.clamp(x+speed*span/3,0,1),
			c=math.clamp(y-slope(goal,rate)*span/3,0,1),d=y,time=0,span=span}
		self.focusCurve=curve
	end
	self.focusRate=rate
	if curve then
		curve.time+=dt
		if curve.time+EPS>=curve.span then
			self.focusCurve,self.handFocus=nil,nil
		else
			self.handFocus=sample(curve)
		end
	end
	return v
end

function Lens.sample(self: SightInput, dt: number, past: number): number
	local zoom=self.zoom
	local noon=self.weapon=="noon"
	local lens=optics[if noon then 5 elseif self.item then self.item.frame else 0]
	local rise,fall=lens.up*STEP,lens.down*STEP
	local lift=self.aiming and self.winding<=.125
	-- Keep the chosen diamond in the sight through contact. As the
	-- mark travels back, open the view at this grip's normal speed.
	local gate=self.gateShot
	if gate and self.worldTime and self.worldTime>=gate.time+gate.duration then lift=false end
	-- The camera opens with the empty frame and meets it on its way
	-- back. A refund can interrupt the turn without snapping the zoom.
	if not noon and self.ammo==0 and self.refill>0 and not self.marks
		and not (self.chord==3 and self.weapon=="pulse") then
		local length=self.refillLength
		fall=math.min(fall,length*.27)
		rise=length*.34
		local lowering=math.clamp(self.refill-past-rise,0,dt)
		zoom=travel(self,zoom,-1/fall,lowering)
		dt-=lowering
	end
	return travel(self,zoom,if lift then 1/rise else -1/fall,dt)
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
