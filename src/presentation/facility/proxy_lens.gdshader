shader_type canvas_item;
render_mode unshaded;
uniform float powered = 1.;

float lamp(vec2 p, vec2 at, float d) {
	float l = length(p-at)/d;
	return 1./(1.+l*l*1.8);
}

void fragment(){
	vec2 q = floor(UV*vec2(516.,344.));
	vec3 c = COLOR.rgb;
	float pulse = .65+.27*sin(TIME*2.7)+.08*sin(TIME*11.);
	float fire = lamp(q,vec2(49.,213.),45.);
	float gem = lamp(q,vec2(288.,174.),15.) + lamp(q,vec2(227.,70.),9.);
	vec3 lit = c+gem*pulse*vec3(.05,.49,.62);
	vec3 dim = mix(c,vec3(dot(c,vec3(.29,.56,.15))),.72)*vec3(.38,.52,.64);
	c = mix(mix(dim,c,fire),lit,powered);
	c += vec3(.30,.14,.035)*fire*(.69+.28*sin(TIME*8.7)+.11*sin(TIME*18.6));
	COLOR = vec4(c,1.);
}
