shader_type spatial;
render_mode cull_disabled;
uniform vec3 base_col : source_color = vec3(0.030, 0.036, 0.016);
uniform vec3 tip_col : source_color = vec3(0.20, 0.19, 0.085);
global uniform vec2 wind;
global uniform vec3 player_pos;
varying float h;
varying float v;
void vertex() {
	h = UV.y; v = fract(INSTANCE_CUSTOM.x * 17.0 + COLOR.b);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float g = sin(TIME * 1.7 + w.x * 0.35 + w.z * 0.27) * 0.5 + sin(TIME * 0.6 + w.x * 0.07) * 0.8;
	vec3 o = vec3(wind.x, 0.0, wind.y) * (0.25 + 0.22 * g) * h * h;
	vec3 d = w - player_pos; d.y *= 0.4; float k = smoothstep(1.1, 0.15, length(d)) * h;
	o += normalize(vec3(d.x, 0.001, d.z)) * k * 0.45; o.y -= k * 0.30;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * o);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec3 c = mix(base_col, mix(tip_col, tip_col * vec3(0.55, 0.75, 0.45), v), h);
	ALBEDO = c * mix(0.7, 1.2, v); ROUGHNESS = 0.8; SPECULAR = 0.15; BACKLIGHT = c * 0.5; AO = mix(0.35, 1.0, h); AO_LIGHT_AFFECT = 0.5;
}
