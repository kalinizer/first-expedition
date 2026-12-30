shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

// Every wall, roof, tree and flag of the world. One material, so each terrace is one draw call. See Surfaces and SurfacePreset.
// UV in metres (0 to 1 for a picture). COLOR: r = occlusion, g = rounded edge, b = glow, a = how freely it sways.
// UV2.x = preset, plus 100 for parts that open up when somebody stands behind them. UV2.y = percent of ruin, and behind the point a number of its own.
#include "world.gdshaderinc"

uniform vec4 cut[8];                         // xyz of people who may be hidden, w = 1 when in use
uniform vec3 eye = vec3(0.0, 40.0, 40.0);
uniform float wind = 1.0;

varying flat vec4 tint;
varying flat vec4 form;
varying flat vec4 feel;
varying flat vec4 more;
varying flat vec3 own;                       // number of its own, ruin, opens
varying vec3 lit;
varying vec3 way;
varying vec3 world;
varying vec3 up_n;
uniform int water = -1;                       // which preset is water

void vertex() {
	int id = int(UV2.x + 0.5);
	own.z = id >= 200 ? 3.0 : id >= 100 ? 1.0 : 0.0;       // under a roof, opens round people
	id = id % 100;
	own.z = id == water ? 2.0 : own.z;
	own.x = fract(UV2.y);
	own.y = floor(UV2.y) / 100.0;
	tint = s_tint[id];
	form = s_form[id];
	feel = s_feel[id];
	more = s_more[id];
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (COLOR.a > 0.01) {
		float gust = sin(TIME * 1.7 + world.x * 0.9 + world.z * 0.5) + 0.5 * sin(TIME * 4.1 + world.x * 2.3 + world.y * 3.0);
		VERTEX += vec3(gust * 0.09, 0.0, gust * 0.13 + 0.06) * COLOR.a * wind;
	}
	UV = form.w > 0.5 ? UV : UV * form.y + vec2(own.x * 17.0, own.x * 31.0);
	NORMAL = normalize(NORMAL);
	up_n = NORMAL;
	if (!IN_SHADOW_PASS) {
		vec3 sum_lit;
	vec3 sum_way;
	lamps(world, NORMAL, sum_lit, sum_way);
	lit = sum_lit;
	way = sum_way;
	}
}

void fragment() {
	if (own.z > 0.5 && own.z < 1.5) {
		float dither = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715))));
		for (int i = 0; i < 8; i++) {
			if (cut[i].w > 0.5) {
				vec3 to_eye = normalize(eye - cut[i].xyz);
				vec3 rel = world - cut[i].xyz;
				float along = dot(rel, to_eye);
				if (along > 0.4 && length(rel - to_eye * along) < 0.95 + 0.30 * dither) {
					discard;
				}
			}
		}
	}
	vec3 at = vec3(UV, form.x);
	vec4 pic = texture(colors, at);
	vec4 shp = texture(shapes, at);
	bool picture = form.w > 0.5;
	vec3 c = picture ? pic.rgb : tint.rgb * pic.rgb * 4.0;
	float glow = COLOR.b + more.y;
	float rough = shp.b * feel.x;
	float metal = feel.y;
	float occ = COLOR.r * mix(1.0, shp.a, 0.8);
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	n = bend(n, VERTEX, UV, shp.rg, form.z);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec2 far = world.xz * 0.031 + world.y * 0.017;
	float broad = texture(noise, far).r;
	float fine = texture(noise, world.xz * 0.21 + world.y * 0.13).r;
	if (own.z > 1.5 && own.z < 2.5) {                                            // pools, troughs and wells
		vec2 w = world.xz + world.y;
		float r0 = texture(noise, w * 0.16 + vec2(TIME * 0.02, 0.0)).r + texture(noise, w * 0.23 - vec2(0.0, TIME * 0.025)).r;
		float rx = texture(noise, (w + vec2(0.12, 0.0)) * 0.16 + vec2(TIME * 0.02, 0.0)).r + texture(noise, (w + vec2(0.12, 0.0)) * 0.23 - vec2(0.0, TIME * 0.025)).r;
		float rz = texture(noise, (w + vec2(0.0, 0.12)) * 0.16 + vec2(TIME * 0.02, 0.0)).r + texture(noise, (w + vec2(0.0, 0.12)) * 0.23 - vec2(0.0, TIME * 0.025)).r;
		wn = normalize(vec3((r0 - rx) * 1.3, 1.0, (r0 - rz) * 1.3));
		n = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		c = mix(vec3(0.012, 0.085, 0.11), vec3(0.05, 0.27, 0.29), smoothstep(0.55, 1.6, r0)) + vec3(0.16) * smoothstep(1.45, 1.6, r0);
		rough = 0.12;
		metal = 0.0;
		occ = 1.0;
	} else if (form.x > 36.5 && form.x < 37.5) {                         // a banner: dyed cloth, the sign stays pale
		float sign = smoothstep(0.55, 0.8, pic.r);
		c = mix(tint.rgb * (pic.rgb * 3.2), vec3(0.80, 0.62, 0.30), sign);
	} else if (form.x > 34.5 && form.x < 35.5) {                  // a window: dark glass by day, lamplight by night
		float pane = step(0.35, 1.0 - rough);
		vec3 day = mix(c, c * vec3(0.16, 0.24, 0.32), pane);
		vec3 dusk = mix(c, vec3(1.0, 0.60, 0.22) * (0.5 + c.g), pane);
		c = mix(day, dusk, night);
		glow = pane * night * 1.5;
		rough = mix(0.8, 0.12, pane);
	} else if (form.x > 37.5 && form.x < 38.5) {                  // a seal of light cut into stone
		c = mix(vec3(0.06, 0.065, 0.075), tint.rgb, pic.r);
		glow *= pic.r * (0.75 + 0.25 * sin(TIME * 1.4 + world.x));
	} else if (!picture) {
		// Every piece a little lighter or darker, warmer or colder than its neighbour
		float a = own.x * 2.0 - 1.0;
		float b = fract(own.x * 7.31) * 2.0 - 1.0;
		c *= 1.0 + a * 0.30 * more.x;
		c *= 1.0 + vec3(b, 0.15 * b, -b) * 0.12 * more.x;
		c *= 0.84 + 0.32 * broad;
		// Edges rubbed bare
		float rub = COLOR.g * feel.z * smoothstep(0.25, 0.65, pic.a * 0.6 + fine * 0.5);
		c = mix(c, c * 1.5 + 0.045, rub);
		rough *= 1.0 - 0.3 * rub * metal;
		// Dirt off the ground, darker where nothing washes it away
		float low = above_ground(world.y);
		float grime = tint.a * smoothstep(0.95, 0.0, low + (fine - 0.5) * 0.7) * (1.0 - 0.7 * max(0.0, wn.y));
		c = mix(c, vec3(0.115, 0.082, 0.052) * (0.7 + fine), 0.62 * grime);
		// Moss, and snow, on what looks up
		float lies = smoothstep(0.35, 0.8, wn.y);
		float green = feel.w * mossy * smoothstep(0.52, 0.72, broad * 0.6 + fine * 0.45 + (1.0 - pic.a) * 0.18) * (0.35 + 0.65 * lies);
		c = mix(c, moss_color * (0.6 + 0.8 * fine), green * (1.0 - metal));
		float white = snowed * step(own.z, 2.5) * lies * smoothstep(0.25, 0.45, fine * 0.5 + broad * 0.4 + snowed * 0.3);
		c = mix(c, snow_color, white);
		rough = mix(rough, 0.75, white);
		metal *= 1.0 - white;
	}
	float damp = wet * step(own.z, 2.5) * (1.0 - metal) * step(glow, 0.05);
	c *= 1.0 - 0.38 * damp;
	rough = mix(rough, rough * 0.42, damp);
	if (glow < 0.05) {
		c = washed(c);
	}
	glow *= 1.0 - own.y;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.92, 0.97, 1.05), 0.55 * own.y) * (1.0 - 0.28 * own.y);
	// Lamps were gathered at the corners; the surface decides here how much of them it catches
	float facing = length(way) > 0.001 ? max(0.0, dot(wn, normalize(way))) : 0.0;
	vec3 lamp = lit * (0.45 + 0.85 * facing) * mix(0.55, 1.0, occ);
	float k = known(world.xz);
	c *= k;
	ALBEDO = c * mix(1.0, occ, 0.45);
	NORMAL = n;
	ROUGHNESS = clamp(rough, 0.08, 1.0);
	METALLIC = metal;
	SPECULAR = (more.z > 0.5 ? 0.15 : 0.4) * k;
	AO = occ;
	AO_LIGHT_AFFECT = 0.25;
	EMISSION = c * lamp + c * glow * (1.3 + 0.7 * night) + DARK * (1.0 - k);
}
