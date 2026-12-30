shader_type sky;

// The sky itself is seen on the title and in what shines; its light falls on everything.
uniform vec3 zenith : source_color = vec3(0.25, 0.55, 0.88);
uniform vec3 horizon : source_color = vec3(0.78, 0.89, 0.95);
uniform vec3 ground : source_color = vec3(0.5, 0.46, 0.36);
uniform float clouds : hint_range(0.0, 1.0) = 0.45;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

void sky() {
	float up = EYEDIR.y;
	vec3 c = mix(horizon, zenith, pow(clamp(up, 0.0, 1.0), 0.55));
	if (up > 0.03) {
		vec2 p = EYEDIR.xz / (up + 0.18);
		float n = texture(noise, p * 0.09).r * 0.65 + texture(noise, p * 0.27 + 0.3).r * 0.35;
		float w = smoothstep(0.72 - 0.4 * clouds, 0.92 - 0.3 * clouds, n + 0.12) * smoothstep(0.03, 0.25, up);
		c = mix(c, mix(horizon, vec3(1.0), 0.55) * (0.75 + 0.35 * n), w * 0.8);
	}
	c = mix(ground, c, smoothstep(-0.10, 0.02, up));
	if (LIGHT0_ENABLED && !AT_CUBEMAP_PASS) {
		float s = max(0.0, dot(EYEDIR, LIGHT0_DIRECTION));
		c += LIGHT0_COLOR * (pow(s, 900.0) * 3.0 + pow(s, 12.0) * 0.18);
	}
	COLOR = c;
}
