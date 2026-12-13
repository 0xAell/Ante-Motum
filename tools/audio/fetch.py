"""Fetch only the CC0 acoustic notes in the arrangement, pinned to their Git blobs."""
import hashlib
import json
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.parse import quote
from urllib.request import urlopen

HERE = Path(__file__).resolve().parent
CACHE = HERE.parents[1] / "dist" / "notes"
manifest = json.loads((HERE / "notes.json").read_text())


def fetch(item):
    name, (repo, path, blob) = item
    dest = CACHE / (name+".wav")
    if dest.exists():
        data = dest.read_bytes()
    else:
        url = f"https://raw.githubusercontent.com/sgossner/{repo}/{manifest['commits'][repo]}/{quote(path)}"
        for attempt in range(3):
            try:
                with urlopen(url,timeout=40) as f:
                    data = f.read()
                break
            except OSError:
                if attempt == 2:
                    raise
    if hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest() != blob:
        raise ValueError(f"Note does not match the pinned recording, {name}")
    if not dest.exists():
        dest.write_bytes(data)


if __name__ == "__main__":
    CACHE.mkdir(exist_ok=True, parents=True)
    with ThreadPoolExecutor(6) as pool:
        list(pool.map(fetch, manifest["notes"].items()))
    print(len(manifest["notes"]), "instrument recordings verified")
