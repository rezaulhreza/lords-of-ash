shader_type spatial;
// Weathered masonry: box-projected UVs in metres, vertex AO, moss on ledges, rain sheen, broad tonal variation.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float uv_scale = 0.5;
uniform float moss = 0.5;
uniform float normal_depth = 1.2;
uniform float edge_light = 0.35;
uniform float world_uv = 0.0;
uniform float saturation = 0.6;
global uniform float wetness;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 uv = mix(UV, wp.xz, world_uv) * uv_scale;
	vec3 a = texture(albedo_tex, uv).rgb;
	vec3 arm = texture(arm_tex, uv).rgb;
	float n1 = texture(noise_tex, wp.xz * 0.037 + wp.y * 0.021).r;
	float n2 = texture(noise_tex, wp.xz * 0.21 + vec2(wp.y * 0.17, -wp.y * 0.11)).r;
	a = mix(vec3(dot(a, vec3(0.3, 0.59, 0.11))), a, saturation) * tint;
	a *= mix(0.62, 1.22, n1);
	// rain streaks run down vertical faces
	float side = 1.0 - abs(wn.y);
	float streak = texture(noise_tex, vec2(dot(wp.xz, vec2(0.71, 0.70)) * 0.42, wp.y * 0.018)).r;
	a *= 1.0 - side * smoothstep(0.50, 0.72, streak) * 0.42;
	float ao = COLOR.r;
	a *= mix(0.40, 1.0, ao);
	a += edge_light * COLOR.g * a * smoothstep(0.35, 0.7, n2);
	float m = clamp((wn.y - 0.35) * 1.7, 0.0, 1.0) * smoothstep(0.42, 0.62, n2 * 0.6 + n1 * 0.5) + (1.0 - ao) * smoothstep(0.5, 0.75, n2) * 0.7;
	m = clamp(m * moss, 0.0, 1.0);
	vec2 mu = wp.xz * 0.5 + wp.y * 0.3; vec2 mx = dFdx(mu), my = dFdy(mu);
	if (m > 0.01) a = mix(a, textureGrad(moss_tex, mu, mx, my).rgb * vec3(0.42, 0.46, 0.34), m);
	float wet = wetness * mix(0.45, 1.0, clamp(wn.y, 0.0, 1.0));
	float pool = wetness * smoothstep(0.86, 0.99, wn.y) * smoothstep(0.50, 0.66, n1 * 0.55 + (1.0 - arm.r) * 0.35 + n2 * 0.25);
	ALBEDO = a * mix(1.0, 0.55, wet * 0.8);
	ROUGHNESS = mix(mix(clamp(arm.g, 0.35, 1.0), 0.42, wet * 0.65), 0.06, pool);
	SPECULAR = mix(0.4, 0.6, wet);
	NORMAL_MAP = mix(texture(normal_tex, uv).rgb, vec3(0.5, 0.5, 1.0), pool * 0.9);
	NORMAL_MAP_DEPTH = normal_depth;
	AO = mix(0.35, 1.0, ao) * arm.r;
	AO_LIGHT_AFFECT = 0.35;
}
