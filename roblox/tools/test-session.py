"""Build a disposable test place and run its solo or squad scenario in Studio."""
import argparse
import json
from pathlib import Path
import subprocess
import sys
import tempfile

project = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--players", type=int, choices=(1, 2, 3, 4), default=1)
parser.add_argument("--rojo", default="rojo")
parser.add_argument("--studio", default="/Applications/RobloxStudio.app/Contents/MacOS/RobloxStudio")
options = parser.parse_args()
config = json.loads((project / "default.project.json").read_text())

def resolve_sources(node):
    if "$path" in node:
        node["$path"] = str(project / node["$path"])
    for item in node.values():
        if isinstance(item, dict):
            resolve_sources(item)

resolve_sources(config)
tree = config["tree"]
tests = project / "tests/session"
tree["ServerScriptService"]["Verifier"] = {"$path": str(tests / "Verify.server.luau")}
tree["StarterPlayer"]["StarterPlayerScripts"]["Driver"] = {"$path": str(tests / "Drive.client.luau")}
tree["ReplicatedStorage"]["QA"] = {"$className": "RemoteEvent"}
tree["ReplicatedStorage"]["PartySize"] = {"$className": "IntValue", "$properties": {"Value": options.players}}
test_call = ('ExecutePlayModeAsync("AnteMotum")' if options.players == 1
             else f'ExecuteMultiplayerTestAsync({min(options.players, 2)}, "AnteMotum")')

with tempfile.TemporaryDirectory() as tmp:
    temp = Path(tmp)
    definition, place = temp / "test.project.json", temp / "test.rbxl"
    launcher = temp / "launch.luau"
    definition.write_text(json.dumps(config))
    launcher.write_text(f'task.wait(3)\nlocal r = game:GetService("StudioTestService"):{test_call}\n'
                        'print("AM_RESULT", r)\nif r == nil then task.wait(110) end\n')
    subprocess.run([options.rojo, "build", str(definition), "-o", str(place)], check=True)
    proc = subprocess.run([options.studio, "--background", "--task", "RunScript", "--localPlaceFile",
                           str(place), "--runScriptFile", str(launcher), "--quitAfterExecution"],
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=300)
    output = proc.stdout.decode(errors="replace")
    events = [line for line in output.splitlines() if "[FLog::CreatorOutput] AM_" in line]
    for line in events:
        print(line.split("[FLog::CreatorOutput] ", 1)[1])
    if not any(line.endswith("AM_RESULT PASS") for line in events):
        for line in output.splitlines():
            if "[FLog::CreatorError]" in line:
                print(line, file=sys.stderr)
        sys.exit(1)
