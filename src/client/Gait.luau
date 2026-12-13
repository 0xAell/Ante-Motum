-- Retargeted from Meshy's walk and run cycles. Eight samples per half
-- stride. The shoulder and hip offsets mirror across the next support foot.
-- All distances are in studs and angles in radians. No wall clock or pose
-- history is needed when the action freezes or the replay cursor jumps.
local Gait = {}

local walk = {
	dip = {-.073, -.077, -.062, -.031, -.005, -.003, -.026, -.057, -.073},
	sway = {.013, .036, .051, .047, .037, .029, .021, .009, -.013},
	twist = {-.065, -.064, -.043, -.012, .010, .031, .047, .057, .065},
	roll = {-.038, -.040, -.027, -.018, -.008, .009, .026, .031, .038},
	lean = {.006, -.011, -.005, .004, .008, .018, .024, .028, .006},
	lift = {0, .137, .298, .302, .240, .163, .098, .044, 0},
	toe = {0, -.154, -.342, -.296, -.161, -.075, -.036, -.014, 0},
}
local run = {
	dip = {-.061, -.087, -.102, -.092, -.052, -.014, 0, -.025, -.061},
	sway = {-.018, 0, .006, .010, .019, .023, .027, .025, .018},
	twist = {-.109, -.009, .099, .197, .259, .283, .265, .202, .109},
	roll = {-.003, -.009, -.033, -.049, -.040, -.021, -.003, .005, .003},
	lean = {.112, .151, .148, .107, .069, .060, .061, .075, .112},
	lift = {0, .183, .425, .558, .500, .288, .116, .048, 0},
	toe = {0, -.241, -.478, -.748, -.659, -.383, -.131, -.029, 0},
}

-- Catmull-Rom tangents wrap into the opposite step for the torso. For
-- ankle curves a zero continuation mirrors the end tangent to land flat.
local function sample(keys, phase, continuation)
	local i = math.min(7, math.floor(phase * 8))
	local t = phase * 8 - i
	local b, c = keys[i + 1], keys[i + 2]
	local a = if i > 0 then keys[i] elseif continuation == 0 then c else continuation * keys[8]
	local d = if i < 7 then keys[i + 3] elseif continuation == 0 then b else continuation * keys[2]
	return b + 0.5 * t * (c - a + t * (2*a - 5*b + 4*c - d + t * (3*(b-c) + d - a)))
end

function Gait.body(phase, running, motion)
	if motion == 0 then return 0, 0, 0, 0, 0 end
	local track = if running then run else walk
	local mirror = if phase < .5 then motion else -motion
	local t = phase * 2 % 1
	return sample(track.dip, t, 1) * motion, sample(track.sway, t, -1) * mirror,
		sample(track.twist, t, -1) * mirror, sample(track.roll, t, -1) * mirror,
		sample(track.lean, t, 1) * motion
end

function Gait.swing(phase, running, motion)
	if phase == 0 or motion == 0 then return 0, 0 end
	local track = if running then run else walk
	return sample(track.lift, phase, 0) * motion, sample(track.toe, phase, 0) * motion
end

return Gait
