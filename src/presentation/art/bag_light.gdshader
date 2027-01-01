shader_type canvas_item;
render_mode unshaded;

void fragment() {
	// A low lamp at the right edge of the table. Fade into the open page
	// in two-pixel steps, with the brass and buckle catching the flame.
	vec2 cell = floor(UV * vec2(276.,92.));
	vec2 d = min(cell, vec2(275.,91.)-cell);
	float grain = mod(cell.x + 2.*cell.y, 4.)*.5;
	float edge = smoothstep(0.,12.,min(d.x,d.y+.5)+grain-1.);
	float reach = 1.-smoothstep(8.,112.,length(cell-vec2(274.,47.)));
	float lamp = .76 + .16*sin(4.*TIME)+.08*sin(7.5*TIME);
	float brass = smoothstep(.06,.7,COLOR.r-COLOR.b);
	COLOR.rgb += reach*lamp*brass*vec3(.1,.078,.026);
	COLOR.a *= edge;
}
