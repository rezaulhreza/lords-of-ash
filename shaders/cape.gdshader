shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D weave : source_color, repeat_enable; uniform sampler2D weave_n : hint_normal, repeat_enable; uniform sampler2D noise_tex : repeat_enable; uniform vec3 tint : source_color;
global uniform float wetness;
void fragment(){
	float n=texture(noise_tex,UV*vec2(1.3,2.0)).r; float n2=texture(noise_tex,UV*vec2(5.0,3.0)).r;
	float edge=smoothstep(.86,1.0,UV.y+ (n2-.5)*.34)+smoothstep(.95,1.0,abs(UV.x*2.0-1.0)+(n2-.5)*.10)*step(.35,UV.y);
	if(edge>.72) discard;
	vec3 w=texture(weave,UV*vec2(2.0,5.0)).rgb; float l=dot(w,vec3(.33));
	vec3 c=tint*(.55+l*1.6); c=mix(c,vec3(.022,.018,.015),smoothstep(.45,1.0,UV.y+n*.4)*.8);
	NORMAL=FRONT_FACING?NORMAL:-NORMAL; NORMAL_MAP=texture(weave_n,UV*vec2(2.0,5.0)).rgb; NORMAL_MAP_DEPTH=.8;
	ALBEDO=c*(1.0-.35*wetness); ROUGHNESS=mix(.95,.6,wetness); SPECULAR=.25; BACKLIGHT=tint*.10;
}
