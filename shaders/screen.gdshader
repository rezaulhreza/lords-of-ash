shader_type canvas_item;
render_mode unshaded;
// Lens layer: vignette, fine grain, pain and near-death. Draws over the 3D image, under the interface.
uniform float hurt = 0.0;
uniform float low = 0.0;
uniform float vig = 0.42;
float h21(vec2 p) { p = fract(p * vec2(234.34, 435.345)); p += dot(p, p + 34.23); return fract(p.x * p.y); }
void fragment() {
	vec2 c = (UV - 0.5) * vec2(1.05, 1.0); float r = dot(c, c) * 2.2;
	float v = smoothstep(0.25, 1.25, r) * vig;
	float pulse = 0.75 + 0.25 * sin(TIME * 5.2);
	float red = clamp(smoothstep(0.12, 1.0, r) * (hurt * 0.85 + low * 0.55 * pulse), 0.0, 0.8);
	float g = (h21(floor(FRAGCOORD.xy * 0.5) + fract(TIME * 7.13) * 91.0) - 0.5) * 0.030;
	vec3 col = mix(vec3(0.0), vec3(0.26, 0.012, 0.010), red / max(red + v, 0.001));
	float a = clamp(red + v, 0.0, 0.92);
	COLOR = vec4(col + step(0.0, g) * 0.6, max(a, 0.0)); COLOR.a = clamp(COLOR.a + abs(g), 0.0, 0.95); COLOR.rgb = mix(COLOR.rgb, col, a / max(COLOR.a, 0.001));
}
