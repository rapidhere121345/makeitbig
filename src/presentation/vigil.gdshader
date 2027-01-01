shader_type canvas_item;
render_mode unshaded;
uniform float awakened = 0.;

float pool(vec2 p, vec2 center, vec2 radius) {
	vec2 d = (p-center)/radius;
	return 1.0/(1.0+dot(d,d));
}

void fragment(){
	vec2 p = floor(UV*vec2(480.,558.));
	vec3 c = COLOR.rgb;
	float beat = pow(.5+.5*sin(TIME*4.),3.);
	float burn = .6+.13*sin(TIME*6.45)+.11*sin(TIME*21.)+.16*sin(TIME*3.9);
	float jewel = pool(p,vec2(239.,317.),vec2(26.,31.));
	float light = pool(p,vec2(238.,364.),vec2(70.,15.));
	vec3 fire = vec3(1.,.53,.14);
	c += fire*jewel*(.1+.47*beat+.33*awakened);
	c += vec3(.18,.47,.82)*(.55*burn+.25*awakened)*light;
	c += fire*burn*(pool(p,vec2(58.,387.),vec2(18.)) + pool(p,vec2(78.,428.),vec2(10.)))*.33;
	c += fire*awakened*(pool(p,vec2(240.,210.),vec2(118.,142.))*.14+.04);
	float ray = exp(-abs(p.x-239.)*.081)*exp(-abs(p.y-317.)*.009);
	c += fire*awakened*.25*ray;
	COLOR = vec4(c,1.);
}
