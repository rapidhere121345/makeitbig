extends Control
## The watcher only follows an existing battle. No inputs, extra simulation,
## sound or second game clock. Leaving the page frees just this field.
const Field := preload("res://src/presentation/side_field.gd")
const Map := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/compass.png")
var _screen: Control
var _field: Field
var _last_tick := -1


func _init() -> void:
	name = "PatrolWatch"
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	clip_contents = true
	size_flags_vertical = SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(20,84)
	set_process(false)


func connect_field(battle) -> void:
	if battle==null:
		return
	_screen = Control.new()
	_screen.mouse_filter = MOUSE_FILTER_IGNORE
	_screen.size = Vector2(1280,720)
	add_child(_screen)
	_field = Field.new()
	_field.name = "LivePatrol"
	_field.battle = battle
	_screen.add_child(_field)
	_field.follow()
	resized.connect(_fit)
	_fit()
	set_process(true)


func _process(_delta: float) -> void:
	if _field == null or _last_tick == _field.battle.tick:
		return
	_last_tick = _field.battle.tick
	_field.follow()


func _fit() -> void:
	var zoom := maxf(size.x/1280.,size.y/720.)
	_screen.scale = Vector2.ONE*zoom
	var lift := clampf(size.y*.76-Field.FLOOR_Y*zoom,size.y-720.*zoom,0)
	_screen.position = Vector2((size.x-1280*zoom)*.5,lift).round()


func _draw() -> void:
	if size.x<2 or size.y<2:
		return
	if _field==null:
		var span := (size / maxf(size.x/Map.get_width(),size.y/Map.get_height())).round()
		var origin := ((Map.get_size()-span)*.5).round()
		draw_texture_rect_region(Map,Rect2(Vector2.ZERO,size),Rect2(origin,span))
	else:
		draw_rect(Rect2(Vector2.ZERO,size),Color("0c1223"))
