shader_type canvas_item;
render_mode unshaded;

// All positions are in original 256 x 128 brush coordinates, so even a
// cropped illustration keeps the flame in its lamp and snow in its window.
uniform vec2 lamp;
uniform vec4 window_bounds;
uniform bool outdoors;
uniform bool hearth;
uniform bool plot;
uniform bool core;
uniform vec2 steam;

float seed(vec2 pt) {
	vec3 d = fract(pt.xyx * vec3(.1127,.0943,.1249));
	d += dot(d,d.yzx+27.6);
	return fract((d.x+d.y)*d.z);
}

float flakes(vec2 p, float t) {
	vec2 q = p - floor(vec2((t*2.0+sin(t)*3.0), t*9.0));
	vec2 cell = floor(q / vec2(21.,17.));
	float h = seed(cell);
	vec2 point = floor(vec2(10.+7.*sin(h*83.+t), 1.+14.*h));
	vec2 dist = abs(mod(q,vec2(21.,17.))-point);
	return step(dist.x+dist.y,0.1) * (.22 + .46*h);
}

void fragment(){
	vec2 p = floor(UV/TEXTURE_PIXEL_SIZE);
	vec3 col = COLOR.rgb;
	float t = floor(TIME * 12.0)/12.0;
	if (lamp.x>0.) {
		vec2 d = p-lamp;
		float brightness = .27*sin(t*4.32) + .21*sin(t*6.8+1.8) + .10*sin(t*11.7+.3);
		float falloff = 1.-smoothstep(0.,40.,length(d*vec2(1.,.88)));
		col += vec3(1.,.55,.18)*falloff*(.04 + .13*brightness);
		if (hearth && abs(d.x)<27. && abs(d.y)<26.) {
			float fire = sin(t*4.5+p.x*.41+p.y*.18)*sin(p.x*.7-t*1.4);
			col.g += fire * smoothstep(.36,.9,col.r-col.b) * .15;
			float spark = seed(vec2(p.x,94.));
			float lift = mod(floor(t*19.+spark*59.),47.);
			col += vec3(1.,.57,.2) * step(.89,spark) * step(abs(d.y+lift-17.),.01) * (1.-lift/47.);
		}
	}
	if (outdoors) {
		col += vec3(.66,.83,1.)*flakes(p,t);
	} else if (all(greaterThan(p,window_bounds.xy)) && all(lessThan(p,window_bounds.zw))) {
		float sky = smoothstep(.19,.45,col.b-col.r);
		col += vec3(.72,.9,1.)*flakes(p,t*.75)*sky;
	}
	if (core) {
		float ice = smoothstep(.46,.87,col.g)*smoothstep(.11,.35,col.b-col.r);
		col += (.05+.1*sin(t*2.3))*ice*vec3(.28,.81,1.);
	}
	if (plot && p.x>80. && p.x<171. && p.y>31. && p.y<84.) {
		float pass = mod(t*42.,210.) + 68.;
		float shine = smoothstep(.58,.92,col.g)*(1.-smoothstep(0.,13.,abs(pass-p.x)));
		col += vec3(.44,.37,.29)*shine;
	}
	if (steam.x>0.) {
		vec2 d = steam-p;
		if (d.y>0. && d.y<28. && abs(d.x)<16.) {
			float rise = d.y-t*8.;
			float shift = floor(2.3*sin(rise*.4)+1.4*sin(t*2.1+d.y*.22));
			float wisp = step(abs(abs(d.x-shift)-7.),.1)*smoothstep(.0,.72,sin(.29*rise+d.x));
			col += vec3(.72,.65,.58)*(.34*wisp*(1.-d.y/28.));
		}
	}
	COLOR = vec4(col,COLOR.a);
}
