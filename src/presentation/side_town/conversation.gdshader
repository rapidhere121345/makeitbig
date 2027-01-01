shader_type canvas_item;
render_mode unshaded;

// A quiet pool of light around both figures. The top corners darken
// under the folio, leaving the faces and the pool at their feet clear.
uniform float centre = .5;

void fragment() {
	vec2 q = (UV - vec2(centre,.701)) * vec2(1.78,1.);
	float fade = smoothstep(.19,.96,length(q));
	float lower = smoothstep(.85,1.,UV.y);
	float wash = .025 + .46*fade + .12*lower;
	COLOR = vec4(.016,.026,.061,wash);
}
