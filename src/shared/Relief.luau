-- Night Shift's public concourse. The office takes a double of everyone
-- who punches in. What the passenger says changes when the card moves.
-- No office time, gear, random draws or replay slots are spent here.
local Card = if script then require(script.Parent:WaitForChild("Timecard")) else require("./Timecard")
local Book = if script then require(script.Parent:WaitForChild("Voicebook")) else require("./Voicebook")
local Relief = {}
Relief.__index = Relief

-- The two card lines are always on the direct route. Ringing the bell
-- opens a short conversation across the glass, or over the staff line
-- once the dispatch blind has closed. Staff numbers resolve to the roster.
local visits = {
	{
		title="The last bus",
		arrival={"If anyone asks, that coat on the chair is me. I’m catching the bus.",
			"Oh, for pity’s sake. She’s clocked me back in."},
		window={
			{"copy", "Payroll rang. Your coat got the job."},
			{"clerk", "Which job?"},
			{"copy", "Yours. It was here on time."},
		},
		platform={"Got my coat. Driver swears he took me home an hour ago.",
			"I’ve asked him to wait for eight. He’s counting very slowly."},
		dispatch={
			{2, "Mara, your coat’s taking up a seat."},
			{"clerk", "It’s had a long day, Ivo."},
			{2, "Fair enough. I’ll stand."},
		},
	},
	{
		title="One fare each",
		arrival={"My sister booked us seats 16A and 16B. I’m in 16A twice.",
			"He’s even folded his ticket where I fold mine."},
		window={
			{"copy", "She waved at me."},
			{"clerk", "She thought you were me."},
			{"copy", "Ivo. She waved at both of us."},
		},
		platform={"My sister says to give her the ticket with the coffee stain.",
			"That’s mine. She says I’ve been spilling things since 1986."},
		dispatch={
			{5, "Have you tried getting a refund?"},
			{"clerk", "They want me to come in person."},
			{5, "Just the one of you, I suppose."},
		},
	},
	{
		title="Seven candles",
		arrival={"My little girl turns seven today. She sent me a drawing.",
			"She drew two mums. The red one sleeps at the office."},
		window={
			{"copy", "I did the icing."},
			{"clerk", "I know. She saved you the bit with the big flower."},
			{"copy", "She remembered?"},
		},
		platform={"She made a wish. She wants both of us home.",
			"Slip her drawing under the carbon. See the gap? We can stop the copies."},
		dispatch={
			{4, "Rina, there’s a sun in the top corner. Is that important?"},
			{"clerk", "Very. She did the rays with a fork."},
			{4, "Right. I’ll cut round it."},
		},
	},
	{
		title="The empty flat",
		arrival={"Someone gets into my flat every night at six. Fixes things.",
			"Found his key. Fits the cupboard under the clock, too."},
		window={
			{"clerk", "You’ve been in my kitchen."},
			{"copy", "Tap was dripping."},
			{"clerk", "I’d put a mug under it."},
			{"copy", "Full."},
		},
		platform={"One cable in the cupboard. Runs down to the old exchange.",
			"Every time that lift opens, somebody’s phone rings."},
		dispatch={
			{5, "Tom. Open the lift."},
			{"clerk", "Like that?"},
			{5, "Yes. Now stop opening the lift."},
		},
	},
	{
		title="The exchange",
		arrival={"My kitchen phone’s rung eight times. I live alone.",
			"That’s my voice. Apparently I’d love to work another night."},
		window={
			{"copy", "Can you hold?"},
			{"clerk", "I’ve been on hold since Tuesday."},
			{"copy", "Lovely. I’ll put you back through."},
		},
		platform={"I’ve patched my kitchen through to every desk. Go on. Say something.",
			"Desk zero picked up. I could hear her breathing."},
		dispatch={
			{"clerk", "Who’s eating crisps on an open line?"},
			{7, "Sorry, Emi."},
			{"clerk", "Lev, I can hear you folding the bag."},
		},
	},
	{
		title="The second showing",
		arrival={"They rent our cinema after midnight. Found a reel under my seat.",
			"It’s us signing in. At six they run the film backwards."},
		window={
			{"copy", "The lighting’s awful."},
			{"clerk", "It’s a security camera."},
			{"copy", "You can still light a corridor."},
		},
		platform={"There. The woman holding the lift. Only her watch runs forwards.",
			"Ada Pike. I’ve saved her the aisle seat so she can leave when she likes."},
		dispatch={
			{2, "Nia, can you run that bit again?"},
			{"clerk", "You’ve seen the ending."},
			{2, "I think my sister’s in the crowd."},
		},
	},
	{
		title="Stoppage time",
		arrival={"One minute left in the cup final. Been one minute left since March.",
			"Listen past the crowd. Somebody’s reading out our names."},
		window={
			{"clerk", "Are those my lucky socks?"},
			{"copy", "Same pair you’ve got on."},
			{"clerk", "We’re two down. Take one off."},
		},
		platform={"That’s Ada counting us out. Six names. Then she stops.",
			"Give her mine. Tell her there’s room for one more on the bus."},
		dispatch={
			{1, "Lev, it’s me. I know the final score."},
			{"clerk", "Don’t you dare."},
			{"clerk", "Was it a good goal?"},
		},
	},
	{
		title="Your relief",
		arrival={"I’m Ada. They said my relief was on the way. I was nineteen.",
			"Look at the bottom line. They’ve put your name there."},
		window={
			{"copy", "Would you like me to wait with you?"},
			{"clerk", "You’ve been doing that for years."},
			{"copy", "I know. I’m asking this time."},
		},
		platform={"If you sign that slip, I go home. You get my chair.",
			"You left it blank. Quick, put it through before they print another."},
		dispatch={
			{6, "Ada? The house lights are still on."},
			{"clerk", "How much have I missed?"},
			{6, "Just the adverts. Take your time."},
		},
	},
}
local ending = {
	"Listen. That’s the first time I’ve heard the clock strike one minute past six.",
	"Leave the light on. Someone coming in tomorrow ought to see an empty chair.",
}
local lastCall = {
	{2, "Mara. Your coat’s still taking up a seat."},
	{1, "I know."},
	{1, "I’m keeping it for you."},
}

-- Speech, gaze and the switchboard lamps use one clock. Keep the exact
-- cue boundary so a slow frame never adds time between two short replies.
local function present(self,turn,at)
	self.turn=turn
	self.cueAt=at
	self.cue+=1
	local part=self.exchange[turn]
	local role=if part then part[1] elseif self.final then "wire" else "clerk"
	self.voice=if type(role)=="number" then "wire" else role
	self.speaker=if type(role)=="number" then Card.file(role).name
		elseif role=="copy" then "COPY "..self.file.desk else self.file.name
	self.caption=if part then part[2] else self.lines[self.page]
	-- The coat's promotion survives Back, another call and a menu resume.
	if self.id==1 and self.kind=="arrival" and turn==3 and not self.hiredAt then
		self.hiredAt=at
	end
	local length=utf8.len(self.caption) or #self.caption
	-- Preserve the same reading time with the volume off. Never move on
	-- mid-word in an unattended call, even for a very short caption.
	self.take=Book.lines[self.caption]
	self.talkFor=if self.take then self.take.ms/1000 else math.clamp(.28+length*.049,.66,3.6)
	self.nextAt=if part then at+math.max(1.83,.88+length*.061,self.talkFor+.22)
		+(if turn==#self.exchange then 1.62 else 0) else nil
	self.bell=if self.page==1 then nil elseif not part then "BELL"
		elseif turn==#self.exchange then "BACK" else "NEXT"
end

local function advanceCall(self,at)
	if self.turn==0 then
		self.bellAt=at
		self.calls+=1
	end
	if self.turn==#self.exchange then
		-- Restore the original clue without making the clerk say it again.
		present(self,0,at)
		self.take=nil
		self.talkFor=0
	else
		present(self,self.turn+1,at)
	end
end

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
		exchange=if final then lastCall elseif kind=="arrival" then visit.window else visit.dispatch,
		response=if kind=="arrival" then .942 else .57,
		page=1, cue=0, calls=0,
		task=if final then "OPEN" elseif id==8 and kind=="platform" then "VOID"
			elseif kind=="arrival" then "PUNCH" else "SEND",
		time=0, x=0, z=14.4, yaw=0, pitch=-.035, stride=0, speed=0,
		vx=0, vz=0, read=false, elapsed=0, signal=0,
	},Relief)
	present(self,0,0)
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
	-- A Next press exactly as a caption changes must not swallow a line.
	local previous=self.cue
	if self.read then
		self.elapsed+=dt
		if self.page==1 and self.elapsed>=self.response then
			self.page=2
			present(self,0,self.time-(self.elapsed-self.response))
		end
	end
	while self.nextAt and self.time>=self.nextAt do advanceCall(self,self.nextAt) end
	self.yaw=(self.yaw+dx+math.pi)%(2*math.pi)-math.pi
	self.pitch=math.clamp(self.pitch-dy,-1.26,1.26)
	for _,a in actions do
		if a=="retry" or a=="skip" then return true end
		if a=="start" or a=="primary" or a=="grab" or a=="load" then
			return self:confirm()
		end
	end
	if self.bell and self.cue==previous and table.find(actions,"bell") then
		advanceCall(self,self.time)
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
	if not self.read and self.z<=4.55 then
		-- Coming up to the desk isn't a request to skip the greeting.
		-- Stamp now, let the clerk finish, and leave the lift open.
		self.response=math.max(self.response,self.talkFor+.16-self.time)
		self:confirm()
	end
	return self.read and self.z<=-7.84
end

return Relief
