-- One performance per clerk. Wrists are in booth space, with positive X
-- towards the lift. Mirroring that space lets a copy pick up a habit late.
local shared=game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum")
local Glance=require(shared:WaitForChild("Glance"))
local Gestures={}
local V=Vector3.new
local sin,exp=math.sin,math.exp
function Gestures.new()
	return {
		outer=Vector3.zero, inner=Vector3.zero, pitch=0, tilt=0, look=0, lean=0,
		eyeX=0, eyeY=0, nod=0, attention=0, shrug=0, brow=0, smile=0, blink=0, mouth=0, height=0, turn=0, depart=0,
	}
end

local function ease(t)
	t=math.clamp(t,0,1)
	return t*t*(3-2*t)
end
local function settle(old,target,gain)
	return if old then old+(target-old)*gain else target
end
local function pulse(t,start,finish,fade)
	return ease((t-start)/fade)*ease((finish-t)/fade)
end

-- Use absolute time for syllables, small habits and contact with the key.
-- Only a change of listener or the player interrupting a line needs damping.
function Gestures.sample(p,stop,id,copy,dt)
	local delay=if copy then .28 else 0
	local t=stop.time-delay
	local stamp=stop.elapsed-delay
	local age=stop.time-stop.cueAt
	local call=stop.turn>0
	local speaking=if copy then stop.voice=="copy" else stop.voice=="clerk"
	local duration=stop.talkFor
	local voice=if speaking then pulse(age,.015,duration,.137) else 0
	local react=if not speaking and call then pulse(age,.19,1.81,.46) else 0
	local reply=if call and speaking then pulse(age,0,math.max(1.37,duration+.33),.33) else 0
	local listen=if call then 1 else 0
	local damp=if dt and dt>=0 then 1-exp(-13*dt) else 1
	p.attention=settle(p.attention,listen,damp)
	-- On the platform the answering voice is above the lift. In arrivals
	-- the two clerks glance across the lane and can disagree with each other.
	local across=p.attention
	local turn=.214*across
	local habit=pulse((t+.13*id)%(5.72+id*.241),.64,2.57,.54)
	local wait=if stop.read then 1-ease(stamp/.19)+ease((stamp-.84)/.48) else 1
	local sign=if copy then -1 else 1
	local blink=pulse((t+id*.353)%(3.07+.085*id),.8,1.012,.078)
	local lift=ease(stamp/.21)-ease((stamp-.24)/.15)
	local offer=ease((stamp-.4)/.38)
	local up=math.max(habit*(1-across),reply)*wait
	local pitch=.031*sin(2.1*t+id)+lift*.27+.054+.038*voice*sin(10*age)
	local look=across*(if stop.platform then .49 else .81)
	local tilt=.028+.039*sin(1.6*t+id)+react*.117
	local lean=.018*sin(t*2.1)-lift*.068-.061*offer
	local shrug=0
	local brow=.065*react+.039*voice
	local smile=0
	local inner=V(.61-.216*offer,3.213+.39*lift-.05*offer,.974+.108*offer)
	local outer=V(-.65,3.15,.946)
	local out,inside=outer,inner
	if stop.platform then pitch-=across*.205 end
	if id==1 then
		-- Mara glances down at her watch. A very small, incredulous shrug
		-- between the news from Payroll and the punch line.
		local watch=habit*wait*(1-across)
		out=outer:Lerp(V(-.106,3.685,.823),watch)
		pitch+=.406*watch
		look+=.144*watch
		shrug=reply*.114
		out=out:Lerp(V(-.939,3.851,.758),reply*.9)
		inside=inner:Lerp(V(.925,3.836,.784),reply*.85)
		tilt-=.224*reply
		brow+=.051*reply
		if not copy and stop.hiredAt then
			local check=pulse(stop.time-stop.hiredAt,.32,3.18,.56)
			turn-=.62*check
			look-=1.61*check
			pitch+=.219*check
			brow+=.055*check
		end
	elseif id==2 then
		-- Ivo straightens his glasses before risking a little wave.
		local push=habit*wait*(1-across)
		out=outer:Lerp(V(-.386,4.365,.476),push)
		pitch+=.121*push
		local wave=if stop.platform then reply*.46 else math.max(reply,react*.38)
		inside=inner:Lerp(V(.967+.139*sin(age*15),4.584,.48),wave)
		smile=.81*wave
		tilt+=.082*wave
	elseif id==3 then
		-- Rina offers the cake with one hand. The copy draws her hand
		-- back to her chest when she learns who saved her a piece.
		local heart=if copy then math.max(reply,react) else react*.71
		out=outer:Lerp(V(-1.412,3.424,.842),up)
		inside=inner:Lerp(V(.245,3.681,.546),heart*wait)
		lean-=.082*up
		look-=.64*up*(1-across)
		smile=math.max(.27,voice,heart)
		tilt-=.148*heart
	elseif id==4 then
		-- Tom tests the counter twice, then leans in as if a third
		-- knock ought to come from the other side.
		local beat=(t+.92)%6.684
		local tap=pulse(beat,.7,1.01,.135)+pulse(beat,1.03,1.334,.135)
		out=outer+V(-.215,.294,.068)*tap*wait*(1-across)
		local ear=math.max(pulse(beat,1.39,2.63,.36)*(1-across),react)
		tilt+=.232*ear
		pitch+=.167*ear
		lean-=.091*ear
		brow-=.047*reply
		inside=inner:Lerp(V(.73,3.418,1.086),reply)
	elseif id==5 then
		-- Emi keeps one ear on the exchange and motions for quiet.
		local ear=math.max(habit,across)
		out=outer:Lerp(V(-.565,4.402,.106),ear)
		tilt+=.143*ear
		inside=inner:Lerp(V(.584,3.916,.969),reply)
		brow-=.039*react
		lean-=.071*ear
	elseif id==6 then
		-- Nia measures the width of the shot between her hands.
		out=outer:Lerp(V(-.84,4.328,.823),up)
		inside=inner:Lerp(V(.855,4.198+.072*sin(4*t),.89),up)
		tilt-=.193*up
		brow-=.023*up
		look+=.29*up*(1-across)
		smile=react*.54
	elseif id==7 then
		-- Lev wants to know the score, then thinks better of it.
		local cover=if stop.platform and stop.turn==2 then reply else 0
		out=outer:Lerp(V(-.617,4.405,.13),math.max(up,cover))
		inside=inner:Lerp(V(.578,4.333,.188),cover)
		inside=inside:Lerp(V(1.024,3.931,.62),reply*(1-cover))
		shrug=.074*up
		lean-=.115*react
		tilt-=.153*reply
		smile=.61*react
	else
		-- Ada folds her hands to wait. Her copy is the first to open
		-- a palm, leaving Ada a beat to decide whether to reciprocate.
		local fold=wait*(1-up)
		out=outer:Lerp(V(-.087,3.292,.875),fold)
		inside=inner:Lerp(V(.096,3.181,.977),fold)
		local greet=if copy then reply else math.max(reply*.51,up*(1-across))
		inside=inside:Lerp(V(.789,4.042,.806),greet)
		pitch+=.122*fold
		brow-=.014*fold
		smile=if stop.platform then reply*.79 else react*.35
	end
	-- No abrupt turn, raised hand or open mouth is left over when the
	-- player jumps ahead in a conversation. A paused frame never steps.
	p.outer=settle(p.outer,out,damp)
	p.inner=settle(p.inner,inside,damp)
	p.pitch=settle(p.pitch,pitch,damp)
	p.tilt=settle(p.tilt,tilt,damp)
	p.look=settle(p.look,look,damp)
	p.lean=settle(p.lean,lean,damp)
	p.shrug=settle(p.shrug,shrug,damp)
	p.brow=brow
	p.smile=smile
	p.blink=blink
	-- Follow the recorded vowels between 40 ms samples, including silences.
	-- Only the speaker mouths the line. Copies already have their own timing.
	-- The gaze is sampled from the clip, including when audio is muted.
	-- Cache only the onset. Pausing or rewinding never advances a gesture.
	if p.line~=stop.take then
		p.line=stop.take
		p.onset=if stop.take then Glance.onset(stop.take.mouth) else nil
	end
	p.eyeX,p.eyeY,p.nod=Glance.sample(age,duration,p.onset,stop.voice,copy)
	p.mouth=0
	if speaking and stop.take and age>=0 and age<duration then
		local shape=stop.take.mouth
		local pos=age*25
		local j=math.floor(pos)+1
		local a,b=string.byte(shape,j,j+1)
		p.mouth=((a or 65)*(1-pos%1)+(b or 65)*(pos%1)-65)/15
	end
	p.height=3.827+.014*sin(t*2.1)+p.shrug
	p.turn=sign*(.067*offer+turn)
	p.depart=if copy and stop.platform then ease((stamp-.65)*.81) else 0
end

return Gestures
