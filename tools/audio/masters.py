"""Expected channels and sample counts for CI and the local listening build."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[2]
book = (ROOT / "src/shared/Voicebook.luau").read_text(encoding="utf-8")
voice_length = int(re.search(r"seconds=(\d+)", book)[1])
if not 0 < voice_length < 420:
    raise ValueError("Voice master must be under seven minutes")

TRACKS = {"Room": (96, 2), "Motion": (96, 2), "Pressure": (96, 2),
          "Window": (96, 1), "Materials": (82, 1), "Air": (12, 1),
          "Lobby": (384, 1), "Transit": (384, 1), "Voices": (voice_length, 1)}
