shader_type canvas_item;
// Faces in the interface. One byte a pixel: 0 is empty, else the material number + 1, see tools/art/mats.py.
// Numbers cannot be blended, so nine are looked up under every screen pixel and their colours are blended instead.
uniform sampler2D palette_lut : source_color, filter_nearest, repeat_disable;
uniform float palette_row = 0.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0;
uniform float paper : hint_range(0.0, 1.0) = 0.0;      // 1: drawn in brown ink on the page for the dead

const vec3 INK = vec3(0.036, 0.030, 0.044);
const vec3 BROWN = vec3(0.150, 0.098, 0.082);

vec3 colour(int n) {
	vec3 c = texelFetch(palette_lut, ivec2(n % 16, int(palette_row) * 3 + n / 16), 0).rgb;
	float l = dot(c, vec3(0.30, 0.55, 0.15));
	bool skin = n >= 1 && n <= 5;
	bool blood = n >= 46;
	if (paper > 0.5) {
		if (n == 0 || n == 1 || n == 6) {
			return BROWN;
		}
		if (blood || (n >= 21 && n <= 25)) {
			return vec3(0.62, 0.20, 0.16) * (n == 22 ? 0.7 : 1.0);
		}
		float wash = skin ? (n == 2 ? 0.76 : 0.97) : 0.50 + 0.48 * sqrt(l);
		return mix(vec3(0.36, 0.26, 0.20), vec3(0.955, 0.910, 0.825), wash);
	}
	if (n == 0) {
		return INK;
	}
	if (n == 2) {
		// Shadow on skin leans violet, and keeps more of itself the darker the skin is, or the face would drown
		return mix(c, vec3(l) * vec3(0.95, 0.72, 1.05), 0.35) * mix(0.72, 0.46, smoothstep(0.18, 0.55, l));
	}
	return mix(vec3(l), c, skin ? 0.86 : blood ? 1.1 : 0.68) * (skin ? 1.04 : 1.12);
}

void fragment() {
	vec2 texel = UV / TEXTURE_PIXEL_SIZE;
	vec2 wide = max(fwidth(texel), vec2(1.0)) / 3.0;
	vec3 sum = vec3(0.0);
	float n = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			int id = int(texelFetch(TEXTURE, ivec2(floor(texel + vec2(float(x), float(y)) * wide)), 0).r * 255.0 + 0.5) - 1;
			if (id >= 0) {
				sum += colour(id);
				n += 1.0;
			}
		}
	}
	if (n < 0.5) {
		discard;
	}
	vec3 c = sum / n;
	COLOR = vec4(mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * 0.6, dim), n / 9.0);
}
