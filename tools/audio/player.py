"""Bundle a file-only listening desk from the committed masters and office sheet."""
import base64
import json
from pathlib import Path

from locations import BALANCES, FLOORS

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "docs/office.jpg"


def asset(name, path):
    data = base64.b64encode(path.read_bytes()).decode("ascii")
    return f'<script type="application/octet-stream" id="{name}">{data}</script>'


if __name__ == "__main__":
    html = Path(__file__).with_suffix(".html").read_text()
    levels = [[spec[1],spec[2]] for spec in FLOORS]
    assert len(levels)==len(BALANCES)==8
    html = html.replace("/* LOCATIONS */[]",json.dumps(levels))
    html = html.replace("/* BALANCES */[]",json.dumps(BALANCES))
    bundle = [asset("photo",ART)]
    bundle += [asset(name,ROOT/"audio"/(name+".ogg")) for name in ("Room","Motion","Pressure","Lobby","Transit")]
    path = ROOT / "dist/Ante-Motum-Listening-Room.html"
    path.parent.mkdir(exist_ok=True)
    path.write_text(html.replace("<!-- ASSETS -->","\n".join(bundle)))
    print(path.name,path.stat().st_size,"bytes")
