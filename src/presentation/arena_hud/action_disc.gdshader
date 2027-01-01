shader_type canvas_item;
render_mode unshaded;

// Local pixels keep the sweep fixed to the button in all six atlas cells.
varying vec2 local;
uniform float remaining : hint_range(0.0, 1.0);
uniform vec4 rim : source_color = vec4(1.0);
uniform float highlight = 0.0;
uniform bool out_of_reach = false;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = floor(local) - vec2(28.5);
	float turn = fract(atan(p.x, -p.y) / TAU + 1.0);
	float edge = max(max(abs(p.x),abs(p.y)),abs(p.x)+abs(p.y)-23.5);
	float border = step(28.0,edge);
	float elapsed = 1.0-remaining;
	float sweep = 1.0-step(elapsed,turn);
	vec3 ink = vec3(0.022, 0.039, 0.082);
	vec3 art = mix(COLOR.rgb*(1.0+highlight*0.32),ink,(1.0-sweep)*0.68);
	if (out_of_reach) {
		float grey = dot(art,vec3(0.25,0.64,0.11));
		art = mix(art,grey*vec3(0.62,0.77,1.03),0.78);
	}
	float light = (0.5+0.5*sweep)*(0.55+0.23*highlight);
	if (remaining > 0.0 && abs(turn-elapsed)*length(p)<0.18) {
		art = mix(art, rim.rgb, 0.62);
	}
	COLOR.rgb = mix(art,rim.rgb*light,border);
}
