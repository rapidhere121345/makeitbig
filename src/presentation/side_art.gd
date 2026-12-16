extends RefCounted
## The top and foot strip use different camera speeds. The join is on each
## plate's horizontal paving edge. Sprites and paving track the full distance.
const Actors := preload("res://src/presentation/side_actors.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const DIR := "res://art/production/p1/side_world_v01/"
const STALLS := preload(DIR+"stalls.png")
const STOPS := ["contract","loadout","forge","training","proxy","lamp"]
const HEIGHTS := [174,194,216,156,194,230]
const PLATES := {
	"town":[preload(DIR+"hearth.png"),617,470.0],
	"snowbound_road":[preload(DIR+"road.png"),626,506.0],
	"ruined_village":[preload(DIR+"village.png"),640,492.0],
	"river_crossing":[preload(DIR+"river.png"),608,503.0],
	"quarry_pass":[preload(DIR+"quarry.png"),674,506.0],
	"colossus_approach":[preload(DIR+"gate.png"),624,495.0],
}

const SKY_LIGHT := {
	"town":["344375","9cceff"],
	"snowbound_road":["395383","ffdeaa"],
	"ruined_village":["645479","ffb167"],
	"river_crossing":["384876","9bd9ff"],
	"quarry_pass":["5a3978","f2afff"],
	"colossus_approach":["622949","ff9b42"],
}

static func light(layout: String) -> ShaderMaterial:
	var colors: Array = SKY_LIGHT.get(layout, SKY_LIGHT.snowbound_road)
	var stage := ShaderMaterial.new()
	stage.shader = preload("res://src/presentation/side_light.gdshader")
	stage.set_shader_parameter("sky", Color(colors[0]))
	stage.set_shader_parameter("key", Color(colors[1]))
	return stage

static func backdrop(c: CanvasItem, layout: String, scroll: float, time: float) -> void:
	var plate: Array = PLATES.get(layout, PLATES.snowbound_road)
	var art: Texture2D = plate[0]
	var cut: int = plate[1]
	var horizon: float = plate[2]
	var tint := Color("d6dce9") if layout == "town" else Color("e4e7ed")
	var far_offset := roundf(scroll * 0.19)
	c.draw_texture_rect_region(art, Rect2(-far_offset,0,1480,horizon), Rect2(0,0,art.get_width(),cut),tint)
	# Reverse alternating copies instead of exposing a seam on long walks.
	var width := 1440.0
	for i in 2:
		var pos := i * width - roundf(scroll)
		if pos >= 1280:
			break
		c.draw_texture_rect_region(art,Rect2(pos,horizon,width if i == 0 else -width,720-horizon),
			Rect2(0,cut,art.get_width(),art.get_height()-cut))
	var fire := layout in ["ruined_village","colossus_approach"]
	var color := Color("ffb36fb0") if fire else Color("d6f2ff9c")
	for i in 66:
		var x := fposmod(813.0*i + sin(time+i)*10 - scroll * (0.35 + 0.15*(i%3)),1280)
		var y := fposmod(167.0*i + time * (16+i%23) * (-1 if fire else 1),535)
		c.draw_rect(Rect2(roundf(x),roundf(y),2 if i%4 else 3,2),color)

static func stand(c: CanvasItem, index: int, x: float, floor_y: float, height: float) -> void:
	var src := Rect2((index%3)*512, floori(index/3.0)*512,512,512)
	var feet := Vector2(x,floor_y)
	var base_width := height * (0.39 if index == 5 else 0.92)
	Ground.draw_contact(c,feet,Vector2(base_width,16),0.53)
	if index in [0,1,2,4,5]:
		Ground.draw_pool(c,feet,base_width*0.82,Ground.ARCANE if index==4 else Ground.AMBER,0.26)
	c.draw_texture_rect_region(STALLS,Rect2((feet - Vector2(height*0.5,height*0.935)).round(),Vector2.ONE*height),src)

static func draw_town(canvas: CanvasItem, size: Vector2, camera_left: float, hero_x: float, facing: int, walking: bool, stops: Array, time: float) -> void:
	canvas.draw_set_transform(Vector2.ZERO,0,size/Vector2(1280,720))
	backdrop(canvas,"town",camera_left,time)
	for pos in [98,2108]:
		stand(canvas,5,pos-camera_left,503,242)
	for stop in stops:
		var x := roundf(stop.x-camera_left)
		if x < -150 or x>1430:
			continue
		var index := STOPS.find(stop.id)
		if index >= 0:
			stand(canvas,index,x,504,HEIGHTS[index])
		else:
			var feet := Vector2(x,504)
			Ground.draw_contact(canvas,feet-Vector2(0,5),Vector2(66,13),0.58)
			Actors.draw(canvas,stop.id.trim_prefix("npc:"),feet,96,1 if hero_x > stop.x else -1,"idle",time+x*0.01)
	var hero := Vector2(roundf(hero_x-camera_left),524)
	Ground.draw_contact(canvas,hero-Vector2(0,4),Vector2(76,13),0.56)
	Actors.draw(canvas,"ranger",hero,114,facing,"walk" if walking else "town",time)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
