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
uniform vec3 focus = vec3(0.0, 0.0, 100000.0);      // x, z of the fight, and how far its light reaches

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
	float quiet = 0.0;                     // 1 where people fight: there the ground keeps its voice down
	if (field.x > 0.0) {
		vec2 beyond = max(-world.xz, world.xz - field);
		quiet = 1.0 - smoothstep(-0.4, 1.6, max(beyond.x, beyond.y));
		float calm = 0.62 * quiet;
		vec3 mean = s_tint[kinds.x].rgb * max(0.0, 1.0 - path - green - earth) + s_tint[kinds.y].rgb * path + s_tint[kinds.z].rgb * green + s_tint[kinds.w].rgb * earth;
		c = mix(c, mean / max(0.05, max(0.0, 1.0 - path - green - earth) + path + green + earth), calm);
	}
	c *= mix(0.72 + 0.56 * broad, 0.80 + 0.16 * broad, quiet);
	c *= 1.0 + vec3(0.10, 0.02, -0.12) * (mid - 0.5);
	float rough = s.b * f.x;
	float pool = smoothstep(0.60, 0.70, mid * 0.75 + fine * 0.10 + 0.22 * max(path, earth) - (s.a - 0.7) * 0.4) * clamp(puddles + wet, 0.0, 1.0) * step(COLOR.g, 0.6);
	pool *= smoothstep(0.55, 1.0, puddles + wet + 0.45 * broad);
	pool = max(pool, standing * smoothstep(0.70, 0.86, COLOR.b + ragged * 0.35) * (1.0 - steep));
	c *= 1.0 - 0.38 * wet;
	rough = mix(rough, rough * 0.45, wet);
	c = mix(c, c * 0.45, pool);
	rough = mix(rough, 0.06, pool);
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
