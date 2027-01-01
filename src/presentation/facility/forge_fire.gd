extends PanelContainer
## Sparks in the brick arch. Only a saved commit can strike the anvil.
const HALL := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/blacksmith.png")
const Light := preload("forge_fire.gdshader")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
var _clock := 0.0
var _plate := TextureRect.new()
var _sparks := Control.new()
var _strike := false


func _init(height: float, forged: bool) -> void:
	name = "AnvilHearth"
	custom_minimum_size.y = height
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	_strike = forged
	add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	_plate.name = "Furnace"
	_plate.texture = HALL
	_plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_plate.mouse_filter = MOUSE_FILTER_IGNORE
	var material_ink := ShaderMaterial.new()
	material_ink.shader = Light
	_plate.material = material_ink
	add_child(_plate)
	_sparks.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_sparks)
	_sparks.draw.connect(_emit_sparks)


# The covered source rectangle depends on both dimensions. Follow the
# lettering only as far as it overlaps the firebox, including after a resize.
func keep_clear(title: Label) -> void:
	title.item_rect_changed.connect(_shade.bind(title))
	resized.connect(_shade.bind(title))
	title.minimum_size_changed.connect(_shade.bind(title))
	_shade(title)


func _shade(title: Label) -> void:
	if size.x<=0.0 or size.y<=0.0 or not is_instance_valid(title):
		return
	var source_width := maxf(size.x,size.y*HALL.get_width()/HALL.get_height())
	var label_x := title.get_global_rect().position.x-get_global_rect().position.x
	var width := title.get_theme_font("font").get_string_size(title.tr(title.text),
		HORIZONTAL_ALIGNMENT_LEFT,-1,title.get_theme_font_size("font_size")).x
	var right := label_x/maxf(.01,get_global_transform().get_scale().x)+minf(width,title.size.x)+8.0
	var edge := clampf((right-size.x*0.5)/source_width+0.5,0.32,0.65)
	(_plate.material as ShaderMaterial).set_shader_parameter("legend_edge",edge)


func _process(delta: float) -> void:
	var step := int(_clock*18.0)
	_clock += delta
	if int(_clock*18.0) != step:
		_sparks.queue_redraw()


func _source(x: float,y: float) -> Vector2:
	var scale_factor := maxf(size.x/HALL.get_width(),size.y/HALL.get_height())
	return ((Vector2(x,y)-Vector2(0.5,0.5))*HALL.get_size()*scale_factor + size*0.5).round()


func _emit_sparks() -> void:
	var coal := _source(0.655,0.56)
	for i in 19:
		var life := fposmod(_clock*(.44+.04*(i%9))+i*.618,1.)
		var x := sin(i*14.72+life*3.6)*37.0+life*18.0
		var point := (coal+Vector2(x,-life*130)).round()
		var tint := Color("fff0ab") if i%4==0 else Color("ffb044")
		_sparks.draw_rect(Rect2(point,Vector2(2,4 if i%3==0 else 2)),Color(tint,1.0-life))
	if not _strike or _clock>=1.4:
		return
	var p := _source(0.789,0.57)
	var t := _clock/1.4
	Gleam.glow(_sparks,p,132,Color(1.0,0.57,0.16,0.76*(1-t)))
	Gleam.star(_sparks,p,58.0*(1-t),Color("fff0b2"))
	for i in 18:
		var a := PI*(0.085+float(i)/21.0)
		var v := Vector2(cos(a),-sin(a))*(86+11*(i%6))
		var pos := p+v*t+Vector2(0,t*t*92)
		_sparks.draw_rect(Rect2(pos.round(),Vector2(3,3)),Color(1.0,0.8,0.34,1-t))
