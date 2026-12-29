shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// The battlefield floor. A small map says what grows where; noise frays the borders to single pixels.
// Everything is worked out per art pixel (25 to the metre), so it matches the sprites at any zoom.
uniform sampler2D tiles : source_color, filter_nearest, repeat_disable;
uniform sampler2D area_map : filter_linear, repeat_disable;     // r path, g grass, b wet, a baked shade
uniform sampler2D light_map : filter_linear, repeat_disable;    // torchlight that never moves
uniform sampler2D noise : filter_nearest, repeat_enable;
uniform vec4 area;                 // x, z, width, depth in metres
uniform vec2 grid = vec2(8.0, 6.0);
uniform float tile_earth = 0.0;
uniform float tile_path = 17.0;
uniform float tile_grass = 1.0;
uniform float tile_wet = 16.0;
uniform float tile_rock = 24.0;
uniform vec3 sky : source_color = vec3(0.5, 0.6, 0.7);
uniform vec3 deep : source_color = vec3(0.10, 0.16, 0.22);
uniform float flicker = 1.0;
// The average colour of each tile. Inside the field the drawn detail is mixed toward it, so that grit and pebbles
// do not compete with faces; outside, where nobody stands, the ground keeps all of it.
uniform vec3 mean_earth : source_color = vec3(0.3);
uniform vec3 mean_path : source_color = vec3(0.3);
uniform vec3 mean_grass : source_color = vec3(0.3);
uniform vec3 mean_wet : source_color = vec3(0.3);
uniform vec2 field = vec2(28.0, 12.0);
uniform vec3 focus = vec3(0.0, 0.0, 1000.0);      // x, z of the fight, and how far its light reaches

// What this world's soil and grass are made of, and what its ending has laid over them. a is how much; 0 leaves the tiles alone.
uniform vec4 dye_grass : source_color = vec4(0.0);
uniform vec4 dye_soil : source_color = vec4(0.0);
uniform vec4 dye_rock : source_color = vec4(0.0);
uniform vec4 cover : source_color = vec4(0.0);

varying vec3 world;
varying vec3 face;

// The same drawing in another colour: only the light and dark of the tile is kept
vec3 dyed(vec3 c, vec4 dye, vec3 mean) {
	float k = clamp(dot(c, vec3(0.30, 0.59, 0.11)) / max(0.004, dot(mean, vec3(0.30, 0.59, 0.11))), 0.45, 1.7);
	return mix(c, dye.rgb * k, dye.a);
}

void vertex() {
	world = VERTEX;
	face = NORMAL;
}

vec3 tile_at(float id, vec2 m) {
	// Each repeat is turned a different way, so the eye finds no grid
	vec2 cell = floor(m / 1.28);
	vec2 f = fract(m / 1.28);
	float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	f = h < 0.25 ? f : h < 0.5 ? vec2(1.0 - f.x, f.y) : h < 0.75 ? vec2(f.x, 1.0 - f.y) : vec2(1.0) - f;
	return texture(tiles, (vec2(mod(id, grid.x), floor(id / grid.x)) + clamp(f, 0.002, 0.998)) / grid).rgb;
}

void fragment() {
	vec2 px = (floor(world.xz * 25.0) + 0.5) / 25.0;
	vec2 at = (px - area.xy) / area.zw;
	vec4 m = texture(area_map, at);
	vec4 n = texture(noise, px * 25.0 / 128.0);
	float fray = (n.r - 0.5) * 0.62 + (n.g - 0.5) * 0.30;
	vec3 c;
	float rough = 1.0;
	float spec = 0.0;
	float steep = 1.0 - smoothstep(0.70, 0.72, face.y);
	if (steep > 0.5) {
		vec2 uv = vec2(abs(face.x) > abs(face.z) ? world.z : world.x, -world.y * 1.15);
		vec2 cell = clamp(fract(uv / 1.28), 0.002, 0.998);
		c = texture(tiles, (vec2(mod(tile_rock, grid.x), floor(tile_rock / grid.x)) + cell) / grid).rgb;
		c = dyed(c, dye_rock, vec3(0.11));
	} else {
		float grass = m.g + fray;
		float path = m.r + fray * 0.9;
		vec2 beyond = max(-px, px - field);
		float calm = 0.58 * (1.0 - smoothstep(-0.4, 1.6, max(beyond.x, beyond.y)));
		vec3 road = mix(mean_path, mean_earth, calm * 0.55);      // two soils closer to each other underfoot
		c = path > 0.5 ? mix(tile_at(tile_path, px), road, calm) : mix(tile_at(tile_earth, px), mean_earth, calm);
		c = dyed(c, path > 0.5 ? vec4(dye_soil.rgb * 1.22, dye_soil.a) : dye_soil, path > 0.5 ? mean_path : mean_earth);
		// Snow, ash or dust lies in drifts with ragged borders, thinner where feet have been
		float lies = cover.a * (0.72 + 0.22 * (n.b - 0.5) + 1.1 * (texture(noise, floor(px * 6.0) / 6.0 * 0.013).g - 0.5) + 0.8 * (texture(noise, floor(px * 12.0) / 12.0 * 0.04).r - 0.5)) - (path > 0.5 ? 0.22 : 0.0);
		float drift = step(0.40, lies);
		c = mix(c, cover.rgb * (0.90 + 0.16 * n.a) * (lies < 0.44 ? 0.86 : 1.0), drift * min(1.0, 0.45 + cover.a * 0.5));
		c *= path > 0.5 && path < 0.56 ? 0.90 : 1.0;
		if (grass > 0.5) {
			c = dyed(mix(tile_at(tile_grass, px), mean_grass, calm), dye_grass, mean_grass);
			c = mix(c, cover.rgb * (0.92 + 0.14 * n.a), step(0.52, lies + 0.10) * min(1.0, 0.35 + cover.a * 0.6));
			// The sod stands a little proud: a dark lip where it ends toward the camera, a light one behind
			vec4 below = texture(area_map, (px + vec2(0.0, 0.09) - area.xy) / area.zw);
			vec4 nb = texture(noise, (px + vec2(0.0, 0.08)) * 25.0 / 128.0);
			float gb = below.g + (nb.r - 0.5) * 0.62 + (nb.g - 0.5) * 0.30;
			c *= gb < 0.5 ? 0.58 : grass > 0.62 ? 0.94 + 0.16 * n.a : 1.10;
		}
		float wet = m.b + fray * 0.34;
		if (wet > 0.42) {
			c = mix(mix(tile_at(tile_wet, px), mean_wet, calm), mean_earth, 0.45) * 0.62 * (wet < 0.47 ? 0.80 : 1.0);
			rough = 0.75;
			spec = 0.15;
			if (wet > 0.70) {
				float wave = texture(noise, px * 0.10 + vec2(TIME * 0.012, TIME * 0.007)).r - texture(noise, px * 0.13 - vec2(TIME * 0.009, 0.0)).r;
				// Two flat tones and a few thin lines of sky, the way still water is painted
				float glint = step(0.20, wave) - step(0.245, wave);
				c = mix(deep, sky, wet > 0.92 ? 0.15 : 0.08) * (wet < 0.745 ? 0.55 : 1.0) + sky * glint * 0.38;
				rough = 0.55;
				spec = 0.25;
				NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(wave * 0.10, 0.0, 0.0, 0.0)).xyz);
			}
		}
		// Loose dark and light specks, larger than one texture repeat
		c *= 0.95 + 0.10 * step(0.55, texture(noise, px * 0.045).a) * (1.0 - calm);
	}
	// Shade beyond the fight, leaning to blue
	float away = smoothstep(0.75, 1.75, length((px - focus.xy) * vec2(0.62, 1.0)) / focus.z);
	c *= mix(vec3(1.0), vec3(0.58, 0.62, 0.78), away);
	ALBEDO = c * m.a * 1.08;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = c * texture(light_map, at).rgb * flicker;
}
