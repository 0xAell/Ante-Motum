"""Rebuild the editable Workspace model from World.luau using Studio and Rojo."""

import argparse
import json
import re
import subprocess
import tempfile
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[1]


def read_model(log):
    lines = log.read_text(errors="replace").splitlines()
    size = None
    model = bytearray()
    for line in lines:
        if match := re.fullmatch(r"MERIDIAN_LENGTH:(\d+)", line):
            size = int(match[1])
        elif match := re.fullmatch(r"MERIDIAN_BYTES:(\d+):([0-9a-f]+)", line):
            if int(match[1]) != len(model):
                raise ValueError("Studio returned model chunks out of order")
            model.extend(bytes.fromhex(match[2]))
    if len(model) != size or not model.startswith(b"<roblox!"):
        details = "\n".join(lines[-5:])[:600]
        raise ValueError(f"Studio export was incomplete. Final output:\n{details}")
    return model


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rojo", default="rojo", help="Rojo executable")
    parser.add_argument("--studio", default="/Applications/RobloxStudio.app/Contents/MacOS/RobloxStudio",
                        help="Roblox Studio executable")
    args = parser.parse_args()
    # A bare place guarantees that the export uses the current generator, never a previous bake.
    project = {
        "name": "Observatory bake",
        "tree": {
            "$className": "DataModel",
            "ServerScriptService": {
                "$className": "ServerScriptService",
                "AnteMotum": {"$className": "Folder", "World": {"$path": str(PROJECT / "src/server/World.luau")}},
            },
        },
    }
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        config = work / "bake.project.json"
        place = work / "bake.rbxl"
        log = work / "result.log"
        config.write_text(json.dumps(project))
        subprocess.run([args.rojo, "build", config, "--output", place], check=True, timeout=60)
        subprocess.run([args.studio, "--background", "--task", "RunScript", "--localPlaceFile", place,
                        "--runScriptFile", PROJECT / "tools/serialize-observatory.luau",
                        "--outputFile", log, "--quitAfterExecution"],
                       stdout=subprocess.DEVNULL, check=True, timeout=180)
        model = read_model(log)
    destination = PROJECT / "assets/MeridianObservatory.rbxm"
    destination.parent.mkdir(exist_ok=True)
    destination.write_bytes(model)
    print(f"Wrote {destination.name} ({len(model):,} bytes)")


if __name__ == "__main__":
    main()
