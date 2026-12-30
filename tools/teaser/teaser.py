#!/usr/bin/env python3
"""Films a list of shots in the real client and joins them into one mp4.

  export GODOT=/path/to/godot
  python3 tools/teaser/teaser.py tools/teaser/proof.json OUT_DIR [--only 0,3] [--jobs 2] [--join]

OUT_DIR gets one mp4 for each shot, NAME.mp4 with all of them, and NAME_sheet.png with twelve pictures of it.
--only films these shots again and joins them with the others that are there. --join films nothing.
Needs a screen, ffmpeg, and Pillow for the sheet. The fight, the picture and the sounds come out the same every time.
"""
import argparse, concurrent.futures, json, os, pathlib, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
FPS = 60


def run(cmd, **more):
    r = subprocess.run([str(c) for c in cmd], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, **more)
    return r.returncode, r.stdout


def film(listing, i, out):
    """One shot: Godot writes every frame from the start of the program, and what came before the shot is cut away."""
    with tempfile.TemporaryDirectory(dir=out) as tmp:
        raw = pathlib.Path(tmp) / "raw.avi"
        code, said = run([os.environ.get("GODOT", "godot"), "--path", ROOT, "--resolution", os.environ.get("SIZE", "1920x1080"), "--fixed-fps", FPS, "--disable-vsync", "--write-movie", raw,
                          "--script", "res://tools/teaser/film.gd", "--", "shot", listing, i], timeout=400)
        take = next((json.loads(l[5:]) for l in said.splitlines() if l.startswith("TAKE ")), {"error": said[-1500:]})
        wrong = [l for l in said.splitlines() if "ERROR" in l and "at exit" not in l and "never freed" not in l]      # the program is closed in the middle of a fight
        if wrong:
            print(f"shot {i} complains:", *sorted(set(wrong))[:6], sep="\n  ")
        if "error" in take:
            return i, take
        begin, long = take["first"] / FPS, take["frames"] / FPS
        code, said = run(["ffmpeg", "-y", "-v", "error", "-i", raw, "-ss", f"{begin:.4f}", "-t", f"{long:.4f}", "-r", FPS, "-c:v", "libx264", "-preset", "medium", "-crf", 14,
                          "-vf", f"scale={os.environ.get("SIZE", "1920x1080").replace("x", ":")}:flags=lanczos:in_range=full:out_range=tv,format=yuv420p", "-c:a", "aac", "-b:a", "256k", "-ar", 48000, "-ac", 2, out / f"shot_{i:02d}.mp4"])
        if code:
            take["error"] = said[-800:]
        return i, take


def seconds(p):
    return float(run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", p])[1])


def lengths(plan):
    """Frames of every shot. Counted in beats they are rounded along the whole film, so that a cut never drifts off the music."""
    out, at, done = [], 0.0, 0
    for s in plan["shots"]:
        at += s["beats"] * 60 / plan["bpm"] if "beats" in s else s["seconds"]
        out.append(round(at * FPS) - done)
        done += out[-1]
    return out


def join(plan, out):
    """Cuts and fades between the shots, their own sound, pieces of the game's music, and single sounds of the game laid on a cut.

    shot:  "fade_in", "fade_out": seconds from and to black. "own": dB of its own sound.
    music: "file", "shots": [first, last], "from": second of the piece at the first cut, "db", "in", "out": fades.
    hits:  "file", "shot", "at": seconds after the cut (before it with a minus), "db".
    """
    shots = plan["shots"]
    frames = lengths(plan)
    starts = [sum(frames[:i]) / FPS for i in range(len(frames) + 1)]
    total = starts[-1]
    cmd, parts = ["ffmpeg", "-y", "-v", "error"], []
    for i in range(len(shots)):
        cmd += ["-i", out / f"shot_{i:02d}.mp4"]
    for i, s in enumerate(shots):
        long = frames[i] / FPS
        look = "".join(f",fade=t={way}:st={max(0, st):.3f}:d={s[key]}" for way, key, st in (("in", "fade_in", 0), ("out", "fade_out", long - s.get("fade_out", 0))) if s.get(key))
        soft = s.get("fade_out", 0.08)
        parts.append(f"[{i}:v]fps={FPS},tpad=stop_mode=clone:stop_duration=1,trim=end_frame={frames[i]},setpts=PTS-STARTPTS{look},format=yuv420p,setsar=1[v{i}]")
        parts.append(f"[{i}:a]apad,atrim=duration={long:.5f},asetpts=PTS-STARTPTS,volume={s.get('own', 0)}dB,afade=t=in:d={s.get('fade_in', 0.03)},afade=t=out:st={max(0, long - soft):.3f}:d={soft}[a{i}]")
    parts.append("".join(f"[v{i}][a{i}]" for i in range(len(shots))) + f"concat=n={len(shots)}:v=1:a=1[v][own]")
    tracks, n = ["[own]"], len(shots)
    music = plan.get("music", [])
    if isinstance(music, str):
        music = [{"file": music + ".ogg", "shots": [0, len(shots) - 1], "db": plan.get("music_db", -9), "from": plan.get("music_from", 0), "in": 0.4, "out": 1.6}]
    for m in music:
        a, long = starts[m["shots"][0]], starts[m["shots"][1] + 1] - starts[m["shots"][0]]
        cmd += ["-stream_loop", "-1", "-i", ROOT / "assets/audio" / m["file"]]
        parts.append(f"[{n}:a]atrim=start={m.get('from', 0)}:duration={long:.4f},asetpts=PTS-STARTPTS,aresample=48000,aformat=channel_layouts=stereo,volume={m['db']}dB,"
                     f"afade=t=in:d={m.get('in', 0.02)},afade=t=out:st={max(0, long - m.get('out', 0.05)):.4f}:d={m.get('out', 0.05)},adelay={round(a * 1000)}:all=1[t{n}]")
        tracks.append(f"[t{n}]")
        n += 1
    for h in plan.get("hits", []):
        cmd += ["-i", ROOT / "assets/audio" / h["file"]]
        slow = f"asetrate={round(48000 * h['pitch'])}," if "pitch" in h else ""
        room = f"aecho=0.8:0.7:90|170|310:{h['room']}|{h['room'] * 0.6:.2f}|{h['room'] * 0.35:.2f}," if "room" in h else ""
        parts.append(f"[{n}:a]aresample=48000,{slow}aresample=48000,aformat=channel_layouts=stereo,{room}volume={h.get('db', 0)}dB,adelay={round((starts[h['shot']] + h.get('at', 0)) * 1000)}:all=1[t{n}]")
        tracks.append(f"[t{n}]")
        n += 1
    parts.append("".join(tracks) + f"amix=inputs={len(tracks)}:normalize=0:duration=first,alimiter=limit=0.89:level=0[sound]")
    raw = out / f"{plan['name']}_raw.mp4"
    code, said = run(cmd + ["-filter_complex", ";".join(parts), "-map", "[v]", "-map", "[sound]", "-c:v", "libx264", "-preset", "medium", "-crf", 17, "-pix_fmt", "yuv420p",
                            "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-c:a", "pcm_s16le", "-f", "mov", "-t", f"{total:.4f}", raw])
    if code:
        sys.exit(said[-2000:])
    film_at = out / f"{plan['name']}.mp4"
    said = run(["ffmpeg", "-hide_banner", "-i", raw, "-vn", "-af", "loudnorm=print_format=json", "-f", "null", "-"])[1]      # measured as a whole, so that quiet parts stay quiet
    m = json.loads(said[said.rindex("{"):said.rindex("}") + 1])
    code, said = run(["ffmpeg", "-y", "-v", "error", "-i", raw, "-c:v", "copy", "-af", f"volume={plan.get('lufs', -14) - float(m['input_i']):.2f}dB,aresample=192000,alimiter=limit=0.8:attack=2:release=60:level=0,aresample=48000",
                      "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", film_at])
    if code:
        sys.exit(said[-2000:])
    raw.unlink()
    print(f"{film_at}  {seconds(film_at):.2f} s, was {m['input_i']} LUFS")
    return film_at


def sheet(film_at, n=12):
    from PIL import Image
    long = seconds(film_at)
    w, h, gap = 640, 360, 6
    page = Image.new("RGB", (3 * w + 4 * gap, ((n + 2) // 3) * (h + gap) + gap), (12, 10, 14))
    with tempfile.TemporaryDirectory() as tmp:
        for i in range(n):
            one = f"{tmp}/{i}.png"
            run(["ffmpeg", "-y", "-v", "error", "-ss", f"{long * (i + 0.5) / n:.3f}", "-i", film_at, "-frames:v", 1, "-vf", f"scale={w}:{h}", one])
            page.paste(Image.open(one), (gap + i % 3 * (w + gap), gap + i // 3 * (h + gap)))
    at = film_at.with_name(film_at.stem + "_sheet.png")
    page.save(at)
    print(at)


def main():
    a = argparse.ArgumentParser()
    a.add_argument("list"), a.add_argument("out")
    a.add_argument("--only", default=""), a.add_argument("--jobs", type=int, default=2), a.add_argument("--join", action="store_true")
    a.add_argument("--no-join", action="store_true")
    o = a.parse_args()
    listing = pathlib.Path(o.list).resolve()
    out = pathlib.Path(o.out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    plan = json.loads(listing.read_text())
    which = [] if o.join else [int(x) for x in o.only.split(",")] if o.only else list(range(len(plan["shots"])))
    bad = False
    with concurrent.futures.ThreadPoolExecutor(o.jobs) as pool:
        for i, take in pool.map(lambda i: film(listing, i, out), which):
            print(f"shot {i}: {json.dumps(take)}")
            bad = bad or "error" in take or take.get("same") is False
    if bad:
        sys.exit("Something above went wrong. Nothing was joined.")
    if not o.no_join:
        sheet(join(plan, out))


if __name__ == "__main__":
    main()
