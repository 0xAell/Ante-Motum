--!strict
-- Sample real display intervals independently from the simulation clock.
-- P exposes local diagnostics. No telemetry leaves this client.
local Meter = {}
Meter.__index = Meter

function Meter.new()
	return setmetatable({
		window={}::{number}, summary=nil::string?, seconds=0, cost=0, full=0, slow=0, lean=false, visible=false,
	}, Meter)
end

type State = typeof(Meter.new())

function Meter.sample(self:State, delta:number, started:number)
	if delta <= 0 then return end
	local frames=self.window
	table.insert(frames,delta)
	self.seconds += delta
	if self.visible then self.cost += os.clock()-started end
	if self.seconds < 1 then return end
	local average = self.seconds / #frames
	-- Never downshift on a single load hitch. The reduced budget affects
	-- cosmetic debris and point lights only. Wait longer before restoring.
	self.slow = if average>1/46 then self.slow+1 else 0
	self.full = if average<1/55 then self.full+1 else 0
	if self.slow>=2 then self.lean=true elseif self.full>=5 then self.lean=false end
	if self.visible then
		table.sort(frames)
		self.summary=string.format("%3d FPS    P95 %.1f ms    LUA %.1f ms    %s",
			math.floor(.5+1/average),frames[math.ceil(#frames*.95)]*1000,self.cost*1000/#frames,
			if self.lean then "LIGHT" else "FULL")
	end
	table.clear(frames)
	self.seconds,self.cost=0,0
end

function Meter.toggle(self:State)
	self.visible=not self.visible
	self.summary=nil
	table.clear(self.window)
	self.seconds,self.cost=0,0
end

return Meter
