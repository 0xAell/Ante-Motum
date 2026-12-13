"""Assemble the offline dialogue player. Pass --reel for the mixed MP3 too."""
import argparse
import base64
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[2]
DIST = ROOT/"dist"
AUDIO = ROOT/"audio"


def encoded(file):
    return base64.b64encode(file.read_bytes()).decode("ascii")


def player(lune):
    lines = json.loads(subprocess.check_output([lune, "run", "tools/audio/lines.luau"], cwd=ROOT))
    assert len(lines) == 94 and all(line["ms"] > 0 for line in lines)
    page = Path(__file__).with_suffix(".html").read_text(encoding="utf-8")
    page = page.replace("/* LINES */[]", json.dumps(lines).replace("</", "<\\/"))
    page = page.replace("CAST_JPG", encoded(ROOT/"docs/cast.jpg"))
    page = page.replace("VOICES_OGG", encoded(AUDIO/"Voices.ogg"))
    path = DIST/"Ante-Motum-Voices.html"
    path.write_text(page, encoding="utf-8")
    print(path.name, path.stat().st_size, "bytes")


def reel(lune):
    subprocess.run([lune, "run", "tools/audio/listen.luau", "cast"], cwd=ROOT, check=True)
    out = AUDIO/"listen"/"night-clerks.mp3"
    subprocess.run(["ffmpeg", "-v", "error", "-nostdin", "-y", "-f", "s16le", "-ar", "48000", "-ac", "2",
                    "-i", DIST/"Cast.pcm", "-af", "volume=3dB", "-c:a", "libmp3lame", "-b:a", "224k",
                    "-metadata", "artist=Ante Motum", "-metadata", "album=Office of Hours",
                    "-metadata", "title=Night Clerks", out], check=True)
    print(out.name, out.stat().st_size, "bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lune", default="lune")
    parser.add_argument("--reel", action="store_true")
    args = parser.parse_args()
    DIST.mkdir(exist_ok=True)
    player(args.lune)
    if args.reel:
        reel(args.lune)
