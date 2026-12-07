"""Before the Ink Dries — an original score for Ante Motum, composed and orchestrated by Codex.

Render with Python 3, NumPy and FFmpeg. The game assets go to public/music. Use
--lossless PATH for a 24-bit FLAC of the uninterrupted suite.
"""

import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile

import numpy as np
from synth import Desk, RATE, TAIL

ROOT = Path(__file__).resolve().parents[1]
CUES = json.loads(Path(__file__).with_name('cues.json').read_text())
TITLE = 'Before the Ink Dries'

# Each entry gives the onset in quarter-note beats, written pitch, length, and touch.
# The two-bar signature stamped on the drawings. The fifth leaps, the semitone catches.
INK = [(0, 'D4', 1.16, 1), (1.5, 'A4', 1.04, .84), (3, 'Bb4', .77, .98),
       (4, 'F4', 2.04, .91), (6.5, 'E4', 1.12, .76)]
PALM = [(0, 'E4', .84, .91), (1, 'F4', .43, .77), (1.5, 'Bb4', 1.19, 1),
        (3, 'A4', .41, .88), (3.5, 'D4', 2.61, .97)]
DAY = [(0, 'D4', .87, 1), (1, 'A4', .66, .78), (2, 'B4', .90, .94),
       (3, 'F#4', 1.69, .90), (5, 'E4', .77, .76)]


def line(desk, patch, bar, notes, level, pan=0, room=.23, echo=0):
    for beat, pitch, length, touch in notes:
        desk.note(patch, bar, beat, pitch, length, level * touch, pan, room, echo)


def voicing(desk, bar, notes, beats, level, patch='bow'):
    pans = [-.66, .25, -.30, .69]
    for i, pitch in enumerate(notes.split()):
        desk.note(patch, bar, i * .025, pitch, beats - i * .045, level * (1 - .075 * i), pans[i], .25)


def night_shift(d):
    # The upper E hangs across changes of bass like a light left on in the drawing office.
    changes = [('D2', 'A3 D4 F4 E5'), ('Bb1', 'A3 D4 F4 E5'), ('G2', 'Bb3 D4 F4 A4'),
               ('C2', 'G3 D4 E4 Bb4'), ('Bb1', 'A3 D4 F4 C5'), ('A1', 'G3 D4 E4 Bb4')]
    for i, (root, notes) in enumerate(changes):
        bar = i * 2
        d.note('bass', bar, .05, root, 5.9, .27, -.05, .12)
        voicing(d, bar, notes, 7.05, .105 if i else .082)
        # Platen, carriage, escapement. Leave the last beat of the second bar empty.
        for beat, drum, gain, pan in [(0, 'tock', .12, -.31), (1.5, 'tick', .079, .40),
                                      (3, 'tick', .10, -.10), (4.5, 'tock', .08, -.35), (6, 'tick', .07, .47)]:
            d.hit(drum, bar, beat, gain, pan, .22)
    line(d, 'felt', 0, INK, .59, -.14, .29, .10)
    line(d, 'tine', 2, [(0, 'A4', 1.7, .73), (2.5, 'C5', .8, .81), (4.5, 'A4', .82, .63),
                         (6, 'G4', 1.2, .74)], .31, .39, .28)
    line(d, 'felt', 4, [(0, 'G3', 1.4, .91), (1.5, 'D4', 1.4, .83), (3, 'F4', .8, 1),
                         (4.25, 'A4', 2, .91), (6.75, 'G4', .72, .72)], .54, -.19)
    line(d, 'reed', 5, [(2, 'D5', 1.65, .72), (4, 'C5', 2.7, .91), (7, 'G4', 1.70, .7)], .28, .20, .35)
    line(d, 'felt', 8, INK, .50, -.13, .28, .12)
    line(d, 'tine', 9, [(0, 'D5', 2, .84), (3, 'C5', .73, .72), (4, 'Bb4', 1.9, .86),
                         (6.5, 'A4', 1.0, .78)], .24, .51, .30)
    line(d, 'felt', 10, [(0, 'C#4', 1.85, .95), (2.5, 'E4', 1.2, .75), (5, 'A3', 2.05, .78)], .48, -.14)


# Roots, fifths and deliberately open voicings for the three roof sections.
ROOF_CHANGES = [
    ('D2', 'A2', 'A3 D4 E4 F4'), ('Bb1', 'F2', 'A3 D4 E4 F4'),
    ('G1', 'D2', 'Bb3 D4 F4 A4'), ('A1', 'E2', 'G3 C#4 E4 Bb4'),
    ('F2', 'C3', 'A3 C4 E4 G4'), ('C2', 'G2', 'G3 D4 E4 A4'),
    ('Eb2', 'Bb2', 'G3 D4 F4 Bb4'), ('A1', 'E2', 'G3 C#4 E4 A4'),
    ('D2', 'A2', 'A3 D4 F4 A4'), ('Bb1', 'F2', 'A3 D4 E4 C5'),
    ('G1', 'D2', 'Bb3 D4 F4 A4'), ('A1', 'E2', 'G3 C#4 E4 Bb4'),
]


def pirate_current(base, pulse):
    for i, (root, fifth, chord) in enumerate(ROOF_CHANGES):
        bar = 2 * i
        voicing(base, bar, chord, 7.4, .12 if i < 4 else .14)
        for j in range(2):
            b = bar + j
            base.note('bass', b, 0, root, 1.31, .40, 0, .045)
            base.note('bass', b, 1.52, fifth, .40 if j else .77, .25, 0, .055)
            base.note('bass', b, 2.76 if j else 3, root, .76 if j else .55, .32, 0, .06)
            if j and i % 2:
                base.note('bass', b, 3.54, fifth, .31, .20, 0, .04)
            # The motor stem shares the exact downbeat with the held pad at any movement speed.
            for at, gain in [(0, .68), (1.5, .30 if j else .39), (2.75 if j else 3, .44)]:
                pulse.hit('kick', b, at, gain, 0, .035)
            pulse.hit('press', b, 1.025, .31, .09, .24)
            pulse.hit('press', b, 3.025, .39, -.09, .22)
            if b % 4 == 3:
                pulse.hit('press', b, 3.78, .12, .28, .30)
            for step in range(8):
                if (step + b) % 7 == 0:
                    continue
                at = step * .5 + (.024 if step % 2 else 0)
                pulse.hit('hat', b, at, .056 + (.084 if step in (2, 6) else .03 if step % 2 else 0),
                          -.32 if step % 2 else .36, .10)
            notes = chord.split()
            for at, idx, gain in [(0.5, 0, .14), (1.77, 2, .095), (2.5, 1, .14), (3.52, 3, .12)]:
                if i in (4, 5) and idx == 2:
                    continue
                pulse.note('tine', b, at, notes[idx], .19, gain, -.42 if idx % 2 else .39, .16, .13)
        if i in (3, 7, 11):
            pulse.hit('steam', bar + 1, 2.15, .22, .37, .25)
    line(base, 'reed', 0, INK, .49, .07, .20, .24)
    line(base, 'reed', 2, [(0, 'F4', .70, .77), (1, 'G4', .42, .72), (1.5, 'A4', 1.4, .92),
                           (3.5, 'C5', 1.28, 1), (5.5, 'A4', 1.52, .86)], .48, .05, .23, .24)
    line(base, 'felt', 4, [(0, 'D5', .6, .91), (1.5, 'A4', .45, .79), (2.75, 'G4', 1.1, .89),
                           (4.5, 'F4', 1.28, .82), (6.5, 'D4', .64, .82)], .47, -.30, .21, .22)
    line(base, 'reed', 6, [(0, 'E4', 2.2, .81), (2.75, 'G4', .61, .82), (3.5, 'Bb4', 1.78, 1),
                           (6, 'A4', .85, .92), (7.25, 'C5', .47, .71)], .47, .08, .23, .26)
    # The pirate station breaks out into a higher register over F major and E-flat major.
    line(base, 'reed', 8, [(0, 'C5', 2.63, .98), (3, 'D5', .80, .90), (4, 'A4', 2.46, .88),
                           (7, 'G4', .8, .73), (8, 'E5', 2.58, 1), (11, 'D5', .85, .86),
                           (12, 'G4', 2.08, .86), (14.5, 'A4', 1.04, .76)], .48, .09, .25, .22)
    line(base, 'tine', 9, [(1, 'F5', .53, .72), (2, 'E5', .7, .63), (6, 'C5', .89, .79)], .23, -.48, .28)
    line(base, 'reed', 12, [(0, 'Bb4', 1.92, .92), (2.5, 'D5', .90, .92), (4, 'F5', 1.9, 1),
                            (6.5, 'Eb5', .8, .90), (8, 'E5', 1.68, .94), (10, 'C#5', 1.10, .80),
                            (12, 'A4', 2.45, .88)], .46, .13, .24, .24)
    line(base, 'felt', 16, INK, .55, -.24, .21, .20)
    line(base, 'reed', 16, [(0, 'A4', 2.7, .81), (3.5, 'D5', 2.1, .90), (6, 'C5', 1.43, .80)], .35, .23, .27)
    line(base, 'reed', 18, [(0, 'F4', .75, .85), (1.5, 'Bb4', 1.13, .90), (3, 'A4', .82, .82),
                            (4, 'D5', 2.18, 1), (6.5, 'C5', .75, .81)], .48, .05, .24, .24)
    line(base, 'felt', 20, [(0, 'G4', .88, 1), (1.5, 'D5', .72, .82), (3, 'F5', 1.43, .92),
                            (5, 'D5', .84, .81), (6.5, 'Bb4', 1.0, .80)], .49, -.22, .22, .19)
    line(base, 'reed', 22, [(0, 'E5', 1.42, .91), (1.75, 'C#5', 1.02, .85), (3.5, 'A4', 1.3, .92),
                            (5.25, 'G4', .67, .72), (6.5, 'E4', .68, .74)], .46, .08, .26, .23)


def clock_with_fingers(d):
    roots = ['D2','D2','Eb2','A1','C2','G1','Eb2','A1']
    upper = ['A3 D4 Eb4 A4','A3 C4 E4 Bb4','Bb3 D4 F4 A4','G3 C#4 E4 Bb4',
             'G3 Bb3 D4 E4','D3 G3 Bb3 E4','G3 Bb3 D4 A4','E3 G3 C#4 Bb4']
    for i, (root, chord) in enumerate(zip(roots, upper)):
        bar = i * 2
        voicing(d, bar, chord, 5.95, .125)
        for b in [bar, bar + 1]:
            for at, length, gain in [(0, 1.22, .47), (1.5, .68, .28), (2.5, .70, .36)]:
                d.note('bass', b, at, root, length, gain, 0, .11)
                d.hit('tock', b, at, gain * .44, -.38 if at == 1.5 else .41, .42)
            d.hit('kick', b, 0, .43, 0, .12)
            d.hit('press', b, 2.52, .18 if b % 2 else .33, -.31, .41)
            if b % 2:
                d.hit('tick', b, 3.03, .14, .60, .50)
        if i in (2, 5, 7):
            d.hit('steam', bar + 1, 1.25, .24, -.27, .37)
    for bar in (0, 8):
        line(d, 'pipe', bar, PALM, .51, -.12, .35, .13)
    line(d, 'tine', 2, [(0, 'E5', 1.18, .91), (1.5, 'F5', .54, .73), (2.5, 'Bb4', .72, 1),
                       (3.5, 'A4', 1.10, .82), (5.5, 'D4', 1.08, .87)], .39, .41, .38, .20)
    line(d, 'pipe', 4, [(0, 'Eb4', 2.15, .90), (2.5, 'G4', .76, .87), (3.5, 'D5', 1.85, 1),
                        (5.75, 'Bb4', 1.08, .82), (7, 'A4', 2.22, .92), (9.5, 'E4', .73, .74),
                        (10.5, 'C#4', 2.70, .85)], .48, -.10, .34, .11)
    line(d, 'tine', 9, [(0, 'D5', 1.2, .85), (1.5, 'Eb5', .83, .9), (3, 'F5', .47, .76),
                         (4.5, 'D5', .82, .78)], .32, .43, .34, .22)
    line(d, 'pipe', 10, [(0, 'G3', 1.16, .8), (1.5, 'D4', .72, .88), (2.5, 'E4', .91, .87),
                         (3.5, 'Bb4', 2.34, 1), (6, 'A4', .77, .80)], .46, -.10, .35)
    line(d, 'pipe', 12, PALM, .54, -.12, .34, .14)
    line(d, 'tine', 14, [(0, 'Bb4', .80, 1), (1, 'A4', .44, .78), (1.5, 'E4', .81, .86),
                          (2.5, 'C#4', .72, .82), (3.5, 'A3', 1.82, .94), (6, 'E4', .54, .67)], .43, .35, .38)


def daylight(d):
    changes = [('D2','A3 B3 F#4 E5'),('B1','A3 D4 F#4 B4'),('G2','D4 F#4 A4 B4'),
               ('E2','G3 D4 E4 B4'),('G2','B3 D4 F#4 A4'),('A1','A3 D4 E4 B4')]
    for i, (root, chord) in enumerate(changes):
        bar = 2 * i
        d.note('bow', bar, 0, root, 4.7, .32, -.14, .24)
        voicing(d, bar, chord, 5.28, .095)
        d.note('felt', bar, .08, chord.split()[0], 1.3, .27, -.44, .2)
        d.note('felt', bar + 1, 1.07, chord.split()[2], .97, .20, .34, .25)
    line(d, 'felt', 0, DAY, .58, -.12, .30)
    line(d, 'reed', 2, [(0, 'F#4', 1.36, .81), (1.5, 'A4', 1.14, .85), (3, 'D5', 1.77, 1),
                        (5, 'B4', .77, .74)], .32, .22, .32)
    line(d, 'felt', 4, [(0, 'G4', 1.32, .91), (1.5, 'A4', .76, .78), (2.5, 'B4', .45, .8),
                        (3, 'A4', 1.48, .87), (5, 'F#4', .74, .78)], .52, -.15, .28)
    line(d, 'felt', 6, [(0, 'E4', 1.35, .91), (1.5, 'G4', .93, .83), (3, 'B4', 1.67, .97),
                        (5, 'A4', .66, .76)], .50, -.15, .28)
    line(d, 'reed', 8, DAY, .34, .22, .32)
    line(d, 'tine', 9, [(0, 'B5', 1.7, .75), (2, 'A5', .80, .76), (4, 'E5', 1.15, .78)], .23, -.46, .36)
    line(d, 'felt', 10, [(0, 'E4', 1.55, .83), (2, 'D4', .83, .77), (3, 'A3', 1.4, .78),
                         (5, 'C#4', .62, .66)], .49, -.10, .28)


def clock_out(d):
    voicing(d, 0, 'G3 D4 F#4 B4', 4.63, .094)
    d.note('bow', 0, .02, 'G2', 3.25, .27, -.17, .25)
    line(d, 'felt', 0, DAY, .54, -.12, .28)
    voicing(d, 2, 'A3 D4 F#4 B4', 3.02, .115)
    d.note('felt', 2, 0, 'D2', 3.78, .51, -.15, .24)
    line(d, 'felt', 2, [(0.08, 'A3', 2.9, .62), (.16, 'E4', 2.4, .61), (.25, 'F#4', 2.7, .75),
                        (1.5, 'A4', 1.42, .71), (3, 'D5', 1.97, .91)], .49, .12, .35)
    d.note('tine', 3, .028, 'D6', 1.43, .16, -.32, .45)


def game_loop(linear, length):
    loop = linear[:length].copy()
    tail = linear[length:].copy()
    tail[-4800:] *= np.linspace(1, 0, 4800)[:, None]
    loop[:len(tail)] += tail
    return loop


def encode(samples, path, metadata, chapters=None):
    command = [
        'ffmpeg', '-nostdin', '-hide_banner', '-loglevel', 'error', '-y',
        '-f', 'f32le', '-ar', str(RATE), '-ac', '2', '-i', 'pipe:0',
    ]
    if chapters:
        command += [
            '-f', 'ffmetadata', '-i', str(chapters), '-i', str(ROOT / 'public/art/first-machine.webp'),
            '-map', '0:a', '-map', '2:v:0', '-map_chapters', '1', '-c:v', 'mjpeg', '-q:v', '3',
            '-disposition:v:0', 'attached_pic', '-metadata:s:v', 'comment=Cover (front)',
        ]
    for key, value in metadata.items():
        command += ['-metadata', f'{key}={value}']
    if path.suffix == '.flac':
        command += ['-c:a', 'flac', '-sample_fmt', 's32', '-bits_per_raw_sample', '24']
    else:
        command += ['-c:a', 'libmp3lame', '-q:a', '2' if chapters else '4', '-id3v2_version', '3', '-write_xing', '1']
    subprocess.run([*command, str(path)], input=samples.astype('<f4', copy=False).tobytes(), check=True)


def recording(path, frames):
    return {
        'file': path.name,
        'seconds': round(frames / RATE, 6),
        'sha256': hashlib.sha256(path.read_bytes()).hexdigest(),
    }


def render(lossless):
    folder = ROOT / 'public/music'
    folder.mkdir(exist_ok=True)
    # Each movement has its own room decay and mix level.
    studio = {
        'foundry': (night_shift, .33, .099),
        'roofs': (pirate_current, .32, .146),
        'core': (clock_with_fingers, .45, .128),
        'return': (daylight, .40, .102),
        'coda': (clock_out, .45, .087),
    }
    metadata = {'artist': 'Codex', 'composer': 'Codex', 'album': 'Ante Motum — The First Machine', 'genre': 'Soundtrack'}
    movements, files, marks = [], [], []
    cursor = 0
    for i, (zone, cue) in enumerate((key, CUES[key]) for key in studio):
        arrange, decay, rms = studio[zone]
        desks = [Desk(cue, 2026 + i * 163, decay)]
        if 'rhythm' in cue:
            desks.append(Desk(cue, 2189, decay))
        arrange(*desks)
        stems = [desk.mix() for desk in desks]
        frames = desks[0].frames
        total = sum(stems)
        # One gain for both rooftop stems preserves their balance during adaptive playback.
        gain = min(rms / np.sqrt(np.mean(total[:frames] ** 2)), .76 / np.max(np.abs(total)))
        for stem, filename in zip(stems, [cue['track'], cue.get('rhythm')]):
            loop = stem if cue.get('ending') else game_loop(stem, frames)
            path = folder / filename
            title = cue['title'] + (' — rhythm' if filename == cue.get('rhythm') else '')
            encode(loop * gain, path, {**metadata, 'title': title})
            files.append(recording(path, len(loop)))
        movements.append((cursor, total * gain))
        marks.append((cursor, cue['title']))
        cursor += frames

    # Let each room's natural decay overlap the opening of the next movement.
    suite = np.zeros((cursor + round(TAIL * RATE), 2), dtype=np.float32)
    for start, movement in movements:
        suite[start:start + len(movement)] += movement
    suite[-RATE:] *= np.linspace(1, 0, RATE)[:, None]
    suite *= min(1.16, .87 / np.max(np.abs(suite)))
    path = folder / 'before-the-ink-dries.mp3'
    with tempfile.TemporaryDirectory() as tmp:
        chapters = Path(tmp) / 'chapters.txt'
        with chapters.open('w') as chapter_file:
            chapter_file.write(';FFMETADATA1\n')
            ends = [start for start, _ in marks[1:]] + [len(suite)]
            for (start, title), end in zip(marks, ends):
                chapter_file.write(f'[CHAPTER]\nTIMEBASE=1/1000\nSTART={round(start / RATE * 1000)}\n')
                chapter_file.write(f'END={round(end / RATE * 1000)}\ntitle={title}\n')
        encode(suite, path, {**metadata, 'title': TITLE}, chapters)
        if lossless:
            encode(suite, lossless, {**metadata, 'title': TITLE}, chapters)
    files.append(recording(path, len(suite)))

    manifest_path = ROOT / 'media-provenance.json'
    manifest = json.loads(manifest_path.read_text())
    foundry_files = manifest.get('bell_foundry_score', {}).get('recordings', [])
    manifest['music'] = {
        'title': TITLE, 'composer': 'Codex', 'score': 'music/before_the_ink_dries.py',
        'instruments': 'music/synth.py', 'sample_rate': RATE, 'files': files + foundry_files,
    }
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + '\n')
    for file in files:
        print(f"{file['seconds']:8.3f} s   {file['file']}")


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--lossless', type=Path)
    render(parser.parse_args().lossless)
