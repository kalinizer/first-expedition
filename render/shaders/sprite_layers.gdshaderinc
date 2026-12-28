// Shared by the crowd shader and the silhouette shader.
// INSTANCE_CUSTOM: x = part (row of the frame table), y = frame, z = palette row, w = order (+100 for an outline instance).
// COLOR, body:     r = white flash, g = mirrored + 2 * tint (3 bits a channel), b = fade 0..0.9 + 8 * light, a = glow
// COLOR, outline:  rgb = colour, a = mirrored + 0.5 * fade

varying flat vec4 rect;      // where the trimmed picture sits in the atlas, in pixels
varying flat vec4 mods;
varying flat vec2 pick;      // palette row, 1 for an outline
varying vec2 texel;

const float REFERENCE = 28.0;     // pixels per metre of the first sheets; an outline is one of those pixels wide
const vec3 LINE = vec3(0.0103, 0.0070, 0.0144);      // 1a1420, the same dark line round everybody

// Upright, yaw only. Returns the corner of the trimmed quad for this frame, relative to the feet, in metres.
// The table's fourth number is how many pixels of this sheet make a metre. grow is in reference pixels.
vec2 place_corner(sampler2D table, vec4 custom, vec4 color, vec2 corner, vec2 cell, float grow, out vec4 box, out vec2 tex) {
	vec4 t = texelFetch(table, ivec2(int(custom.y + 0.5), int(custom.x + 0.5)), 0);
	box = vec4(mod(t.x, 2048.0), floor(t.x / 2048.0), mod(t.y, 256.0), floor(t.y / 256.0));
	float ppm = t.w;
	grow *= max(1.0, floor(ppm / REFERENCE + 0.5));
	vec2 origin = vec2(mod(t.z, 256.0), floor(t.z / 256.0));
	vec2 p = corner * (box.zw + 2.0 * grow) - grow;
	tex = box.xy + p;
	bool outline = custom.w > 50.0;
	vec2 px = origin + p;
	float side = px.x - cell.x * 0.5;
	float mirrored = outline ? step(0.75, color.a) : mod(floor(color.g + 0.5), 2.0);
	return vec2(mirrored > 0.5 ? -side : side, cell.x - cell.y - px.y) / ppm;
}

vec4 fetch(sampler2D atlas, vec2 at) {
	vec2 inside = step(rect.xy, at) * step(at, rect.xy + rect.zw - 0.001);
	return texelFetch(atlas, ivec2(at), 0) * inside.x * inside.y;
}

vec3 paint(sampler2D lut, vec4 m, float row, float rows) {
	float slot = floor(m.r * 255.0 / 16.0);
	float shade = floor(m.g * 255.0 / 16.0);
	if (slot < 0.5 && shade > 10.5) {          // the few colours that are nobody's own
		return shade < 11.5 ? vec3(0.148, 0.003, 0.007) : shade < 12.5 ? vec3(0.479, 0.009, 0.014) : shade < 14.5 ? vec3(0.073, 0.040, 0.020) : vec3(0.913, 0.888, 0.831);
	}
	if (slot < 0.5) {      // slot 0 holds the eyes: dark, own colour, light. Every other shade of it is the line
		if (shade > 3.5) {
			return LINE * exp2((shade - 8.0) * 0.34);
		}
		return min(texture(lut, vec2(0.5 / 16.0, (row + 0.5) / rows)).rgb * (shade < 1.5 ? 0.28 : shade < 2.5 ? 1.0 : 2.1) + (shade > 2.5 ? 0.03 : 0.0), vec3(1.0));
	}
	vec3 c = texture(lut, vec2((slot + 0.5) / 16.0, (row + 0.5) / rows)).rgb;
	float dark = clamp((8.0 - shade) / 8.0, 0.0, 1.0);
	return c * exp2((shade - 8.0) * 0.34) * (1.0 - dark * vec3(0.18, 0.08, -0.30));   // shade drifts toward blue
}

float grain(vec2 at) {
	return fract(52.9829189 * fract(dot(floor(at * 0.5), vec2(0.06711056, 0.00583715))));
}
