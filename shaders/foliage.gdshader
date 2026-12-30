shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(0.6, 0.66, 0.5);
uniform float sway = 0.12;
global uniform vec2 wind;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = clamp(VERTEX.y * 0.08, 0.0, 1.0);
	float g = sin(TIME * 1.1 + w.x * 0.13 + w.z * 0.11) + 0.4 * sin(TIME * 3.1 + w.x + VERTEX.y);
	VERTEX.xz += wind * g * sway * (h + COLOR.g * 0.5);
	NORMAL = normalize(mix(NORMAL, normalize(vec3(VERTEX.x, 0.6 * length(VERTEX.xz) + 0.3, VERTEX.z)), 0.75));
}
void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.38;
	ALBEDO = t.rgb * tint * COLOR.r * mix(0.75, 1.15, COLOR.b);
	ROUGHNESS = 0.85; SPECULAR = 0.2; BACKLIGHT = ALBEDO * 0.6;
	AO = COLOR.r; AO_LIGHT_AFFECT = 0.4;
}
