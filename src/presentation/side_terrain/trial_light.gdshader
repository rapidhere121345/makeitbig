shader_type canvas_item;
render_mode unshaded;

uniform int season;
uniform vec4 wash : source_color;
uniform float seconds;
uniform float spell;
uniform float energy;
uniform float summit;
uniform float arrival;
uniform sampler2D eclipse : source_color, filter_nearest, repeat_disable;
varying vec2 place;

void vertex() {
	place = VERTEX;
}

float gleam(vec2 delta) {
	return max(0.,1. - dot(delta, delta));
}

void fragment() {
	ivec2 sheet = textureSize(TEXTURE,0);
	vec2 point = floor(place/2.);
	vec3 color = COLOR.rgb;
	if (sheet == ivec2(864,288)) {
		vec2 spot = floor(UV * vec2(864,288));
		float horizon = smoothstep(92., 200., point.y);
		float sweep = .5+.5*sin(seconds*1.7+spot.x*.025);
		if (season==0) {
			float flow = sin(seconds*14.-spot.y*.50+sin(spot.x*7.));
			float ore = gleam((spot-vec2(341.,175.))/vec2(13.,114.));
			color += vec3(.27,.21,.11) * ore * (.5+.5*flow);
			color += vec3(.13,.06,.02)*gleam((spot-vec2(342.,123.))/vec2(119.,91.))*sweep;
		} else if (season==1) {
			float arc = gleam((spot-vec2(517.,71.))/vec2(116.,38.));
			float veil = smoothstep(.03,.21,color.g-color.r);
			color += vec3(.05,.18,.16)*(arc+veil)*sweep;
			color *= vec3(.78,.81,.87);
		} else if (season==2) {
			float ray = sin((spot.x + spot.y*.59)*.174+seconds*.34);
			float shine = gleam((spot-vec2(261.,95.))/vec2(212.,134.));
			color += vec3(.13,.09,.03) * shine * smoothstep(.22,1.,ray);
		} else if (season==3) {
			color += vec3(.09,.06,.04)*gleam((spot-vec2(371.,55.))/vec2(76.,89.))*sweep;
		} else if (season==4) {
			vec2 offset = spot-vec2(291.,102.);
			offset.x = abs(offset.x)-40.;
			float gem = gleam(offset/vec2(43.,44.));
			float ring = smoothstep(.5,1.,cos(length(offset)*.33+6.*seconds));
			color += vec3(.65,1.,.68)*gem*(energy*.31+ring*.12+spell*.61);
			color += vec3(.12,.14,.04)*gleam((spot-vec2(290.,103.))/vec2(205.,130.))*spell;
		} else if (season==5) {
			float rim = gleam((spot-vec2(385.,96.))/vec2(55.,63.));
			color += vec3(.6,.26,.14)*rim*(energy*.42+spell);
			float gold = max(0.,color.g*1.2-color.b);
			color += vec3(.26,.18,.1)*gold*(.5+.5*sin(seconds*4.-abs(spot.x-385.)*.15));
			color *= vec3(.88,.82,.85);
		} else if (season==6) {
			vec2 delta = spot-vec2(273.,65.);
			float ring = length(delta*vec2(1.,3.37));
			float blaze = max(0.,color.r-color.b*1.35);
			float flicker = .5+.5*sin(spot.y*.75-spot.x*.13+seconds*9.);
			color += vec3(.35,.28,.09)*blaze*(flicker*.36+energy*.47+spell);
			color += vec3(1.,.6,.18)*gleam(delta/vec2(20.,20.))*(energy*.4+spell*.88);
			color += vec3(.13,.04,.015)*gleam(vec2((ring-158.)/40.,0.))*flicker;
			color *= vec3(.90,.86,.9);
		} else if (season==7) {
			// The crest travels the length of the whale's ribs.
			float bone = smoothstep(.16,.43,color.r)*(1.-smoothstep(99.,130.,spot.y));
			float ripple = max(0.,sin(spot.x*.078-spot.y*.036-seconds*6.));
			color += vec3(.16,.3,.36)*bone*(ripple*(.46+energy)+spell);
			float column = sin(spot.y*.42+seconds*8.+spot.x*.16);
			color += vec3(.04,.08,.085)*column*smoothstep(104.,166.,spot.y);
			color *= vec3(.72,.77,.88);
		} else if (season==8) {
			vec2 delta = spot-vec2(255.,73.);
			float dial = gleam(delta/vec2(102.,108.));
			float brass = max(0.,color.r-color.b);
			color += vec3(.3,.2,.065)*brass*(.5+sweep+spell);
			color += vec3(.4,.31,.11)*dial*(energy*.46+spell);
			color *= vec3(.72,.72,.81);
		} else if (season==9) {
			vec2 delta = spot-vec2(211.,88.);
			delta.y = (delta.y+delta.x*.26)*2.8;
			float wheel = gleam(delta/vec2(228.,167.));
			float pulse = .5+.5*sin(length(delta)*.09-seconds*4.);
			color += vec3(.18,.23,.41)*wheel*(energy*.25+spell*.55+.24*pulse);
			color += vec3(.18,.11,.29)*smoothstep(.41,.87,color.b)*(energy*.52+spell*.48);
			// The stars behind the summit cool as each new order is earned.
			float white = smoothstep(.63,1.28,color.b);
			color *= 1.-.24*white;
			color *= mix(vec3(1.),vec3(.57,.68,.84),summit);
			float arc = abs(length(delta)-184.+28.*sin(seconds*.61));
			color += vec3(.25,.13,.052)*summit*gleam(vec2(arc/34.,.18));
			if (arrival>0.) {
				// The old sky opens from the center of the galaxy.
				vec2 sun = spot-vec2(204.,86.);
				float rim = 805.*arrival - length(sun) - 64. + sin(spot.y*.09)*5.;
				vec3 dusk = texture(eclipse,UV).rgb;
				dusk += vec3(.32,.16,.02)*gleam(sun/vec2(47.))*smoothstep(18.,23.,length(sun));
				color = mix(color,dusk,smoothstep(-63.,38.,rim));
				color += vec3(.26,.15,.07)*gleam(vec2(rim/47.,.1));
			}
		}
		// Reserve contrast at the feet and in the entire guardian silhouette.
		vec3 ink = vec3(.018,.024,.066)+wash.rgb*.16;
		float shade = .08 + horizon*.42 + .32*(1.-smoothstep(0.,52.,point.y));
		float size = 1.-smoothstep(34.,58.,point.y);
		shade += .32*size*(1.-smoothstep(103.,157.,abs(point.x-320.)));
		float edge = smoothstep(228.,342.,abs(point.x-320.));
		float fog = .032 * sin(spot.x*.056+seconds*.62+spot.y*.04);
		color = mix(color,ink,shade+edge*.28+fog*horizon);
		color = mix(color,ink*.55,.81*smoothstep(257.,346.,point.y));
	} else if (season==8 && sheet == ivec2(864,720)) {
		float lower = smoothstep(270.,361.,point.y);
		color *= .79 - .6*lower;
		color += wash.rgb*.08;
	} else if (sheet == ivec2(960,144)) {
		float lower = smoothstep(278.,356.,point.y);
		color *= (1. - .74*lower);
		color += wash.rgb * .08 * (1.-lower);
		if (season == 0 || season == 6) {
			float ember = max(0.,color.r - color.g*.8);
			color += vec3(.31,.18,.06)*ember*(.5+.5*sin(seconds*6.5+floor(UV.x*96.)));
		}
		if (season==9) {
			float setting = smoothstep(.14,.67,color.r);
			color = mix(color,color.gbr*vec3(1.5,.90,.51),setting*summit);
			float spark = max(0.,.5+.5*cos(UV.x*94.-seconds*4.));
			color += vec3(.3,.13,.018)*setting*summit*spark;
			color += vec3(.32,.10,.018)*arrival*(1.-smoothstep(251.,291.,point.y));
		}
		if (season>=4) {
			float face = smoothstep(.17,.53,max(color.b,color.r));
			float flare = max(0.,1. - abs(point.x-320.)*.003);
			color += vec3(.24,.25,.27)*face*(spell*flare+energy*.15);
		}
	}
	COLOR.rgb = color;
}
