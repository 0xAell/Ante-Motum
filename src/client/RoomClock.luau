-- One small timecard, docked to whichever register is already on screen.
-- Use the wall hand's actual phase. A subsecond move should be readable
-- even if the player stops before the next whole second.
local District = require(script.Parent:WaitForChild("District"))
local Clock = {}
Clock.__index = Clock
local at = UDim2.fromOffset
local ink = Color3.fromRGB(19,22,27)
local stock = Color3.fromRGB(246,245,239)
local mint = Color3.fromRGB(111,255,213)
local brass = Color3.fromRGB(255,192,73)

function Clock.new(parent,box,label)
	local base=box(parent,"Room clock",ink,at(0,0),at(144,19),.04)
	local digits=label(base,"Office time",21,0,75,18,15,Enum.Font.Code,stock)
	local state=label(base,"Room state",0,0,50,18,10,Enum.Font.GothamBold,stock)
	state.Position=UDim2.new(1,-57,0,0)
	state.TextXAlignment=Enum.TextXAlignment.Right
	local upper=box(base,"Upper",stock,at(6,5),at(3,9))
	local lower=box(base,"Lower",stock,at(12,5),at(3,9))
	local sweep=box(base,"Fraction",mint,at(0,17),at(0,2))
	return setmetatable({base=base,digits=digits,state=state,upper=upper,lower=lower,sweep=sweep},Clock)
end

function Clock:show(parent,corner,level,sim,dt,waiting)
	if self.base.Parent~=parent or self.corner~=corner then
		self.corner=corner
		self.base.Parent=parent
		self.base.Position=if corner then at(0,44) else UDim2.new(.5,-72,1,0)
		self.base.Size=if corner then UDim2.new(1,0,0,19) else at(144,19)
	end
	local exit=if not level.case or level.floor==5 then sim.exitTime else nil
	local t=District.seconds(sim.renderTime or sim.worldTime,exit)
	local out=t>=60
	local whole=math.floor(t)
	if self.whole~=whole then
		self.whole=whole
		self.digits.Text=if out then "18:00:00" else string.format("17:59:%02d",whole)
	end
	local flow=dt>0 and not waiting and not sim.marks and (sim.winding or 0)==0 and sim.clock>0
	local mode=if out then "OUT" elseif flow then "FLOW" else "STILL"
	if self.state.Text~=mode then
		local moving=mode=="FLOW"
		local tint=if out then brass elseif moving then mint else stock
		self.state.Text,self.state.TextColor3=mode,tint
		self.upper.BackgroundColor3,self.lower.BackgroundColor3=tint,tint
		self.upper.Size,self.lower.Size=if moving then at(3,8) else at(3,9),if moving then at(3,8) else at(3,9)
		self.upper.Rotation,self.lower.Rotation=if moving then -45 else 0,if moving then 45 else 0
		self.upper.Position=if moving then at(9,3) else at(6,5)
		self.lower.Position=if moving then at(9,8) else at(12,5)
		self.sweep.BackgroundColor3=if moving then mint else Color3.fromRGB(143,153,158)
	end
	local fraction=if out then 0 else math.floor((t-whole)*64)/64
	if self.fraction~=fraction then
		self.fraction=fraction
		self.sweep.Size=UDim2.new(fraction,0,0,2)
	end
end

return Clock
