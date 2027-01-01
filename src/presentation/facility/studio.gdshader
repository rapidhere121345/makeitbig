shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 uv = floor(UV*vec2(372.,192.))/vec2(372.,192.);
	vec3 room = texture(TEXTURE,UV).rgb;
	float wick = length((uv-vec2(0.188,0.26))*vec2(1.93,1.));
	float pulse = 0.85 + 0.09*sin(TIME*3.4) + 0.055*sin(TIME*5.7);
	float glow = pow(1.0-smoothstep(0.0,0.55,wick),2.)*pulse;
	float arch = 1.-smoothstep(0.04,0.38,length((uv-vec2(0.54,0.39))*vec2(1.24,0.85)));
	float edge = smoothstep(0.3,0.7,length(uv-0.5));
	vec3 dusk = mix(room*vec3(0.72,0.78,0.84),room*vec3(0.24,0.38,0.47),arch);
	dusk += 0.066*arch*vec3(0.10,0.64,0.98);
	dusk *= 1.-0.45*edge;
	dusk += glow*(vec3(0.24,0.11,0.03)+room*vec3(0.62,0.42,0.22));
	COLOR=vec4(dusk,1.);
}
