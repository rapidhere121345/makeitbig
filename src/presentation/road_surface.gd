extends RefCounted
## Two-pixel castings with the same horizontal pitch as the actors.
## Draw behind actors and danger marks. All positions are in the art plane.
const WIDTH := 1792
const HEIGHT := 176
const PALETTES := {
	"snowbound_road": ["101728","1c2b41","344c66","536d89","7894af","a2bdd5","c8dff0","f2f6ff"],
	"quarry_pass": ["180f28","2d1b3b","4b2d52","694061","935571","bd7885","e8a18b","ffd194"],
	"river_crossing": ["0b1d33","15354b","24536a","377988","56a19d","78bcab","a5d9c5","e3fff1"],
	"ruined_village": ["1b1420","35212a","50303a","754437","9a5a40","bb7954","eea259","ffdb87"],
	"colossus_approach": ["130f1e","291724","422332","623043","8c453b","bb5e40","ef8a46","ffd882"],
}
const DIR := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01 + "/passes/"
const SURFACES := {
	"snowbound_road": preload(DIR+"road.png"),
	"river_crossing": preload(DIR+"river.png"),
	"quarry_pass": preload(DIR+"quarry.png"),
	"ruined_village": preload(DIR+"village.png"),
	"colossus_approach": preload(DIR+"gate.png"),
}


static func draw(canvas: CanvasItem, layout: String, scroll: float) -> void:
	var start := -posmod(roundi(scroll),WIDTH*2)
	while start < 1280:
		canvas.draw_texture_rect(SURFACES[layout],Rect2(start,720-HEIGHT*2,WIDTH*2,HEIGHT*2),false)
		start+=WIDTH*2


# The camera already snaps the world to screen pixels. Use the same
# grid for the heel and toe so a mark stays on its patch of snow.
static func tracks(c: CanvasItem, imprints: Array[Vector4], tick: int, floor_y: int,
		camera: float, weight: float) -> void:
	for print_at: Vector4 in imprints:
		var age := tick-int(print_at.z)
		var x := print_at.x-camera
		if age<0 or age>=114 or x < -45 or x>1325:
			continue
		var p := Vector2(x,print_at.y+floor_y)
		var facing := print_at.w
		var fade := weight*(1.0-smoothstep(52.0,114.0,age))
		var groove := Color("385d8e",0.64*fade)
		var ice := Color("e3fcff",0.91*fade)
		c.draw_rect(Rect2(p+Vector2(2*facing-6,-2),Vector2(13,4)),groove)
		c.draw_rect(Rect2(p+Vector2(-8*facing-2,-2),Vector2(4,4)),groove)
		c.draw_rect(Rect2(p+Vector2(2*facing-4,-2),Vector2(10,2)),Color("506898",0.54*fade))
		c.draw_rect(Rect2(p+Vector2(3*facing-6,2),Vector2(13,2)),ice)
		c.draw_rect(Rect2(p+Vector2(9*facing,-1),Vector2(3,3)),ice)
		if age>9:
			continue
		for j in 6:
			var u := minf(1.0,float(age)/(5+j))
			var spray := Vector2(facing*(9-u*(18+j*7)),(u-1.0)*u*(16+j*10))
			var tint := Color("e8fcff",fade*(1-u))
			c.draw_rect(Rect2((p+spray).round(),Vector2(2 if j%2 else 4,2)),tint)


static func footfall(c: CanvasItem, feet: Vector2, facing: int, phase: float, layout: String) -> void:
	var colors: Array = PALETTES.get(layout,PALETTES.snowbound_road)
	var progress := fposmod(phase*2.0,1.0)
	var cloud := feet - Vector2(facing*(15+progress*44),0)
	for i in 7:
		var u := fposmod(progress+i*0.07,1.0)
		var at := cloud - Vector2(facing*(i+1)*3*u, sin(PI*u)*(3+i*1.8))
		c.draw_rect(Rect2(at.round(),Vector2(4 if i%2 else 2,2)),Color(Color(colors[4+i%3]),1-u))
