"""Make the two listening editions and a matched pair of client previews."""
import argparse
from pathlib import Path
import subprocess

import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[2]
DIST = ROOT / "dist"
DEST = ROOT / "audio" / "listen"


def previews(lune):
    for name, args, duration in [("Effects", [], 18), ("Mix", ["mix"], 24), ("Tour", ["tour"], 96)]:
        subprocess.run([lune, "run", "tools/audio/listen.luau", *args], cwd=ROOT, check=True)
        if name == "Tour":
            pcm = np.fromfile(DIST/"Tour.pcm", dtype="<f4").reshape(-1, 2)
            if np.min(pcm[:-2*48000].reshape(-1, 4800, 2).std(axis=1)) < .0001:
                raise ValueError("Unexpected silence in the room preview")
        else:
            pcm = np.fromfile(DIST/(name+".pcm"), dtype="<i2").reshape(-1, 2)/32768.
        if len(pcm) != 48000*duration or not .12 < np.max(np.abs(pcm)) < .96:
            raise ValueError(f"Unexpected length or peak for {name}")
        sf.write(DIST/(name+".flac"), pcm*.85/np.max(np.abs(pcm)), 48000, subtype="PCM_24")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lune", default="lune")
    previews(parser.parse_args().lune)
    DEST.mkdir(exist_ok=True, parents=True)
    for i,(source, title, stem) in enumerate([
            ("Two Punches, One Minute", "Two Punches, One Minute", "two-punches"),
            ("The Other Window", "The Other Window", "other-window"),
            ("Mix", "From the desk to Payroll", "in-game-mix"),
            ("Effects", "Office of Hours • Effects", "effects"),
            ("Tour", "Eight Rooms at 17:59", "eight-rooms")], 1):
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", DIST/(source+".flac"),
                        "-af", "volume=-0.8dB", "-c:a", "libmp3lame", "-b:a", "256k",
                        "-metadata", "artist=Ante Motum", "-metadata", "album=Office of Hours",
                        "-metadata", f"title={title}", "-metadata", f"track={i}/5",
                        DEST/(stem+".mp3")], check=True)
