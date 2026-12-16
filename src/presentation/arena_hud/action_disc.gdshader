shader_type canvas_item;

// Local geometry keeps the mask independent of the atlas quadrant.
varying vec2 local;
uniform float remaining : hint_range(0.0, 1.0);
uniform vec4 rim : source_color = vec4(1.0);
uniform float highlight = 0.0;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = local - vec2(29.0);
	float radius = length(p);
	float turn = fract(atan(p.x, -p.y) / TAU + 1.0);
	float cooling = step(1.0 - remaining, turn);
	vec3 ink = vec3(0.025, 0.044, 0.08);
	vec3 art = mix(COLOR.rgb * (1.0 + highlight * 0.24), ink, cooling * 0.66);
	float sheen = 0.90 - 0.25 * sin(turn * TAU * 2.0 - 1.1);
	vec3 metal = mix(rim.rgb * sheen, vec3(1.0, 0.94, 0.69), highlight * 0.48);
	vec3 face = mix(art, ink, smoothstep(24.3, 25.5, radius));
	float ring = smoothstep(25.0, 26.0, radius) - smoothstep(27.2, 28.0, radius);
	COLOR = vec4(mix(face, metal, ring), 1.0 - smoothstep(28.0, 29.0, radius));
}
