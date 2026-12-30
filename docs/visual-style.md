# How the world looks

Bright, colourful fantasy with real materials: rounded, worn building pieces, photographed surfaces recoloured to our palettes, people as pixel figures in front.
People come first: the ground stays calmer and lower in contrast than a figure, and nothing glows behind a face. How people are drawn is in `ART_STYLE.md`.

Pictures: `docs/art/visual_overhaul/` (before and after, every facility at its lowest and highest level, five seeds, the moods, fight effects).

## Palettes: three ways to build

`data/architecture.json` decides. The wall of the account's own land picks the way, so it is fixed by the seed.

| Way | Walls | Roof, from the first level to the last |
|---|---|---|
| highland | pale cut stone, stone pillars | shingle, then slate |
| frontier | planks and logs on stone feet | see `grades` in the file |
| sunlit | plaster and timber | see `grades` in the file |

`grades` changes the material as a building is raised; `FacilityBuilder.gd` adds the things that show its level (banners, statues, dormers, lamps, stores).

## Materials

- One shader (`render/shaders/world.gdshader`) and one material for the whole world. A surface is a file in `assets/world/surfaces/*.tres`: a picture, a colour, and how worn, mossy and dirty it gets.
- **Texel density:** a picture is 512 pixels over 2.56 m, so 200 pixels a metre on buildings. Ground may be coarser. Do not go under 100 where the camera comes close.
- Edges are bevelled in the model and rubbed bare by the shader. No flat, single-coloured box may be larger than a hand.
- The colour comes from `tint`, never from painting the picture. Vary it with `vary`, not with a second picture.
- **There are 100 surfaces and room for 100.** Reuse one, or raise `Surfaces.MOST` together with the array in the shader.
- After changing the list of pictures: `tools/world/bake_textures.py`, with the same order as `Surfaces.LAYERS`.

## Scale

A person is about 1.8 m. Doors are 1.35 m wide, walls 2.85 to 2.9 m. Keep 0 overlaps between buildings and let paths reach the door; `tests/cases/x_world_looks.gd` checks overlaps on seven seeds.

## Adding a building

1. Give it a row in `data/facilities.json` and a place in the plan, as before.
2. Write `_name(k, level, ...)` in `render/citadel/FacilityBuilder.gd`. Put walls, posts and roofs together with `Architecture.gd`; use `Architecture.closed()` for a whole house whose roof opens round people.
3. Something visible must be added at every level. The test fails if a level looks like the one before.
4. New pieces go in `tools/world/pieces.py`; run Blender twice, once with `-- plain` for the lighter set.
5. Take pictures: `godot --path . --script res://tests/WorldShots.gd -- <folder> name:707:11:14:1:<id> name2:707:11:14:9:<id>`.

## Adding a land

1. `data/home_ground.json`: what lies below, the forms, trees, houses and lamps it may draw from.
2. `data/architecture.json`, `by_wall`: which way its walls belong to.
3. `render/world/Surroundings.gd` draws what is around it, `Undergrowth.gd` what grows.
4. Everything random comes from the seed's own stream. The same seed must give the same place before and after saving.

## Light and weather

`data/daylight.json` has seven moods: morning, midday, golden, overcast, evening, night, ruins. `Daylight.at()` mixes them by the hour. No SSAO, SSR, volumetric fog or global illumination, because the Mobile renderer has to carry it.
`Weather.gd` works out rain and snow from the seed and the hour.

## Effects

Fights: `render/arena/Fx.gd`, every flash, fire, circle and spike in one draw call, drawn per art pixel. Short and hard-edged; a death gets a still frame, not an explosion.
Switches in `settings.cfg` under `[effects]`: weather, wind, air (smoke, sparks, dust, leaves), halos, glow, flourish (fireballs, drawn circles, spikes). They have no buttons in the menu yet.

## Sound

Only recordings of real things, see `licenses.md`. `tools/sound/effects.py` cuts the short sounds, `tools/sound/music.py` plays the score with recorded instruments. Run `tools/sound/fetch.py` first.
