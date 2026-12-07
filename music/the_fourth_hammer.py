"""Compose and render the two sample-aligned Bell Foundry stems and a stereo performance."""
import argparse
import json
from pathlib import Path

import numpy as np
from before_the_ink_dries import CUES, ROOT, encode, game_loop, recording
from synth import Desk, RATE, TAU, frequency

# D Dorian. Each bar carries the press on all four quarters. The pick-up on 3-and
# returns in a different register in the bridge and in augmentation at the last gate.
CHANGES = [
    ('D2', 'A2', ('D3', 'F3', 'A3', 'E4')), ('D2', 'C3', ('D3', 'G3', 'A3', 'C4')),
    ('G2', 'D3', ('G3', 'B3', 'D4', 'A4')), ('C2', 'G2', ('C3', 'G3', 'B3', 'E4')),
    ('Bb1', 'F2', ('Bb2', 'F3', 'A3', 'D4')), ('A1', 'E2', ('A2', 'E3', 'G3', 'C4')),
    ('G2', 'D3', ('G3', 'B3', 'D4', 'F4')), ('A1', 'E2', ('A2', 'E3', 'G3', 'C#4')),
]
CALL = [
    [(0,'D5',.72),(1.5,'A4',.38),(2.25,'C5',.48),(3.5,'E5',.45)],
    [(0,'F5',1.31),(1.75,'E5',.29),(2.5,'C5',.72)],
    [(.5,'B4',.7),(1.5,'D5',.4),(2.25,'A5',.9)],
    [(0,'G5',.63),(1,'E5',.84),(2.75,'B4',.7)],
    [(0,'D5',.92),(1.5,'F5',.59),(2.75,'A5',.92)],
    [(.5,'G5',.57),(1.5,'E5',.64),(2.75,'C5',.56),(3.5,'A4',.31)],
    [(0,'B4',.55),(1,'D5',.85),(2.5,'F5',.88)],
    [(0,'E5',1.44),(2,'C#5',.52),(3.5,'A4',.43)],
]
BRIDGE = [('A4','E5'),('C5','G4'),('B4','D5'),('E5','B4'),
          ('F4','D5'),('E4','G4'),('B4','F5'),('C#5','E5')]


def cast_bell(note):
    t = np.arange(round(1.65 * RATE)) / RATE
    ph = TAU * frequency(note) * t
    signal = sum(level * np.sin(ratio * ph) * np.exp(-t * rate)
                 for ratio, level, rate in [(0.5,.32,2.8),(1,.68,2.2),(1.19,.18,4),
                                             (2,.33,3.7),(2.73,.16,6.5),(4.09,.11,9.8)])
    return (signal * (1-np.exp(-t*950))).astype(np.float32)


def arrange(base, drive):
    for bar in range(32):
        phrase, i = divmod(bar, 8)
        root, fifth, chord = CHANGES[i]
        for beat in range(4):
            base.hit('kick',bar,beat,.78 if beat == 0 else .62,0,.035)
            base.hit('tock' if beat == 0 else 'tick',bar,beat,.21 if beat == 0 else .115,-.16,.13)
            if beat % 2: base.hit('press',bar,beat,.44,.13,.18)
            base.hit('hat',bar,beat+.5,.19 if beat%2 else .14,.33,.08)
            drive.hit('tock',bar,beat+.75,.14 if beat%2 else .10,-.51,.19)
            if phrase != 2:
                drive.hit('hat',bar,beat+.25,.12,.55,.05)
        for beat, pitch, length in [(0,root,.66),(.875,root,.22),(1.5,fifth,.32),(2,root,.58),
                                    (2.75,root,.27),(3.5,fifth,.37)]:
            base.note('bass',bar,beat,pitch,length,.63,0,.045)
        for j, pitch in enumerate(chord):
            base.note('bow',bar,.03*j,pitch,3.32,.095,[-.53,.35,-.24,.55][j],.32)
        if phrase in (0, 1, 3):
            for beat,pitch,length in CALL[i]:
                base.note('reed' if phrase==3 else 'tine',bar,beat,pitch,length,
                          .35 if phrase==3 else .42,-.12,.25,.23)
                if phrase==3: base.note('tine',bar,beat,pitch,length*.6,.22,.36,.18)
        else:
            low,high = BRIDGE[i]
            base.note('pipe',bar,.05,low,1.71,.37,-.16,.27)
            base.place(cast_bell(high),(bar*4+2)*base.beat,.38,.38,.30)
        if phrase!=2:
            for j, beat in enumerate([.25,1.25,1.75,2.5,3.25,3.75]):
                drive.note('felt',bar,beat,chord[(i+j)%4],.23,.25,-.33 if j%2 else .35,.16)
        if i in (0,4): base.place(cast_bell(chord[-1]),bar*4*base.beat,.34,.25,.37)
        if i in (3,7):
            base.hit('steam',bar,2.65,.28,-.35,.21)
            for j,beat in enumerate([3.25,3.5,3.75]):
                drive.hit('press',bar,beat,.14+.05*j,.18*j-.2,.19)


def render(lossless=None):
    cue=CUES['bells']
    base,drive=Desk(cue,8972,.29),Desk(cue,5339,.21)
    arrange(base,drive)
    stems=[game_loop(d.mix(),d.frames) for d in (base,drive)]
    mix=stems[0]+stems[1]
    gain=min(.17/np.sqrt(np.mean(mix**2)),.87/max(np.max(np.abs(s)) for s in [*stems,mix]))
    folder=ROOT/'public/music'
    metadata={'artist':'Codex','composer':'Codex','album':'Ante Motum — The Bell Foundry','genre':'Soundtrack'}
    files=[]
    for audio,name,title in [(stems[0],cue['track'],'The Fourth Hammer'),(stems[1],cue['rhythm'],'The Fourth Hammer — Flywheels'),
                             (mix,'the-fourth-hammer-mix.mp3','The Fourth Hammer — Full mix')]:
        path=folder/name
        encode(audio*gain,path,{**metadata,'title':title})
        files.append(recording(path,len(audio)))
    if lossless: encode(mix*gain,lossless,{**metadata,'title':'The Fourth Hammer'})
    path=ROOT/'media-provenance.json'
    manifest=json.loads(path.read_text())
    manifest['bell_foundry_score']={'title':cue['title'],'score':'music/the_fourth_hammer.py','composer':'Codex','recordings':files}
    manifest['music']['files']=[f for f in manifest['music']['files'] if f['file'] not in [x['file'] for x in files]]+files
    path.write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
    print(f'{len(mix)/RATE:.1f} seconds per stem, peak {np.max(np.abs(mix))*gain:.3f}, RMS {np.sqrt(np.mean(mix**2))*gain:.3f}')


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--lossless',type=Path)
    render(parser.parse_args().lossless)
