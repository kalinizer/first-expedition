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
        code, said = run([os.environ.get("GODOT", "godot"), "--path", ROOT, "--resolution", "1920x1080", "--fixed-fps", FPS, "--disable-vsync", "--write-movie", raw,
                          "--script", "res://tools/teaser/film.gd", "--", "shot", listing, i], timeout=400)
        take = next((json.loads(l[5:]) for l in said.splitlines() if l.startswith("TAKE ")), {"error": said[-1500:]})
        wrong = [l for l in said.splitlines() if "ERROR" in l and "at exit" not in l and "never freed" not in l]      # the program is closed in the middle of a fight
        if wrong:
            print(f"shot {i} complains:", *sorted(set(wrong))[:6], sep="\n  ")
        if "error" in take:
            return i, take
        begin, long = take["first"] / FPS, take["frames"] / FPS
        code, said = run(["ffmpeg", "-y", "-v", "error", "-i", raw, "-ss", f"{begin:.4f}", "-t", f"{long:.4f}", "-r", FPS, "-c:v", "libx264", "-preset", "medium", "-crf", 14,
                          "-vf", "scale=1920:1080:flags=lanczos:in_range=full:out_range=tv,format=yuv420p", "-c:a", "aac", "-b:a", "256k", "-ar", 48000, "-ac", 2, out / f"shot_{i:02d}.mp4"])
        if code:
            take["error"] = said[-800:]
        return i, take


def seconds(p):
    return float(run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", p])[1])


def join(plan, out):
    """Hard cuts between the shots, their own sound, and one piece of the game's music under all of it."""
    shots = plan["shots"]
    files = [out / f"shot_{i:02d}.mp4" for i in range(len(shots))]
    total = sum(s["seconds"] for s in shots)
    cmd = ["ffmpeg", "-y", "-v", "error"]
    for f in files:
        cmd += ["-i", f]
    parts = []
    for i, s in enumerate(shots):
        long = s["seconds"]
        parts.append(f"[{i}:v]trim=duration={long},setpts=PTS-STARTPTS,fps={FPS},format=yuv420p,setsar=1[v{i}]")
        parts.append(f"[{i}:a]apad,atrim=duration={long},asetpts=PTS-STARTPTS,afade=t=in:d=0.03,afade=t=out:st={max(0, long - 0.08):.3f}:d=0.08[a{i}]")
    parts.append("".join(f"[v{i}][a{i}]" for i in range(len(shots))) + f"concat=n={len(shots)}:v=1:a=1[v][own]")
    sound = "[own]"
    if plan.get("music"):
        cmd += ["-stream_loop", "-1", "-i", ROOT / "assets/audio" / f"{plan['music']}.ogg"]
        parts.append(f"[{len(files)}:a]atrim=start={plan.get('music_from', 0)},asetpts=PTS-STARTPTS,atrim=duration={total},volume={plan.get('music_db', -9)}dB,aresample=48000,"
                     f"afade=t=in:d=0.4,afade=t=out:st={total - 1.6:.3f}:d=1.6[music]")
        parts.append("[own][music]amix=inputs=2:normalize=0:duration=first[mixed]")
        sound = "[mixed]"
    parts.append(f"{sound}alimiter=limit=0.89:level=0[sound]")
    film_at = out / f"{plan['name']}.mp4"
    code, said = run(cmd + ["-filter_complex", ";".join(parts), "-map", "[v]", "-map", "[sound]", "-c:v", "libx264", "-preset", "medium", "-crf", 19, "-pix_fmt", "yuv420p",
                            "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", "-t", f"{total}", film_at])
    if code:
        sys.exit(said[-2000:])
    print(f"{film_at}  {seconds(film_at):.2f} s")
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
