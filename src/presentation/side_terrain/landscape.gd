extends Node2D
## One horizon per level. Keep the sun and other distant landmarks on screen
## across the longest expedition, including a retreat on the same road.
const SET := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01 + "/passes/"
const Wind := preload("res://src/presentation/side_terrain/wind.gd")
const Waystations := preload("waystations.gd")
const Landmarks := preload("res://src/presentation/side_terrain/landmarks.gd")
const Surface := preload("res://src/presentation/road_surface.gd")
const LAYOUTS := ["snowbound_road","river_crossing","quarry_pass","ruined_village","colossus_approach"]
const SKY := [
	preload(SET+"dawn.png"),preload(SET+"cataract.png"),preload(SET+"delve.png"),
	preload(SET+"ashvale.png"),preload(SET+"threshold.png"),
]
const WASH := ["526699","325489","4e3576","613957","582540"]
const VERGE := preload(SET+"verge.png")
const SHADER := preload("res://src/presentation/side_terrain/weather.gdshader")

var _season := 0
var _camera := 0.0
var _clock := 0.0


func _init() -> void:
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = ShaderMaterial.new()
	material.shader = SHADER
	hide()


static func eclipse_at(now: int, awake: int, fallen: int) -> Vector2:
	var day := smoothstep(0,23,now-fallen) if fallen>=0 else 0.0
	var glow := smoothstep(0,17,now-awake) if awake>=0 else 0.0
	return Vector2(glow*(1.0-day),day)


func set_view(place: String, scroll: float, time: float, reach := 1.0, eclipse := Vector2.ZERO) -> void:
	if reach <= 0.0:
		hide()
		return
	_season = maxi(0,LAYOUTS.find(place))
	_camera = roundf(scroll)
	_clock = time
	material.set_shader_parameter("region",_season)
	material.set_shader_parameter("wash",Color(WASH[_season]))
	material.set_shader_parameter("seconds",_clock)
	material.set_shader_parameter("arrival",reach)
	if _season==4:
		material.set_shader_parameter("eclipse",eclipse)
	show()
	queue_redraw()


static func horizon(region: int, scroll: float) -> float:
	# The Threshold is framed symmetrically by stone sentinels. The journey
	# starts at either end of the map for the Spire and the Colossus.
	if region==4:
		return 224.0 + roundf(clampf(scroll-10500.0,-10000,10000)*0.0025)
	var progress := clampf(scroll/20100.0,0.0,1.0)
	if region == 1:
		return roundf(236.0+206.0*progress)
	return roundf(58.0+330.0*progress)


func _draw() -> void:
	var at := horizon(_season,_camera)
	draw_texture_rect(SKY[_season],Rect2(-at,0,1728,720),false)
	Wind.flock(self,_season,_camera,_clock)
	Waystations.draw(self,_season,_camera,_clock)
	Landmarks.draw(self,_season,_camera,_clock)
	Wind.carry(self,_season,_camera,_clock)
	Surface.draw(self,LAYOUTS[_season],_camera)
	var front := -posmod(roundi(_camera*1.23),3072)
	while front<1280:
		draw_texture_rect_region(VERGE,Rect2(front,528,3072,192),Rect2(0,_season*96,1536,96))
		front+=3072
