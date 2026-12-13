"""Compile and test the Luau source, inspect the packaged scripts, and build the place."""

import hashlib
import io
import os
from pathlib import Path
import platform
import struct
import subprocess
import tempfile
import urllib.request
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[1]
LUAU = "0.749"
ROJO = "7.7.1"
LUNE = "0.11.2"
LSP = "1.70.1"
LSP_HASH = {
    "linux-aarch64": ("linux-arm64", "6062345b95124ca937b8c324b74bc3fddb1d6919ba133c58f8b17945ce1acbc2"),
    "linux-x86_64": ("linux-x86_64", "1a2ea1ae4f98f8946cefd970a4b54853e11ab4775e6932faa7f60cf920346567"),
    "macos": ("macos", "7d3936e8dec6dc77547abd061d2e950da392562a5f94858b880f23dba50d84cd"),
    "windows-x86_64": ("win64", "64225b9738102a30de6ee09fb28e5a3827edc402ecf2a6364af570312468159f"),
}
TYPES_COMMIT = "9a2368fc721f430302da7f48fceef4d6d96e2a86"
TYPES_HASH = "e722cb7e0c4f50402f29c1d60d45fa9be107a5166627b0d3fa503c307df4069f"
LUNE_HASH = {
    "linux-aarch64": "54cddb21812ef229769036b63ddd69ab1fecdc66f72ee1559f5c7874bf2ec33a",
    "linux-x86_64": "319d7ffaca3a0c18ce3bea918f05a9c4d92baec66b9dde4b497d528bdead6b7e",
    "macos-aarch64": "36f4fddf552d1f18d33dfde431085a57a849f4f76b400dcaeca4d81a95557593",
    "macos-x86_64": "6cc504d9910ec77f0c5b06bfe3d0a3bbf0d68220115eb8a84418ec0d0f71988a",
    "windows-aarch64": "bf152ed4070405864abc5a92f36655ef6a2d4d92e36f32151869ec55fdb4553e",
    "windows-x86_64": "6d57c0becb358e5865abc60a5b8c442f4a48e3882439c6e7c39f24216b623790",
}
LUAU_HASH = {
    "macos": "3049e9e32e15d88dbc2b585f1666b6963220382baa72f1a3be0a61e84e3038fc",
    "ubuntu": "f568cabf32f3ab69ce164de023cc0a089027092395b03ac66ec7093570f11bc4",
    "windows": "69801e99955eb93a9cb01c74d6deb6ab289f80d61fe53a46c2d09abb75a17327",
}
ROJO_HASH = {
    "linux-x86_64": "00feb4fa0829a1dd72b49df2639da519a352bfe13cadcd83969e2ba2bb5693c4",
    "macos-aarch64": "a702659940f6ca061a62df34aa0002ff024aa264efb859007ba890e9524753a4",
    "macos-x86_64": "e69796edea5a0f28d5092e78b901024762b495238fce93c7015289926a9762a2",
    "windows-x86_64": "d4dfa3493a1613a43fc87312d6dac660d7c8bf38e6a99aa5dcd0d26154ba0b82",
    "windows-aarch64": "9bbbcd7b6df4f8b91cc1b5fc3d8da4d6041f562fe654347998e33ca398430e81",
}


def download(url, digest):
    print(f"Fetching {url.rsplit('/', 1)[-1]}", flush=True)
    request = urllib.request.Request(url, headers={"User-Agent": "Ante-Motum-build"})
    with urllib.request.urlopen(request, timeout=90) as response:
        data = response.read()
    if hashlib.sha256(data).hexdigest() != digest:
        raise RuntimeError("Tool download does not match the pinned SHA-256")
    return data


def fetch_tools(directory, url, digest, names):
    with zipfile.ZipFile(io.BytesIO(download(url, digest))) as archive:
        for name in names:
            member = next(path for path in archive.namelist() if Path(path).name == name)
            binary = directory / name
            binary.write_bytes(archive.read(member))
            binary.chmod(0o755)


def analyze_game(temp, rojo, system, target, suffix):
    """Resolve the actual Rojo tree. Include the server and client entry points."""
    server = "luau-lsp" + suffix
    lsp = Path(os.environ.get("LUAU_LSP", temp / server)).resolve()
    types = Path(os.environ.get("ROBLOX_TYPES", temp / "globalTypes.d.luau")).resolve()
    if "LUAU_LSP" not in os.environ:
        platform_key = "macos" if system == "macos" else target
        if platform_key not in LSP_HASH:
            raise SystemExit("Set LUAU_LSP to the native luau-lsp on this architecture")
        label, digest = LSP_HASH[platform_key]
        fetch_tools(temp, f"https://github.com/JohnnyMorganz/luau-lsp/releases/download/{LSP}/luau-lsp-{label}.zip",
                    digest, [server])
    if "ROBLOX_TYPES" not in os.environ:
        types.write_bytes(download(
            f"https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/{TYPES_COMMIT}/scripts/globalTypes.d.luau",
            TYPES_HASH))
    sourcemap = temp / "sourcemap.json"
    subprocess.run([rojo, "sourcemap", "default.project.json", "--output", sourcemap], check=True)
    subprocess.run([lsp, "analyze", f"--sourcemap={sourcemap}", f"--definitions={types}", "src"], check=True)


def check_place(place, sources):
    tree = ET.parse(place)
    packed = {}
    for item in tree.iter("Item"):
        properties = item.find("Properties")
        if properties is None:
            continue
        source = properties.find("*[@name='Source']")
        if source is not None:
            name = properties.findtext("*[@name='Name']")
            packed[(item.attrib["class"], name)] = source.text or ""
    expected = {}
    for path in sources:
        name, *suffixes = path.name.split(".")
        kind = {"client": "LocalScript", "server": "Script"}.get(suffixes[0], "ModuleScript")
        expected[(kind, name)] = path.read_text(encoding="utf-8")
    if packed != expected:
        raise RuntimeError("Packaged script names, classes or source differ from src/")
    print(f"Verified all {len(expected)} scripts inside the place", flush=True)


def check_audio():
    """Verify the exact loop and sample-bank boundaries without audio dependencies."""
    tracks = {"Room": (96, 2), "Motion": (96, 2), "Pressure": (96, 2),
              "Window": (96, 1), "Materials": (82, 1), "Air": (12, 1),
              "Lobby": (384, 1), "Transit": (384, 1)}
    for name, (seconds, channels) in tracks.items():
        path = Path("audio") / (name + ".ogg")
        data = path.read_bytes()
        header = data.find(b"\x01vorbis")
        end = data.rfind(b"OggS")
        if not data.startswith(b"OggS") or header < 0 or end <= header or len(data) >= 20_000_000:
            raise RuntimeError(f"Invalid Vorbis master {path}")
        audio_format = struct.unpack_from("<BI", data, header+11)
        frames, = struct.unpack_from("<Q", data, end+6)
        if audio_format != (channels, 48000) or frames != seconds*48000 or data[end+5] & 4 == 0:
            raise RuntimeError(f"Channels, sample rate or end frame do not match the client for {path}")
    print("Verified eight 48 kHz Vorbis recordings and exact loop lengths", flush=True)


def main():
    os.chdir(ROOT)
    check_audio()
    system = {"Darwin": "macos", "Windows": "windows", "Linux": "linux"}[platform.system()]
    arch = platform.machine().lower()
    arch = {"arm64": "aarch64", "amd64": "x86_64"}.get(arch, arch)
    suffix = ".exe" if system == "windows" else ""
    luau_names = ["luau" + suffix, "luau-compile" + suffix, "luau-analyze" + suffix]
    with tempfile.TemporaryDirectory() as temporary:
        temp = Path(temporary)
        luau_dir = Path(os.environ.get("LUAU_BIN_DIR", temp)).resolve()
        rojo = Path(os.environ.get("ROJO", temp / ("rojo" + suffix))).resolve()
        lune = Path(os.environ.get("LUNE", temp / ("lune" + suffix))).resolve()
        if "LUAU_BIN_DIR" not in os.environ:
            target = "ubuntu" if system == "linux" else system
            if system == "linux" and arch != "x86_64":
                raise SystemExit("Set LUAU_BIN_DIR and ROJO to native tool paths on this architecture")
            fetch_tools(temp, f"https://github.com/luau-lang/luau/releases/download/{LUAU}/luau-{target}.zip",
                        LUAU_HASH[target], luau_names)
        target = f"{system}-{arch}"
        if "ROJO" not in os.environ:
            fetch_tools(temp, f"https://github.com/rojo-rbx/rojo/releases/download/v{ROJO}/rojo-{ROJO}-{target}.zip",
                        ROJO_HASH[target], [rojo.name])
        if "LUNE" not in os.environ:
            fetch_tools(temp, f"https://github.com/lune-org/lune/releases/download/v{LUNE}/lune-{LUNE}-{target}.zip",
                        LUNE_HASH[target], [lune.name])

        sources = sorted(Path("src").rglob("*.luau"))
        tests = sorted(Path("tests").glob("*.luau"))
        support = sorted(Path("tests/support").glob("*.luau"))
        client = Path("tests/client/smoke.luau")
        client_files = sorted(client.parent.glob("*.luau"))
        subprocess.run([luau_dir / luau_names[1], "--null", *sources, *support, *tests, *client_files], check=True)
        subprocess.run([luau_dir / luau_names[2], *sorted(Path("src/shared").glob("*.luau")), *support, *tests], check=True)
        analyze_game(temp, rojo, system, target, suffix)
        for suite in tests:
            subprocess.run([luau_dir / luau_names[0], suite], check=True)
        xml = temp / "inspect.rbxlx"
        subprocess.run([rojo, "build", "-o", xml], check=True)
        check_place(xml, sources)
        output = Path("dist/Ante-Motum.rbxl")
        output.parent.mkdir(exist_ok=True)
        subprocess.run([rojo, "build", "-o", output], check=True)
        subprocess.run([lune, "run", client], check=True)


if __name__ == "__main__":
    main()
