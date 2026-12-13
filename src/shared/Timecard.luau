-- The roster is keyed only by chapter. A shared code can reopen a
-- case, but never implies the holder earned stamps, marks or a score.
local Card={length=5}
local roster={
	{name="MARA VALE",desk="014",prop="coat",home="Mara calls from the last bus.",notes={
		"A COAT ON THE CHAIR","BUS PASS IN ONE POCKET","LAST BUS AT 18:02","THE DRIVER IS WAITING"}},
	{name="IVO CHEN",desk="028",prop="rail",home="Ivo meets his sister at the station.",notes={
		"TWO TRAIN TICKETS","NEXT SEAT RESERVED","A TEXT FROM HIS SISTER","PLATFORM SIX. HURRY."}},
	{name="RINA OKAFOR",desk="063",prop="cake",home="Rina gets home for the candles.",notes={
		"A CAKE IN THE FRIDGE","SEVEN LITTLE CANDLES","A DRAWING ON THE WALL","MUM WILL BE HERE AT SIX"}},
	{name="TOM RIOS",desk="107",prop="key",home="Tom turns his key in the door.",notes={
		"A SINGLE HOUSE KEY","A LABEL IN HIS WRITING","FLAT 6. THE LOCK STICKS.","LIFT THE HANDLE FIRST"}},
	{name="EMI TAN",desk="121",prop="mug",home="Emi leaves the dishes until morning.",notes={
		"A MUG STILL WARM","THREE MISSED CALLS","A MESSAGE FROM HOME","DINNER IS GETTING COLD"}},
	{name="NIA REED",desk="203",prop="cinema",home="Nia arrives before the lights dim.",notes={
		"TWO CINEMA STUBS","TONIGHT ONLY","A SEAT ON THE AISLE","THE TRAILERS ARE OVER"}},
	{name="LEV IVIC",desk="314",prop="radio",home="Lev hears the end of the match.",notes={
		"A SILENT RADIO","THE DIAL TURNS BY ITSELF","TWO GOALS EACH","ONE MINUTE LEFT"}},
	{name="ADA PIKE",desk="000",prop="card",home="Ada holds the lift for you.",notes={
		"YOUR OWN SIGNATURE","YOUR NAME ON HER CARD","TWO PEOPLE CLOCKED IN","ONE MORE PLACE IN THE LIFT"}},
}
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
	{label="GOLD CHIMES",target=2,stat="chord"},
	{label="DUET",target=1,stat="duets"},
}
function Card.job(number:number,ticket)
	local floor=(number-1)%Card.length+1
	if floor==3 then return tasks[7] end
	if number==1 then return tasks[1] end
	local seed=if floor==1 then ticket.seed%4096 else ticket.seed
	local k=(seed+ticket.index+math.floor((number-1)/Card.length))%3
	if floor==Card.length then return tasks[2+k] end
	if not ticket.risk then return tasks[1+k] end
	return tasks[({5,6,8})[k+1]]
end

function Card.count(job,sim):number
	local value=if job.stat=="streak" then (if sim.precision then sim.precision.best else 0) else sim[job.stat] or 0
	return math.min(job.target,value)
end

function Card.stamp(sim,emit)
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
