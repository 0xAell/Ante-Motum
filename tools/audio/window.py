"""The Other Window. A second, slower line over the harmony of the shift."""
from instruments import DIST, RATE, acoustic, drum, fade, filt, master, np, put, save, space

# The five notes of the time clock played backwards. Each clerk leaves space
# for the other. The second half takes the reply down an octave to the piano.
REPLIES = [
    [(0,69),(5,72),(12,74)], [(3,69),(10,76)], [(4,72),(9,69)], [(6,67)],
    [(0,65),(6,69)], [(1,70),(11,65)], [(4,64),(9,62)], [(1,61),(12,57)],
    [(1,69),(5,72),(12,74)], [(4,69),(11,76)], [(2,77),(9,74)], [(3,72)],
    [(0,70),(6,67),(11,65)], [(2,64),(7,60)], [(4,58),(10,62)], [(3,61)],
    [(0,67),(4,70),(11,74)], [(2,69),(8,65)], [(1,63),(10,67)], [(5,62)],
    [(0,65),(8,69)], [(1,72),(7,76)], [(6,74),(11,70)], [(0,69),(9,67)],
    [(0,69),(5,72),(12,74)], [(3,69),(10,76)], [(1,77),(8,74)], [(6,73)],
    [(2,74),(7,69),(11,65)], [(5,64),(12,60)], [(2,62),(10,57)], [(3,52)],
]


def answer(changes):
    rng=np.random.default_rng(1800)
    for i, ((root,tenor,mid,alto,top),melody) in enumerate(zip(changes,REPLIES,strict=True)):
        def note(family,pos,key,amp,pan,variant=0):
            start=(i*3+pos*.1875+rng.uniform(-.009,.014))%96
            return (round(start,4),4,family,key,amp,pan,variant)
        side = .4 if i%4 in (1,2) else -.4
        if i%8!=7:
            yield note("felt",-.09,root+12,.055,-.24,-1)
            yield note("felt",.25,mid,.034,-.24,-1)
        if i%4 in (0,2):
            yield note("cello",-1.22,tenor,.046,-.17)
            yield note("viola",-1.05,alto,.023,.26)
        if i in (5,6,12,13,16,17,22,26,28,30):
            yield note("viola",.64,top,.024,.36)
        for j,(beat,key) in enumerate(melody):
            muted=12<=i<22
            family="felt" if muted or j==1 else "vibes"
            amp=(.077 if family=="vibes" else .095)*[1,.76,.86][j]
            yield note(family,beat,key,amp,side,-1)
            if j==0 and i%4==0:
                yield note("felt",beat+.19,key-12,.044,-side,-1)
        if i%4==1 and i<28:
            yield note("wood",13,0,.014,-.54,1)
            yield note("wood",14.21,0,.010,.57,2)


def render(events):
    track=np.zeros((96*RATE,2),dtype=np.float32)
    for at,layer,family,key,gain,pan,variant in events:
        if layer==4:
            x=acoustic(family,key,variant) if key else drum(family,variant)
            put(track,x,at,gain,pan)
    # The glass answers just before the clerk on the other side speaks.
    for i,key in [(0,69),(8,69),(16,67),(24,69),(28,74)]:
        x=acoustic("vibes",key)[::-1].copy()
        put(track,fade(x,.23),3*i-len(x)/RATE,.045,.12)
    wet=space(track,716,4.25,.57,.75,.125)
    wet=filt(np.vstack((wet[-RATE:],wet)),56,10400)[RATE:]
    # The window plays like a single source in the game. Keep the wide
    # performance and the final cadence on the listening edition.
    save("Window.ogg",master(wet.mean(axis=1),.83))
    coda=np.zeros((12*RATE,2),dtype=np.float32)
    for at,key,gain in [(0,50,.062),(.04,57,.039),(.08,65,.038),(.13,69,.067),(.67,72,.044),
                        (1.29,74,.068),(2.83,69,.054),(3.94,64,.04),(5.18,62,.049)]:
        put(coda,acoustic("felt",key,-1),at,gain,-.18)
    put(coda,acoustic("vibes",74),1.33,.048,.32)
    put(coda,acoustic("cello",50),0,.037,-.1)
    put(coda,acoustic("vibes",62),5.34,.027,.16)
    song=np.vstack((fade(wet,.48),space(coda,712,4.26,.64,.75,.076)))
    song*=np.minimum(1,np.arange(len(song))/(RATE*.035))[:,None]
    save("The Other Window.flac",master(fade(song,1.91),.87),DIST)
