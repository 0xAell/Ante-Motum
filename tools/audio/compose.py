"""Two Punches, One Minute. D minor, 80 BPM, 32 bars. Render and live parts."""
import window
from instruments import (ROOT, DIST, RATE, acoustic, bass, drum, fade, filt,
                         master, np, put, save, space)

BEAT = .75
LENGTH = 32*4*BEAT
# Left hand fundamental, cello, upper harmony. The descending bass
# changes the meaning of the same five notes at the top of the piece.
CHANGES = [
    (38,50,57,64,65), (34,46,53,60,69), (33,45,53,60,67), (31,43,50,60,64),
    (31,43,53,58,62), (34,46,53,57,65), (28,40,50,55,58), (33,45,52,58,61),
    (38,50,57,64,65), (36,48,53,57,64), (34,46,53,60,65), (33,45,52,57,62),
    (31,43,50,57,58), (29,41,48,57,64), (28,40,50,55,58), (33,45,52,58,61),
    (39,51,58,65,67), (38,50,53,57,65), (36,48,55,58,63), (34,46,53,60,62),
    (31,43,50,58,65), (33,45,52,57,64), (34,46,53,57,62), (33,45,55,58,61),
    (38,50,57,64,65), (34,46,53,60,69), (31,43,50,57,58), (33,45,55,58,61),
    (38,50,57,60,65), (36,48,53,57,64), (34,46,53,57,62), (33,45,52,58,62),
]
# Sixteenth position, written pitch, velocity out of 100. Space between
# questions leaves the material sounds in the foreground.
RIGHT = [
    "0:76:78 3:69:59 6:74:81 10:72:57 14:69:48",
    "2:65:54 7:64:43 12:62:58",
    "0:69:67 6:72:52 11:67:45",
    "4:64:41 6:67:47 14:62:34",
    "0:69:66 3:62:50 6:67:69 10:65:51",
    "2:62:56 9:60:38 12:57:45",
    "0:58:59 5:62:52 8:67:51 14:65:38",
    "2:64:69 5:61:47 10:57:46 15:69:31",
    "0:76:79 3:69:53 6:74:84 10:72:54 14:69:55",
    "1:65:51 6:64:57 10:60:47 14:65:52",
    "0:69:62 4:72:63 7:74:57 10:77:65",
    "2:76:78 6:74:52 11:69:43",
    "0:70:71 3:65:38 6:69:59 10:67:52",
    "0:64:47 6:60:55 9:57:38",
    "0:58:62 3:62:46 6:65:52 12:64:63",
    "1:61:42 6:57:41",
    "2:67:66 6:70:57 12:74:52",
    "1:76:65 5:77:47 10:69:45",
    "0:75:55 6:74:43 11:70:52",
    "0:65:58 2:67:43 8:62:52",
    "1:65:49 4:69:53 10:70:52 12:69:41",
    "0:64:57 3:69:44 6:72:58 11:76:67",
    "0:77:72 7:74:68 13:69:44",
    "1:70:64 4:67:49 10:61:48 14:64:56",
    "0:76:87 3:69:56 6:74:86 10:72:66 14:69:58",
    "2:65:60 7:64:57 12:62:56",
    "0:70:68 3:65:40 6:69:57 9:67:59 14:62:47",
    "1:61:66 7:64:53 10:69:56",
    "0:74:83 3:69:54 6:65:58 10:64:44",
    "1:60:44 7:57:40",
    "0:62:61 5:57:42 10:53:47",
    "2:52:42 8:57:49 13:64:37",
]
KINDS = ("felt", "cello", "viola", "vibes", "bass", "short", "heel", "rail", "brush", "wood")


def phrase():
    events=[]
    rng=np.random.default_rng(1759)
    for bar, (root,tenor,mid,alto,top) in enumerate(CHANGES):
        def play(layer, family, pos, key, amp, pan=0, variation=0):
            delay=rng.uniform(-.011,.009) if family not in ("heel","bass") else 0
            swing = .015 if pos%2==1 else 0
            at=round((bar*3 + pos*BEAT/4 + delay + swing) % LENGTH, 4)
            events.append((at,layer,family,key,round(amp,4),pan,variation))
        for ev in RIGHT[bar].split():
            pos,key,v=map(int,ev.split(":"))
            play(1,"felt",pos,key,.0015*v,.05+(key-68)*.014,bar%3-1)
        play(1,"felt",0,tenor,.064,-.19,0)
        if bar%4!=3:
            play(1,"felt",7,mid,.037,-.27,-1)
        if bar not in (3,7,15,19,31):
            play(1,"cello",-.92,tenor,.043,-.31,bar%3-1)
            play(1,"cello",-.56,mid,.026,.19,1)
        if bar%8 in (1,2,4,6) or 16<=bar<28:
            play(1,"viola",-1,alto,.032,.42,bar%3-1)
            play(1,"viola",-.36,top,.025,-.4,0)
        if bar in (1,5,9,13,17,21,25,29):
            play(1,"vibes",8,top+12,.035,-.54)
            play(1,"vibes",11,alto+12,.022,.54)
        # The third bar of each answer anticipates beat four.
        if bar!=31:
            play(2,"bass",0,root,.145,0,bar%2)
            if bar%4!=3:
                play(2,"bass",6,root+12,.055,0,2)
                play(2,"bass",10 if bar%4!=2 else 11,root,.10,0,1)
            for i,pos in enumerate([0,3,6,10,14] if bar%4!=3 else [0,6,10]):
                key=(tenor,mid,tenor,mid,alto-12)[i]
                play(2,"short",pos,key,[.087,.037,.061,.078,.045][i],-.19+.085*i,bar%3-1)
        if bar<30:
            for i,pos in enumerate([0,10] if bar%4!=3 else [0,7]):
                play(3,"heel",pos,0,.213 if i==0 else .142,0,bar%3)
            if bar%8 in (2,5,6):
                play(3,"heel",6,0,.086,0,2)
            # Let the backbeat drop out on each fourth answer.
            if bar%8 not in (3,7):
                play(3,"rail",8.065,0,.093 if bar%2 else .115,-.06,bar%4)
            else:
                play(3,"wood",9,0,.036,.22,2)
                play(3,"rail",11.082,0,.052,-.34,3)
            if bar%4==1:
                play(3,"rail",15,0,.041,.26,2)
            for i,pos in enumerate(([2,7,10,13,15] if bar%2 else [2,5,7,10,12,14])):
                if bar%8==7 and pos>=10:
                    break
                play(3,"brush",pos,0,[.038,.016,.032,.046,.021,.025][i],(-1)**i*.39,(i+bar)%3)
            # Two clock punches, with the reply in the other channel.
            play(3,"wood",4,0,.051,-.5,bar%3)
            play(3,"wood",5.22,0,.033,.58,1)
            if bar%4==2:
                for i,key in enumerate((top+12,alto+12,mid+12)):
                    play(3,"vibes",8+i*3,key,.039-i*.006,.24-i*.18)
    events.extend(window.answer(CHANGES))
    return sorted(events)


def create():
    events=phrase()
    data = [[int(round(t*1000)),layer,KINDS.index(fam)+1,key,int(amp*1000+.5)]
            for t,layer,fam,key,amp,_,_ in events]
    lines = ["-- Two Punches, One Minute. Generated by tools/audio/compose.py.",
             "-- Milliseconds, layer, instrument, MIDI note and level.", "return {"]
    lines.extend("\t{"+",".join(map(str,row))+"}," for row in data)
    (ROOT/"src/client/Arrangement.luau").write_text("\n".join(lines)+"\n}\n")
    window.render(events)
    state = np.zeros((round(RATE*LENGTH),2),dtype=np.float32)
    for layer, name in enumerate(("Room", "Motion", "Pressure"),1):
        track=np.zeros_like(state)
        for t,band,fam,key,amp,pan,v in events:
            if band!=layer:
                continue
            if fam=="bass":
                x = bass(key,[.88,.62,.26][v])
            elif key:
                x = acoustic(fam,key,v)
            else:
                x = drum(fam,v)
            put(track,x,t,amp,pan)
        wet = space(track,445+layer,[3.9,1.46,1.76][layer-1],[.52,.21,.26][layer-1],
                    [.5625,.375,.5625][layer-1],[.16,.074,.08][layer-1])
        # Separate the lowest octave. Wrap the filter warm-up over the seam.
        wet=filt(np.vstack((wet[-RATE:],wet)),37 if layer!=1 else 54,14500)[RATE:]
        x=master(wet,.85)
        save(name+".ogg",x)
        t = np.arange(len(x))/RATE
        if layer==1:
            q = np.ones_like(t)*.67
        elif layer==2:
            q = np.interp(t,[0,6,12,24,46,48,54,61,83,91],[0,0,.55,.61,.61,.09,.11,.65,.73,0])
        else:
            q = np.interp(t,[0,16,23,24,46.6,48,60,69,70,72,86,90],[0,0,.24,.61,.61,0,.09,.53,.31,.65,.66,0])
        state += x*q[:,None]
    state*=np.minimum(1,t/.06)[:,None]
    # Release the outstanding suspension only on the listening edition.
    end=np.zeros((12*RATE,2),np.float32)
    for at,key,gain in [(0,38,.125),(.03,53,.092),(.052,57,.076),(.12,64,.10),(.62,69,.12),
                        (1.16,74,.157),(1.9,72,.111),(2.6,69,.08),(3.72,65,.091),
                        (4.14,64,.058),(5.22,62,.138)]:
        put(end,acoustic("felt",key),at,gain,(key-60)*.015)
    for i,key in enumerate([50,57,65]):
        put(end,acoustic("cello",key),.046*i,.052,(i-1)*.42)
    put(end,acoustic("vibes",74),5.39,.044,.3)
    coda=space(end,330,3.7,.54,.5625,.11)
    # Crossfade a little of the loop under the first chord.
    release=np.vstack((state,state[:int(.44*RATE)]))
    fade(release,.66)
    master_track=np.vstack((release[:len(state)],coda))
    master_track[len(state):len(release)] += release[len(state):]
    save("Two Punches, One Minute.flac",master(fade(master_track,1.75),.91),DIST)


if __name__=="__main__":
    create()
