#!/usr/bin/env python3
## Writes data/licenses.json from docs/licenses.md, so the packed game can show the same words.
## The game does not ship docs/. Run this after any change to that file.

import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "docs", "licenses.md")
OUT = os.path.join(ROOT, "data", "licenses.json")


def plain(text: str) -> str:
	text = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", text)
	text = text.replace("**", "").replace("`", "")
	return text.strip()


def cells(line: str) -> list:
	parts = [plain(p) for p in line.strip().strip("|").split("|")]
	return parts


def blocks_of(markdown: str) -> list:
	out = []
	lines = markdown.splitlines()
	i = 0
	while i < len(lines):
		line = lines[i]
		if line.strip() == "":
			i += 1
			continue
		if line.startswith("#"):
			level = len(line) - len(line.lstrip("#"))
			out.append({"kind": "head", "level": level, "text": plain(line.lstrip("#"))})
			i += 1
			continue
		if line.startswith("|"):
			rows = []
			while i < len(lines) and lines[i].startswith("|"):
				row = cells(lines[i])
				if not all(re.fullmatch(r":?-{3,}:?", c.replace(" ", "")) for c in row):
					rows.append(row)
				i += 1
			if rows:
				out.append({"kind": "table", "head": rows[0], "rows": rows[1:]})
			continue
		para = [plain(line)]
		i += 1
		while i < len(lines) and lines[i].strip() != "" and not lines[i].startswith("#") and not lines[i].startswith("|"):
			para.append(plain(lines[i]))
			i += 1
		out.append({"kind": "para", "text": " ".join(para)})
	return out


def main() -> None:
	markdown = open(SRC, encoding="utf-8").read()
	data = {"markdown": markdown, "blocks": blocks_of(markdown)}
	with open(OUT, "w", encoding="utf-8") as f:
		json.dump(data, f, ensure_ascii=False, indent=1)
		f.write("\n")


if __name__ == "__main__":
	main()
