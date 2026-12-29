# Who somebody is, written down

**In a save** (`HeroData.visual`): what was there before, plus `dna` and `elder`, and only for people whose face was designed. Everybody else is worked out from `face`, so old saves need nothing.

**DNA** is `FE1-` and base64 of one byte for each gene, then one check byte. 128 is the middle of a slider.
- New genes go at the end of `Dna.GENES`. New choices go at the end of a list in `Dna.PICKS`. Never remove or reorder: old texts would mean somebody else.
- Shorter texts from older versions are filled up with the middle.

**Written characters**: `characters/<ID>/identity.json`
| Field | Meaning |
|---|---|
| `id`, `schema`, `label`, `tier` | Fixed name, version 1, short description, how much care they get |
| `body`, `mind`, `dress` | For people: what an artist or writer needs to keep them consistent |
| `sprite` | Their figure in the field |
| `dna` | Their face. Paste it from the designer |

These five are examples. The game does not hand them out yet.
