-- Export the dialogue as a player hears it. Keep copy, staff line and results
-- assignments tied to the actual cast and captions, including the final call.
local serde=require("@lune/serde")
local Shift=require("../../src/shared/NightShift")
local Card=require("../../src/shared/Timecard")
local Relief=require("../../src/shared/Relief")
local Book=require("../../src/shared/Voicebook")
local lines={}
for n=1,Card.size*2+1 do
	local id=math.min(math.ceil(n/2),Card.size)
	local shift=Shift.load(Shift.revisit(id))
	if n==Card.size*2+1 then shift.number,shift.clears=n//2*Card.length+1,Card.length*Card.size
	elseif n%2==0 then shift.number+=3 end
	local s=Relief.enter(shift)
	local function record()
		local role=if s.turn>0 then s.exchange[s.turn][1] else nil
		table.insert(lines,{actor=if type(role)=="number" then role else id, path=s.voice,
			caption=s.caption, visit=n, line=if s.turn>0 then s.turn+2 else s.page,
			title=s.title, scene=s.kind})
	end
	record()
	s:confirm()
	s:step(s.response,0,0,0,0,{})
	record()
	for _=1,#s.exchange do
		s:step(.01,0,0,0,0,{"bell"})
		record()
	end
	if s.platform then
		table.insert(lines,{actor=9, path="home", caption=s.file.home, visit=n,
			line=0, title=s.title, scene="results"})
	end
end
for _,line in lines do
	local take=Book.lines[line.caption]
	if take then line.start,line.ms=take.at,take.ms end
	line.name=if line.actor==9 then "Narrator" else Card.file(line.actor).name
end
print(serde.encode("json",lines))
