-- The same five-floor story at the window, on the cover and on the clock.
local Card=require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Timecard"))
local Guide={}

local reasons={
	"Help Mara catch the last bus.",
	"Get Ivo to his sister at the station.",
	"Get Rina home for the candles.",
	"Give Tom his flat back.",
	"Let Emi hang up for the night.",
	"Get Nia to the cinema on time.",
	"Let Lev hear the final whistle.",
	"Give Ada her first night off.",
}

function Guide.title(run)
	local chapter,number,final=run:destination()
	local saved=run.savedShift
	local floor=(number-1)%Card.length+1
	local case=Card.file(chapter)
	local code=saved and (saved:nextCode() or saved.code)
	local edition=if code then "CODE   "..code elseif chapter>Card.size then "18:01   /   OVERTIME"
		elseif chapter==1 then "OFFICE OF HOURS" else string.format("CASE %02d   /   %02d",chapter,Card.size)
	local name=case.name:match("^%S+")
	local button=if final then "LAST TRAIN" elseif saved then "RESUME   /   "..(if chapter>Card.size then "OVERTIME" else name)
		elseif chapter>Card.size then "OVERTIME" elseif chapter==1 then "CLOCK IN   /   NIGHT SHIFT"
		else "NEXT CASE   /   "..name
	local prompt
	if not run.frontDesk then
		prompt=if run.carbon then "Stamp a shot. Look somewhere else.\nFire once to send both."
			else "Practice one department.\nStand still to stop time."
	elseif final then
		prompt="18:01. The windows are empty.\nTake the last train."
	elseif saved and saved.options then
		prompt="Continue to "..saved.next.title..".\nPerk   /   "..saved:plateName()
	elseif chapter>Card.size then
		prompt=if saved then string.format("Overtime   /   Floor %d of 5\n%d points this shift",floor,saved.score)
			else "All eight cards filed. New route daily.\nReplay a case in Gear  /  Timecards."
	elseif saved then
		local clue=if saved.concourse then saved.concourse.title else case.notes[floor] or "CLOCK OUT"
		prompt=string.format("%s   /   FLOOR %d OF 5\n%s",case.name,floor,clue)
	else
		prompt=reasons[chapter].."\nFive floors. Stand still to stop time."
	end
	return edition,button,prompt
end

local function key(device,keyboard,gamepad,touch)
	return if device=="touch" then touch elseif device=="gamepad" then gamepad else keyboard
end

-- Give one way to complete the actual assignment, including when the
-- entrance rule and the stamp require two different things.
function Guide.assignment(run,device)
	local s,level=run.sim,run.level
	local job=level.job.stat
	local action
	if job=="criticals" then
		action="Hit the center of two red figures."
	elseif job=="streak" then
		action="Land four hits without a miss."
	elseif job=="noonFinishes" then
		action=if s.weapon=="noon" then "Finish two figures with Noon."
			else key(device,"V for Noon","D-pad right for Noon","Tap Noon")..". Finish two."
	elseif job=="clashes" then
		action="Stop time. Hit a red shot in flight."
	elseif job=="banks" then
		action=if s.weapon=="bank" then "Finish one with a rebound."
			else key(device,"Q for Bank","LT for Bank","Tap Bank")..". Rebound off a wall."
	elseif job=="bestFan" then
		action=if s.weapon=="prism" then "Break two with the same fan."
			else key(device,"E for Prism","X for Prism","Tap Prism")..". Break two in one fan."
	elseif job=="chord" then
		action="Wave 2. Break two layers of armor."
	elseif job=="duets" then
		action="Center finish. "..key(device,"Wheel","D-pad left","Tap spare")..". Repeat."
	end
	local first=level.case.name:match("^%S+")
	local heading=if level.overtime then "OVERTIME" elseif level.floor==Card.length then "CLOCK OUT "..first
		else first.."   /   "..level.floor.." OF 5"
	return heading.."   ·   OPTIONAL STAMP\n"..action
end

function Guide.next(shift)
	local nextCase=shift:chapterNumber()+1
	if nextCase==Card.size+1 then return "LAST TRAIN" end
	if nextCase>Card.size then return "CONTINUE OVERTIME" end
	return "NEXT CASE   /   "..assert(Card.file(nextCase).name:match("^%S+"))
end

function Guide.transition(shift)
	local number=shift.number+1
	local floor=(number-1)%Card.length+1
	local name=if number>Card.length*Card.size then "OVERTIME"
		else Card.file(math.ceil(number/Card.length)).name:match("^%S+")
	local destination=if floor==4 and name~="OVERTIME" then "DISPATCH" else string.upper(shift.next.title)
	return string.format("%s    /    %d OF 5    /    %s",name,floor,destination)
end

return Guide
