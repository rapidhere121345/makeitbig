shader_type canvas_item;
render_mode unshaded;

// Pixel-sized light, fixed to simulation time (also stops on pause).
uniform int region;
uniform float seconds;
uniform vec2 eclipse;
uniform float arrival = 1.0;
uniform vec4 wash : source_color;
varying vec2 stage;

void vertex() {
	stage = VERTEX;
}

float band(float value,float lo,float hi,float feather) {
	return smoothstep(lo,lo+feather,value)*(1.0-smoothstep(hi-feather,hi,value));
}

// Flow is locked to the painted strips of water. Neither the crags nor the
// pillars move. One pixel step at a time keeps the spray on the same grid.
vec3 river(vec2 p, vec3 ink, float clock) {
	float fall = band(p.x,119.0,226.0,25.0)*band(p.y,47.0,216.0,22.0);
	fall += band(p.x,268.0,327.0,17.0)*band(p.y,80.0,164.0,15.0);
	fall += band(p.x,393.0,467.0,23.0)*band(p.y,132.0,224.0,16.0);
	fall += band(p.x,528.0,588.0,14.0)*band(p.y,167.0,232.0,13.0);
	float plume = sin(0.24*p.y - clock*6.2 + 4.2*sin(1.1*floor(p.x*0.37)));
	float streak = step(0.83,plume)*step(0.55,ink.g);
	ink += vec3(0.093,0.12,0.103)*fall*streak;
	float haze = band(p.y,176.0,237.0,28.0);
	haze *= 0.5+0.5*sin(0.041*p.x+clock*0.75+sin(0.14*p.y-clock*0.5));
	ink += vec3(0.067,0.08,0.09)*haze;
	return ink;
}

// Follow the painted rim on the sky atlas. The central tower and its
// spires occlude the lower arc. The gate catches the first daylight.
vec3 threshold(vec2 p, vec3 ink, float clock) {
	vec2 v = p-vec2(430.5,101.5);
	float daylight = eclipse.y;
	float fury = eclipse.x;
	if (abs(v.x) > 139.0) {
		return ink;
	}
	if (p.y > 156.0) {
		vec2 gate = vec2(v.x, (p.y-217.0)*0.72);
		float beam = max(0.0,1.0-length(gate*vec2(1.8,1.0))/51.0);
		float spill = beam*beam*daylight;
		return ink+vec3(0.44,0.53,0.35)*spill;
	}
	float d = length(v);
	float corona = abs(d-52.0);
	if (corona > 72.0) {
		return ink;
	}
	float peaks = smoothstep(88.0,102.0,p.y)*(1.0-smoothstep(1.5,5.5,abs(v.x)));
	peaks = max(peaks,smoothstep(120.0,149.0,p.y)*(1.0-smoothstep(19.0,28.0,abs(v.x))));
	float a = atan(v.y,v.x);
	float drift = 0.5+0.5*sin(9.0*a-clock*0.98+0.8*sin(a*4.0+clock));
	float flare = drift*drift*(0.48+0.52*sin(16.0*a+clock*0.9+sin(8.0*a)));
	float height = (4.0+18.0*fury)*flare;
	float flame = (1.0-smoothstep(1.0,3.0+height,corona))*step(52.0,d);
	float plume = (1.0-smoothstep(1.0,16.0+height,corona))*(0.27+0.45*drift);
	float arc = smoothstep(0.0,1.0,1.0-abs(d-52.0-height)*0.67)*flare;
	vec3 heat = mix(vec3(1.0,0.36,0.09),vec3(1.0,0.28,0.7),fury);
	vec3 shine = heat*(plume*0.19+flame*0.27+arc*0.34)*(1.0-daylight);
	// After the last hit a slim crescent breaks on the upper right.
	float crescent = smoothstep(51.0,53.0,length(v+vec2(9.0,-7.0)*daylight));
	crescent *= 1.0-smoothstep(51.0,53.0,d);
	float haze = 1.0-smoothstep(0.0,72.0,corona);
	shine += vec3(1.0,0.79,0.40)*(0.74*crescent+0.29*haze*haze)*daylight;
	return ink+shine*(1.0-peaks);
}

vec3 painting(vec2 pixel, vec3 ink) {
	float t = floor(seconds*12.0)*0.08333333;
	if (region == 0 || region == 1) {
		if (region==1) {
			ink = river(pixel,ink,t);
		}
		float water = step(region == 0 ? 210.0 : 237.0,pixel.y);
		float caustic = sin(pixel.y*67.0+0.09*pixel.x+t*1.9) + sin(pixel.x*0.06+t*3.0);
		float caustic_mask = smoothstep(0.3,0.77,ink.g);
		ink += vec3(0.19,0.19,0.12)*water*step(1.78,caustic)*caustic_mask;
		ink *= 1.0 - 0.19*water*step(caustic,-1.6);
	} else {
		// Furnace windows, the fires in the valley, and light through the door.
		float fire = smoothstep(0.33,0.62,ink.r-ink.b)*smoothstep(0.52,0.9,ink.r);
		float flicker = 0.07+0.073*sin(t*4.3+pixel.x*0.032) + 0.05*sin(t*6.5-0.055*pixel.y);
		ink += vec3(0.8,1.0,0.22)*flicker*fire;
		if (region == 4) {
			ink = threshold(pixel,ink,t);
		} else if (region == 2) {
			float quartz = smoothstep(0.32,0.58,ink.b-ink.g) * smoothstep(0.49,0.93,ink.b);
			ink += vec3(0.07,0.12,0.125)*quartz*(0.5+0.5*sin(pixel.x*0.04-t*1.9));
		}
	}
	return ink;
}

void fragment() {
	ivec2 sheet = textureSize(TEXTURE,0);
	vec2 point = floor(stage*0.5)*2.0;
	vec3 rgb = COLOR.rgb;
	float alpha = COLOR.a;
	if (sheet==ivec2(864,360)) {
		rgb = painting(floor(UV*vec2(sheet)), rgb);
		float density = smoothstep(216.0,484.0,point.y);
		float haze = 0.10 + density*(region==1 ? 0.51 : 0.45);
		rgb = mix(rgb,wash.rgb, haze);
		rgb *= 1.0-0.56*smoothstep(530.0,706.0,point.y);
	} else if (sheet==ivec2(288,288) || sheet==ivec2(768,384)) {
		float m = 0.27 + 0.31*smoothstep(258.0,458.0,point.y);
		rgb = mix(rgb*vec3(0.91,0.91,0.95),wash.rgb,m);
	} else if (sheet==ivec2(576,576)) {
		// Keep the lane readable through the darkest trunks and the lightest snow.
		float near_fog = smoothstep(298.0,497.0,point.y);
		float mist = 0.23+near_fog*0.31;
		rgb = mix(rgb*vec3(0.71,0.73,0.76),wash.rgb*0.94,mist);
	} else if (sheet==ivec2(1792,176) && region==2) {
		float ore = smoothstep(0.24,0.42,rgb.b-rgb.g);
		rgb += vec3(0.13,0.05,0.17)*ore*(0.57+0.5*sin(seconds*3.0+UV.x*99.0));
	}
	if (arrival<1.0) {
		// Wind curls the leading edge of the mist as the new path comes into view.
		// The overlaid sprites, floor warnings and controls are outside this layer.
		float rim = mix(1640.0,-360.0,arrival);
		float front = point.x-rim+(point.y-361.0)*0.23
			+26.0*sin(0.027*point.y+4.0*arrival)+8.0*sin(0.12*point.y-5.0*arrival);
		float bank = 1.0 - smoothstep(0.0,202.0,abs(front));
		rgb = mix(rgb,0.55*wash.rgb+vec3(0.38,0.40,0.52),0.44*bank);
		float veil = smoothstep(-125.0,125.0,front);
		// Only the two solid surfaces blend across the boot line. Otherwise
		// the arriving sky leaks through both at the midpoint of a crossing.
		float paving = band(point.y,488.0,546.0,12.0);
		if (sheet==ivec2(1792,176)) {
			veil = mix(veil,smoothstep(-70.0,70.0,front),paving);
			rgb *= 1.0-0.09*paving*bank;
		} else {
			veil *= 1.0-paving;
		}
		alpha *= veil;
	}
	COLOR = vec4(floor(rgb*48.0+0.5)/48.0,alpha);
}
