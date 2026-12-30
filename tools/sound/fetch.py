#!/usr/bin/env python3
"""Downloads the recordings the sounds are cut from, as named in sources.json, into tools/sound/sources/ (not kept in the project)."""
import json, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE / "sources"; OUT.mkdir(exist_ok=True)


def one(item):
    name, about = item; f = OUT / name
    if not f.exists(): f.write_bytes(urllib.request.urlopen(urllib.request.Request(about["url"], headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read())


with ThreadPoolExecutor(8) as pool: list(pool.map(one, json.loads((HERE / "sources.json").read_text()).items()))
print("recordings:", len(list(OUT.iterdir())))
