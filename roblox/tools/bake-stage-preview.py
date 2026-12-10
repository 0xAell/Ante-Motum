"""Build the first Story room as an edit-mode model using installed Roblox Studio and Rojo."""

import argparse
import base64
import json
import re
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

root = Path(__file__).resolve().parents[1]
options = argparse.ArgumentParser(description=__doc__)
options.add_argument("--rojo", default="rojo")
options.add_argument("--studio", default="/Applications/RobloxStudio.app/Contents/MacOS/RobloxStudio")
args = options.parse_args()

with TemporaryDirectory() as directory:
    work = Path(directory)
    config, place = work / "preview.project.json", work / "preview.rbxl"
    export, output = work / "export.luau", work / "result.log"
    server = {"$className": "ServerScriptService"}
    for name in ("Stages", "StageDesign"):
        server[name] = {"$path": str(root / "game/server" / (name + ".luau"))}
    config.write_text(json.dumps({"name": "Stage preview", "tree": {
        "$className": "DataModel", "ServerScriptService": server,
    }}))
    export.write_text("""
local room = require(game.ServerScriptService.Stages).build(1, "Story", 1)
local binary = game:GetService("SerializationService"):SerializeInstancesAsync({room.model})
local data = buffer.tostring(game:GetService("EncodingService"):Base64Encode(binary))
print(("PREVIEW_SIZE %d"):format(buffer.len(binary)))
for i = 1, #data, 400 do
    print("PREVIEW_DATA " .. data:sub(i, i + 399))
end
""")
    subprocess.run([args.rojo, "build", config, "-o", place], check=True)
    flags = ["--background"] if sys.platform == "darwin" else []
    subprocess.run([args.studio, *flags, "--task", "RunScript", "--localPlaceFile", place,
                    "--runScriptFile", export, "--outputFile", output, "--quitAfterExecution"],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True, timeout=180)
    log = output.read_text(errors="replace")
    length = re.search(r"^PREVIEW_SIZE (\d+)$", log, re.M)
    chunks = re.findall(r"^PREVIEW_DATA ([A-Za-z0-9+/=]+)$", log, re.M)
    model = base64.b64decode("".join(chunks), validate=True)
    if not length or len(model) != int(length[1]) or not model.startswith(b"<roblox!"):
        raise RuntimeError("Studio preview export failed: " + "\n".join(log.splitlines()[-3:])[:320])
target = root / "game/assets/FirstRoom.rbxm"
target.parent.mkdir(exist_ok=True, parents=True)
target.write_bytes(model)
print(f"Exported {len(model):,} bytes to {target.name}")
