extends RefCounted
## The street, the district lights and the original map illustrations.
## The five moving horizons are rendered by side_terrain/landscape.gd.
const Actors := preload("res://src/presentation/side_actors.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const DIR := "res://art/production/p1/side_world_v01/"
const Tracks := preload("res://src/presentation/side_town/tracks.gd")
const WinterLane := preload("res://src/presentation/side_town/winter_lane.gd")
const Deliveries := preload("res://src/presentation/side_town/deliveries.gd")
const Signs := preload("res://src/presentation/side_town/shop_signs.gd")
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

static func _town_lane(c: CanvasItem, scroll: float, time: float, warmth: int) -> void:
	var plate: Array = PLATES.town
	var art: Texture2D = plate[0]
	var cut: int = plate[1]
	var horizon: float = plate[2]
	WinterLane.draw(c, scroll, time, warmth)
	# Reverse alternating copies instead of exposing a seam on long walks.
	var width := 1440.0
	for i in 2:
		var pos := i * width - roundf(scroll)
		if pos >= 1280:
			break
		c.draw_texture_rect_region(art,Rect2(pos,horizon,width if i == 0 else -width,720-horizon),
			Rect2(0,cut,art.get_width(),art.get_height()-cut))


static func stand(c: CanvasItem, index: int, x: float, floor_y: float, height: float) -> void:
	var src := Rect2((index%3)*512, floori(index/3.0)*512,512,512)
	var feet := Vector2(x,floor_y)
	var base_width := height * (0.39 if index == 5 else 0.92)
	Ground.draw_contact(c,feet,Vector2(base_width,16),0.53)
	if index in [0,1,2,4,5]:
		Ground.draw_pool(c,feet,base_width*0.82,Ground.ARCANE if index==4 else Ground.AMBER,0.26)
	c.draw_texture_rect_region(STALLS,Rect2((feet - Vector2(height*0.5,height*0.935)).round(),Vector2.ONE*height),src)

# This close view never changes the street camera, the arrival coordinates
# or the travel snapshot. Discard it when the conversation closes.
class ConversationView:
	const ZOOM := 1.5
	var offset: Vector2
	var light: float
	var visitor: String
	var visitor_x: float

	func _init(ranger: float, host: float, home: float, guest: String) -> void:
		var center := (ranger+host)*0.5
		if not guest.is_empty():
			visitor = "npc:"+guest
			var dir := signf(host-ranger)
			# Stand on the side with more room between us and the next shop.
			visitor_x = host+dir*68.0 if absf(host-home)<absf(ranger-home) else ranger-dir*68.0
			center = (minf(visitor_x,minf(ranger,host))+maxf(visitor_x,maxf(ranger,host)))*0.5
		var left := clampf(640.0-ZOOM*center, 1280.0*(1.0-ZOOM), 0.0)
		offset = Vector2(roundf(left), -196)
		light = (offset.x+ZOOM*center)/1280.0


static func draw_town(canvas: CanvasItem, size: Vector2, camera_left: float, hero_x: float, facing: int,
		walking: bool, stops: Array, time: float, warmth := 0, tracks: Tracks = null,
		view: ConversationView = null) -> void:
	var stage := size / Vector2(1280,720)
	var talking := view != null
	if talking:
		canvas.draw_set_transform(stage*view.offset,0,stage*ConversationView.ZOOM)
	else:
		canvas.draw_set_transform(Vector2.ZERO,0,stage)
	_town_lane(canvas,camera_left,time,warmth)
	Street.district(canvas,camera_left,time,warmth)
	Street.draw(canvas, camera_left, time, stops.back().x, PLATES.snowbound_road[0])
	stand(canvas,5,98-camera_left,503,242)
	Street.hearth(canvas, 155-camera_left, time, warmth == 4)
	for stop in stops:
		if talking and stop.id == view.visitor: continue
		var x := roundf(stop.x-camera_left)
		if x < -150 or x>1430:
			continue
		if stop.id == "gate":
			Signs.draw(canvas,stop.id,x,talking)
			continue
		var index := STOPS.find(stop.id)
		if index >= 0:
			stand(canvas,index,x,504,HEIGHTS[index])
			Street.workplace(canvas,index,Vector2(x,504),time)
			Signs.draw(canvas,stop.id,x,talking)
		else:
			var aside := tracks.offset(stop.id).round() if tracks!=null else Vector2.ZERO
			var feet := Vector2(x,504)+aside
			Ground.draw_contact(canvas,feet-Vector2(0,5),Vector2(66,13),0.58)
			var looks := 1 if hero_x > stop.x+aside.x else -1
			var local_time: float = time+stop.x*0.01
			Actors.draw(canvas,stop.id.trim_prefix("npc:"),feet,96,looks,"idle",local_time)
			if absf(hero_x-stop.x)>70:
				WinterLane.breath(canvas,feet+Vector2(14*looks,-78),looks,local_time,warmth)
	if talking and not view.visitor.is_empty():
		var feet := Vector2(roundf(view.visitor_x),509)
		Ground.draw_contact(canvas,feet-Vector2(0,5),Vector2(66,13),0.58)
		var looks := 1 if hero_x-camera_left > feet.x else -1
		Actors.draw(canvas,view.visitor.trim_prefix("npc:"),feet,96,looks,"idle",time)
	Deliveries.front(canvas,camera_left,time,warmth)
	if tracks != null:
		tracks.draw(canvas,camera_left,time)
	var hero := Vector2(roundf(hero_x-camera_left),524)
	Ground.draw_contact(canvas,hero-Vector2(0,4),Vector2(76,13),0.56)
	var step_clock := tracks.walk_clock() if walking and tracks != null else time
	Actors.draw(canvas,"ranger",hero,114,facing,"walk" if walking else "town",step_clock)
	if not walking:
		WinterLane.breath(canvas,hero+Vector2(18*facing,-92),facing,time,warmth)
	Street.shop_cat(canvas,camera_left,time,warmth,hero_x)
	WinterLane.foreground(canvas, camera_left, time)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
