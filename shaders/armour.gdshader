shader_type spatial;
render_mode cull_disabled;
// One shader for everything a character wears. COLOR: r = AO, g = edge wear, b = per-plate random.
uniform sampler2D detail_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.5);
uniform vec3 wear_tint : source_color = vec3(0.75);
uniform vec3 grime : source_color = vec3(0.045, 0.032, 0.022);
uniform float uv_scale = 2.0;
uniform float metallic = 1.0;
uniform float rough = 0.42;
uniform float detail = 0.5;
uniform float normal_depth = 0.6;
uniform float grime_amount = 0.6;
uniform float rust = 0.0;
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float backlight = 0.0;
instance uniform float molten = 0.0;
instance uniform float flash = 0.0;
instance uniform float blood = 0.0;
instance uniform float dissolve = 0.0;
global uniform float wetness;
void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 d = texture(detail_albedo, uv).rgb;
	float n = texture(noise_tex, UV * 1.7 + COLOR.b * 7.0).r;
	float f = texture(noise_tex, UV * 6.3 + COLOR.b * 3.0).r;
	if (dissolve > 0.0) {
		float k = f * 0.6 + n * 0.4;
		if (k < dissolve * 0.85 + 0.12) discard;
		EMISSION += vec3(1.0, 0.32, 0.06) * smoothstep(0.05, 0.0, k - dissolve * 0.85 - 0.12) * 4.0;
	}
	vec3 a = tint * mix(vec3(1.0), d * 2.0, detail) * mix(0.72, 1.18, COLOR.b);
	float r = rough * mix(0.75, 1.35, n);
	float me = metallic;
	float g = clamp((1.0 - COLOR.r) * 1.35 + smoothstep(0.52, 0.72, n) * 0.55, 0.0, 1.0) * grime_amount;
	a = mix(a, grime, g); r = mix(r, 0.92, g); me = mix(me, 0.1, g * 0.85);
	float ru = rust * smoothstep(0.42, 0.62, n * 0.55 + f * 0.45 + (1.0 - COLOR.r) * 0.2);
	a = mix(a, mix(vec3(0.095, 0.043, 0.024), vec3(0.17, 0.085, 0.045), f), ru); r = mix(r, 0.95, ru); me *= 1.0 - ru * 0.85;
	float w = COLOR.g * smoothstep(0.30, 0.62, f) * step(0.01, metallic);
	a = mix(a, wear_tint, w * 0.8); r = mix(r, 0.26, w * 0.7);
	if (blood > 0.0) { float b = smoothstep(1.0 - blood * 0.62, 1.05 - blood * 0.5, n * 0.7 + f * 0.4); a = mix(a, vec3(0.050, 0.003, 0.002), b); r = mix(r, 0.22, b); me *= 1.0 - b; }
	ALBEDO = a * mix(1.0, 0.72, wetness * (1.0 - me));
	METALLIC = me; ROUGHNESS = clamp(mix(r, r * 0.7, wetness), 0.08, 1.0); SPECULAR = 0.5;
	NORMAL_MAP = texture(detail_normal, uv).rgb; NORMAL_MAP_DEPTH = normal_depth;
	AO = mix(0.3, 1.0, COLOR.r); AO_LIGHT_AFFECT = 0.45;
	BACKLIGHT = vec3(backlight) * a;
	EMISSION += emission * emission_energy * (0.85 + 0.15 * sin(TIME * 7.0 + COLOR.b * 20.0));
	if (molten > 0.0) {
		float c = abs(texture(noise_tex, UV * 1.15 + COLOR.b).r - 0.5);
		float h = smoothstep(0.024 * molten + 0.003, 0.0, c) * molten;
		h += (1.0 - COLOR.r) * molten * molten * 0.42 * smoothstep(0.45, 0.65, n);
		EMISSION += mix(vec3(1.0, 0.16, 0.015), vec3(1.0, 0.46, 0.12), h) * h * (2.9 + 1.2 * sin(TIME * 3.0 + n * 12.0));
	}
	EMISSION += vec3(1.0, 0.85, 0.6) * flash;
}
