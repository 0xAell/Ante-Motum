"""Eight 32-bar parts for the Office of Hours, on the existing 80 BPM grid."""
import numpy as np

from compose import CHANGES, KINDS
from instruments import (RATE, ROOT, TAU, acoustic, drum, env, fade,
                         filt, master, noise, norm, put, save, space, time)
from locations import BALANCES, BANKS, FLOORS

SECONDS = 96


# The short figures change hands on each pass. Leave the last bar
# of the fourth phrase almost empty so the return is a choice, not a jolt.
def score(scene, seed):
    notes = []
    rng = np.random.default_rng(seed)
    for bar, chord in enumerate(CHANGES):
        root, low, mid, high, top = chord
        phrase, i = divmod(bar, 8)
        turn = i in (3, 7)
        lift = (1, .84, 1.09, .95)[phrase]

        def play(voice, sixteenth, pitch, gain, pan=0, variant=0):
            delay = rng.uniform(-.008, .012) if voice != "rail" else 0
            start = (bar*3 + sixteenth*.1875 + delay) % SECONDS
            notes.append((round(start, 5), voice, pitch, gain*lift, pan, variant))

        if scene == "gallery":
            # A two-note call, the interval widening each time the train returns.
            if i%2 == 0:
                a, b = [(mid+12, high+12), (high, top), (top, mid+12), (high+12, mid+12)][phrase]
                play("vibes", .1, a, .091, -.39)
                play("vibes", 3.94, b, .068, .36)
                play("viola", .44, high, .047, .19)
                if i == 4:
                    play("vibes", 9.95, top+12, .04, -.15)
            else:
                play("felt", 1.85, low, .094, -.24, -1)
                play("felt", 6.07, mid, .077, .06, -1)
                if not turn:
                    play("felt", 11.85, high, .054, .26, -1)
            if not turn:
                play("cello", -.6, low, .042, -.32)
        elif scene == "press":
            # The second impression arrives three sixteenths late, softer and up
            # an octave. The roller skips the copy at the end of each answer.
            motif = (low, mid, high) if phrase%2==0 else (mid, high, low)
            for j, pos in enumerate((0, 5.1, 10)):
                if turn and j==2:
                    break
                play("short", pos, motif[j]-12, .098-.014*j, -.25, j-1)
                play("felt", pos+3.02, motif[j], .086-.012*j, .38, -1)
            play("wood", 1.91, 0, .039, -.26, i%3)
            if i != 7:
                play("brush", 7.8, 0, .034, .3, 2)
                play("wood", 9.8, 0, .026, .33, (i+1)%3)
        elif scene == "lightwell":
            # A slow opening into the upper register. Overlap the viola entries.
            play("viola", -1, high, .046, -.32)
            if not turn:
                play("viola", 2.48, top, .034, .41, 1)
            arc = [(mid+12, top+12), (high+12, mid+12), (top, high+12), (top+12, high)][i%4]
            play("vibes", .15 if phrase<2 else 2, arc[0], .071, .31)
            if i != 7:
                play("felt", 5.85, mid+12, .057, -.23, -1)
                play("vibes", 9.97 if phrase!=2 else 12, arc[1], .062, -.46)
        elif scene == "eclipse":
            # Unison low strings split into a close pair above a heavy desk.
            play("cello", -.54, low-12, .072, -.16)
            if not turn:
                play("cello", 2.7, mid-12, .051, .28, -1)
            motif = (mid, low, root) if phrase<2 else (high, mid, low)
            for j, pos in enumerate((.01, 6.06, 10.05)):
                if turn and j>0:
                    break
                play("felt", pos, motif[j], (.105, .081, .067)[j], -.18+.15*j, -1)
            if not turn:
                play("short", 7.96, root, .064, .23, -1)
                play("wood", 8, 0, .02, -.39, 0)
        elif scene == "bindery":
            # Fingers on paper. The right hand opens from the middle of
            # a chord, like the leaves of a file lifting away from its spine.
            shapes = [(mid, high, top, high, mid), (high, mid, low, mid, top),
                      (mid, high, mid+12, top, high), (top, high, mid, high, low)]
            figure = shapes[(i+phrase)%4]
            for j, pos in enumerate((.08, 1.89, 4.22, 9.92, 12.91)):
                if turn and j>=3:
                    break
                play("felt", pos, figure[j], (.109, .075, .084, .061, .057)[j], -.3+j*.16, -1)
            if i%2==0:
                play("cello", -.7, low, .031, -.29)
                play("brush", 8.86, 0, .021, .32, 2)
        elif scene == "skyline":
            # The same shaft in three registers. The highest note falls
            # away on the next floor while a new low voice arrives below it.
            play("cello", -.92, low, .06, -.14)
            play("viola", 3.76, mid, .051, .25)
            if not turn:
                play("viola", 7.83, high, .043, -.33, -1)
                play("vibes", 12.19, (top if i<4 else mid+12), .051, .2)
            if i in (0, 4):
                play("felt", .21, high+12, .065, -.38, -1)
            if turn:
                play("vibes", 4.05, mid+12, .082, -.06)
                play("vibes", 6.21, mid, .055, .23)
        elif scene == "express":
            # The second bogie goes over the joint just after the first.
            for j, pos in enumerate((0, 3.06, 6, 10.03, 12.08)):
                if turn and j>2:
                    break
                key = (root, mid-12, low, root, high-12)[j]
                play("short", pos, key, (.115,.062,.081,.091,.062)[j], .2*(-1)**j, j%3-1)
            for pos in ((4,12) if i!=7 else (4,)):
                play("wood", pos, 0, .039, -.47, 2)
                play("rail", pos+.68, 0, .021, .47, 0)
            if i%2==0:
                play("viola", .7, high, .038, .31)
                play("felt", 7.82, top, .067, -.24, -1)
        else:
            # Three, three, two. The low key totals the columns and the
            # second hand comes down just ahead of the last stamp.
            for j, pos in enumerate((0, 3, 6, 8, 11, 14)):
                if turn and j>=3:
                    break
                pattern = (low, mid, high, low, top, mid) if phrase!=2 else (mid, high, top, mid, high, low)
                key=pattern[j]
                play("felt" if j%3 else "short", pos, key if j%3 else key-12,
                     (.094,.076,.057,.104,.078,.046)[j], .19*(j%3-1), -1)
            play("wood", 6.09, 0, .034, -.27, i%3)
            if i in (0,4,6):
                play("vibes", 9.96, mid+12, .052, .23)
    return sorted(notes)


def atmosphere(index, key, band, seconds=12):
    # Cross the head of a longer take back into its tail. No pressure
    # envelope here. These sounds belong to the building, not its clock.
    rng = np.random.default_rng(1517+index)
    t = time(seconds+2)
    lo, hi = band
    floor = noise(t,rng,lo,hi)*.33 + noise(t,rng,70,228)*.58
    floor *= .78 + .1*np.cos(TAU*t/(3.4+.31*index))
    motor = (98, 146.83, 220, 73.42, 110, 82.41, 98, 146.83)[index]
    floor += .18*np.sin(TAU*motor*t + .43*np.sin(.83*t))
    if key == "bindery" or key == "press":
        for pos in (2.3, 6.16, 10.42):
            u = np.maximum(0, t-pos)
            floor += noise(t,rng,680,3650)*env(u,.047,.21)*.83
    if key == "gallery" or key == "express":
        floor += noise(t,rng,100,384)*np.exp(-((t-7.6)/2.08)**2)*.51
    if key == "lightwell" or key == "skyline":
        floor += noise(t,rng,325,730)*(.19+.12*np.sin(.71*t))
    window=np.linspace(0, TAU/4, 2*RATE)
    floor[:len(window)] = floor[:len(window)]*np.sin(window)+floor[-len(window):]*np.cos(window)
    tile = floor[:-len(window)]
    return np.tile(tile/np.std(tile), SECONDS//seconds).astype(np.float32)


def render(index, spec, notes):
    scene, name, _, seconds, send, band, _ = spec
    dry=np.zeros((SECONDS*RATE,2),dtype=np.float32)
    for at,voice,key,gain,pan,variant in notes:
        x=acoustic(voice,key,variant) if key else drum(voice,variant)
        put(dry,x,at,gain,pan)
        if scene=="lightwell" and voice=="vibes":
            put(dry,fade(x[::-1].copy(),.24),at-len(x)/RATE,.32*gain,-pan)
    wet=space(dry,525+index*2,seconds,send,.5625 if scene in ("lightwell","gallery") else 0,.122)
    mono=wet.mean(axis=1)
    mono=filt(np.concatenate((mono[-RATE:],mono)),49,9200)[RATE:]
    mono=master(mono,.81)
    # Keep the air audible in the rests, well below the nearest voice.
    body=mono+atmosphere(index,scene,band)*.018
    pcm=norm(body,.82).astype(np.float32)
    print(name, len(notes), "notes", round(float(pcm.std()),3), "RMS", flush=True)
    return pcm


def create():
    levels=",".join(map(str,BALANCES))
    lines=["-- Generated by tools/audio/floors.py. Bank, slot, scene and air speed.",
           "return {", "\tbalances={"+levels+"},", "\tlocations={"]
    parts=[]
    for i,spec in enumerate(FLOORS):
        scene=spec[0]
        lines.append(f'\t\t{{"{BANKS[i//4]}",{i%4},"{scene}",{spec[-1]}}},')
        notes=score(scene,908+i)
        for t,voice,key,gain,_,_ in notes:
            parts.append((min(95999,round(t*1000)),i+5,KINDS.index(voice)+1,key,round(gain*1000)))
        if i%4==0:
            bank=[]
        bank.append(render(i,spec,notes))
        if i%4==3:
            save(BANKS[i//4]+".ogg",np.concatenate(bank))
    lines.extend(["\t},","\tparts={"])
    lines.extend("\t\t{"+",".join(map(str,e))+"}," for e in sorted(parts))
    lines.extend(["\t},","}"])
    (ROOT/"src/client/Departments.luau").write_text("\n".join(lines)+"\n")


if __name__=="__main__":
    create()
