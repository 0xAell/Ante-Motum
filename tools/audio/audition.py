"""Build an optional local Studio place with music, sounds and voices embedded."""
import argparse
import base64
from pathlib import Path
import subprocess
import tempfile

import numpy as np
import soundfile as sf
from masters import TRACKS

ROOT = Path(__file__).resolve().parents[2]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lune", default="lune")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(dir=ROOT / "dist") as temp:
        for name, (duration, channels) in TRACKS.items():
            with sf.SoundFile(ROOT / "audio" / (name+".ogg")) as sound:
                if (sound.frames, sound.samplerate, sound.channels) != (48000*duration, 48000, channels):
                    raise ValueError(f"Unexpected audio format for {name}")
                with (Path(temp) / name).open("wb") as out:
                    for block in sound.blocks(blocksize=24000, dtype="float32"):
                        pcm = np.rint(np.clip(block, -1, 1)*32767).astype("<i2")
                        out.write(base64.b64encode(pcm.tobytes()))
        subprocess.run([args.lune, "run", "tools/audio/pack.luau", temp], cwd=ROOT, check=True)


if __name__ == "__main__":
    main()
