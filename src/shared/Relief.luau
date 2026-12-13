-- Night Shift's public concourse. The office takes a double of everyone
-- who punches in. What the passenger says changes when the card moves.
-- No office time, gear, random draws or replay slots are spent here.
local Card = if script then require(script.Parent:WaitForChild("Timecard")) else require("./Timecard")
local Relief = {}
Relief.__index = Relief

-- These conversations have two positions in space. The second line
-- stays up until the player goes through the gate, however long that is.
local visits = {
	{
		title="The last bus",
		arrival={"See that coat on my chair? I left it there so they’d think I was still working.",
			"Watch the red copy. It just clocked me in again."},
		platform={"Got my coat. The driver says he picked me up an hour ago.",
			"Keep my copy. I’ll ask him to hold the bus for the others."},
	},
	{
		title="One fare each",
		arrival={"My sister bought us two tickets. The barrier took both of mine.",
			"Same seat, same time. One for me and one for the man in red."},
		platform={"That’s my sister across the tracks. She’s waving at the wrong train.",
			"Give her the ticket with the coffee stain. She’ll know which one is mine."},
	},
	{
		title="Seven candles",
		arrival={"I promised my daughter I’d light the candles. She sent a drawing to my desk.",
			"Turn it over. She drew me twice. The red one sleeps at the office."},
		platform={"She made a wish. She wants both of us to come home.",
			"Put the drawing between the sheets. There. A gap in the carbon."},
	},
	{
		title="The empty flat",
		arrival={"Every night someone turns my key before I get home.",
			"That little brass one opens the cupboard under the punch clock."},
		platform={"Found a cable in there. Runs all the way down to the old exchange.",
			"Listen. Every time a door opens, a phone rings downstairs."},
	},
	{
		title="The exchange",
		arrival={"The office keeps ringing my kitchen. I came down here to complain.",
			"That’s my voice on the line. I’m volunteering for another night."},
		platform={"I’ve put the kitchen through to every desk. Say something.",
			"Someone answered from desk zero. She’s been listening all this time."},
	},
	{
		title="The second showing",
		arrival={"They rent our cinema after midnight. I found a reel under my seat.",
			"It’s the lobby. They film us signing in, then run it backwards at six."},
		platform={"Pause there. See the woman holding the lift? Only her watch moves forward.",
			"Her badge says Ada Pike. I saved her a seat on the aisle."},
	},
	{
		title="Stoppage time",
		arrival={"I’ve heard the same minute of this match every evening since March.",
			"The crowd keeps singing after the whistle. Somebody left a microphone on."},
		platform={"I can hear Ada counting us out. Six names, then she stops.",
			"Give her mine. And tell her there’s room for one more on the bus."},
	},
	{
		title="Your relief",
		arrival={"I’m Ada. They hired me to wait here until the next clerk arrived.",
			"Look at the bottom line. They’ve already written your name there."},
		platform={"If you sign that slip, I get to go home. You get my chair.",
			"You left it blank. Quick, put it through before they print another."},
	},
}
local ending = {
	"Listen. That’s the first time I’ve heard the clock strike one minute past six.",
	"Leave the light on. Someone coming in tomorrow ought to see an empty chair.",
}

function Relief.stop(number:number,clears:number)
	local index=math.ceil(number/Card.length)
	if number==Card.length*Card.size+1 and clears>=Card.length then return "outside" end
	if index>Card.size then return nil end
	local floor=(number-1)%Card.length+1
	if floor==1 then return "arrival" end
	if floor==4 then return "platform" end
	return nil
end

-- Only a live visit follows a menu resume. A code opens a new chapter
-- without implying that the holder completed any earlier chapter.
function Relief.enter(shift)
	if shift.visited==shift.number then return nil end
	if shift.concourse then return shift.concourse end
	local kind=Relief.stop(shift.number,shift.clears)
	if not kind then return nil end
	local final=kind=="outside"
	local id=if final then Card.size else shift:chapterNumber()
	local file=Card.file(id)
	local visit=visits[id]
	local self=setmetatable({
		id=id, file=file, kind=kind, final=final, platform=kind=="platform",
		title=if final then "One minute past" else visit.title,
		lines=if final then ending else visit[kind],
		task=if final then "OPEN" elseif id==8 and kind=="platform" then "VOID"
			elseif kind=="arrival" then "PUNCH" else "SEND",
		time=0, x=0, z=14.4, yaw=0, pitch=-.035, stride=0, speed=0,
		vx=0, vz=0, read=false, elapsed=0, signal=0,
	},Relief)
	shift.concourse=self
	return self
end

function Relief:confirm()
	if self.read then return true end
	self.read=true
	self.signal+=1
	return false
end

-- Keep the forward lane clear from the line at the kiosk through to
-- the lift. The side walls continue in front of the flanking counters.
function Relief:step(dt,x,z,dx,dy,actions)
	if dt<=0 then return false end
	self.time+=dt
	if self.read then self.elapsed+=dt end
	self.yaw=(self.yaw+dx+math.pi)%(2*math.pi)-math.pi
	self.pitch=math.clamp(self.pitch-dy,-1.26,1.26)
	for _,a in actions do
		if a=="retry" or a=="skip" then return true end
		if a=="start" or a=="primary" or a=="grab" or a=="load" then
			return self:confirm()
		end
	end
	local c,s=math.cos(self.yaw),math.sin(self.yaw)
	local dxWorld,dzWorld=(x*c-z*s)*7.4,(x*s+z*c)*7.4
	local gain=1-math.exp(-16*dt)
	self.vx+=(dxWorld-self.vx)*gain
	self.vz+=(dzWorld-self.vz)*gain
	local px,pz=self.x,self.z
	local nextX=math.clamp(px+self.vx*dt,-5.7,5.7)
	local nextZ=math.clamp(pz+self.vz*dt,-8.4,17.3)
	if pz< -5.95 then nextX=math.clamp(nextX,-2.19,2.19) end
	if math.abs(nextX)>2.19 or self.elapsed<.46 then nextZ=math.max(-5.95,nextZ) end
	self.x,self.z=nextX,nextZ
	local distance=math.sqrt((nextX-px)^2+(nextZ-pz)^2)
	self.stride+=distance
	self.speed=math.min(1,distance/(dt*7.4))
	if not self.read and self.z<=4.55 then self:confirm() end
	return self.read and self.z<=-7.84
end

return Relief
