# Heroes: handoff for the agent who finishes them

Written 1 January 2027, on branch `new-heroes`, which starts at build 24 (`48de99e`). You need nothing from earlier conversations. Read this page,
then `AGENTS.md`. Where an older page in `docs/` describes another look for people ("no large eyes", "drawn"), this page wins: the owner approved
the two people below on 1 January 2027.

**Your job: make every hero the game creates look as good as these two, and make each of them somebody of their own.**

![The approved man and woman](docs/heroes/1-man-and-woman-close.jpg)
![Standing](docs/heroes/2-man-and-woman-standing.jpg)

More in `docs/heroes/`: her from four sides, four more outfits, and a fight with the portraits and the Wardrobe.

## 1. What is approved
- An anime face in the manner of VRoid on a body with real anatomy: clean two-tone light on the skin, a soft shade under the nose, clear eyes with
  highlights, thin ink lines, hair in large smooth locks with a band of light and a second colour at the tips.
- Painted cloth with folds, seams, woven borders, leather and plates. Nobody in this set wears blue and gold, which looked borrowed.
- Her own body, face, seven haircuts and cuts: laced girdle, boots over the knee, narrower waist and shoulders.

Vary around this style. Do not change the style.

## 2. Limits
- The friend's files stay as they are: everything in `characters/` and `assets/live/`. New models stand beside them.
- Every person is clearly an adult, in face and in proportions, and dressed. Nothing sexual in clothes, poses or camera.
- Nothing copied from another game, comic or real person. Every source is CC0 and has its row in `docs/licenses.md`, added in the same commit.
- A look never changes a fight. `x_wardrobe` plays the same fight in two outfits and compares them.
- Named heroes (Bakugam, Baferu and the others) keep their names and the traits they are known by, such as freckles or hair colour.
- New fields of a look go at the END of `StarLook.FIELDS` and nothing is taken out, or saved looks turn into other people.
- This repository is public. No keys, no private notes, no source files of others beyond what `docs/licenses.md` names.

## 3. Set up
What was used: Linux, Python 3.13.18, `bpy` 5.3.1 (Blender as a Python module), NumPy 2.6.0, SciPy 1.18.1, Pillow 13.0.0, Godot 4.8 stable.

On the owner's MacBook Air (M2, 8 GB): PyPI lists builds of all four packages for Apple silicon and Python 3.13. `bpy` 5.3.1 asks for macOS 13 or
newer. **None of this has been run on a Mac.** `bpy` needs exactly Python 3.13; get it from python.org if `python3.13` is missing.

```
git fetch origin && git switch new-heroes
export GODOT=/path/to/godot                     # on a Mac: .../Godot.app/Contents/MacOS/Godot
"$GODOT" --headless --path . --import           # once, before anything else. The first time takes minutes

python3.13 -m venv tools/hero/.venv             # only needed to rebuild models
tools/hero/.venv/bin/pip install -r tools/hero/requirements.txt
python3.13 tools/hero/setup.py                  # 244 MB into tools/hero/.cache, pinned and checked, never committed
tools/hero/.venv/bin/python tools/hero/build.py woman      # or man, or both
```
One person took about 45 seconds on 4 cores and 15 GB. With 8 GB build one at a time (`build.py` does) and close Godot first.
To play: open the project in Godot and run it, or `"$GODOT" --path .`. The Wardrobe opens from a hero's page.

Looking at things:
```
# several faces beside each other in half a minute, nothing built. HERO=man for him
HERO=woman MPFB_DATA=x tools/hero/.venv/bin/python tools/hero/try_faces.py faces.png 'now={}' 'older={"jaw_long":0.7,"eye_big":-0.3}' 'other={"base":"Victoria_Rubin"}'
# pictures as the Wardrobe shows them: the words are explained in tools/hero/Shots.gd
W=700 H=900 "$GODOT" --path . --script res://tools/hero/Shots.gd -- "/tmp/shot%d.png" "Vanguard:idle:1:whole:0,90,180:body=1,hair=4,tips=14:ease:;Dawn:idle:1:face:15::ease:angry"
```
Tests: `tools/dev/cases.sh` for all, `tools/dev/cases.sh x_wardrobe x_portraits x_live_cast` for people. Always import first.

## 4. How it fits together
**Builders, `tools/hero/`.** `hero.py` puts everything together and writes `assets/star/` (him) or `assets/star/her/` (`HERO=woman`). Both folders
hold the same names: `man.glb` is the detailed person for menus and portraits, `star.glb` the light copy that fights, then the pictures and `poses.json`.

| File | What it does |
|---|---|
| `vrm.py`, `fit.py` | Read a VRoid sample; put it on the bones of the game. **She is built at his size and brought back to hers at the very end** (`fwd`, `back`), so clothes are written once, in a man's heights. The chin must stay inside the part that is scaled evenly, or her jaw stretches |
| `flesh.py` | The bare body, from MakeHuman |
| `face.py` | `warp` holds every shape a face can take. `GROWN` is the finished face: `HERS` for her, `FIRST` and a little more for him. `CHOICES` become sliders, `EASY` expressions |
| `hair.py` | Haircuts from locks that VRoid's samples bring: `styles()` his, `styles_her()` hers. Chosen, moved, lengthened, never grown by code |
| `cloth.py`, `wear.py` | Every garment and its painted relief. `HER` marks her own cuts |
| `folk.py`, `folkwear.py` | Clothes from home: robe, wrapped jacket with wide trousers, embroidered shirt with a woven wrap, wool tunic with a pelt, riding coat, pleated linen, checked cloak, draped tunic, poncho, flared coat: one for each of the ten peoples. All are built at once (HERO=man and HERO=woman, two to four minutes each) and share one picture. Files of their own, together below 30 MB (`folk*.glb`, `folk*.png`), so building them changes nobody. The lighter copy has one layer, its back painted as the lining (UV.x from 2 on). Look at them in poses with `tests/ClothesSheet.gd` |
| `poses.py`, `out.py`, `rig.py` | Standing poses; writing the glb |

**Game.** `render/star/StarLook.gd` is what somebody wears as one byte for each field, saved as text in `HeroData.visual["wardrobe"]`.
`of(visual)` gives the chosen look, or `born(visual)` when nothing was chosen. `StarFigure.gd` shows the detailed person, `StarRoom.gd` the room of the
Wardrobe, `render/hero/LiveFigures.gd` sews the light copy (kinds `star` and `star_her`), `render/portrait/FigureStage.gd` takes the portraits,
`ui/overlays/Wardrobe.gd` is the screen.

**Started, not finished:** the last two fields. `body` works and comes from who somebody is. `kind` (classic, cool, fierce, gentle, mature) is only
reserved: both figures already look for shapes called `kind_cool` and so on, but the models have none and no page offers it.

**As it is now:** everybody who `fits()` (the body of a man or a woman) gets the new models. Without a saved `wardrobe` they wear what `born()` gives:
face and hair from their genes, clothes by their trade (the weapon), rank and armour, colours from the face seed (`DeterministicStream`, tag `WEARING`).
Nothing is written into a save. A promotion adds pieces and brighter metal and repaints nothing. `x_wardrobe` pins one born look; if that check fails,
everybody in every save has changed.

**Clothes from home.** `wears` in `data/peoples.json` says what a people wears and how likely (0.65). `Peoples.wears` decides when somebody comes and `GameSession._welcome` writes it into `visual["folk"]`, so whoever was there before keeps what they wear. Mail and plate win over it. Only pictures read it: `x_folk`. All ten have something. Who wears linen, toga or poncho has bare arms and sandals, no gloves and no boots. Pictures: `docs/heroes/21` to `24`. Not good yet: a corner of the poncho stands up when both arms are overhead, and a boot can come through the wide trousers in a turning kick.

**Helmets and hoods:** there are none for these models, so none are drawn: whoever wears one by the old figures shows their own hair. Somebody whose
genes say hood, bandana or bald gets one of four short cuts. Nobody is bald and nothing goes through a helmet. Beards are missing for the same reason.

**Marks** (`LiveMarks.gd`) are on the copy that fights and stands at home: linen, the keepsake's cloth and the scar, as material 2 of `star_fight`.
Portraits and the Wardrobe use the detailed models and show none, as the old portraits showed none. Only swords are made for the detailed models, so a
portrait takes other weapons and shields from the light copy (`FigureStage.in_hand`).

**Still missing on them:** the glow of an awake engraving (`aura_` layers), freckles, paint, burns and ink (`visual.mark`; an eyepatch is worn), beards,
hats, and grey age. Measured on an M2 Mac at 1600x900, high: 40 people at home are 40 of 60 world draw calls, the same as the old figures, and over the
30 of `docs/DEVICE_PROFILING.md` before and after. Fight with five: 24 calls; textures 227 MB before, 244 MB after; all video memory 729 to 701 MB.

## 5. What failed, so do not do it again
- **Realistic heads.** MakeHuman heads reshaped by code were tried for three rounds and turned down each time. They read stiff.
- **Hair grown by code** looked like scales. VRoid's own locks look right.
- **Stretching a slim anime body onto the game's bones.** The anatomy was wrong everywhere. The body is MakeHuman's, only the head is VRoid's.
- **Pushing the man's age further.** One step (longer jaw, slightly smaller eyes) kept his charm, the second lost it. Small steps, always beside the approved face.
- **Judging a change in grey or from far away only.** Look at the face close up in `Shots.gd`, from the front, 35 degrees and the side.
- The triangles of a mouth are sorted from back to front in `hero.py`. Without that the tongue and the throat cover the teeth.

## 6. What is left, in this order

1. **Her face a little older.** She reads younger than he does. Start from `HERS` in `face.py`: `jaw_long` up, `eye_big` down, `eye_narrow` up, in small steps.
   *Done when* she is clearly an adult beside him in the same picture as `1-man-and-woman-close.jpg`, and still as charming beside the approved one.
2. **Slimmer boots for both.** The toes are round and clunky. `boots` in `wear.py`: the offsets `o`, the list of `tip`, the sole.
   *Done when* a boot looks like a leather boot from the front and the side, and no foot pokes through in idle, ready, attack, run and hit.
3. **Faces that are different people.** The four other outfits in the pictures still share her one face, and the men share his. This is what matters most.
   - Women: seven of the CC0 samples have the same face mesh (`Sendagaya_Shino`, `Sendagaya_Shibu`, `Darkness_Shibu`, `Victoria_Rubin`, `Vita`, `Vivi`,
     `HairSample_Female`; `setup.py` fetches all of them). In `hero.py`, a shape `kind_x` can be that sample's face, grown the same way, minus hers.
     Several samples look very young: age each one until it passes check 1, and leave out what does not.
   - Men: only `HairSample_Male` and `Sakurada_Fumiriya` share a mesh, so the others come from `warp`: brows, eyes, nose, jaw, mouth.
   - Then give `kind` the page `"Face"` in `StarLook.FIELDS`, and choose it in `born()`.
   *Done when* five men and five women without hair colour, in the same outfit and haircut, are told apart at a glance by somebody who has not seen them.
4. **Every hero gets a whole look of their own, and keeps it.** `born()` already reads face, hair, skin and eyes from the genes in `Dna.gd`, but always gives
   the same outfit. Add outfit, dyes and extras, going by trade, rank and the clothes they have now. Chance comes from `DeterministicStream.derive` with a
   tag of its own in `SeedManager.STREAMS`, never from `randi()`; do not change the number or order of genes. Then let `has()` answer yes for everybody
   who `fits()`. Helmets and hoods are left out by `to_sew` today: decide how they show.
   *Done when* the same hero looks the same after saving, loading and restarting; a look kept in the Wardrobe wins over the born one, and "As they came to us"
   brings the born one back; old saves open.
   Watch the cost: each look has materials of its own, so a full settlement may pass the 30 draw calls in `docs/DEVICE_PROFILING.md`. Measure it.
5. **A large random batch.** Write a script that makes at least 300 heroes the way the game does, both bodies, every haircut and outfit. Look for holes at
   neck, wrist and waist, hair through plates and collars, cloth through legs in five movements, and near twins: compare the looks as numbers and then look at the closest pairs.
   *Done when* a contact sheet of 48 shows nobody twice and the list of faults is empty. Keep the sheet in `docs/heroes/`. Show it to the owner before going on.
6. **Men and women together** in a real fight and in the base, from the distance people play at.
7. **Monsters**, in the same style, only after the owner has seen the heroes.

Smaller things seen and left: her brows hide under the fringe, sleeves puff a little at the shoulder, her gaze is straight ahead.

## 7. Joining it with the newest build
This branch was made from `main` at build 24. `git fetch`, make a new branch from the newest build, merge `new-heroes` into it, and never the other way
round on `main`. It also holds the new look of fights, menus and monsters from the round before, so it touches more than heroes. `docs/SPLIT.md` says who owns which folder:
this branch also changed files on the Code side (`core/GameSession.gd`, `core/GameState.gd`, `net/CommandGate.gd`, several in `ui/`), so tell them.

If there are conflicts, these matter most: `render/hero/LiveFigures.gd`, `render/hero/ModularSpriteAssembler.gd`, `render/portrait/PortraitStudio.gd`,
`core/GameSession.gd` (`dress_up`, `keep_outfit`, the closet in the save), `net/CommandGate.gd`, `ui/dossier/HeroDossierPanel.gd`. Models and pictures in
`assets/star/` never need merging by hand: build them again.

After the merge: import, `tools/dev/cases.sh` with 0 failed, then by hand: open an old save, dress a man and a woman, keep both, restart, fight with both,
look at the portraits. Then a real phone.

## 8. What was tested
On Linux, 1 January 2027, with the models on this branch:
- The whole suite: 149 groups, 7,881 checks passed, 0 failed.
- A fresh clone, following section 3: packages, `setup.py`, `build.py woman`, `try_faces.py` and `Shots.gd` all worked, and the woman it built looks the same. Her files
  are not byte for byte the same after a build, so do not commit them unless you changed something. `build.py man` was not run from the fresh clone;
  the same `hero.py` built him shortly before.
- The Wardrobe with a woman, and a fight with men and women together, seen in pictures taken from the real client.

Not tested: anything on a Mac, any phone or tablet, frame rate, the size of a release build, and joining with a build newer than 24.
