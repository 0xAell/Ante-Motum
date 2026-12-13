-- Construct a forearm at the actual cuff in camera space. A cross with
-- the view axis can flip the trim when a wrist passes over its elbow.
-- Transport a neutral frame by the shortest turn instead. Keep the
-- elbow below the wrist as the hand folds down and out of the shot.
local Sleeve={}
local V=Vector3.new
local rest=V(0,-.8,.6)

function Sleeve.at(cuff,elbow,handRight)
	local d=elbow-cuff
	local gap=d.Y+.14
	local up=V(d.X,.5*(gap-math.sqrt(gap*gap+.0256))-.14,d.Z).Unit
	local right=-Vector3.xAxis+(rest+up)*(up.X/(1+rest:Dot(up)))
	-- The sleeve follows a fraction of the palm roll. Only the component
	-- about the forearm axis matters, even with the wrist bent sideways.
	local back=right:Cross(up)
	right=(right-back*(.22*handRight:Dot(back))).Unit
	return CFrame.fromMatrix(cuff,right,up,right:Cross(up))
end

return Sleeve
