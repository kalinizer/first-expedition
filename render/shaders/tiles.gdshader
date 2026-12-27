shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// One material for every wall, floor and prop, so a whole terrace is a single draw call.
// COLOR: r = tile number / 255, g = baked shade, b = glow.
uniform sampler2D tiles : source_color, filter_nearest, repeat_disable;
uniform vec2 grid = vec2(8.0, 3.0);
uniform float pulse : hint_range(0.0, 1.0) = 1.0;

varying flat float tile;

void vertex() {
	tile = floor(COLOR.r * 255.0 + 0.5);
}

void fragment() {
	vec2 cell = vec2(mod(tile, grid.x), floor(tile / grid.x));
	vec3 c = texture(tiles, (cell + clamp(fract(UV), 0.002, 0.998)) / grid).rgb;
	ALBEDO = c * COLOR.g;
	ROUGHNESS = 1.0;
	EMISSION = c * COLOR.b * (0.7 + 0.5 * pulse) * 1.6;
}
