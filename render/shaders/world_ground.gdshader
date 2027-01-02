shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// The floor of a ward: what it is laid with, the ways worn into it, green at the edges, bare earth against walls. They run into
// each other by height, so that grass comes up between stones and sand lies in the joints. COLOR = way, green, earth, occlusion.
#include "world.gdshaderinc"

uniform ivec4 kinds = ivec4(0);              // presets: floor, way, green, earth
uniform float ruin = 0.0;
uniform float puddles = 0.35;
uniform float zoom = 1.0;                     // smaller for land that is only seen from afar
// Only where people fight: rock where the ground is steep, standing water where it is wettest, and a calmer floor under their feet
uniform int rock = -1;
uniform float standing = 0.0;
uniform vec2 field = vec2(0.0);
// How far the ground is painted rather than photographed, 0 to 1. A photograph under small drawn people is noise: here every material gives up
// most of its grain, light and dark fall in a few clear shapes, and what is walked on is always lighter than what lies beside it.
uniform float painted = 0.62;
uniform vec3 focus = vec3(0.0, 0.0, 100000.0);      // x, z of the fight, and how far its light reaches

// Who walks past a puddle: xyz where their feet are and how tall, and what colour they are from further off
const int WALKERS = 12;
uniform vec4 walker_at[WALKERS];
uniform vec4 walker_color[WALKERS];
uniform int walkers = 0;

varying vec3 lit;
varying vec3 way;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	UV = world.xz * zoom;
	NORMAL = normalize(NORMAL);
	vec3 sum_lit;
	vec3 sum_way;
	lamps(world, vec3(0.0, 1.0, 0.0), sum_lit, sum_way);
	lit = sum_lit;
	way = sum_way;
}

void layer(vec2 at, int id, float weight, vec2 gx, vec2 gy, inout vec3 c, inout vec4 s, inout vec2 feel_sum, inout float relief, inout float sum) {
	if (weight > 0.01) {
		vec4 form = s_form[id];
		vec4 p = textureGrad(colors, vec3(at * form.y, form.x), gx * form.y, gy * form.y);
		vec4 q = textureGrad(shapes, vec3(at * form.y, form.x), gx * form.y, gy * form.y);
		float w = weight * pow(max(p.a, 0.02) + weight * 0.6, 5.0);
		c += s_tint[id].rgb * p.rgb * 4.0 * w;
		s += q * w;
		feel_sum += s_feel[id].xw * w;
		relief += form.z * w;
		sum += w;
	}
}

// Somebody standing in the mirrored view, as a flat shape that faces us: legs, trunk, head. a: how much of them is there.
vec4 mirrored(vec3 from, vec3 eye, float ripple) {
	vec3 v = from - eye;
	float run = length(v.xz);
	vec2 h = v.xz / run;
	float climb = -v.y / run;
	vec4 found = vec4(0.0);
	float nearest = 1e6;
	for (int i = 0; i < walkers; i++) {
		vec2 to = walker_at[i].xz - from.xz;
		float t = dot(to, h);
		float up = (t * climb + from.y - walker_at[i].y) / walker_at[i].w;
		if (t > -0.12 && t < nearest && up < 1.0) {
			up = max(up, 0.0);
			float aside = (to.x * h.y - to.y * h.x) / walker_at[i].w + ripple * (0.3 + up);
			float half_wide = up < 0.46 ? 0.085 : up < 0.84 ? mix(0.115, 0.145, (up - 0.46) / 0.38) : up < 0.87 ? 0.04 : 0.066 * sqrt(max(0.0, 1.0 - pow((up - 0.935) / 0.066, 2.0)));
			float on = smoothstep(half_wide, half_wide - 0.02, up < 0.44 ? abs(abs(aside) - 0.05) + 0.045 : abs(aside));
			if (on > 0.02) {
				nearest = t;
				vec3 tone = up < 0.46 ? walker_color[i].rgb * 0.45 : up < 0.86 ? walker_color[i].rgb : mix(walker_color[i].rgb, vec3(0.42, 0.25, 0.17), 0.7);
				found = vec4(tone, on * (1.0 - 0.45 * up));
			}
		}
	}
	return found;
}

void fragment() {
	vec2 gx = dFdx(UV);
	vec2 gy = dFdy(UV);
	float broad = texture(noise, UV * 0.027).r;
	float mid = texture(noise, UV * 0.11 + 0.37).r;
	float fine = texture(noise, UV * 0.43).r;
	float ragged = (mid - 0.5) * 0.9 + (fine - 0.5) * 0.5;
	float path = smoothstep(0.30, 0.70, COLOR.r + ragged * 0.55);
	float green = smoothstep(0.35, 0.65, COLOR.g + ragged) * (1.0 - path);
	float earth = smoothstep(0.35, 0.75, COLOR.b + ragged * 0.8) * (1.0 - 0.6 * path);
	vec3 c = vec3(0.0);
	vec4 s = vec4(0.0);
	vec2 f = vec2(0.0);
	float relief = 0.0;
	float sum = 0.0;
	vec3 face = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float steep = rock < 0 ? 0.0 : smoothstep(0.86, 0.70, face.y + ragged * 0.16);
	if (steep > 0.0) {
		vec2 wall = vec2(abs(face.x) > abs(face.z) ? world.z : world.x, -world.y);
		layer(wall, rock, steep * 1.6, dFdx(wall), dFdy(wall), c, s, f, relief, sum);
		path *= 1.0 - steep;
		green *= 1.0 - steep;
		earth *= 1.0 - steep;
	}
	layer(UV, kinds.x, max(0.0, 1.0 - path - green - earth - steep), gx, gy, c, s, f, relief, sum);
	layer(UV, kinds.y, path, gx, gy, c, s, f, relief, sum);
	layer(UV, kinds.z, green, gx, gy, c, s, f, relief, sum);
	layer(UV, kinds.w, earth, gx, gy, c, s, f, relief, sum);
	c /= sum;
	s /= sum;
	f /= sum;
	relief /= sum;
	float open = max(0.0, 1.0 - path - green - earth);
	vec3 mean = (s_tint[kinds.x].rgb * open + s_tint[kinds.y].rgb * path + s_tint[kinds.z].rgb * green + s_tint[kinds.w].rgb * earth) / max(0.05, open + path + green + earth);
	// A yard of nothing but earth is one brown field. What grows in this land creeps over it in broad patches, thickest away from the ways
	float creep = painted * open * smoothstep(0.50, 0.57, broad * 0.8 + mid * 0.2 + 0.10 * COLOR.g - 0.16 * COLOR.r) * 0.72;
	mean = mix(mean, mix(s_tint[kinds.z].rgb, moss_color, 0.42), creep);
	float calm = max(painted * (1.0 - 0.45 * steep) * (1.0 - 0.45 * path), creep);      // paving keeps its joints
	if (field.x > 0.0) {
		vec2 beyond = max(-world.xz, world.xz - field);
		calm = max(calm, 0.80 * (1.0 - smoothstep(-0.4, 1.6, max(beyond.x, beyond.y))) * (1.0 - steep));
	}
	c = mix(c, mean, calm);
	// Each kind of ground is drawn towards a brightness of its own, whatever land it came from
	float want = (0.135 * open + 0.265 * path + 0.120 * green + 0.100 * earth) / max(0.05, open + path + green + earth);
	float has = max(0.012, dot(c, vec3(0.3, 0.55, 0.15)));
	c *= mix(1.0, clamp(want / has, 0.45, 2.4), 0.62 * painted * (1.0 - steep));
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 1.0 + 0.16 * painted);
	c = max(c, vec3(0.0));
	c = turned(c, max(s_more[kinds.z].w * green, max(s_more[kinds.z].w * creep, s_more[kinds.x].w * open)), broad * 0.6);
	// Broad brush: three washes with a soft edge between them, the light one warm and the dark one cool
	float wash_at = broad * 0.72 + mid * 0.28;
	float washes = smoothstep(0.40, 0.44, wash_at) + smoothstep(0.55, 0.59, wash_at);
	vec3 brushed = washes < 1.0 ? mix(vec3(0.80, 0.84, 0.96), vec3(1.0), washes) : mix(vec3(1.0), vec3(1.16, 1.10, 0.96), washes - 1.0);
	c *= mix(vec3(0.72 + 0.56 * broad), brushed, painted);
	// Where one ground ends and the next begins there is a drawn edge
	float hem = max(1.0 - abs(path - 0.5) * 2.0, (1.0 - abs(green - 0.5) * 2.0) * 0.8);
	c *= 1.0 - 0.34 * painted * smoothstep(0.25, 0.95, hem) * (1.0 - steep);
	c *= 1.0 + vec3(0.10, 0.02, -0.12) * (mid - 0.5);
	float rough = s.b * f.x;
	float pool = smoothstep(0.60, 0.70, mid * 0.75 + fine * 0.10 + 0.22 * max(path, earth) - (s.a - 0.7) * 0.4) * clamp(puddles + wet, 0.0, 1.0) * step(COLOR.g, 0.6);
	pool *= smoothstep(0.55, 1.0, puddles + wet + 0.45 * broad);
	pool = max(pool, standing * smoothstep(0.70, 0.86, COLOR.b + ragged * 0.35) * (1.0 - steep));
	c *= 1.0 - 0.38 * wet;
	rough = mix(rough, rough * 0.45, wet);
	c = mix(c, c * 0.45, pool);
	rough = mix(rough, 0.06, pool);
	if (walkers > 0 && pool > 0.05) {
		vec4 there = mirrored(world, CAMERA_POSITION_WORLD, (fine - 0.5) * 0.10 + 0.012 * sin(TIME * 2.3 + world.z * 9.0));
		c = mix(c, there.rgb * 0.62, there.a * pool * 0.85);
		rough = mix(rough, 0.30, there.a * pool);
	}
	float white = snowed * smoothstep(0.30, 0.52, fine * 0.4 + broad * 0.5 + snowed * 0.35 - 0.35 * path);
	c = mix(c, snow_color, white);
	c = washed(c);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.92, 0.97, 1.05), 0.55 * ruin) * (1.0 - 0.28 * ruin);
	vec3 n = bend(normalize(NORMAL), VERTEX, UV, s.rg, relief * (1.0 - pool) * (1.0 - 0.7 * white));
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float occ = COLOR.a * mix(1.0, s.a, 0.8);
	float facing = length(way) > 0.001 ? max(0.0, dot(wn, normalize(way))) : 0.0;
	c *= mix(vec3(1.0), vec3(0.58, 0.62, 0.78), smoothstep(0.75, 1.75, length((world.xz - focus.xy) * vec2(0.62, 1.0)) / focus.z));
	float k = known(world.xz);
	c *= k;
	ALBEDO = c * mix(1.0, occ, 0.55);
	NORMAL = n;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = 0.4 * k;
	AO = occ;
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = c * lit * (0.45 + 0.85 * facing) * mix(0.55, 1.0, occ) + DARK * (1.0 - k) * (0.6 + 0.9 * broad);
}
