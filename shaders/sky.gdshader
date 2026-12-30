shader_type sky;
// A graded storm panorama with a cold moon, a low ember band on the horizon and lightning.
uniform sampler2D pano : source_color, filter_linear_mipmap, hint_default_black;
uniform vec3 moon_dir = vec3(0.4, 0.5, -0.6);
global uniform float lightning;
void sky() {
	vec3 d = EYEDIR; vec2 uv = SKY_COORDS + vec2(TIME * 0.0006, 0.0);
	vec3 c = texture(pano, vec2(uv.x, min(uv.y, 0.495))).rgb; float l = dot(c, vec3(0.3, 0.59, 0.11));
	l = pow(clamp(l * 0.9, 0.0, 4.0), 1.55);
	float h = clamp(d.y, 0.0, 1.0);
	vec3 col = l * mix(vec3(0.21, 0.25, 0.31), vec3(0.075, 0.105, 0.17), smoothstep(0.0, 0.45, h));
	float west = pow(clamp(dot(normalize(vec3(d.x, 0.0, d.z)), normalize(vec3(0.25, 0.0, -1.0))), 0.0, 1.0), 5.0);
	col += vec3(0.80, 0.30, 0.09) * west * exp(-h * 10.0) * 0.34 * (0.5 + l);
	float m = dot(d, normalize(moon_dir));
	col += vec3(0.62, 0.74, 1.0) * (smoothstep(0.9990, 0.9994, m) * 2.4 * smoothstep(0.35, 0.1, l * 0.5) + pow(clamp(m, 0.0, 1.0), 220.0) * 0.34 + pow(clamp(m, 0.0, 1.0), 14.0) * 0.07);
	col += vec3(0.6, 0.7, 1.0) * lightning * (0.25 + l) * smoothstep(-0.1, 0.35, d.y);
	COLOR = mix(col, vec3(0.055, 0.066, 0.082) + west * vec3(0.10, 0.04, 0.012), smoothstep(0.05, -0.03, d.y));
}
