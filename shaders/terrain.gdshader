shader_type spatial;
// COLOR: r = path, g = scorched, b = mud, a = grass density. Slopes turn to rock.
uniform sampler2D grass_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D burn_d : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform float wetness;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
vec3 des(vec3 c, float s) { return mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, s); }
void fragment() {
	vec2 u = wp.xz * 0.33; float n = texture(noise_tex, wp.xz * 0.05).r; float f = texture(noise_tex, wp.xz * 0.31).r;
	float path = smoothstep(0.35, 0.65, COLOR.r + (f - 0.5) * 0.7);
	float burn = smoothstep(0.35, 0.65, COLOR.g + (f - 0.5) * 0.6);
	float rock = smoothstep(0.80, 0.62, wn.y + (f - 0.5) * 0.18);
	vec3 a = des(texture(grass_d, u).rgb, 0.62) * vec3(0.40, 0.42, 0.33) * mix(0.65, 1.2, n);
	vec3 nm = texture(grass_n, u).rgb;
	vec3 di = des(texture(dirt_d, u * 1.15).rgb, 0.7) * vec3(0.55, 0.51, 0.47);
	a = mix(a, di, max(path, smoothstep(0.55, 0.75, n) * 0.6)); nm = mix(nm, texture(dirt_n, u * 1.15).rgb, path);
	a = mix(a, des(texture(burn_d, u).rgb, 0.4) * 0.35, burn);
	vec3 bw = pow(abs(wn), vec3(4.0)); bw /= bw.x + bw.y + bw.z;
	vec3 rk = texture(rock_d, wp.zy * 0.16).rgb * bw.x + texture(rock_d, wp.xz * 0.16).rgb * bw.y + texture(rock_d, wp.xy * 0.16).rgb * bw.z;
	vec3 rn = texture(rock_n, wp.zy * 0.16).rgb * bw.x + texture(rock_n, wp.xz * 0.16).rgb * bw.y + texture(rock_n, wp.xy * 0.16).rgb * bw.z;
	a = mix(a, des(rk, 0.45) * vec3(0.52, 0.53, 0.55), rock); nm = mix(nm, rn, rock);
	float pool = wetness * smoothstep(0.97, 0.998, wn.y) * smoothstep(0.52, 0.62, n * 0.5 + f * 0.5) * max(path, COLOR.b);
	ALBEDO = a * mix(1.0, 0.62, wetness) * mix(1.0, 0.6, pool);
	ROUGHNESS = mix(mix(0.93, 0.62, wetness * (0.4 + 0.6 * path)), 0.05, pool);
	NORMAL_MAP = mix(nm, vec3(0.5, 0.5, 1.0), pool); NORMAL_MAP_DEPTH = 1.3; SPECULAR = 0.35;
}
