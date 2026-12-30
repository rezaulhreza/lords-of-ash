shader_type spatial;
render_mode cull_disabled;
// Banners and hanging cloth, torn at the hem and moved by the wind.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D emblem : source_color, filter_linear_mipmap, hint_default_transparent;
uniform vec3 tint : source_color = vec3(0.16, 0.02, 0.02);
uniform float sway = 0.25;
uniform float torn = 0.35;
uniform float use_emblem = 0.0;
global uniform vec2 wind;
global uniform float wetness;
void vertex() {
	float k = UV.y; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.35 + w.x * 0.4 + w.z * 0.4;
	float a = (sin(t + k * 3.0) * 0.6 + sin(t * 2.3 + k * 6.0 + UV.x * 2.0) * 0.28 + 0.5) * sway * k * (0.4 + length(wind));
	VERTEX.z += a; VERTEX.x += sin(t * 0.7 + k * 2.0) * sway * 0.22 * k;
	NORMAL = normalize(NORMAL + vec3(cos(t * 2.3 + UV.x * 8.0 + k * 6.0) * 0.35, 0.0, 0.0));
}
void fragment() {
	float n = texture(noise_tex, UV * vec2(1.3, 0.5) + 0.3).r; float f = texture(noise_tex, UV * vec2(5.0, 2.0)).r;
	float hem = smoothstep(1.0 - torn, 1.0, UV.y);
	ALPHA = step(hem * 1.05, n * 0.65 + f * 0.55 + 0.02); ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 c = tint * texture(albedo_tex, UV * vec2(2.0, 4.0)).rgb * 2.2;
	vec4 e = texture(emblem, UV); c = mix(c, e.rgb, e.a * use_emblem * smoothstep(0.35, 0.5, f + 0.12));
	c *= mix(0.45, 1.05, n);
	ALBEDO = c * mix(1.0, 0.65, wetness); ROUGHNESS = 0.92; BACKLIGHT = c * 0.7;
	NORMAL_MAP = texture(normal_tex, UV * vec2(2.0, 4.0)).rgb; NORMAL_MAP_DEPTH = 0.7;
}
