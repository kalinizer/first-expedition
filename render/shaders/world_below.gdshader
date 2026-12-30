shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx, shadows_disabled;

// What fills the low parts of the land round a settlement. mode 0 water, 1 fire under a crust, 2 cloud, 4 nothing, with lights in it, 7 plates of ice.
// It knows how deep it is anywhere, from the same heights the land was made of, and is shallow, pale and foaming where it meets the shore.
uniform int mode = 0;
uniform vec3 deep : source_color = vec3(0.04, 0.14, 0.17);
uniform vec3 line : source_color = vec3(0.4, 0.6, 0.6);
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D depths : filter_linear, repeat_disable;       // metres of it over the ground
uniform vec4 box;                            // x, z of a corner and the size of what depths covers
uniform float night = 0.0;
uniform float motion = 1.0;
varying vec3 world;

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 p = world.xz;
	float t = TIME * motion;
	vec2 q = (p - box.xy) / box.zw;
	float d = texture(depths, q).r;
	vec2 out_by = max(abs(q - 0.5) - 0.5, 0.0);
	d = mix(d, 6.0, smoothstep(0.0, 0.05, max(out_by.x, out_by.y)));
	float a = texture(noise, p * 0.021 + vec2(t * 0.006, t * 0.004)).r;
	float b = texture(noise, p * 0.057 - vec2(t * 0.009, -t * 0.007)).r;
	float c = texture(noise, p * 0.16 + vec2(-t * 0.02, t * 0.016)).r;
	vec3 color;
	vec3 n = vec3(0.0, 1.0, 0.0);
	float rough = 0.9;
	float shown = 1.0;
	vec3 light = vec3(0.0);
	if (mode == 0 || mode == 7) {
		vec2 e = vec2(0.35, 0.0);
		float h0 = b + 0.6 * c;
		float hx = texture(noise, (p + e.xy) * 0.057 - vec2(t * 0.009, -t * 0.007)).r + 0.6 * texture(noise, (p + e.xy) * 0.16 + vec2(-t * 0.02, t * 0.016)).r;
		float hz = texture(noise, (p + e.yx) * 0.057 - vec2(t * 0.009, -t * 0.007)).r + 0.6 * texture(noise, (p + e.yx) * 0.16 + vec2(-t * 0.02, t * 0.016)).r;
		n = normalize(vec3((h0 - hx) * 1.1, 1.0, (h0 - hz) * 1.1));
		float far = 1.0 - exp(-max(d, 0.0) * 0.55);
		vec3 shoal = mix(line, vec3(0.42, 0.62, 0.55), 0.45);
		vec3 blue = mix(deep, vec3(0.018, 0.16, 0.24) * (1.0 - 0.75 * night), 0.55);
		color = mix(shoal * vec3(0.55, 0.95, 0.95) * (1.0 - 0.7 * night), blue, far) * (0.80 + 0.45 * a);
		float ripple = sin(d * 5.5 - t * 0.9 + a * 9.0) * 0.5 + 0.5;
		float foam = smoothstep(1.15, 0.0, d) * smoothstep(0.50, 0.75, ripple * 0.55 + c * 0.65) + smoothstep(0.28, 0.02, d + (c - 0.5) * 0.3);
		foam += smoothstep(0.66, 0.74, b * 0.6 + c * 0.5) * 0.14;
		color = mix(color, vec3(0.80, 0.88, 0.90) * (1.0 - 0.55 * night), clamp(foam, 0.0, 1.0) * 0.8);
		rough = mix(0.16, 0.7, clamp(foam, 0.0, 1.0));
		shown = smoothstep(0.0, 0.5, d) * mix(0.80, 1.0, far);
		if (mode == 7) {                                              // floes, and dark water between them
			vec2 g = p * 0.085 + vec2(a, b) * 0.35;
			vec2 i = floor(g);
			vec2 f = fract(g);
			float n1 = 8.0;
			float n2 = 8.0;
			float who = 0.0;
			for (int y = -1; y <= 1; y++) {
				for (int x = -1; x <= 1; x++) {
					vec2 s = vec2(float(x), float(y));
					float l = length(s + vec2(hash(i + s), hash(i + s + 3.7)) * 0.8 - f);
					if (l < n1) { n2 = n1; n1 = l; who = hash(i + s + 1.3); } else if (l < n2) { n2 = l; }
				}
			}
			float gap = n2 - n1;
			float ice = smoothstep(0.05, 0.11, gap + (c - 0.5) * 0.05);
			vec3 white = mix(vec3(0.62, 0.76, 0.86), vec3(0.90, 0.94, 0.97), who * 0.6 + 0.4 * c) * (0.86 + 0.14 * smoothstep(0.10, 0.22, gap));
			color = mix(color, white, ice);
			rough = mix(rough, 0.55, ice);
			n = normalize(mix(n, vec3((c - 0.5) * 0.25, 1.0, (b - 0.5) * 0.25), ice));
			shown = mix(shown, 1.0, ice * step(0.0, d));
		}
	} else if (mode == 1) {
		float crust = smoothstep(0.40, 0.62, a * 0.55 + b * 0.35 + c * 0.25);
		float vein = 1.0 - smoothstep(0.0, 0.05, abs(b * 0.6 + c * 0.4 - 0.5));
		float hot = max(1.0 - crust, vein * 0.8) * (0.8 + 0.2 * sin(t * 0.7 + a * 20.0));
		color = mix(vec3(0.05, 0.035, 0.03), line, hot * 0.5);
		light = mix(line * vec3(1.0, 0.35, 0.18), line * vec3(1.2, 0.95, 0.5), hot) * hot * 1.6;
		shown = smoothstep(-0.1, 0.4, d);
	} else if (mode == 2) {
		float puff = a * 0.55 + b * 0.32 + c * 0.13;
		vec2 e = vec2(5.0, 0.0);
		float px = texture(noise, (p + e.xy) * 0.021 + vec2(t * 0.006, t * 0.004)).r * 0.55 + texture(noise, (p + e.xy) * 0.057 - vec2(t * 0.009, -t * 0.007)).r * 0.32;
		float pz = texture(noise, (p + e.yx) * 0.021 + vec2(t * 0.006, t * 0.004)).r * 0.55 + texture(noise, (p + e.yx) * 0.057 - vec2(t * 0.009, -t * 0.007)).r * 0.32;
		n = normalize(vec3((a * 0.55 + b * 0.32 - px) * 3.2, 1.0, (a * 0.55 + b * 0.32 - pz) * 3.2));
		color = mix(mix(deep, line, 0.35), mix(line, vec3(1.0), 0.45), smoothstep(0.30, 0.66, puff));
		shown = smoothstep(-0.5, 5.0, d + (puff - 0.5) * 9.0) * 0.97;
	} else {
		vec2 cell = floor(p * 0.42);
		vec2 in_cell = fract(p * 0.42) - 0.5;
		float star = step(0.93, hash(cell)) * smoothstep(0.22 * hash(cell + 5.0) + 0.05, 0.0, length(in_cell));
		float veil = smoothstep(0.42, 0.80, a * 0.7 + b * 0.35);
		color = vec3(0.0);
		light = deep * (0.5 + 1.6 * veil) + line * star * (1.0 + 0.6 * sin(t * 0.8 + hash(cell) * 40.0)) + mix(deep, line, 0.3) * pow(veil, 3.0) * 0.5;
	}
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = rough;
	SPECULAR = mode == 0 || mode == 7 ? 0.5 : 0.1;
	EMISSION = light;
	ALPHA = shown;
}
