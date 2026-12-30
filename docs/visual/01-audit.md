# Audit: why the world looked bland

The state before the overhaul (`caa25ca`), worst first. Left before, right after.

1. **The ground was one repeated tile with flat blobs on it.** Paths were plain shapes with hard edges, so nothing seemed to lie on anything. `audit_1_ground.jpg`
2. **Buildings were tinted boxes.** No bevels, no thickness, one picture a surface, and rows of beds where a house should stand. `audit_2_buildings.jpg`
3. **Around the home there was a pattern, not a place.** Every seed floated over the same bands of colour, so worlds could not be told apart from afar. `audit_3_surroundings.jpg`
4. **Light did not model anything.** By night most of the picture fell to one dark value, and lamps lit circles of ground but no walls. `audit_4_night.jpg`
5. **Density was mixed.** Ground at 25 pixels a metre beside people at 56 looked like two games.

Setup it was found in: Godot 4.8, Mobile renderer, one sun and up to 28 lamps, tile atlas `assets/tiles.png`, meshes built by code, 14+5 draw calls and 109,000 triangles for the first terrace.
Kept: the camera, the plan of the home, the positions people use, the pixel figures, and batching everything into few draw calls.
