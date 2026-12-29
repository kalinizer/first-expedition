shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Walls, tents, trees and carts of the Tower. Like tiles.gdshader, plus torchlight from the light map and cloth
// that moves. COLOR: r = tile number / 255, g = baked shade, b = glow, a = 1 minus how far it swings.
uniform sampler2D tiles : source_color, filter_nearest, repeat_disable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform vec4 area;
uniform vec2 grid = vec2(8.0, 6.0);
uniform float flicker = 1.0;
uniform vec3 rim : source_color = vec3(0.0);

// As in arena_ground: the world's leaves and rock, and what lies on top of everything
uniform float tile_leaf = -1.0;
uniform float tile_rock = -1.0;
uniform float tile_grass = -1.0;
uniform vec4 dye_leaf : source_color = vec4(0.0);
uniform vec4 dye_rock : source_color = vec4(0.0);
uniform vec4 dye_grass : source_color = vec4(0.0);
uniform vec4 cover : source_color = vec4(0.0);

varying flat float tile;
varying vec3 world;
varying vec3 out_dir;

void vertex() {
	tile = floor(COLOR.r * 255.0 + 0.5);
	float loose = 1.0 - COLOR.a;
	float gust = sin(TIME * 2.3 + VERTEX.x * 0.8) + 0.5 * sin(TIME * 5.1 + VERTEX.x * 2.0 + VERTEX.y * 3.0);
	VERTEX += vec3(0.20 * gust, 0.0, 0.10 * gust) * loose;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_dir = NORMAL;
}

void fragment() {
	vec2 cell = vec2(mod(tile, grid.x), floor(tile / grid.x));
	vec3 c = texture(tiles, (cell + clamp(fract(UV), 0.002, 0.998)) / grid).rgb;
	vec4 dye = abs(tile - tile_leaf) < 0.5 ? dye_leaf : abs(tile - tile_rock) < 0.5 ? dye_rock : abs(tile - tile_grass) < 0.5 ? dye_grass : vec4(0.0);
	c = mix(c, dye.rgb * clamp(dot(c, vec3(0.30, 0.59, 0.11)) / 0.13, 0.45, 1.7), dye.a);
	c = mix(c, cover.rgb, step(0.42, out_dir.y) * step(COLOR.b, 0.05) * cover.a * 0.85);
	float edge = pow(clamp(out_dir.y, 0.0, 1.0), 2.0);
	ALBEDO = c * COLOR.g;
	ROUGHNESS = 1.0;
	vec3 warm = texture(light_map, (world.xz + out_dir.xz * 0.6 - area.xy) / area.zw).rgb * flicker;
	EMISSION = c * COLOR.b * 2.4 * flicker + c * COLOR.g * (warm * clamp(1.25 - world.y * 0.16, 0.3, 1.0) + rim * edge);
}
