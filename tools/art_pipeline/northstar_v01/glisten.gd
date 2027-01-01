extends RefCounted
## White masks with twelve light steps. The four-point stars share a
## two-pixel heart so reflections on a tiny gem survive at half scale.
const SIDE := 64


static func write(output: String) -> bool:
	var sheet := Image.create(SIDE*6,SIDE,false,Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			var u := absf(x+0.5-32)
			var v := absf(y+0.5-32)
			var distance := Vector2(u,v).length()/32
			var lamp := pow(maxf(0.0,1.0-distance),2.0)
			var star := _ray(u,v)
			var diagonal := _ray((u+v)*0.707,absf(u-v)*0.707)
			var shard := 1.0-v/32-u/11
			var veil := 1.0-v/32-u/28
			var values := [
				lamp,
				maxf(star,lamp*0.35),
				maxf(star,maxf(0.68*diagonal,lamp*0.50)),
				clampf(shard*8.0,0,1),
				maxf(0.0,1.0-absf(veil-0.1)*11.0),
				(1.0-u/32)*clampf(1.0-v/(1+12*pow(1.0-u/32,5.0)),0,1),
			]
			for i in 6:
				var alpha := clampf(roundf(values[i]*12)/12.0,0,1)
				sheet.set_pixel(x+i*SIDE,y,Color(1,1,1,alpha))
	return sheet.save_png(output+"glisten.png")==OK and _shackles(output)


static func _ray(x: float, y: float) -> float:
	var far := maxf(x,y)
	var near := minf(x,y)
	var width := 1.0+13.0*pow(maxf(0.0,1.0-far/32),6)
	return clampf((width-near)*1.8,0,1)*clampf(1.25-far/35,0,1)


# Links alternate between the broad face and the edge of the iron.
# The wrist clasp and masonry eye are separate so they can fall away.
const CLASPS := [
	[
		"..###.......",
		".#hlg##.....",
		"#hsrglg##...",
		"#g#..#shg#..",
		"#rb#...#lg#.",
		".#glb#.#srg#",
		"..##glgbrg#.",
		"....##grr#..",
		"......###...",
	],[
		"............",
		".###........",
		"#hlg##......",
		"#gshhl##....",
		".##rsgll##..",
		"...##bshlgg#",
		".....##brsg#",
		".......####.",
		"............",
	],[
		"...######...",
		"..#hllgsr#..",
		".#lg###gsr#.",
		"#lg#rbg#grr#",
		"#ls#bhl#srb#",
		"#gr#ggs#brb#",
		".#sr###bsr#.",
		"..#gbrrrb#..",
		"...######...",
	],[
		"....####....",
		"...#hllg#...",
		"..#lgbrsg#..",
		"..#h#..#r#..",
		".#lg#..#rr#.",
		"#lhllllgggr#",
		"#grrb#bbrrg#",
		"#b###r####b#",
		"############",
	],
]


static func _shackles(output: String) -> bool:
	var ramp := {"#":"120f20","b":"392037","r":"613843","g":"a76746",
		"s":"d08749","l":"f1b25e","h":"ffebb0"}
	var image := Image.create(48,9,false,Image.FORMAT_RGBA8)
	for i in CLASPS.size():
		for y in 9:
			var row: String = CLASPS[i][y]
			if row.length()!=12:
				return false
			for x in 12:
				if row[x]!=".":
					image.set_pixel(12*i+x,y,Color(ramp[row[x]]))
	return image.save_png(output+"shackles.png")==OK
