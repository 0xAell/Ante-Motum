"""Original instruments and room responses for the Office of Hours. Recordings are identified in notes.json."""

from functools import lru_cache
from pathlib import Path
import numpy as np
from scipy import signal
import soundfile as sf

ROOT = Path(__file__).resolve().parents[2]
AUDIO = ROOT / "audio"
DIST = ROOT / "dist"
RATE = 48000
TAU = 2 * np.pi


def time(seconds):
    return np.arange(round(seconds * RATE), dtype=np.float64) / RATE


def hz(key):
    return 440 * 2 ** ((key - 69) / 12)


def norm(x, peak=1):
    return x * (peak / max(1e-9, np.max(np.abs(x))))


def filt(x, lo=0, hi=0, order=2):
    shape = "bandpass" if lo and hi else "highpass" if lo else "lowpass"
    edge = (lo, hi) if lo and hi else lo or hi
    return signal.sosfilt(signal.butter(order, edge, shape, fs=RATE, output="sos"), x, axis=0)


def noise(t, rng, lo=0, hi=0):
    x = filt(rng.normal(size=len(t)), lo, hi)
    return x / (1e-9 + x.std())


def env(t, attack, decay):
    return -np.expm1(-t / attack) * np.exp(-t / decay)


def fade(x, length=.012):
    n = min(len(x), round(RATE * length))
    curve = np.cos(np.linspace(0, TAU / 4, n)) ** 2
    x[-n:] *= curve if x.ndim == 1 else curve[:, None]
    return x


def put(track, sound, when, level, pan=0):
    """Fold tails into the first measure so the downbeat is continuous."""
    offset = round(when * RATE) % len(track)
    gains = level * np.sqrt([1 - pan, 1 + pan])
    x = sound[:, None] * gains
    n = min(len(sound), len(track)-offset)
    track[offset:offset+n] += x[:n]
    if n < len(x):
        track[:len(x)-n] += x[n:]


@lru_cache(maxsize=48)
def recording(name):
    pcm, sr = sf.read(DIST/"notes"/(name+".wav"), always_2d=True)
    return pcm.mean(axis=1), sr


def sample(name, ratio, duration):
    x, sr = recording(name)
    # Pre-filter when moving a note up. Leave a little room for a soft attack.
    if sr*ratio > RATE:
        x = filt(x, 0, .44*RATE/ratio, 4)
    return np.interp(time(duration)*sr*ratio, np.arange(len(x)), x, right=0)


def pitch(label):
    return 24+12*int(label[-1])+"C D EF G A B".index(label[0])+int("#" in label)


@lru_cache(maxsize=140)
def acoustic(family, key, variant=0):
    options = sorted(path.stem[len(family):] for path in (DIST/"notes").glob(family+"*.wav"))
    source = min(options, key=lambda name:abs(key-pitch(name)))
    length = {"felt":4.8, "cello":5.25, "viola":5.25, "short":.94, "vibes":2.96}[family]
    x = sample(family+source,2**((key-pitch(source)+.018*variant)/12),length)
    t = time(length)
    if family in ("viola","cello"):
        x = filt(x,62,3360)
        x *= np.interp(t,[0,.25,1.32,2.6,3.25,4.3,5.25],[0,.12,.86,1,.84,.22,0])
    elif family=="felt":
        x = filt(x,66,2280+variant*330)
        x *= np.exp(-t*.26)
    elif family=="short":
        x = filt(x,61,3150)
    else:
        x = filt(x,116,2660)*np.exp(-t*.65)
    return fade(x,.28)/max(np.max(abs(x))*.6,np.quantile(np.abs(x),.998))


@lru_cache(maxsize=65)
def bass(key, length):
    f = hz(key)
    t = time(length+.16)
    p = TAU*(f*t-.062*np.exp(-t*55)+.008*np.sin(10*t))
    x = np.sin(p) + .31*np.sin(2*p+.18)+.18*np.sin(3*p-.93)+.09*np.sin(4*p)
    x += .17*np.sin(7*p)*np.exp(-t*22)
    return norm(fade(np.tanh(x*1.46)*env(t,.012,length*1.63), .19))


def resonance(t, rng, modes, attack=.00045):
    x = np.zeros_like(t)
    for f, gain, tau in modes:
        x += np.sin(TAU*f*t+rng.uniform(-1,1))*gain*env(t,attack,tau)
    return x


@lru_cache(maxsize=40)
def drum(kind, variant):
    rng = np.random.default_rng(2639+variant)
    s = rng.uniform(.974,1.021)
    t = time(.86)
    if kind == "heel":
        p = TAU*(51.7*s*t-.71*np.exp(-t/.006)-.99*np.exp(-t/.047))
        x = np.sin(p)*env(t,.001,.14) + .16*noise(t,rng,110,1400)*env(t,.001,.019)
        x = np.tanh(1.82*x)
    elif kind == "rail":
        x = resonance(t,rng,[(185*s,1,.067),(328*s,.57,.043),(480*s,.14,.041),(1142*s,.17,.028)])
        x += noise(t,rng,260,5200)*env(t,.002,.062)*.56
        x += .26*noise(t,rng,1500,4400)*env(np.maximum(0,t-.027),.001,.032)
    elif kind == "brush":
        x = noise(t,rng,2100,9900)*env(t,.005,.032+.021*variant)
        x += .35*noise(t,rng,1100,3500)*env(t,.001,.022)
    else:
        x = resonance(t,rng,[(489*s,.92,.042),(712*s,.6,.02),(1135*s,.5,.015),(2480*s,.32,.009)])
        x += .4*noise(t,rng,540,5200)*env(t,.0005,.009)
    return norm(fade(filt(x,35,11500)))


def space(x, seed, seconds, send, delay, echo):
    """Independent early reflections, shared low end and a diffuse stereo return."""
    y = x.copy()
    for ch in (0,1):
        rng=np.random.default_rng(seed+ch)
        t=time(seconds)
        ir = noise(t,rng,210,3900)*env(t,.039,seconds/6.25)
        ir += .33*noise(t,rng,80,850)*env(t,.08,seconds/5.9)
        ir = fade(ir / np.linalg.norm(ir),.25)
        for at,g in [(0.016,.39),(.029,-.32),(.062,.3),(.11,-.21)]:
            ir[round((at+rng.uniform(-.003,.003))*RATE)]+=g
        mix=x[:,ch]*.73+x[:,1-ch]*.27
        wet=signal.oaconvolve(mix,ir)
        wet[:len(ir)-1]+=wet[len(x):]
        y[:,ch]+=send*wet[:len(x)]
        if delay:
            d=round(delay*RATE)
            y[:,ch]+=echo*filt(np.roll(x[:,1-ch],d),280,2450)
            y[:,ch]+=.36*echo*filt(np.roll(mix,2*d),250,1500)
    return y


def master(x, ceiling=.91):
    drive = max(np.quantile(np.abs(x),.99994)*1.32, np.max(np.abs(x))*.59)
    return norm(np.tanh(x/drive),ceiling)


def save(name, signal_in, directory=AUDIO):
    directory.mkdir(parents=True, exist_ok=True)
    path = directory / name
    # High quality Vorbis for one-time import. Lossless local mixes for listening.
    if path.suffix==".ogg":
        channels = 1 if signal_in.ndim==1 else signal_in.shape[1]
        with sf.SoundFile(path, "w", RATE, channels, subtype="VORBIS", compression_level=.24) as stream:
            for i in range(0,len(signal_in),4096):
                stream.write(signal_in[i:i+4096])
    else:
        sf.write(path, signal_in, RATE, subtype="PCM_24")
    print(name,round(len(signal_in)/RATE,2),"s",round(20*np.log10(np.mean(signal_in**2)**.5),1),"dB RMS",flush=True)
