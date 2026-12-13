-- Each primary keeps its pattern and recharge on the hand clock. A
-- draw only trades the two states. Never grant a new wave perk here.
local Holster = {}
local EPS = 1e-7
local ticks = {[0]=26, 22, 32, 25, 29, 20, 27}

local function putAway(s)
	return {
		item=s.item, ammo=s.ammo, capacity=s.capacity, refill=s.refill, refillLength=s.refillLength,
		pattern=if s.weapon=="noon" then s.stowed or "pulse" else s.weapon,
	}
end

local function capacity(s,item): number
	return (if item then item.capacity else 8) + (if s.level.plate==3 then 4 else 0)
end

local function resized(slot,item,limit:number)
	slot.item,slot.capacity=item,limit
	slot.ammo=math.min(slot.ammo,limit)
	if slot.ammo==limit then
		slot.refill=0
	elseif slot.refill<=0 then
		slot.refillLength=if item then item.refill else .74
		slot.refill=slot.refillLength
	end
	return slot
end

local function hold(s,slot)
	s.item,s.capacity,s.ammo=slot.item,slot.capacity,slot.ammo
	s.refill,s.refillLength=slot.refill,slot.refillLength
end

-- Match a frame to its previous state before changing roles. A new
-- second gun added in mid-fight needs one charge first. Repeated visits
-- to the Vault, including swapping the order, cannot generate cells.
function Holster.fit(s,item,second,fresh:boolean)
	if fresh or item~=s.item then s.recall=nil end
	local live=putAway(s)
	local saved=s.partner
	local limit=capacity(s,item)
	local partner
	if fresh then
		s.item,s.capacity,s.ammo=item,limit,limit
		s.refill,s.refillLength=0,0
		if second then
			local n=capacity(s,second)
			partner={item=second,capacity=n,ammo=n,refill=0,refillLength=0,pattern="pulse"}
		end
	else
		local current=live
		if saved and item and saved.item.frame==item.frame then current,saved=saved,live end
		if second then
			if live.item and live.item.frame==second.frame then
				saved=live
				if current==live then current=nil end
			end
			if not saved or not saved.item or saved.item.frame~=second.frame then
				saved={ammo=0,refill=0,pattern="pulse"}
			end
			partner=resized(saved,second,capacity(s,second))
		end
		if not current then current={ammo=0,refill=0,pattern="pulse"} end
		hold(s,resized(current,item,limit))
		if s.weapon=="noon" then s.stowed=current.pattern else s.weapon=current.pattern end
	end
	s.partner=partner
	s.leadFrame=nil
end

local function ease(t:number)
	return t*t*(3-2*t)
end

local function pose(s,fraction:number):number
	local recall=s.recall
	if recall then
		local left=recall.span-recall.age-fraction
		if left>0 then
			local t=ease(1-left/recall.span)
			local follow=recall.from+(recall.target-recall.from)*t
			if s.ammo>0 then return follow end

			-- The player already spent the refund. Blend into the new
			-- reach over the remaining return time. Zero and one are
			-- the same seated pose, so cross that seam only once.
			local spent=s.refillLength-s.refill+fraction
			local weight=ease(spent/(spent+left))
			local nextPose=recall.target-spent/s.refillLength
			return (follow+(nextPose-follow)*weight)%1
		end
	end
	if s.ammo~=0 or not s.refillLength or s.refillLength<=0 then return 0 end
	return math.max(0,s.refill-fraction)/s.refillLength
end

-- A bonus can return a cell while the glove is away. Give the player
-- credit immediately, then close the shorter half of the gesture. This
-- cosmetic tail cannot hold a trigger, start a cue or change the dial.
function Holster.refund(s)
	if s.ammo~=0 or s.refill<=0 or s.weapon=="noon" then return end
	local from=pose(s,0)
	local target=if from>.52 then 1 else 0
	local span=math.min(.155,math.abs(from-target)*s.refillLength)
	s.recall=if span>EPS then {from=from,target=target,age=0,span=span} else nil
end

function Holster.pose(s):number
	if s.reload~=nil then return s.reload end
	return pose(s,s.handRemainder or 0)
end

function Holster.advance(s,dt:number)
	local recall=s.recall
	if recall then
		recall.age+=dt
		if recall.age>=recall.span then s.recall=nil end
	end
	local slot=s.partner
	if not slot or slot.refill<=0 then return end
	slot.refill-=dt
	if slot.refill<=EPS then slot.ammo,slot.refill=slot.capacity,0 end
end

-- Keep the departing pose immutable. In particular an empty dial can
-- finish charging out of sight without changing an earlier replay frame.
function Holster.exchange(s): boolean
	local nextSlot=s.partner
	if not nextSlot or s.draw>0 or s.phase~="play" or not s.item then return false end
	local old=putAway(s)
	local noon=s.weapon=="noon"
	local frame=if noon then 5 else old.item.frame
	s.exchange={
		frame=frame, item=old.item, weapon=s.weapon, ammo=if noon then s.zenith or s.solar else s.ammo,
		capacity=s.capacity, reload=Holster.pose(s),
		ticks=ticks[nextSlot.item.frame],
	}
	s.recall=nil
	s.partner=old
	hold(s,nextSlot)
	s.weapon,s.stowed=nextSlot.pattern,nil
	if s.zenith==0 then s.zenith=nil end
	s.draw,s.handDraw,s.burst,s.sustained=1,1,nil,false
	s.switches+=1
	s.recovery=math.max(s.recovery,s.exchange.ticks/120)
	return true
end

-- Score two precision finishes from opposite sides of a real switch.
-- One flight group can only count once. Accept reverse arrival order
-- when a short second flight overtakes the first. Planning costs no time.
function Holster.finish(s,shot): number?
	local group=shot.group
	if not s.partner or not shot.critical or not group or group.pass==nil or group.noted then return nil end
	group.noted=true
	local frame=shot.frame
	if frame~=s.item.frame and frame~=s.partner.item.frame then return nil end
	local first=s.leadFrame
	if first and frame~=first and s.worldTime<=s.leadUntil+EPS and math.abs(group.pass-s.leadPass)==1 then
		s.leadFrame=nil
		s.duets+=1
		return first
	end
	s.leadFrame,s.leadPass,s.leadUntil=frame,group.pass,s.worldTime+1
	return nil
end

return Holster
