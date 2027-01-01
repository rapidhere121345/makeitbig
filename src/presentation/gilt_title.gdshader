shader_type canvas_item;
render_mode unshaded;

// Use the local glyph positions. Outlines and shadow retain their dark tones.
varying vec2 place;

void vertex(){
	place = VERTEX;
}

void fragment(){
	vec3 brass = vec3(0.88, 0.57, 0.26);
	vec3 paper = vec3(1.0, 0.948, 0.792);
	vec3 rim = vec3(1.0, 0.792, 0.455);
	vec3 face = mix(rim, paper, smoothstep(13.0, 33.0, place.y));
	face = mix(face, brass, smoothstep(39.0, 64.0, place.y));
	face = mix(face, rim, smoothstep(64.0, 74.0, place.y));
	COLOR.rgb *= face;
}
