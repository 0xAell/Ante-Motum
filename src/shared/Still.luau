-- A shot is kept on the original timeline. A still is the player's
-- choice of time and angle on that shot. Neither alters the recording.
local Still={}
local step=1/60

function Still.pause(run)
	run.paused=true
	run.still=run.still or {turn=0,carry=0}
end

function Still.resume(run)
	run.paused=false
	local still=run.still
	if still then
		-- Play wins over a final, undisplayed wind in the same input batch.
		-- Never apply that old seek when the player next presses Pause.
		still.frame,still.pending=nil,nil
		still.clean,still.carry,still.turn=false,0,0
		if not still.anchor then run.still=nil end
	end
end

function Still.select(run,take,mark)
	-- Reset returns to the chosen contact, which can be the second
	-- or third one in a single take. A new take clears run.still.
	local time=if run.paused and run.still and run.still.opening and not mark
		then run.still.opening else run.tape:opening(take,mark)
	run.paused=true
	run.still={turn=0,carry=0,pending=time,opening=time}
end

-- Distances are in radians and tape seconds. Preserve fractional steps
-- while holding a stick. At the ends reversing direction works immediately.
function Still.adjust(run,turn,seconds)
	local still,take=run.still,run.feature
	if not still or not run.paused or not take then return end
	if turn~=0 then still.turn+=turn end
	if seconds==0 then return end
	if seconds*still.carry<0 then still.carry=0 end
	still.carry+=seconds
	local ticks=math.floor(math.abs(still.carry)/step+1e-6)*math.sign(still.carry)
	if ticks==0 then return end
	still.carry-=ticks*step
	local at=still.pending or run.tape.time
	local target=math.clamp(at+ticks*step,take.start,take.finish)
	if target==take.start or target==take.finish then still.carry=0 end
	if math.abs(target-at)>1e-8 then
		-- Keep the camera fixed while winding either way, even if the
		-- original angle was moving. Continue from that lens on Play.
		still.anchor=still.anchor or at
		still.pending=target
	end
end

-- The short clock-out replay eases down just before contact and returns
-- to speed over the settling fragments. Map tape time to display time
-- instead of approximating the speed anew on every render frame.
function Still.ramp(take)
	local low=math.max(take.start,take.impact-.064)
	local high=math.min(take.finish,take.impact+(if take.clash then .085 else .19))
	local extra=math.min(.48,2.4-(take.finish-take.start))
	if extra<=.01 or high-low<.035 then return nil end
	return {first=low,last=high,extra=extra}
end

function Still.display(ramp,time)
	local t=math.clamp((time-ramp.first)/(ramp.last-ramp.first),0,1)
	return time+ramp.extra*t*t*(3-2*t)
end

function Still.advance(ramp,time,dt)
	if dt<=0 then return 0 end
	local at=Still.display(ramp,time)+dt
	if at<=ramp.first or time>=ramp.last then return dt end
	if at>=ramp.last+ramp.extra then return at-ramp.extra-time end
	local lo,hi=math.max(time,ramp.first),math.min(time+dt,ramp.last)
	for _=1,21 do
		local mid=(lo+hi)*.5
		if Still.display(ramp,mid)<at then lo=mid else hi=mid end
	end
	return (lo+hi)*.5-time
end

return Still
