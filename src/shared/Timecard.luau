--!strict
-- The roster is keyed only by chapter. A shared code can reopen a
-- case, but never implies the holder earned stamps, marks or a score.
local Card={length=5}
local people={
	{name="MARA VALE",desk="014",prop="coat",home="Mara calls from the last bus.",notes={
		"A COAT ON THE CHAIR","TWO PUNCHES AT 17:59","LAST BUS AT 18:02","THE DRIVER IS WAITING"}},
	{name="IVO CHEN",desk="028",prop="rail",home="Ivo meets his sister at the station.",notes={
		"TWO TRAIN TICKETS","SAME CARRIAGE. SAME SEAT.","A STAIN ON ONE TICKET","SHE WAVES AT THE OTHER ONE"}},
	{name="RINA OKAFOR",desk="063",prop="cake",home="Rina gets home for the candles.",notes={
		"A CAKE IN THE FRIDGE","SEVEN LITTLE CANDLES","A DRAWING ON THE WALL","MUM WILL BE HERE AT SIX"}},
	{name="TOM RIOS",desk="107",prop="key",home="Tom turns his key in the door.",notes={
		"A SINGLE HOUSE KEY","A SECOND LOCK","BEHIND THE CLOCK","THE LINE IS STILL LIVE"}},
	{name="EMI TAN",desk="121",prop="mug",home="Emi leaves the dishes until morning.",notes={
		"A MUG STILL WARM","THREE MISSED CALLS","YOUR VOICE ON THE TAPE","DESK ZERO PICKS UP"}},
	{name="NIA REED",desk="203",prop="cinema",home="Nia arrives before the lights dim.",notes={
		"TWO CINEMA STUBS","THE LOBBY ON FILM","THE CLOCK RUNS BACKWARDS","ONLY ONE WATCH KEEPS TIME"}},
	{name="LEV IVIC",desk="314",prop="radio",home="Lev hears the end of the match.",notes={
		"A SILENT RADIO","THE SAME FINAL MINUTE","SIX NAMES IN THE STATIC","ROOM FOR ONE MORE"}},
	{name="ADA PIKE",desk="000",prop="card",home="Ada holds the lift for you.",notes={
		"A VACANCY AT DESK ZERO","YOUR NAME ON HER CARD","ONE EMPTY LINE","LEAVE IT BLANK"}},
}
-- Slots in the published profile are permanent. Keep the desk order stable.
-- An employee's card is issued at clock-out, even on a zero-stamp run.
local passes={
	{title="LAST BUS",action="Precision finish",grant="Overprint",effect="prime",
		description="A precision finish primes your next Pulse to pierce a line of figures."},
	{title="RETURN TICKET",action="Bank finish",grant="Corona",effect="corona",
		description="Finish a figure with a rebound to charge all three rays of your next Prism."},
	{title="BIRTHDAY WISH",action="Breach",grant="Sunburst",effect="sun",
		description="Split an intact red shell with one center hit to release a Sunburst."},
	{title="SPARE KEY",action="Shell break",grant="+1 Fold",effect="fold",
		description="Crack a red shell to earn another return to your mark."},
	{title="SECOND CUP",action="Interception",grant="Full Power",effect="power",
		description="Shoot down an incoming round to fill the remaining Power segments."},
	{title="DOUBLE FEATURE",action="Duet",grant="Sunburst",effect="sun",
		description="Chain a precision finish with each primary across one switch to release a Sunburst."},
	{title="EXTRA TIME",action="Close Call",grant="Corona",effect="corona",
		description="Dodge at the gold brackets to charge your next Prism alongside your countershot."},
	{title="TWO SIGNATURES",action="Two in one fan",grant="Overprint",effect="prime",
		description="Finish two figures with one Prism fan to prime your next Pulse to pierce."},
}
Card.size=#people
Card.full=bit32.lshift(1,Card.length)-1
local roster={}
for id,person in people do
	roster[id]={id=id,pass=passes[id],name=person.name,desk=person.desk,prop=person.prop,home=person.home,notes=person.notes}
end

function Card.punch(mask:number,floor:number):number
	return bit32.bor(mask,bit32.lshift(1,floor-1))
end

function Card.has(mask:number,floor:number):boolean
	return bit32.btest(mask,bit32.lshift(1,floor-1))
end

type Event = {kind:string, hostile:boolean?, crossfire:boolean?, critical:boolean?, banked:boolean?, breach:boolean?, gun:string?, duet:boolean?, points:{unknown}?}
function Card.matches(id:number,e:Event):boolean
	if e.hostile or e.crossfire then return false end
	if id==1 then return e.kind=="kill" and e.critical==true end
	if id==2 then return e.kind=="kill" and e.banked==true end
	if id==3 then
		return (e.kind=="kill" or e.kind=="armor") and e.breach==true
			and (e.gun=="pulse" or e.gun=="prism" or e.gun=="bank")
	end
	if id==4 then return e.kind=="shell" end
	if id==5 then return e.kind=="clash" end
	if id==6 then return e.kind=="kill" and e.duet==true end
	if id==7 then return e.kind=="dodge" end
	return id==8 and e.kind=="fan" and e.points~=nil and #e.points>=2
end

function Card.file(chapter:number)
	return roster[1+(chapter-1)%#roster]
end

-- The tasks use counters owned by the simulation. They follow a Retake
-- back through a missed shot, including the hit that issued the stamp.
local tasks={
	{label="PRECISION HITS",target=2,stat="criticals"},
	{label="HIT STREAK",target=4,stat="streak"},
	{label="NOON FINISHES",target=2,stat="noonFinishes"},
	{label="INTERCEPTION",target=1,stat="clashes"},
	{label="BANK FINISH",target=1,stat="banks"},
	{label="TWO IN ONE FAN",target=2,stat="bestFan"},
	{label="ARMOR BREAKS",target=2,stat="chord"},
	{label="DUET",target=1,stat="duets"},
}
function Card.job(number:number,ticket:{seed:number,index:number,risk:boolean?})
	local floor=(number-1)%Card.length+1
	if floor==3 then return tasks[7] end
	if number==1 then return tasks[1] end
	local seed=if floor==1 then ticket.seed%4096 else ticket.seed
	local k=(seed+ticket.index+math.floor((number-1)/Card.length))%3
	if floor==Card.length then return tasks[2+k] end
	if not ticket.risk then return tasks[1+k] end
	return tasks[({5,6,8})[k+1]]
end

type Job={label:string,target:number,stat:string}
type Tallies={
	precision:{best:number}?, criticals:number?, noonFinishes:number?, clashes:number?,
	banks:number?, bestFan:number?, chord:number?, duets:number?,
}
function Card.count(job:Job,sim:Tallies):number
	local key=job.stat
	local value=if key=="streak" then (if sim.precision then sim.precision.best else 0)
		elseif key=="criticals" then sim.criticals elseif key=="noonFinishes" then sim.noonFinishes
		elseif key=="clashes" then sim.clashes elseif key=="banks" then sim.banks
		elseif key=="bestFan" then sim.bestFan elseif key=="chord" then sim.chord else sim.duets
	return math.min(job.target,value or 0)
end

type StampState=Tallies & {level:{job:Job?,seal:{x:number,y:number,z:number}},sealed:boolean?,folds:number}
function Card.stamp(sim:StampState,emit:(StampState,string,number,number,number,{stamped:boolean})->())
	local job=sim.level.job
	if not job or sim.sealed or Card.count(job,sim)<job.target then return end
	local seat=sim.level.seal
	sim.sealed,sim.folds=true,sim.folds+1
	emit(sim,"seal",seat.x,seat.y+1.1,seat.z,{stamped=true})
end

-- Slot zero in the printed ticket was reserved after the first case.
-- The building issues one special benefit on rotation in that slot.
function Card.benefit(chapter:number):number
	return 5+(chapter-2)%3
end
return Card
