# How a person is made

```
HeroData.visual ──> Dna.of ──> PersonLook ──> PersonParts ──> PersonStage ──> person_finish ──> picture
 (in the save)      50 genes   shapes, parts,  one bust,       small 3D room,   wall, or
                               colours, pose   mixed on CPU    toon shading     pencil on paper
```

| File | Job |
|---|---|
| `core/hero/Dna.gd` | The genes, their text form, and what a person without written genes was born with |
| `render/portrait/PersonLook.gd` | Genes, mood, clothes and wounds, turned into shapes, parts and colours |
| `render/portrait/PersonParts.gd` | The library `assets/people`: one bust, 121 shapes, 152 parts. Plain arithmetic, runs off the main thread |
| `render/portrait/PersonStage.gd` | The 3D room |
| `render/portrait/PortraitStudio.gd` | One portrait at a time, cached. Same `ask()` as before, so no screen had to change |
| `ui/overlays/FaceDesigner.gd` | **Our tool, not for players.** Only there when the project runs from the Godot editor: a person's page, tab Person |
| `tests/Crowd.gd` | Prints sheets of people to look at |

**Rules that must hold**
- The same person always gets the same face: all chance comes from the face seed.
- Every mood is the same skull with other muscles, so a face cannot drift between moods.
- Looks never change play. A designed face keeps its age and its marks (`Dna.give`).
- Heads differ in height, so `PersonParts.shaped` moves everybody's eyes to one height. Without that the neck bends in the wrong place and twists the jaw.
- No library, no crash: `PortraitStudio` paints with the old `FaceSketch`.

**Cost**, measured on an M2 Mac: about 18 ms per portrait on a worker thread, 26 at most in a crowd of 28 (`Crowd.gd` prints it), then cached. Drawn at twice the size and scaled down; that part was not timed. Library 10.7 MB. Not measured on a phone.
