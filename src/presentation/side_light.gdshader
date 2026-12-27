shader_type canvas_item;
render_mode unshaded;

// The stage draws the original production sheets together. Only their texels
// receive world lighting. Font atlases, contact masks and UI keep their colors.
uniform vec4 sky : source_color;
uniform vec4 key : source_color;
uniform float street_scroll = -1.0;
varying vec4 tint;
varying vec2 point;

void vertex() {
	tint = COLOR;
	point = VERTEX;
}

float pool(float x, float center, float radius) {
	return 1.0 - smoothstep(0.0, radius, abs(x - center));
}

void fragment() {
	ivec2 sheet = textureSize(TEXTURE, 0);
	bool scenery = sheet == ivec2(1672, 941);
	bool stall = sheet == ivec2(1536, 1024) || sheet == ivec2(1254,1254);
	bool giant = sheet == ivec2(2176,1760);
	bool actor = giant || sheet == ivec2(1792,1440) || sheet == ivec2(256,128);
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec2 size = max(abs(vec2(dFdx(point.x), dFdy(point.y))),vec2(0.0001));
	if (scenery || stall || actor) {
		vec4 pixel = texture(TEXTURE, UV);
		if (!actor) {
			// Average four taps per cell, locked to the art as the camera pans.
			// Foreground props share the actor grid. Distant scenery stays quieter.
			float brush = stall ? 1.0 : 2.0;
			vec2 step_uv = max((abs(dx) + abs(dy)) / size * brush, TEXTURE_PIXEL_SIZE);
			vec2 sample_uv = (floor(UV / step_uv) + 0.5) * step_uv;
			vec2 d = step_uv * 0.21;
			pixel = (texture(TEXTURE, sample_uv - d) + texture(TEXTURE, sample_uv + d)
				+ texture(TEXTURE, sample_uv + vec2(d.x,-d.y))
				+ texture(TEXTURE, sample_uv + vec2(-d.x,d.y))) * 0.25;
		}
		vec3 rgb = pixel.rgb * tint.rgb;
		float light = dot(rgb, vec3(0.25,0.6,0.15));
		float town_x = point.x + street_scroll;
		float warm = 0.0;
		float arcane = 0.0;
		if (street_scroll >= 0.0) {
			warm = max(max(pool(town_x,98.0,185.0),pool(town_x,2340.0,265.0)),
				max(pool(town_x,1200.0,235.0),0.65*pool(town_x,450.0,160.0)));
			arcane = pool(town_x,1940.0,155.0);
		}
		if (scenery) {
			float far = 1.0 - smoothstep(450.0,512.0,point.y);
			rgb = mix(rgb, sky.rgb, 0.04 + 0.15*far);
			rgb += (warm*vec3(0.27,0.10,0.015)+arcane*vec3(0.02,0.24,0.3))
				* pool(point.y,500.0,60.0);
		} else {
			vec3 bounce = mix(sky.rgb, vec3(0.87,0.39,0.11),warm*0.68);
			bounce = mix(bounce,vec3(0.08,0.82,1.0),arcane*0.75);
			vec3 sun = mix(key.rgb,vec3(1.0,0.70,0.31),warm);
			sun = mix(sun,vec3(0.35,1.0,1.0),arcane);
			rgb = rgb * (vec3(0.76) + sun*0.39) + bounce*0.22*(1.0-light);
			if (actor) {
				vec2 source = TEXTURE_PIXEL_SIZE;
				float top = texture(TEXTURE, UV - vec2(0.0,source.y)).a;
				float side = texture(TEXTURE, UV + vec2(sign(dx.x)*source.x,0.0)).a;
				vec3 rim = giant ? vec3(0.6,0.76,1.0) : sun;
				rgb += rim * (1.0-min(top,side)) * (giant ? 0.24 : 0.16);
			}
		}
		COLOR = vec4(floor(rgb*32.0+0.5)/32.0, pixel.a*tint.a);
	}
}
