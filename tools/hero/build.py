"""Builds the man, the woman or both, one after the other, then their standing poses, then what they wear where they come from, then lets Godot read them in.
    tools/hero/.venv/bin/python tools/hero/build.py [man|woman|both]
GODOT names the Godot program when it is not simply "godot"; without one that last step is left to you. About a minute for each person."""
import os,subprocess,sys
HERE=os.path.dirname(os.path.abspath(__file__)); GAME=os.path.normpath(os.path.join(HERE,"../.."))
who={"man":["man"],"woman":["woman"],"both":["man","woman"]}[sys.argv[1] if len(sys.argv)>1 else "both"]
for w in who:
    env={**os.environ,"HERO":w}; env.setdefault("MPFB_DATA",os.path.join(HERE,".cache/mpfb2/src/mpfb/data"))
    for f in("hero.py","poses.py","folk.py"): print("----",w,f,flush=True); subprocess.run([sys.executable,os.path.join(HERE,f)],env=env,cwd=HERE,check=True)
try: subprocess.run([os.environ.get("GODOT","godot"),"--headless","--path",GAME,"--import"],check=True,stdout=subprocess.DEVNULL)
except FileNotFoundError: print("Godot was not found. Set GODOT and run: $GODOT --headless --path . --import")
