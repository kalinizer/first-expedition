# Licences

Everything in the game that somebody else made, and the tools it was made with. Nothing was bought and nothing was made by an image or sound generator.
The rule: CC0, public domain or our own work. A new asset gets its row here in the same commit.

## Tools

| Tool | Used for | Licence |
|---|---|---|
| Godot 4.8 | The engine, shipped with the game | MIT |
| Blender 5.3.1 | Building pieces (`tools/world/pieces.py`) and everybody who walks (`tools/figures`). Only a tool: what it makes is ours | GPL-3.0-or-later |
| Sculta 0.6.0 (`sculta-3d`) | Carving landmarks and other still things (`tools/world/carve.py`, sources in `tools/world/carved`). Only a tool, not shipped: what it makes is ours | MIT |
| Python, NumPy, Pillow | Baking textures and cutting sounds | PSF, BSD-3-Clause, MIT-CMU |
| FFmpeg | Reading recordings and writing Ogg Vorbis. Only a tool | LGPL-2.1-or-later, parts GPL |

## Models

All building pieces, props and plants are our own, made by `tools/world/pieces.py`.

People, goblins, beasts, their clothes, hair, armour and weapons are our own, made by `tools/figures`. Two things under them come from others:

| What | Source | Author | Licence |
|---|---|---|---|
| The bare body everybody starts from, and its shapes for age and build | [MakeHuman base mesh and targets](https://static.makehumancommunity.org/), through MPFB | MakeHuman Community | CC0 1.0 |
| The two heads that `tools/figures/heads/take.py` takes apart and `vhead.py` reshapes | HairSample_Male and HairSample_Female, sample models of VRoid Studio, marked CC0 in the files themselves | pixiv Inc., VRoid Project | CC0 1.0 |

The finely made heroes (`assets/star`, made by `tools/hero`) wears clothes, armour, swords and ornaments of our own. Under them:

| What | Source | Author | Licence |
|---|---|---|---|
| Face with its expressions, the upper neck, skin and eye pictures, and the cap | Sakurada_Fumiriya (men) and Sendagaya_Shino (women); the shapes only of Darkness_Shibu, Sendagaya_Shibu and Vita for other women's faces (`KINDS` in `tools/hero/face.py`), sample models of VRoid Studio, `licenseName` CC0 in the file itself | pixiv Inc., VRoid Project | CC0 1.0 |
| The body under the clothes, `tools/hero/flesh.py` | [MakeHuman base mesh and targets](https://static.makehumancommunity.org/), through MPFB | MakeHuman Community | CC0 1.0 |
| All locks of hair, chosen, moved and cut by `tools/hero/hair.py` | HairSample_Male, Sakurada_Fumiriya, Sendagaya_Shino, Darkness_Shibu, Victoria_Rubin, Vita and Vivi, sample models of VRoid Studio, marked CC0 in the files themselves | pixiv Inc., VRoid Project | CC0 1.0 |

Beards, lines of age, freckles and burns (`signs.png`, `signs2.png`) are our own: `tools/hero/signs.py` draws them from numbers.

VRoid's other samples, AvatarSample_A to C, are not CC0 and are not used. `tools/hero/vrm.py` refuses a file that does not say CC0. `tools/hero/setup.py` names the exact place, version and checksum of every source file.

## Fonts

Barlow, Grenze and JetBrains Mono, SIL Open Font License 1.1. The licence texts are beside them in `assets/fonts/`.

## Surface textures

Photographed surfaces from [Poly Haven](https://polyhaven.com), all CC0 1.0. `tools/world/bake_textures.py` recolours them and packs them into one array.
Layers not listed (metal, window, books, banner, rune, crystal) are computed by that script and are our own.

| Layer | Source | Author |
|---|---|---|
| ashlar | [Medieval Blocks 03](https://polyhaven.com/a/medieval_blocks_03) | Rob Tuytel |
| masonry | [Castle Brick Broken 06](https://polyhaven.com/a/castle_brick_broken_06) | Rob Tuytel |
| cobble | [Cobblestone Floor 08](https://polyhaven.com/a/cobblestone_floor_08) | Rob Tuytel |
| flag | [Pavement 02](https://polyhaven.com/a/pavement_02) | Dario Barresi, Charlotte Baglioni |
| mossy | [Mossy Rock](https://polyhaven.com/a/mossy_rock) | Rob Tuytel |
| rock | [Rock Face 03](https://polyhaven.com/a/rock_face_03) | Dario Barresi, Rico Cilliers |
| cracked | [Rock Boulder Cracked](https://polyhaven.com/a/rock_boulder_cracked) | Dario Barresi, Dimitrios Savva |
| blocks | [Marble 01](https://polyhaven.com/a/marble_01) | Rob Tuytel |
| brick | [Castle Brick 07](https://polyhaven.com/a/castle_brick_07) | Rob Tuytel |
| brick_fine | [Medieval Red Brick](https://polyhaven.com/a/medieval_red_brick) | Rob Tuytel |
| plaster | [Plastered Wall 02](https://polyhaven.com/a/plastered_wall_02) | Charlotte Baglioni |
| plaster_worn | [Damaged Plaster](https://polyhaven.com/a/damaged_plaster) | Amal Kumar |
| beam | [Rough Wood](https://polyhaven.com/a/rough_wood) | Rob Tuytel |
| planks | [Weathered Planks](https://polyhaven.com/a/weathered_planks) | Dario Barresi, Dimitrios Savva |
| boards | [Beam Wall 01](https://polyhaven.com/a/beam_wall_01) | Rob Tuytel |
| polished | [Wood Table Worn](https://polyhaven.com/a/wood_table_worn) | Dimitrios Savva, Rico Cilliers |
| painted | [Blue Painted Planks](https://polyhaven.com/a/blue_painted_planks) | Rob Tuytel |
| bark | [Bark Brown 02](https://polyhaven.com/a/bark_brown_02) | Rob Tuytel |
| nailed | [Medieval Wood](https://polyhaven.com/a/medieval_wood) | Rob Tuytel |
| rust | [Rusty Metal 02](https://polyhaven.com/a/rusty_metal_02) | Rob Tuytel |
| tile | [Roof Tiles 14](https://polyhaven.com/a/roof_tiles_14) | Rob Tuytel |
| slate | [Roof Slates 02](https://polyhaven.com/a/roof_slates_02) | Rob Tuytel |
| thatch | [Thatch Roof Angled](https://polyhaven.com/a/thatch_roof_angled) | Rob Tuytel, Dimitrios Savva |
| grass | [Rocky Terrain 02](https://polyhaven.com/a/rocky_terrain_02) | Amal Kumar |
| meadow | [Forest Ground 01](https://polyhaven.com/a/forrest_ground_01) | Rob Tuytel |
| dirt | [Dirt Floor](https://polyhaven.com/a/dirt_floor) | eye-candy.xyz |
| mud | [Brown Mud 03](https://polyhaven.com/a/brown_mud_03) | Rob Tuytel |
| gravel | [Gravelly Sand](https://polyhaven.com/a/gravelly_sand) | Dario Barresi |
| sand | [Sand 01](https://polyhaven.com/a/sand_01) | Rob Tuytel |
| snow | [Snow 02](https://polyhaven.com/a/snow_02) | Rob Tuytel |
| leaves | [Brown Mud Leaves 01](https://polyhaven.com/a/brown_mud_leaves_01) | Rob Tuytel |
| hessian | [Hessian 230](https://polyhaven.com/a/hessian_230) | colormass, Rico Cilliers |
| linen | [Rough Linen](https://polyhaven.com/a/rough_linen) | colormass, Rico Cilliers |
| leather | [Brown Leather](https://polyhaven.com/a/brown_leather) | Rob Tuytel |

## Sounds and music

Every sound is cut from recordings; none is computed. `tools/sound/effects.py` and `tools/sound/music.py` trim, pitch, filter and layer them. The notes of the music are our own, played by recorded instruments.
`tools/sound/derived.py` cuts the five sounds that each belong to one land, the bell of a floor and the brush of cloth out of those finished sounds: no new recordings.
331 recordings are used. The exact file and address of each is in `tools/sound/sources.json`, and which piece uses which in `tools/sound/used.json`.

### Instruments, drums, bells, glass and iron

[VSCO 2 Community Edition](https://github.com/sgossner/VSCO-2-CE) and [VCSL](https://github.com/sgossner/VCSL) by Versilian Studios and contributors, CC0 1.0. 252 samples.

### Nature

[Yellowstone Sound Library](https://www.nps.gov/yell/learn/photosmultimedia/soundlibrary.htm), **National Park Service**, public domain. The Service asks to be credited.

| Recording |
|---|
| yell-040201LowerGeyserBasinWindInTreesBinaural01011 |
| YELL-BisonRut-JenniferJerrett |
| yell-YELLDawnChorus |
| yell-YELLGrizzlyBearVocalizations20160520Android1 |
| yell-YELLLakeSoundscape20160914T03ms |
| yell-YELLgrizzlyA20160624SM3031431 |
| yell-YELLgrizzlyB20160624SM3031431 |

### The air of the Tower, feet, mail, breath, a woman's voice

Cut by `tools/sound/field.py` from 30 files of four packs on OpenGameArt, each marked CC0 on its own page (looked up on 1 January 2027).

| Pack | Author | Licence |
|---|---|---|
| [Sound Effects Pack](https://opengameart.org/content/sound-effects-pack) | Owlish Media | CC0 |
| [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2) | rubberduck | CC0 |
| [RPG Sound Pack](https://opengameart.org/content/rpg-sound-pack) | artisticdude | CC0 |
| [Wind](https://opengameart.org/content/wind) | IgnasD | CC0 |

### Everything else

From Freesound, taken from the [FSD50K](https://zenodo.org/records/4060432) collection, which records a licence for every clip. Only clips under CC0 1.0 were taken. FSD50K: E. Fonseca, X. Favory, J. Pons, F. Font, X. Serra.

| Recording | Author | Licence |
|---|---|---|
| [ool Door.wavScrumtrelecent Door.wav](https://freesound.org/s/62601/) | bsumusictech | CC0 1.0 |
| [chopping_meat.wav](https://freesound.org/s/101733/) | helenacm | CC0 1.0 |
| [record static.wav](https://freesound.org/s/102698/) | Cambra | CC0 1.0 |
| [4_Knife_Slash_D.wav](https://freesound.org/s/118795/) | lmbubec | CC0 1.0 |
| [5_Knife_Slash_E.wav](https://freesound.org/s/118796/) | lmbubec | CC0 1.0 |
| [8_Knife_Slash_H.wav](https://freesound.org/s/118799/) | lmbubec | CC0 1.0 |
| [grunting_Pigs_and_shouting_Geese.wav](https://freesound.org/s/127989/) | 1pjladd2 | CC0 1.0 |
| [Hockey - Huge Body Check Hit Into Boards](https://freesound.org/s/161996/) | producerdan | CC0 1.0 |
| [stonecrushing](https://freesound.org/s/164747/) | rucisko | CC0 1.0 |
| [Log Split](https://freesound.org/s/177045/) | Veridiansunrise | CC0 1.0 |
| [Short Swooshes.wav](https://freesound.org/s/181263/) | CapsLok | CC0 1.0 |
| [Bonfire Being Lit](https://freesound.org/s/186374/) | samararaine | CC0 1.0 |
| [Wooden chair, slide scrape on wood floor.wav](https://freesound.org/s/188204/) | SpliceSound | CC0 1.0 |
| [PageRustle](https://freesound.org/s/211246/) | Tomoyo Ichijouji | CC0 1.0 |
| [manshout.wav](https://freesound.org/s/220311/) | Ellenskellington | CC0 1.0 |
| [Injury scream](https://freesound.org/s/221543/) | joseppujol | CC0 1.0 |
| [Repair_metal.wav](https://freesound.org/s/244985/) | zbig77 | CC0 1.0 |
| [Pencil_on_paper_line.aif](https://freesound.org/s/249715/) | djwhity | CC0 1.0 |
| [Pig Squealing.mp3](https://freesound.org/s/260640/) | TheAcidRomance | CC0 1.0 |
| [pencilscratch.wav](https://freesound.org/s/318557/) | kbt3 | CC0 1.0 |
| [arrow hitting target.wav](https://freesound.org/s/321129/) | dleigh | CC0 1.0 |
| [Blocking Arm With Hand](https://freesound.org/s/321810/) | mmasonghi | CC0 1.0 |
| [Creak 6.wav](https://freesound.org/s/323559/) | jameswrowles | CC0 1.0 |
| [Sledgehammer Hitting Spike](https://freesound.org/s/351312/) | petebuchwald | CC0 1.0 |
| [Angry Pig Oinking](https://freesound.org/s/352698/) | josepharaoh99 | CC0 1.0 |
| [Breaking Wood INT.WAV](https://freesound.org/s/368621/) | Cribbler | CC0 1.0 |
| [Coin Drop Into Pot 2](https://freesound.org/s/369701/) | Mrguff | CC0 1.0 |
| [Leg vise - Clang](https://freesound.org/s/386196/) | ldezem | CC0 1.0 |
| [Wood - Chopping 4](https://freesound.org/s/386222/) | ldezem | CC0 1.0 |
| [Wood - Chopping 1](https://freesound.org/s/386223/) | ldezem | CC0 1.0 |
| [Wood - Chopping 1 snappy](https://freesound.org/s/386224/) | ldezem | CC0 1.0 |
| [Finger snap (recording)](https://freesound.org/s/387082/) | TKhelkar | CC0 1.0 |
| [Slap in the face](https://freesound.org/s/388274/) | Rodzuz | CC0 1.0 |
| [thump- cloth](https://freesound.org/s/389999/) | morganveilleux | CC0 1.0 |
| [Striking and Burning Match 170428_1474.wav](https://freesound.org/s/390338/) | megashroom | CC0 1.0 |
| [Striking and Burning Match 170428_1473.wav](https://freesound.org/s/390339/) | megashroom | CC0 1.0 |
| [FX_017_sword_swing_3.wav](https://freesound.org/s/390775/) | d00121058 | CC0 1.0 |
| [Snap of fingers](https://freesound.org/s/392115/) | edton | CC0 1.0 |
| [Longbow Release 1.wav](https://freesound.org/s/394178/) | saturdaysoundguy | CC0 1.0 |
| [Arrow Loose and Flyby](https://freesound.org/s/394180/) | saturdaysoundguy | CC0 1.0 |
| [Arrow  Loose.wav](https://freesound.org/s/394185/) | saturdaysoundguy | CC0 1.0 |
| [hammer pounding on wood.wav](https://freesound.org/s/394891/) | Ryujin95 | CC0 1.0 |
| [thunder boomer_raw.wav](https://freesound.org/s/394959/) | parabolix | CC0 1.0 |
| [Sword Movement Single 3](https://freesound.org/s/395264/) | deleted_user_6479820 | CC0 1.0 |
| [Sword Movement Single 2](https://freesound.org/s/395265/) | deleted_user_6479820 | CC0 1.0 |
| [Sword Movement Single 1](https://freesound.org/s/395266/) | deleted_user_6479820 | CC0 1.0 |
| [ClothingEquip.mp3](https://freesound.org/s/396429/) | SoundEffEcks | CC0 1.0 |
| [Death_sound.wav](https://freesound.org/s/398007/) | Rickplayer | CC0 1.0 |
| [3 people laughing together.mp3](https://freesound.org/s/399089/) | rwan0731 | CC0 1.0 |
| [laughs](https://freesound.org/s/403058/) | wrc4all | CC0 1.0 |
| [Wood_Bones_Break_Quick_Dry - 04.wav](https://freesound.org/s/403642/) | LamaMakesMusic | CC0 1.0 |
| [Wood_Bones_Break_Quick_Dry - 02.wav](https://freesound.org/s/403644/) | LamaMakesMusic | CC0 1.0 |
| [Wood_Bones_Break_Quick_Dry - 01.wav](https://freesound.org/s/403645/) | LamaMakesMusic | CC0 1.0 |
| [coin_hits_ground_2.wav](https://freesound.org/s/405426/) | joseph.larralde | CC0 1.0 |
| [coin_hits_ground_1.wav](https://freesound.org/s/405427/) | joseph.larralde | CC0 1.0 |
| [Cutlery-004.wav](https://freesound.org/s/406427/) | kretopi | CC0 1.0 |
| [Cutlery-002.wav](https://freesound.org/s/406429/) | kretopi | CC0 1.0 |
| [Knife Stab.wav](https://freesound.org/s/411743/) | neilsher | CC0 1.0 |
| [Pencil Scribbles.m4a](https://freesound.org/s/412155/) | chancelombardo | CC0 1.0 |
| [Combust.wav](https://freesound.org/s/412558/) | GrimGrum | CC0 1.0 |
| [Male_Scream_11.wav](https://freesound.org/s/416537/) | AlineAudio | CC0 1.0 |
| [Male_Scream_10.wav](https://freesound.org/s/416538/) | AlineAudio | CC0 1.0 |
| [Snapping Fingers.mp3](https://freesound.org/s/416960/) | Yin_Yang_Jake007 | CC0 1.0 |
| [Light Rainfall.mp3](https://freesound.org/s/416961/) | Yin_Yang_Jake007 | CC0 1.0 |
| [put_down_a_fork.wav](https://freesound.org/s/418520/) | 14FPanskaKremenakova_Marie | CC0 1.0 |
| [put_down_a_plate.wav](https://freesound.org/s/418523/) | 14FPanskaKremenakova_Marie | CC0 1.0 |
| [Chopping wood.wav](https://freesound.org/s/419928/) | 14FPanskaSilovsky_Petr | CC0 1.0 |
| [Guffaw(laughing).mp3](https://freesound.org/s/421723/) | Navadaux | CC0 1.0 |
| [CoughingFit.wav](https://freesound.org/s/432377/) | Sam54123 | CC0 1.0 |
| [Dry cough.wav](https://freesound.org/s/432380/) | Fedor_Ogon | CC0 1.0 |
| [Fireworks 3](https://freesound.org/s/434205/) | JacksonML | CC0 1.0 |
| [Chain pulley 750kg - Pulled up 1 short](https://freesound.org/s/386172/) | ldezem | CC0 1.0 |
| [Chain pulley 750kg - Pulled down 1 short](https://freesound.org/s/386173/) | ldezem | CC0 1.0 |
| [writing - chalk - left to right 01.wav](https://freesound.org/s/398490/) | Anthousai | CC0 1.0 |
| [Boiling Pot.wav](https://freesound.org/s/426355/) | pbharri | CC0 1.0 |
| [Tea Pot Lid; Opening.wav](https://freesound.org/s/389685/) | meggiepie | CC0 1.0 |
| [Distant Thunder.wav](https://freesound.org/s/195522/) | sarson | CC0 1.0 |
| [thunder rumble 1.wav](https://freesound.org/s/234736/) | FenrirFangs | CC0 1.0 |
| [Thunder Clap And Rumble](https://freesound.org/s/397952/) | Kinoton | CC0 1.0 |
| [rain_tin_roof.flac](https://freesound.org/s/415236/) | Cheeseness | CC0 1.0 |
| [January rain on a roof.aif](https://freesound.org/s/333509/) | mmorgaine | CC0 1.0 |
| [HeavyRainOnRoof.wav](https://freesound.org/s/397409/) | edsward | CC0 1.0 |
| [Rain in the woods](https://freesound.org/s/338372/) | Trollarch2 | CC0 1.0 |
| [Tent - int - rain on canvas.wav](https://freesound.org/s/117625/) | soundmary | CC0 1.0 |
| [Infant Heartbeat.ogg](https://commons.wikimedia.org/wiki/File:Infant_Heartbeat.ogg) | Huckelberry A. Finne | Public domain |

## The teaser and the promotional pictures (not in the game)

Used for the 60 second film and the banners only. None of these files is in the game or in this repository.

| What | Made by | Licence |
|---|---|---|
| [Signal to Noise](https://www.scottbuckley.com.au), the music of the film | Scott Buckley | CC-BY 4.0, credit needed wherever the film is shown |
| Blender 5.3.1, the rendered scenes | Blender Foundation | GPL, the pictures made with it are ours |
| [aerial_grass_rock](https://polyhaven.com/a/aerial_grass_rock) | Poly Haven | CC0 1.0 |
| [antique_estoc](https://polyhaven.com/a/antique_estoc) | Poly Haven | CC0 1.0 |
| [belfast_sunset_puresky](https://polyhaven.com/a/belfast_sunset_puresky) | Poly Haven | CC0 1.0 |
| [castle_brick_07](https://polyhaven.com/a/castle_brick_07) | Poly Haven | CC0 1.0 |
| [castle_brick_broken_06](https://polyhaven.com/a/castle_brick_broken_06) | Poly Haven | CC0 1.0 |
| [coastal_cliff_01](https://polyhaven.com/a/coastal_cliff_01) | Poly Haven | CC0 1.0 |
| [dead_tree_trunk](https://polyhaven.com/a/dead_tree_trunk) | Poly Haven | CC0 1.0 |
| [dead_tree_trunk_02](https://polyhaven.com/a/dead_tree_trunk_02) | Poly Haven | CC0 1.0 |
| [dikhololo_night](https://polyhaven.com/a/dikhololo_night) | Poly Haven | CC0 1.0 |
| [evening_road_01_puresky](https://polyhaven.com/a/evening_road_01_puresky) | Poly Haven | CC0 1.0 |
| [fern_02](https://polyhaven.com/a/fern_02) | Poly Haven | CC0 1.0 |
| [fir_sapling_medium](https://polyhaven.com/a/fir_sapling_medium) | Poly Haven | CC0 1.0 |
| [fir_tree_01](https://polyhaven.com/a/fir_tree_01) | Poly Haven | CC0 1.0 |
| [forrest_ground_01](https://polyhaven.com/a/forrest_ground_01) | Poly Haven | CC0 1.0 |
| [gothic_statue](https://polyhaven.com/a/gothic_statue) | Poly Haven | CC0 1.0 |
| [grass_medium_01](https://polyhaven.com/a/grass_medium_01) | Poly Haven | CC0 1.0 |
| [grass_medium_02](https://polyhaven.com/a/grass_medium_02) | Poly Haven | CC0 1.0 |
| [horse_statue_01](https://polyhaven.com/a/horse_statue_01) | Poly Haven | CC0 1.0 |
| [kite_shield](https://polyhaven.com/a/kite_shield) | Poly Haven | CC0 1.0 |
| [kloppenheim_02_puresky](https://polyhaven.com/a/kloppenheim_02_puresky) | Poly Haven | CC0 1.0 |
| [medieval_blocks_02](https://polyhaven.com/a/medieval_blocks_02) | Poly Haven | CC0 1.0 |
| [modular_fort_01](https://polyhaven.com/a/modular_fort_01) | Poly Haven | CC0 1.0 |
| [mountainside](https://polyhaven.com/a/mountainside) | Poly Haven | CC0 1.0 |
| [namaqualand_boulder_02](https://polyhaven.com/a/namaqualand_boulder_02) | Poly Haven | CC0 1.0 |
| [namaqualand_boulder_05](https://polyhaven.com/a/namaqualand_boulder_05) | Poly Haven | CC0 1.0 |
| [namaqualand_cliff_01](https://polyhaven.com/a/namaqualand_cliff_01) | Poly Haven | CC0 1.0 |
| [qwantani_dusk_2_puresky](https://polyhaven.com/a/qwantani_dusk_2_puresky) | Poly Haven | CC0 1.0 |
| [rock_face_03](https://polyhaven.com/a/rock_face_03) | Poly Haven | CC0 1.0 |
| [rock_moss_set_01](https://polyhaven.com/a/rock_moss_set_01) | Poly Haven | CC0 1.0 |
| [rock_moss_set_02](https://polyhaven.com/a/rock_moss_set_02) | Poly Haven | CC0 1.0 |
| [rocky_trail](https://polyhaven.com/a/rocky_trail) | Poly Haven | CC0 1.0 |
| [shrub_02](https://polyhaven.com/a/shrub_02) | Poly Haven | CC0 1.0 |
| [snow_field_aerial](https://polyhaven.com/a/snow_field_aerial) | Poly Haven | CC0 1.0 |
| [stone_fire_pit](https://polyhaven.com/a/stone_fire_pit) | Poly Haven | CC0 1.0 |
| [table_mountain_1_puresky](https://polyhaven.com/a/table_mountain_1_puresky) | Poly Haven | CC0 1.0 |
| [tree_stump_01](https://polyhaven.com/a/tree_stump_01) | Poly Haven | CC0 1.0 |
| [wooden_bowl_01](https://polyhaven.com/a/wooden_bowl_01) | Poly Haven | CC0 1.0 |
| [wooden_bowl_02](https://polyhaven.com/a/wooden_bowl_02) | Poly Haven | CC0 1.0 |
| [wooden_lantern_01](https://polyhaven.com/a/wooden_lantern_01) | Poly Haven | CC0 1.0 |
