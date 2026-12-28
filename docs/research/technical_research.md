# Technical research: Godot 4.8, Mobile renderer

Tags: [V] official page read through a summarising tool, [S] search summary only, [C] checked in the repository at `a957128`, [A] internal art and QA audits of `c705d6a`. The `stable` docs branch was labelled 4.8 on the access date. Nothing here was run on a phone.

## Sources

All accessed 2026-12-29, under https://docs.godotengine.org/en/stable/

- Renderers: tutorials/rendering/renderers.html
- 3D rendering limitations: tutorials/3d/3d_rendering_limitations.html
- Optimizing 3D performance: tutorials/performance/optimizing_3d_performance.html
- Using MultiMesh: tutorials/performance/using_multimesh.html
- MultiMesh class: classes/class_multimesh.html
- GeometryInstance3D: classes/class_geometryinstance3d.html
- Importing images: tutorials/assets_pipeline/importing_images.html
- ResourceImporterTexture: classes/class_resourceimportertexture.html
- BaseMaterial3D: classes/class_basematerial3d.html
- Multiple resolutions: tutorials/rendering/multiple_resolutions.html
- Sky shaders: tutorials/shaders/shader_reference/sky_shader.html

## Findings

Verified only.

**Mobile renderer [V]**
- 8 omni and 8 spot lights per mesh, 256 of each per view; 8 decals per surface.
- No automatic instancing of identical meshes (Forward+ only). Use MultiMesh.
- Mobile GPUs are typically limited to 4096 x 4096 textures; depth is 24 bit; transparent objects sort by node position.

**MultiMesh and culling [V]**
- No per-instance frustum culling: a MultiMesh is drawn or skipped whole. Split by area to cull. The MultiMesh page warns it may be outdated for 4.8.
- `custom_aabb` supplies the bounds and avoids recalculating them.
- Changing `instance_count` reallocates; change `visible_instance_count` instead.

**Textures and scaling [V]**
- Pixel art should be Lossless, including in 3D. VRAM compression hurts it.
- `detect_3d/compress_to` (default 1) changes the compress mode when a texture is detected in 3D; options are Disabled, VRAM Compressed, Basis Universal.
- `process/size_limit` shrinks a texture on import. It resamples, so it must never be used on an index sheet.
- Texture filter enum: 0 nearest, 2 nearest with mipmaps, 3 linear with mipmaps.
- Integer stretch scaling avoids uneven pixels; fractional is the default.

**This codebase [C]**
- `assets/sprites.png` is 6144 x 5496, one byte per pixel (about 32 MiB on the GPU). `tools/art/bake.py` allows up to 8192.
- `sprites.png.import` has `detect_3d/compress_to=1` with `compress/mode=0`. So do `boss.png`, `citadel_tiles.png`, `tiles.png`, `icons.png`, `icon.png` and `pips.png`. By option order, 1 is VRAM Compressed; the docs do not print the numbers.
- People share one MultiMesh of 640 layer instances, with a second for see-through silhouettes; `custom_aabb` spans 160 x 40 x 160 (`ModularSpriteAssembler.gd`).
- Sparks, ground marks, effects and lobby air are also MultiMeshes with manual bounds.
- `Quality.gd`: mobile defaults to "medium": 3D at 0.85 scale with bilinear upscaling, 1024 shadow map, 3 fire lamps, no glow.
- Lobby lamps reach people through shader uniforms (28 lamps), not engine lights.
- Atlases are sampled with `filter_nearest`, and the sprite shader discards instead of blending.

**Measured on an Apple M2, editor build [A]; not phone numbers**
- Draw calls: base 15 world, 7 shadow, 35 interface; boss fight 11, 1, 104.
- Entering Floor 3: 557 to 605 ms to first frame. Full-house save 3.4 ms.
- `GUIDE.md` draw-call figures are stale. The lobby was rebuilt after these measurements, so they no longer describe the base.
- 603 save round trips byte-identical; 35 forced kills recovered.

## Relevant examples

- The single crowd MultiMesh is one mesh, so on Mobile it competes for one set of 8 engine lights (`ArenaSet.gd` says so in a comment). The lobby avoids this with its own lamp uniforms; the arena does not.
- At the ward view a figure is already under one screen pixel per art pixel (computed, see `visual_direction_research.md`). The 0.85 3D scale reduces that further and then blurs it in upscaling.

## Design implications

- The sheet size is the largest known shipping risk: on a 4096-limited GPU, people may not draw at all. What a specific device does was not tested.
- Art growth (new poses, portraits, heads) needs a budget per sheet.
- Frame rate, heat and memory are unknown until a device run.

## Technical considerations

- Splitting the sheet means two or more samplers or a texture array, plus a page index in the frame table. Keeping one draw call is worth preserving.
- Do not use `size_limit`: resampling corrupts material numbers.
- `fwidth` and `discard` with several stacked layers per person cost fill rate; 5 or more texture fetches per fragment. [A]
- A sky shader that uses TIME refreshes the radiance map every frame [V]; a static backdrop is cheaper.

## Recommendations

Opinion, in order.

1. **Fit the people sheet in 4096,** by splitting into pages and dropping frames a part can never use (`bake.py`, `ModularSpriteAssembler.gd`, `sprite_layers.gdshaderinc`). Bodies are 60% of used texels [A].
2. **Set `detect_3d/compress_to=0`** on every index or pixel sheet and add a check to the suite that reads the `.import` files. The docs say Disabled will not revert a texture already switched, so also check `compress/mode=0`.
3. **Then run `docs/DEVICE_PROFILING.md`** on the weakest phone, including 15 minutes for heat.
4. **Try 3D scale 1.0 on medium** and spend the saving elsewhere (shadows) if needed. I would trade soft shadows for sharp people; measure both.
5. **Keep manual `custom_aabb`** and re-check it whenever the island grows: the outer ward now reaches about x = 40 inside a bound of 80.
6. **Cache per-frame layer and palette rebuilds** in `ArenaView.gd` only if profiling shows GDScript time. [A]

## Potential risks

- Whether a custom shader sampler triggers 3D detection was not tested; the fix is cheap either way.
- Desktop draw calls under the Mobile renderer do not predict tile-GPU fill cost.
- Splitting sheets can add draw calls if done as separate materials.
- Exit-time audio leak messages appear only with the dummy audio driver. [A]
