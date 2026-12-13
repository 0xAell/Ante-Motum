"""Direct the Office of Hours cast locally and print one region-addressed mono master."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import subprocess

import numpy as np
from scipy import signal
import soundfile as sf
import pyloudnorm as pyln

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / "dist" / "voices"
MODELS = {
    "kokoro-v1.0.onnx": "7d5df8ecf7d4b1878015a32686053fd0eebe2bc377234608764cc0ef3636a6c5",
    "voices-v1.0.bin": "bca610b8308e8d99f32e6fe4197e7ec01679264efed0cac9140fe9c29f1fbf7d",
}
RATE = 48000
MS = RATE // 1000
METER = pyln.Meter(RATE)
# Blends are applied to the model's style vectors, before inference. Nobody's
# voice is recorded. A numbered copy keeps the same actor, even over the phone.
# name, diction, base tempo, colour in cents, style weights
CAST = {
    1: ("Mara", "en-gb", 1.035,  12, {"bf_emma": .63, "bf_alice": .21, "af_heart": .16}),
    2: ("Ivo",  "en-us", 1.015,  23, {"am_puck": .62, "am_michael": .28, "am_echo": .10}),
    3: ("Rina", "en-us",  .962, -41, {"af_heart": .61, "af_kore": .27, "af_sarah": .12}),
    4: ("Tom",  "en-us",  .990, -37, {"am_michael": .61, "am_onyx": .22, "am_fenrir": .17}),
    5: ("Emi",  "en-us", 1.075,  54, {"af_bella": .63, "af_nova": .25, "af_heart": .12}),
    6: ("Nia",  "en-gb", 1.005,  23, {"bf_isabella": .44, "bf_lily": .34, "bf_emma": .22}),
    7: ("Lev",  "en-gb", 1.048, -15, {"bm_fable": .58, "bm_george": .23, "bm_lewis": .19}),
    8: ("Ada",  "en-gb",  .907, -99, {"bf_lily": .44, "bf_emma": .38, "bf_alice": .18}),
    9: ("Book", "en-gb",  .953, -44, {"bm_george": .67, "bm_daniel": .21, "bm_fable": .12}),
}
# Relative pace for individual beats. Lev's jokes arrive quickly, then
# the copy at desk zero leaves room for a proper answer.
TEMPO = {
    "01.1": 1.02, "01.2": .955, "01.4": .93, "01.5": .92, "02.2": .95, "02.5": .94,
    "03.1": .96, "03.5": .93, "04.2": 1.025, "05.3": .94, "05.5": .91, "06.1": .95,
    "06.2": 1.05, "07.4": 1.045, "07.6": .93, "08.5": .96, "09.3": 1.04, "09.4": .96,
    "10.2": .91, "10.4": .90, "11.5": .95, "12.2": .975, "12.5": .92, "13.1": 1.025,
    "13.3": 1.03, "14.2": .925, "14.4": 1.03, "14.5": .91, "15.3": .96, "15.5": .96,
    "16.2": 1.125, "16.5": .945, "17.1": 1.025, "17.4": .88, "17.5": .89,
}
# Record these clauses separately. The silence is for a reaction or a breath.
BEATS = {
    "01.5": ("Yours.", .34), "03.5": ("Ivo.", .31),
    "06.1": ("She made a wish.", .42), "06.4": ("Very.", .32),
    "07.1": ("Someone gets into my flat every night at six.", .39),
    "08.5": ("Yes.", .39), "12.1": ("There.", .28),
    "14.1": ("That’s Ada counting us out.", .39),
    "15.1": ("I’m Ada. They said my relief was on the way.", .59),
    "15.5": ("I know.", .42), "16.5": ("Just the adverts.", .42),
    "17.1": ("Listen.", .49), "17.2": ("Leave the light on.", .51),
}

# Some isolated words leave a phantom syllable at the end of the model's
# breath. Read those pickups in context, then fade at the selected edit point.
# Each pair is (out point in ms, pitch change on the last vowel in semitones).
# Multiple entries on one line correspond to the clauses in BEATS.
PICKUPS = {
    "01.4": [(674, 1.9)], "01.5": [(535, -.6), (1175, -.9)],
    "05.5": [(965, 2.8)], "07.6": [(437, -.7)],
    "11.3": [(1175, -.5)], "11.4": [(1400, -.5)], "11.5": [(1670, -1.0)],
    "12.1": [(395, -.35), None], "12.4": [(1140, -.6)],
    "15.1": [None, (1070, -1.1)], "15.3": [(1780, 1.6)],
    "15.5": [(606, -.55), (1370, -1.1)], "16.4": [(1325, 1.25)],
    "16.5": [(1110, -.25), (942, -1.05)],
    "17.1": [(575, -.3), None], "17.2": [(1125, -.45), None],
    "17.4": [(568, -.3)], "17.5": [(1330, -1.2)],
}


def code(line):
    return f"{line['visit']:02}.{line['line']}"


def speak(engine, text, lang, speed, weights, pickup=None):
    if pickup:
        text += " That's what I said."
    clean = text.replace("’", "'").replace("16A", "sixteen A").replace("16B", "sixteen B")
    clean = clean.replace("1986", "nineteen eighty six").replace("Ivo", "Eevo")
    phones = engine.tokenizer.phonemize(clean, lang)
    # Say the seat letter as a letter, even before "and" or "twice".
    phones = phones.replace("sˈɪkstiːn ɐ", "sˈɪkstiːn ˈeɪ")
    key = sha256(json.dumps([phones, weights, speed]).encode()).hexdigest()[:20]
    dest = WORK / (key + ".wav")
    if not dest.exists():
        style = sum(engine.get_voice_style(name) * weight for name, weight in weights.items())
        x, rate = engine.create(phones, voice=style, is_phonemes=True, speed=speed, trim=False)
        assert rate == 24000
        sf.write(dest, x, rate, subtype="FLOAT")
    x, rate = sf.read(dest)
    # Keep quiet consonants and aspiration. Only remove model padding at the edges.
    active = np.flatnonzero(np.abs(x) > .004 * np.max(np.abs(x)))
    x = x[max(0, active[0]-960):active[-1]+1800]
    if pickup:
        end, bend = pickup
        x = x[:end*24]
        # Ease into the new cadence over the final syllable. Keep the form
        # of the onset and the consonant at the edit point intact.
        x[-1080:] *= np.cos(np.linspace(0, np.pi/2, 1080))**2
        tail = min(len(x), 8600)
        t = np.linspace(0, 1, tail)
        step = 2**(bend * (t*t*(3-2*t)) / 12)
        indices = np.cumsum(np.pad(step, (0, 1200), constant_values=step[-1]))-1
        x = np.concatenate((x[:-tail], np.interp(indices[indices<tail], np.arange(tail), x[-tail:])))
    x[:160] *= np.linspace(0, 1, 160)
    x[-360:] *= np.linspace(1, 0, 360)
    return x


def record(engine, line):
    name, lang, pace, cents, weights = CAST[line["actor"]]
    key = code(line)
    text = line["caption"]
    pace *= TEMPO.get(key, 1)
    edits = PICKUPS.get(key, [None, None])
    if key in BEATS:
        cut, gap = BEATS[key]
        assert text.startswith(cut)
        first = speak(engine, cut, lang, pace, weights, edits[0])
        second = speak(engine, text[len(cut):].strip(), lang, pace, weights, edits[1])
        dry = np.concatenate([first, np.zeros(round(gap*24000)), second])
    else:
        dry = speak(engine, text, lang, pace, weights, edits[0])
    x = signal.resample(dry, round(len(dry)*2 * 2**(-cents/1200)))
    print(f"{key} {name:4} {line['path']:5} {len(x)/RATE:.2f}s   {text}", flush=True)
    return x


def band(x, hz, kind, order=2):
    return signal.sosfilt(signal.butter(order, hz, btype=kind, fs=RATE, output="sos"), x)


def echo(x, ms, gain):
    n = ms*MS
    return np.pad(x[:-n]*gain, (n, 0))


def channel(x, route):
    # Short early reflections define the tiled booth. Preserve a strong dry
    # centre so that a word stays intelligible over phone and laptop speakers.
    x = band(np.pad(x, (0, 128*MS)), 78, "highpass")
    x -= .22 * band(x, 6650, "highpass")
    room = band(x, 5200, "lowpass")
    if route == "copy":
        # A parallel, slightly sharp impression offset like carbon paper.
        twin = signal.resample(room, round(len(room)*.996))
        twin = np.pad(twin, (0, len(room)-len(twin)))
        x = .92*x + echo(twin, 32, .215) + echo(room, 57, .104) + echo(room, 89, .052)
    elif route == "wire":
        # Keep some natural low end. The line has a narrow presence peak.
        line = band(x, [285, 4350], "bandpass", 3)
        speaker = line + .21*band(line, [1250, 2150], "bandpass")
        x = .18*x + .82*np.tanh(2.4*speaker)/2.4 + echo(room, 38, .064)
    elif route == "home":
        x = x + echo(room, 25, .085) + echo(room, 54, .067) + echo(room, 96, .05)
    else:
        x = x + echo(room, 18, .065) + echo(room, 35, .048) + echo(room, 64, .029)
    # Gentle, short-window gain control. Keep laughter, breaths and rests quiet.
    from scipy.ndimage import uniform_filter1d
    energy = np.sqrt(np.maximum(0, uniform_filter1d(x*x, 50*MS)))
    ref = np.percentile(energy, 78)
    x /= np.maximum(1, energy / max(ref, .0001)) ** .36
    level = METER.integrated_loudness(np.pad(x, (0, max(0, RATE//2-len(x)))))
    target = {"clerk": -18.2, "copy": -18.9, "wire": -18.85, "home": -19.1}[route]
    x = x * 10 ** ((target-level)/20)
    x = .80*np.tanh(x/.80)
    x[-42*MS:] *= np.linspace(1, 0, 42*MS)
    return x


def envelope(x):
    # 25 Hz vowel energy, four bits per sample. A one-frame look-ahead lets
    # the lips lead the start of the vowel. Store printable bytes for Luau.
    vowels = band(x, [180, 2300], "bandpass")
    step = 40*MS
    blocks = np.pad(vowels, (0, -len(vowels) % step)).reshape(-1, step)
    power = np.sqrt(np.mean(blocks**2, axis=1))
    shape = np.clip((power / np.percentile(power, 94))**.66 - .055, 0, 1)
    smooth = np.convolve(shape, [.25,.60,.15], mode="same")
    return "".join(chr(65+int(a)) for a in np.rint(smooth*15))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lune", default="lune")
    args = parser.parse_args()
    for filename, digest in MODELS.items():
        if sha256((WORK / filename).read_bytes()).hexdigest() != digest:
            raise ValueError(f"Unexpected voice model {filename}")
    lines = json.loads(subprocess.check_output([args.lune, "run", "tools/audio/lines.luau"], cwd=ROOT))
    assert len({line["caption"] for line in lines}) == len(lines) == 94
    import onnxruntime as rt
    from kokoro_onnx import Kokoro
    rt.disable_telemetry_events()
    config = rt.SessionOptions()
    config.intra_op_num_threads = 4
    session = rt.InferenceSession(str(WORK/"kokoro-v1.0.onnx"), config, providers=["CPUExecutionProvider"])
    engine = Kokoro.from_session(session, str(WORK/"voices-v1.0.bin"))
    pieces = []
    table = []
    cursor = 0
    for line in lines:
        x = channel(record(engine, line), line["path"])
        # Space after the punch, the bell and the closing chime. Each region
        # has silent handles on both ends for Roblox's compressed playback.
        lead = {0: 335, 1: 268, 2: 92, 3: 185}.get(line["line"], 78)
        if code(line) == "17.1":
            lead = 600
        x = np.pad(x, (lead*MS, -len(x) % MS))
        length = len(x)//MS
        line.update(start=cursor, ms=length)
        text = json.dumps(line["caption"], ensure_ascii=False)
        table.append(f'\t[{text}]={{at={cursor}, ms={length}, actor={line["actor"]}, path="{line["path"]}", mouth="{envelope(x)}"}},')
        pieces.extend([x, np.zeros(120*MS)])
        cursor += length+120
    seconds = (cursor+999)//1000
    assert seconds < 420
    pcm = np.concatenate([*pieces, np.zeros((seconds*1000-cursor)*MS)])
    dest = ROOT / "audio" / "Voices.ogg"
    # libvorbis uses stack space proportional to the first write on macOS.
    with sf.SoundFile(dest, "w", RATE, 1, subtype="VORBIS", compression_level=.44) as out:
        for i in range(0, len(pcm), 4096):
            out.write(pcm[i:i+4096])
    decoded, rate = sf.read(dest)
    assert len(decoded) == len(pcm) and rate == RATE and np.max(abs(decoded)) < .97
    out = ["-- Generated by tools/audio/voices.py from Relief and Timecard. Times in milliseconds.",
           f"return {{seconds={seconds}, lines={{", *table, "}}", ""]
    (ROOT / "src/shared/Voicebook.luau").write_text("\n".join(out), encoding="utf-8")
    (WORK / "session.json").write_text(json.dumps(lines, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"{dest.name} | {len(lines)} cues | {seconds}s | {dest.stat().st_size} bytes")


if __name__ == "__main__":
    main()
