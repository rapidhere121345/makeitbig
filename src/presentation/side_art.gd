extends RefCounted
## The top and foot strip use different camera speeds. The join is on each
## plate's horizontal paving edge. Sprites and paving track the full distance.
const Actors := preload("res://src/presentation/side_actors.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const DIR := "res://art/production/p1/side_world_v01/"
const Street := preload("res://src/presentation/side_town/street_lights.gd")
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

# A shared paving line lets the expedition dissolve between locations at the
# same height as the walkable floor. The classic plates keep their own joins.
const EXPEDITION_HORIZON := 506.0
const EXPEDITION_VIEW := 1280.0
const EXPEDITION_CROPS := [
	Vector2(0.0, 1.0), Vector2(0.14, 0.98), Vector2(0.01, 0.86),
	Vector2(0.08, 0.99), Vector2(0.03, 0.94), Vector2(0.17, 0.995),
	Vector2(0.0, 0.91),
]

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
	var far_offset := roundf(scroll * (0.36 if layout == "town" else 0.19))
	var span := 1750 if layout == "town" else 1480
	c.draw_texture_rect_region(art, Rect2(-far_offset,0,span,horizon), Rect2(0,0,art.get_width(),cut),tint)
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

static func expedition_backdrop(c: CanvasItem, layout: String, next_layout: String, blend: float, scroll: float, time: float) -> void:
	var mix_amount := clampf(blend, 0.0, 1.0) if next_layout != "" and next_layout != layout else 0.0
	if mix_amount < 1.0:
		_expedition_plate(c, layout, scroll, 1.0)
	if mix_amount > 0.0:
		_expedition_plate(c, next_layout, scroll, mix_amount)

	var fire := layout in ["ruined_village", "colossus_approach"]
	var next_fire := next_layout in ["ruined_village", "colossus_approach"]
	if fire == next_fire:
		_expedition_weather(c, scroll, time, fire, 1.0)
	else:
		_expedition_weather(c, scroll, time, fire, 1.0 - mix_amount)
		_expedition_weather(c, scroll, time, next_fire, mix_amount)

static func _expedition_plate(c: CanvasItem, layout: String, scroll: float, opacity: float) -> void:
	var plate: Array = PLATES.get(layout, PLATES.snowbound_road)
	var art: Texture2D = plate[0]
	var cut: float = float(plate[1]) / art.get_height()
	var far_tint := Color("d6dce9") if layout == "town" else Color("e4e7ed")
	_expedition_layer(c, art, Rect2(0, 0, 1, cut), Vector2(0, EXPEDITION_HORIZON),
		roundf(scroll * 0.19), 1480.0, 240.0, far_tint, opacity, 1)
	_expedition_layer(c, art, Rect2(0, cut, 1, 1.0 - cut), Vector2(EXPEDITION_HORIZON, 720),
		roundf(scroll), 1440.0, 160.0, Color.WHITE, opacity, 3)

static func _expedition_layer(c: CanvasItem, art: Texture2D, source: Rect2, y_bounds: Vector2,
		offset: float, stride: float, overlap: float, tint: Color, opacity: float, crop_step: int) -> void:
	var first := floori(offset / stride)
	var last := floori((offset + EXPEDITION_VIEW) / stride)
	var tile_width := stride + overlap
	for tile in range(first, last + 1):
		var x := tile * stride - offset
		var crop: Vector2 = EXPEDITION_CROPS[posmod(tile * crop_step, EXPEDITION_CROPS.size())]
		var uv := Rect2(crop.x, source.position.y, crop.y - crop.x, source.size.y)
		var seam := overlap if tile != 0 else 0.0
		if seam > 0.0 and x + overlap > 0.0 and x < EXPEDITION_VIEW:
			var prior: Vector2 = EXPEDITION_CROPS[posmod((tile - 1) * crop_step, EXPEDITION_CROPS.size())]
			var prior_uv := Rect2(prior.x, source.position.y, prior.y - prior.x, source.size.y)
			_expedition_seam(c, art, x, y_bounds, uv, prior_uv, stride, overlap, tint, opacity)
		var span := Vector2(seam, stride)
		_expedition_strip(c, art, x, y_bounds, uv, span, tile_width, tint, Vector2(opacity, opacity))

static func _expedition_seam(c: CanvasItem, art: Texture2D, x: float, y_bounds: Vector2,
		uv: Rect2, prior_uv: Rect2, stride: float, overlap: float, tint: Color, opacity: float) -> void:
	const STEPS := 6
	var tile_width := stride + overlap
	for step in STEPS:
		var progress := Vector2(step, step + 1) / STEPS
		var span := progress * overlap
		var weights := Vector2(smoothstep(0.0, 1.0, progress.x), smoothstep(0.0, 1.0, progress.y))
		var incoming_alpha := weights * opacity
		var prior_alpha := Vector2.ONE
		if opacity < 1.0:
			# Source-over compositing gives both edge samples their proper shares
			# of the layout opacity as the incoming landscape dissolves in.
			prior_alpha = (Vector2.ONE - weights) * opacity / (Vector2.ONE - incoming_alpha)
		_expedition_strip(c, art, x - stride, y_bounds, prior_uv, span + Vector2.ONE * stride,
			tile_width, tint, prior_alpha)
		_expedition_strip(c, art, x, y_bounds, uv, span, tile_width, tint, incoming_alpha)

static func _expedition_strip(c: CanvasItem, art: Texture2D, x: float, y_bounds: Vector2,
		uv: Rect2, span: Vector2, tile_width: float, tint: Color, alpha: Vector2) -> void:
	var left := x + span.x
	var right := x + span.y
	if right <= 0.0 or left >= EXPEDITION_VIEW:
		return
	var u := Vector2.ONE * uv.position.x + span * (uv.size.x / tile_width)
	var a := Color(tint, alpha.x)
	var b := Color(tint, alpha.y)
	c.draw_polygon(
		PackedVector2Array([Vector2(left, y_bounds.x), Vector2(right, y_bounds.x),
			Vector2(right, y_bounds.y), Vector2(left, y_bounds.y)]),
		PackedColorArray([a, b, b, a]),
		PackedVector2Array([Vector2(u.x, uv.position.y), Vector2(u.y, uv.position.y),
			Vector2(u.y, uv.end.y), Vector2(u.x, uv.end.y)]), art)

static func _expedition_weather(c: CanvasItem, scroll: float, time: float, fire: bool, opacity: float) -> void:
	if opacity <= 0.0:
		return
	var color := Color("ffb36fb0") if fire else Color("d6f2ff9c")
	color.a *= opacity
	var direction := -1.0 if fire else 1.0
	for i in 66:
		var x := fposmod(813.0 * i + sin(time + i) * 10.0 - scroll * (0.35 + 0.15 * (i % 3)), EXPEDITION_VIEW)
		var y := fposmod(167.0 * i + time * (16 + i % 23) * direction, 535.0)
		c.draw_rect(Rect2(roundf(x), roundf(y), 2 if i % 4 else 3, 2), color)

static func stand(c: CanvasItem, index: int, x: float, floor_y: float, height: float) -> void:
	var src := Rect2((index%3)*512, floori(index/3.0)*512,512,512)
	var feet := Vector2(x,floor_y)
	var base_width := height * (0.39 if index == 5 else 0.92)
	Ground.draw_contact(c,feet,Vector2(base_width,16),0.53)
	if index in [0,1,2,4,5]:
		Ground.draw_pool(c,feet,base_width*0.82,Ground.ARCANE if index==4 else Ground.AMBER,0.26)
	c.draw_texture_rect_region(STALLS,Rect2((feet - Vector2(height*0.5,height*0.935)).round(),Vector2.ONE*height),src)

static func draw_town(canvas: CanvasItem, size: Vector2, camera_left: float, hero_x: float, facing: int, walking: bool, stops: Array, time: float, restored := false) -> void:
	canvas.draw_set_transform(Vector2.ZERO,0,size/Vector2(1280,720))
	backdrop(canvas,"town",camera_left,time)
	Street.draw(canvas, camera_left, time, stops.back().x, PLATES.snowbound_road[0])
	stand(canvas,5,98-camera_left,503,242)
	Street.hearth(canvas, 155-camera_left, time, restored)
	for stop in stops:
		var x := roundf(stop.x-camera_left)
		if x < -150 or x>1430:
			continue
		if stop.id == "gate":
			continue
		var index := STOPS.find(stop.id)
		if index >= 0:
			if stop.id == "training":
				x += 48
			stand(canvas,index,x,504,HEIGHTS[index])
			Street.workplace(canvas,index,Vector2(x,504),time)
		else:
			var feet := Vector2(x,504)
			Ground.draw_contact(canvas,feet-Vector2(0,5),Vector2(66,13),0.58)
			Actors.draw(canvas,stop.id.trim_prefix("npc:"),feet,96,1 if hero_x > stop.x else -1,"idle",time+stop.x*0.01)
	var hero := Vector2(roundf(hero_x-camera_left),524)
	Ground.draw_contact(canvas,hero-Vector2(0,4),Vector2(76,13),0.56)
	Actors.draw(canvas,"ranger",hero,114,facing,"walk" if walking else "town",time)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
