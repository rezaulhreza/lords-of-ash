shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
instance uniform float cold = 0.0;
varying float seed;
void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz; seed = fract(sin(dot(p.xz, vec2(12.9, 78.2))) * 437.5);
	vec3 up = vec3(0.0, 1.0, 0.0); vec3 f = normalize(vec3(CAMERA_POSITION_WORLD.x - p.x, 0.001, CAMERA_POSITION_WORLD.z - p.z)); vec3 r = normalize(cross(up, f)); float sc = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(r * sc, 0.0), vec4(up * sc, 0.0), vec4(f * sc, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 u = UV; float y = 1.0 - u.y; float t = TIME + seed * 20.0;
	float n = texture(noise_tex, vec2(u.x * 0.55 + seed, u.y * 0.55 + t * 0.62)).r; float n2 = texture(noise_tex, vec2(u.x * 1.4 - seed, u.y * 1.1 + t * 1.15)).r;
	float x = (u.x - 0.5) * 2.0 + (n - 0.5) * 1.1 * y; float w = mix(0.50, 0.05, pow(y, 0.8)) * smoothstep(0.0, 0.10, y + 0.02);
	float b = smoothstep(w, w * 0.15, abs(x)); b *= smoothstep(0.0, 0.05, y) * smoothstep(1.0, 0.45, y + (n2 - 0.35) * 0.75);
	float core = b * b * smoothstep(0.75, 0.05, y);
	vec3 c = mix(vec3(1.5, 0.28, 0.03), vec3(2.4, 1.15, 0.30), core) * b + vec3(1.2, 0.9, 0.45) * core * core;
	c = mix(c, c.bgr * vec3(0.8, 0.9, 1.0), cold);
	ALBEDO = c * 1.25; ALPHA = clamp(b, 0.0, 1.0);
}
