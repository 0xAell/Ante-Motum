-- Boundary fixtures for the original timing, burst and refund tests.
-- They deliberately include rhythms outside the two playable primaries.
-- This module lives outside the place and never supplies a loadout.
local function sample(id,marks)
	if id==0 then return {id=0,frame=0,mod=0,ticks=15,capacity=8,refill=.74,empty=.58} end
	local frame=if id>24 then 6 else (id-1)%4+1
	local trait=if id>24 then id-24 else math.ceil(id/4)
	local base=({10,20,14,17,0,42})[frame]
	local cells=({27,7,9,7,0,18})[frame]
	local cooldown=({.88,.56,.68,.61,0,.96})[frame]
	local refill=cooldown*(if trait==6 then .75 else 1)*(if marks>=7 then .82 else 1)
	return {id=id,frame=frame,mod=trait,ticks=base-(if trait==4 then 2 else 0),
		capacity=cells+(if trait==1 then 2 else 0)+(if marks>=3 then 1 else 0),refill=refill,empty=refill*.78}
end
return sample
