shader_type canvas_item;
render_mode unshaded;

float seed(vec2 pt) {
	vec3 v = fract(pt.xyx * vec3(0.131,0.271,0.164));
	v += dot(v, v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}

void fragment() {
	vec2 pt = floor(UV * vec2(720.,440.));
	vec3 col = COLOR.rgb;
	col.gb *= 1. + 0.12 * sin(TIME*0.53 + pt.x * 0.029 + pt.y*0.023);
	float edge = smoothstep(0.22,0.48,abs(UV.x-0.5));
	float gleam = smoothstep(0.61,0.94,UV.y)*0.45+edge*0.45;
	col = mix(col,vec3(.02,.065,.123),.14+gleam);
	float n = seed(floor(pt/20.));
	vec2 offset = vec2(8.+5.*sin(TIME*0.61+n*56.),mod(floor(TIME*4.+n*127.),20.));
	float dust = max(0.,1.-length(mod(pt,20.)-offset)*.83);
	float flicker = smoothstep(.2,1.,sin(n*70.+TIME*1.4));
	col += vec3(.88,.67,.38)*flicker*dust*step(.63,n);
	COLOR = vec4(col,1.);
}
