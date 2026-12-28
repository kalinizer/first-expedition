cd ${G:-$(cd "$(dirname "$0")/../.." && pwd)}
D=${2:-Standard}
for k in 0 1 2 3; do timeout 170 godot --headless --path . --script res://tests/Soak.gd -- $1 $D $((1+k*1000)) > /tmp/${N:-main}soak$k.txt 2>&1 & done; wait
grep -hE 'ERROR' /tmp/${N:-main}soak?.txt | sort | uniq -c | head
SOAKP=/tmp/${N:-main}soak python3 - <<'P'
import re,collections
A=collections.OrderedDict();F=collections.OrderedDict()
for k in range(4):
    mode=None
    for l in open(__import__('os').environ.get('SOAKP','/tmp/mainsoak')+f'{k}.txt'):
        m=re.match(r'== (.*): (\d+) of (\d+) accounts cleared Floor 3, ([\d.]+) days, ([\d.]+) dead each, (\d+) promotions tried, (\d+) fusions, (\d+) engravings, (\d+) ref',l)
        if m:
            mode=m[1]; a=A.setdefault(mode,[0]*8); n=int(m[3])
            for i,v in enumerate([int(m[2]),n,float(m[4])*n,float(m[5])*n,int(m[6]),int(m[7]),int(m[8]),int(m[9])]): a[i]+=v
        m=re.match(r'\s+Floor (\d): +(\d+) runs  clear +(\d+)%  wipe +(\d+)%  evac +(\d+)%  dead/run ([\d.]+)  hurt/run ([\d.]+)  (\d+) s',l)
        if m:
            f=F.setdefault((mode,int(m[1])),[0]*7); n=int(m[2]); f[0]+=n
            for i in range(3,9): f[i-2]+=float(m[i])*n
for mode,a in A.items():
    print(f"{mode}: cleared {a[0]}/{a[1]}, {a[2]/a[1]:.1f} days, {a[3]/a[1]:.1f} dead each, promos {a[4]}, fusions {a[5]}, engr {a[6]}, refusals {a[7]}")
    for f in (1,2,3):
        if (mode,f) in F:
            v=F[(mode,f)];n=v[0];print("   F%d n=%d clear %.0f%% wipe %.0f%% evac %.0f%% dead %.2f hurt %.2f  %.0fs"%(f,n,*[x/n for x in v[1:]]))
P
