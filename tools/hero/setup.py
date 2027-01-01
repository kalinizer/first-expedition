"""Fetches what the builders start from into tools/hero/.cache (about 230 MB, never committed): VRoid's CC0 sample people and MakeHuman's CC0 body.
    python3 tools/hero/setup.py
Needs only Python and git. Every file is pinned to one version, and the sample people are checked against their checksums."""
import hashlib,json,os,struct,subprocess,sys,urllib.request
HERE=os.path.dirname(os.path.abspath(__file__)); TO=os.path.join(HERE,".cache")
VROID="https://raw.githubusercontent.com/madjin/vrm-samples/e16eb187100149a315ad92c3c9968f1d5baa6c7d/vroid/beta/"
SAMPLES={          # the first six are used now. The last three have the same face mesh as the other women, so they can lend their faces
    "Sakurada_Fumiriya":"d8fb05f33e377df028cb6b9d58c441ce68326c41fa23f6c735d40c65ae3dc710","HairSample_Male":"7aeca142dabbc26ba0f5b9c998c8f3cb6df341287d67788427ac837223785a3f",
    "Sendagaya_Shino":"1e177c1a7b14f783a9c48395831db8616260d3bddd4154cb2784b779adca49b5","Darkness_Shibu":"0b50573d2d054d98c0a6fc5a5ce872e1b2c8bff8718476ff72a9a68c48674fd8",
    "Victoria_Rubin":"b1372131bdbf233f46320146d565f342a7e4f6f4b8f2aefb301f1a283ec07e1e","Vita":"f2bf78f28a24e2f75f5ca0b6c3b646654c394e4b03592dfaa0d0633ef0972b4d",
    "Vivi":"eaf902e041a7a810f1423599ae75682f61184ab6ef0206da9a8ed9caa8ec3a9d","Sendagaya_Shibu":"b7bcad5e5890abc4d7c65f9afc31da2445db03197d44f1ec10447f9db5abeaff",
    "HairSample_Female":"adfd242317aaabc773f31f7fff7b013979fbb5baa47e97427a78913d9cb4e979"}
MPFB=("https://github.com/makehumancommunity/mpfb2","113dd36d0fc07068651ce4a9b12e9afd437e0f8e")          # its assets are CC0 (LICENSE.ASSETS.md); none of its code is used
def right(p,sha): return os.path.exists(p) and hashlib.sha256(open(p,"rb").read()).hexdigest()==sha
def licence(p): b=open(p,"rb").read(); n=struct.unpack("<I",b[12:16])[0]; return json.loads(b[20:20+n])["extensions"]["VRM"]["meta"]["licenseName"]
def samples():
    d=os.path.join(TO,"vroid"); os.makedirs(d,exist_ok=True)
    for n,sha in SAMPLES.items():
        p=os.path.join(d,n+".vrm")
        if not right(p,sha): print("fetching",n,flush=True); urllib.request.urlretrieve(VROID+n+".vrm",p)
        if not right(p,sha): sys.exit(f"{n}.vrm is not the file this was built from")
        if licence(p)!="CC0": sys.exit(f"{n}.vrm does not say CC0")
def body():
    d=os.path.join(TO,"mpfb2"); git=lambda *a: subprocess.run(["git","-C",d,*a],check=True)
    if os.path.exists(os.path.join(d,"src/mpfb/data/rigs")): return
    print("fetching MakeHuman's body",flush=True); os.makedirs(d,exist_ok=True)
    if not os.path.exists(os.path.join(d,".git")): git("init","-q"); git("remote","add","origin",MPFB[0])
    git("config","core.sparseCheckout","true"); git("sparse-checkout","set","src/mpfb/data","LICENSE.ASSETS.md"); git("fetch","-q","--depth","1","--filter=blob:none","origin",MPFB[1]); git("checkout","-q","FETCH_HEAD")
if __name__=="__main__": samples(); body(); print("everything is in",TO)
