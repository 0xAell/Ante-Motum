"""Build isolated layers and a mono effects reel with two-second cue slots."""
from scipy import signal
from instruments import (RATE, ROOT, TAU, fade, filt, hz, norm,
                         noise, np, resonance, sample, save, time, env)

# Variant count, playback speed multiplier, gain relative to the authored event.
# A sustained sound has an uncut tail even when the game clock comes to rest.
VOICES = {
    "click": (3,.72,.39), "paper": (2,.85,.58), "cloth": (2,.83,.33),
    "knock": (3,.89,.54), "body": (4,.89,.86), "edge": (4,.44,.54),
    "wash": (2,.75,.46), "latch": (3,.65,.45), "reflection": (2,.8,.65),
    "bloom": (1,.88,.58), "strike": (2,.68,.41), "crack": (3,.86,.78),
    "glass": (3,.87,.34), "grit": (3,.72,.65), "ring": (1,1,.26),
    "air": (2,.91,.38), "tone": (1,1,.27),
}


def bake(kind, seed):
    rng = np.random.default_rng(seed)
    t = time(1.84)
    k = rng.uniform(.91,1.06)

    def band(lo,hi,tau,at=0,attack=.00075):
        return noise(t,rng,lo,hi)*env(np.maximum(0,t-at),attack,tau)

    def hit(name,rate,at=0):
        y = sample(name,rate,1.84)
        return norm(np.roll(y,round(RATE*at))) * (t>=at)

    def mode(modes,at=0):
        return resonance(np.maximum(0,t-at),rng,[(f*k,a,d) for f,a,d in modes])

    def dust(density,base,lo,hi):
        y=np.zeros(len(t))
        for _ in range(density):
            a=base+rng.exponential(.113)
            i=round(a*RATE)
            if i>=len(t): continue
            u=t[:min(len(t)-i,round(.172*RATE))]
            f=rng.uniform(lo,hi)
            z=np.sin(TAU*f*u)+.34*np.sin(TAU*f*1.672*u)
            y[i:i+len(u)] += z*env(u,.00027,rng.uniform(.006,.046))*np.exp(-a*4.3)
        return y

    if kind=="body":
        # A short pressure drop followed by a much slower resonant floor.
        y = .86*np.sin(TAU*(63*k*t-1.22*np.exp(-t*29)-.37*np.exp(-t*380)))*env(t,.00054,.113)
        y += .76*band(76,480,.075)+.55*band(360,3900,.028)+.31*band(1850,7400,.009)
        y += .48*hit("BDrumNew_hit",.84*k,.018)*np.exp(-t*5)
        y = np.tanh(y*1.47)
    elif kind=="crack":
        y = band(132,1090,.049)+.55*band(690,5500,.018)+.22*band(1600,4600,.026,.026)
        y += mode([(123,1,.043),(80,1,.08),(399,.6,.021)])
        y = np.tanh(y*1.23)
    elif kind=="edge":
        y = band(270,2400,.023)+.46*band(1550,7100,.012)+.21*band(350,2500,.033,.036)
        y += .46*mode([(650,1,.021),(349,1,.037),(1410,.88,.012)])
        y += .39*hit("Anvil_Hit1",.218*k)*np.exp(-t*19)
    elif kind in ("wash","reflection","bloom"):
        size = {"wash":.12,"reflection":.21,"bloom":.36}[kind]
        y=band(106,880,size,attack=.014)+.28*band(850,3600,size*.63,attack=.01)
        y+=.42*band(58,250,size*1.17,.026,.021)
        y+=.42*hit("BDrumNew_hit",.58,.055)*np.exp(-t*3.1)
        if kind=="bloom":
            y+=.37*np.sin(TAU*(72*t-.73*np.exp(-t*15)))*env(t,.04,.31)
    elif kind=="cloth" or kind=="paper":
        paper=kind=="paper"
        y=band(320 if paper else 103,6600 if paper else 995,.093,attack=.011)
        y+=.56*band(640,4480,.083,.052,.022)
        y*=np.interp(t,np.linspace(0,t[-1],610),rng.uniform(.3,1.2,610))
        for _ in range(9 if paper else 3):
            y+=rng.uniform(.3,.73)*band(835,5430 if paper else 2160,.011,rng.uniform(.002,.162))
    elif kind=="knock":
        y=mode([(82,.96,.081),(148,.87,.05),(227,.77,.03),(390,.32,.023),(1280,.14,.012)])
        y+=.53*band(91,731,.042)+.12*band(830,2700,.027,.017)
        y+=.55*hit("BDrumNew_hit",1.67*k)*np.exp(-t*13)
    elif kind=="click":
        y=mode([(318,.75,.016),(517,.58,.012),(1103,.65,.009),(1720,.29,.006)])
        y+=.43*band(410,4580,.012)+.18*band(110,930,.037,.012)
    elif kind=="latch":
        y=mode([(256,1,.036),(520,.61,.014),(1610,.46,.012)])
        y+=band(800,2710,.013)*.52+.53*band(300,2750,.019,.039)
        y+=mode([(366,.59,.032),(990,.33,.019)],.035)
        y+=.78*hit("Anvil_Hit1",.39*k,.005)*np.exp(-t*14)
    elif kind=="strike":
        y=mode([(242,1,.047),(480,.55,.063),(1118,.19,.021)])
        y+=.68*hit("BrakeDrum1_YarnM",.75*k)+.19*band(410,3100,.034)
    elif kind=="grit":
        y=.64*band(820,5630,.067)+.32*band(234,2640,.083,.018)+1.1*dust(45,.003,801,3600)
    elif kind=="glass":
        y=mode([(681,.64,.072),(1091,.61,.059),(1703,.46,.031)])
        y+=.51*dust(31,.003,780,3000)+.29*band(1250,7810,.025)
        y+=.5*dust(24,.16,1290,4900)+.32*dust(14,.31,570,4200)
        y+=.59*hit("BellTree_Hit",.49*k)*np.exp(-t*5)
    elif kind=="air":
        y=band(112,835,.245,attack=.048)+.31*band(635,3250,.148,attack=.08)
        y+=.22*hit("BrakeDrum1_Bowed",.53)*np.exp(-t*.87)
    else:
        # Keep D as the arrival note of the 1.72x clock-in and award phrases.
        f=hz(74)/1.72
        if kind=="tone":
            y=hit("feltD#3",f/hz(63))*.77+.11*hit("vibesG3",f/hz(67))
        else:
            y=hit("vibesG3",f/hz(67))*.86
            y+=.078*hit("HB_2",.437)*np.exp(-t*6)
            y+=.064*np.sin(TAU*2.001*f*t)*env(t,.002,.22)
    y=filt(y,34,11500)
    # Give every object the same room. Near sounds keep more of the direct
    # signal. The late reflections have less top end than the first arrivals.
    send = {"reflection":.82,"wash":.57,"crack":.48,"glass":.42,"grit":.44,
            "tone":.3,"ring":.36,"body":.34,"knock":.20,"paper":.18}.get(kind,.28)
    room=np.random.default_rng(711)
    u=time(1.2)
    ir=noise(u,room,130,4400)*env(u,.015,.124)
    ir+=.38*noise(u,room,116,1300)*env(u,.045,.21)
    ir=fade(ir/np.linalg.norm(ir),.11)
    for delay,amount in ((.012,.34),(.026,.48),(.051,-.33),(.077,.23)):
        ir[round(RATE*delay)]+=amount
    y+=send*signal.oaconvolve(y,ir)[:len(y)]
    y*=np.minimum(1,t/.0009)
    return norm(fade(y,.18),.83).astype(np.float32)


def create():
    parts=[]
    lines=["-- Generated by tools/audio/materials.py. Two seconds per slot.",
           "-- First slot (zero based), variants, tuning and gain.", "return {"]
    for kind,(n,pitch,gain) in VOICES.items():
        lines.append(f"\t{kind} = "+"{"+f"{len(parts)}, {n}, {pitch}, {gain}"+"},")
        for _ in range(n):
            part=np.zeros(2*RATE,np.float32)
            x=bake(kind,2405+len(parts))
            part[1920:1920+len(x)]=x
            parts.append(part)
    (ROOT/"src/client/Cues.luau").write_text("\n".join(lines)+"\n}\n")
    save("Materials.ogg",np.concatenate(parts))
    t=time(14)
    rng=np.random.default_rng(614)
    wind=noise(t,rng,83,570)+.24*noise(t,rng,560,1920)
    wind*=.85+.13*np.sin(.47*t)+.08*np.sin(2.67*t)
    window=np.linspace(0,TAU/4,2*RATE)
    wind[:len(window)]=wind[:len(window)]*np.sin(window)+wind[-len(window):]*np.cos(window)
    save("Air.ogg",norm(wind[:-len(window)],.74))


if __name__=="__main__":
    create()
