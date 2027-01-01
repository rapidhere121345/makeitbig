shader_type canvas_item;
render_mode unshaded;

// The stage draws the original production sheets together. Only their texels
// receive world lighting. Font atlases, contact masks and UI keep their colors.
uniform vec4 sky : source_color;
uniform vec4 key : source_color;
uniform float street_scroll = -1.0;
uniform float heating = 0.0;
uniform float winter_time = 0.0;
uniform float encounter = -1.0;
uniform vec2 ranger_feet;
varying vec4 tint;
varying vec2 point;

void vertex() {
	tint = COLOR;
	point = VERTEX;
}

float pool(float x, float center, float radius) {
	return 1.0 - smoothstep(0.0, radius, abs(x - center));
}

// Only the final fallen cels shed cinders. The simulation already removed
// that creature from the target list. Live shadows and Dodge stay intact.
bool fallen(ivec2 size, ivec2 texel) {
	if (size == ivec2(896,480)) {
		return texel / ivec2(224,160) == ivec2(0,2);
	}
	if (size == ivec2(960,896)) {
		return texel / ivec2(320,224) == ivec2(2,2);
	}
	if (size == ivec2(1792,1440)) {
		ivec2 tile = texel / ivec2(224,160);
		int index = tile.y * 8 + tile.x;
		return index == 32 || index == 41 || index == 50;
	}
	if (size == ivec2(1344,704)) {
		return texel / ivec2(448,352) == ivec2(2,1);
	}
	// The proof guardians also have walking sheets with living frame 5.
	// Their vanishing poses already provide their own particle curtain.
	return size == ivec2(2176,1760) && texel / ivec2(544,352) == ivec2(1,4);
}


void fragment() {
	ivec2 sheet = textureSize(TEXTURE, 0);
	bool scenery = sheet == ivec2(1672, 941);
	bool village = sheet == ivec2(2172, 724);
	bool house = sheet == ivec2(672,672);
	bool stall = sheet == ivec2(1536, 1024) || sheet == ivec2(1254,1254);
	bool spirit = sheet == ivec2(1344,704);
	bool keeper = sheet == ivec2(1440,720);
	bool giant = sheet == ivec2(2176,1760) || sheet == ivec2(1632,704) || keeper || spirit;
	bool hunter = sheet == ivec2(896,480);
	bool actor = giant || hunter || sheet == ivec2(1792,1440) || sheet == ivec2(672,320) || sheet == ivec2(672,480) || sheet == ivec2(672,640) || sheet == ivec2(960,896) || sheet == ivec2(896,320) || sheet == ivec2(256,128);
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec2 size = max(abs(vec2(dFdx(point.x), dFdy(point.y))),vec2(0.0001));
	if (scenery || stall || actor || village || house) {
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
		if (house) {
			// Firelight returns to the houses by district as wood reaches the hall.
			float wall = smoothstep(0.22,0.42,rgb.r-rgb.b)*smoothstep(0.26,0.56,light);
			float row = step(0.5,UV.x)+2.0*step(0.5,UV.y);
			float burning = smoothstep(0.19*row-0.02, 0.19*row+0.25, heating);
			float flame = 0.04*sin(4.0*winter_time+UV.x*46.0)+0.035*sin(6.5*winter_time);
			float dim = 0.72+0.08*burning;
			rgb = mix(rgb, sky.rgb*0.66, (0.72-0.59*burning)*wall);
			rgb = mix(rgb*dim, vec3(0.06,0.12,0.28), 0.19);
			rgb += (0.18+0.33*burning+flame)*vec3(0.96,0.45,0.08)*wall;
		} else if (village) {
			// The aurora drifts in brightness, never across the outline of the peaks.
			float wave = sin(17.0*UV.x + 0.34*winter_time + sin(8.0*UV.y - 0.19*winter_time));
			float green = smoothstep(0.08,0.45,rgb.g-rgb.r) * (1.0 - smoothstep(0.22,0.37,UV.y));
			rgb += wave*vec3(0.01,0.09,0.06)*green;
			float glass = smoothstep(0.12,0.25,rgb.r-rgb.b) * smoothstep(0.55,0.78,UV.y);
			rgb = mix(rgb, sky.rgb, (0.72 - 0.63*heating)*glass);
			rgb = mix(rgb, vec3(0.09,0.15,0.32), 0.38*smoothstep(0.39,0.88,UV.y));
		} else if (scenery) {
			if (street_scroll >= 0.0) {
				// Cool unheated distant windows. Bring the foreground into the same
				// pool of light as the lit windows after the socket returns.
				float glass = smoothstep(0.05,0.25,rgb.r-rgb.b)*smoothstep(0.19,0.48,light);
				float roofs = smoothstep(210.0,310.0,point.y)*(1.0-smoothstep(420.0,470.0,point.y));
				rgb = mix(rgb, sky.rgb*0.76, glass*roofs*(1.0-heating)*0.85);
				rgb += vec3(0.35,0.16,0.025)*glass*heating;
				rgb += vec3(0.12,0.046,0.0)*pool(point.y,480.0,155.0)*heating;
			}
			float far = 1.0 - smoothstep(450.0,512.0,point.y);
			rgb = mix(rgb, sky.rgb, 0.04 + 0.15*far);
			rgb += (warm*vec3(0.27,0.10,0.015)+arcane*vec3(0.02,0.24,0.3))
				* pool(point.y,500.0,60.0);
		} else {
			vec3 bounce = mix(sky.rgb, vec3(0.87,0.39,0.11),warm*0.68);
			bounce = mix(bounce,vec3(0.08,0.82,1.0),arcane*0.75);
			vec3 sun = mix(key.rgb,vec3(1.0,0.70,0.31),warm);
			sun = mix(sun,vec3(0.35,1.0,1.0),arcane);
			if (spirit || keeper) {
				rgb = rgb * (vec3(.79)+sun*.21) + bounce*.14*(1.-light);
			} else {
				rgb = rgb * (vec3(0.76) + sun*0.39) + bounce*0.22*(1.0-light);
			}
			if (actor) {
				vec2 source = TEXTURE_PIXEL_SIZE;
				float top = texture(TEXTURE, UV - vec2(0.0,source.y)).a;
				float side = texture(TEXTURE, UV + vec2(sign(dx.x)*source.x,0.0)).a;
				vec3 rim = giant ? vec3(0.6,0.76,1.0) : sun;
				rgb += rim * (1.0-min(top,side)) * (giant ? 0.24 : 0.16);
				// Bright furnace brass can swallow the Ranger's amber scarf.
				// A local cool shadow keeps the weapon readable on crossings.
				if (giant && encounter > 0.) {
					vec2 delta = (point-ranger_feet+vec2(0.,58.))/vec2(136.,108.);
					float shade = encounter*(1.-smoothstep(0.06,1.,dot(delta,delta)));
					rgb = mix(rgb,vec3(.025,.04,.12),.66*shade);
				}
				if (encounter >= 0.0 && !giant && tint.a > 0.999) {
					// Protect the bow and scarf as the Ranger crosses another
					// silhouette. Sample the source grid, never screen pixels.
					bool ranger = sheet == ivec2(1792,1440) ? UV.y < 1.0/3.0
						: !hunter && sheet != ivec2(960,896) && sheet != ivec2(672,480);
					// The cold light on a hovered foe catches on its outer edge.
					float focus = ranger ? 0.0 : clamp((tint.b-tint.r)*4.2,0.0,1.0);
					float intensity = ranger ? 0.16+encounter*0.24 : 0.38*max(0.0,sun.r-sun.b);
					float lift = 1.0-min(top,side);
					vec3 edge_light = vec3(1.0,0.87,0.60);
					if (ranger) {
						edge_light = mix(edge_light,vec3(0.85,1.23,1.25),encounter);
					}
					rgb += edge_light*lift*intensity;
					rgb += vec3(0.50,0.76,0.84)*focus*lift;
					if (pixel.a < 0.01) {
						float left = texture(TEXTURE, UV-vec2(sign(dx.x)*source.x,0.0)).a;
						float down = texture(TEXTURE, UV+vec2(0.,source.y)).a;
						float ink = ranger ? 0.23+0.73*encounter : 0.38;
						pixel.a = max(max(top,side),max(left,down))*mix(ink,0.88,focus);
						rgb = mix(vec3(0.04,0.035,0.094),vec3(0.58,0.91,1.0),focus);
					}
				}
			}
		}
		float coverage = tint.a;
		if (actor && coverage < 0.999 && pixel.a > 0.0) {
			ivec2 texel = ivec2(UV*vec2(sheet));
			if (fallen(sheet,texel)) {
				// Stable four-pixel flakes. Higher fragments peel first.
				vec2 flake = floor(vec2(texel)*0.25);
				float ash = fract(52.982 * fract(dot(flake,vec2(0.06711,0.00584))));
				float height = clamp((515.0-point.y) / (spirit ? 269.0 : (giant ? 134.0 : 68.0)),0.0,1.0);
				float ember = coverage - mix(ash, height, 0.62);
				coverage = step(0.0,ember)*smoothstep(0.0,0.35,coverage);
				vec3 edge = mix(vec3(1.0,0.32,0.07),vec3(1.0,0.86,0.47),ash);
				if (spirit) {
					edge = mix(key.rgb, vec3(1.,1.,.92),ash);
				}
				rgb = mix(rgb,edge,(1.0-smoothstep(0.0,0.17,ember))*0.92);
			}
		}
		COLOR = vec4(floor(rgb*32.0+0.5)/32.0, pixel.a*coverage);
	}
}
