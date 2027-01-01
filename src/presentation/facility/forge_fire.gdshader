shader_type canvas_item;
render_mode unshaded;

uniform float legend_edge = 0.32;

void fragment() {
	vec2 grid = vec2(396.,132.);
	vec2 p = (floor(UV*grid)+0.5)/grid;
	vec4 color = texture(TEXTURE,UV);
	float heat = 1.-smoothstep(0.,0.48,length((p-vec2(.65,.48))*vec2(2.,1.)));
	float step_time = floor(TIME*12.)/12.;
	float intensity = .98 + .08*sin(step_time*6.) + .035*sin(step_time*11.) + .04*sin(step_time*3.);
	float flame = smoothstep(.48,1.,color.r)*heat;
	color.rgb *= mix(vec3(.75,.82,.99),vec3(1.11,1.06,1.0),heat);
	color.rgb += (intensity-1.)*(flame+.27*heat)*vec3(1.4,1.,.7);
	// Keep the workpiece at full value without dimming the iron outside the legend.
	color.rgb = mix(vec3(.019,.039,.067),color.rgb,.26+.74*smoothstep(legend_edge-.055,legend_edge+.18,p.x));
	COLOR = color;
}
