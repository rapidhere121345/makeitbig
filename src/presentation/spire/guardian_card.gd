extends Control
## Match the destination, first pose and landmark to the opponent in the field.
const Ink := preload("workshop_style.gd")
const Sites := preload("res://src/presentation/art/guardian_sites.gd")
const Guardian := preload("res://src/presentation/spire_guardian.gd")
const Glow := preload("res://src/presentation/side_combat/gleam.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Path := preload("res://src/systems/spire_path.gd")
const Notation := preload("notation.gd")
const GOLD := Color("ffe1a5")
const PEARL := Color("fff8e9")
const SHADE := Color("060c1b")
var _id := ""
var _time := 0.
var _value: Notation
var _name: Label
var _limit: Label
var _test: Label
var _veil := GradientTexture1D.new()


func mount(parent: Container, site: String, result: Dictionary = {}, trial: Dictionary = {}) -> void:
	_id = site
	name = "SpireDestination"
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	custom_minimum_size.y = 140
	size_flags_vertical = SIZE_EXPAND_FILL
	size_flags_stretch_ratio = 2.8
	parent.add_child(self)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(SHADE,.96),Color(SHADE,.88),Color(SHADE,.04),Color(SHADE,.15)])
	g.offsets = PackedFloat32Array([0.,.28,.63,1.])
	_veil.gradient = g
	_veil.width = 96
	var place: Array = Path.ROUTES[_id]
	_name = _label("Guardian",tr(place[1]),PEARL,23)
	_name.add_theme_font_override("font",Shell.ui_font())
	_limit = _label("TimeLimit",tr("Time limit  ·  %d s")%(place[3]/30),Color("c8dce9"),18)
	_value = Notation.new()
	_value.name = "TargetTerm"
	_value.outline = 5
	var goal := tr("Goal  %s  ·  Graham’s number") if _id=="zero" else tr("Goal  %s")
	_value.display(Path.goal(_id).label(),GOLD,27 if _id=="zero" else 30,goal)
	if not result.is_empty():
		custom_minimum_size.y = 92
		_name.text = tr("Victory  ·  %.2f s")%(result.tick/30.)
		_limit.hide()
		_value.display(Path.reading(result.peak,result.half),Color("86f1ce"),27,tr("Peak  %s"))
	if not trial.is_empty():
		_test = _label("Rehearsal",Ink.test_reading(self,trial),Ink.JADE if trial.won else Ink.AMBER,18)
	add_child(_value)
	resized.connect(_fit)
	_fit()


func _label(id: String, copy: String, ink: Color, pts: int) -> Label:
	var line := Label.new()
	line.name = id
	line.text = copy
	line.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_theme_font_override("font",Shell.data_font())
	line.add_theme_font_size_override("font_size",pts)
	line.add_theme_color_override("font_color",ink)
	line.add_theme_color_override("font_outline_color",SHADE)
	line.add_theme_constant_override("outline_size",4)
	add_child(line)
	return line


func _fit() -> void:
	var cy := roundf(size.y*.5)
	var span := maxf(284.,size.x*.63)
	_name.position = Vector2(20,cy-57)
	_name.size = Vector2(span,35)
	_value.position = Vector2(20,cy-20)
	_value.size = Vector2(span,44)
	_limit.position = Vector2(20,cy+29)
	_limit.size = Vector2(span,30)
	if _test!=null:
		_name.position.y = cy-66
		_value.position.y = cy-35
		_limit.position.y = cy+9
		_test.position = Vector2(20,cy+35)
		_test.size = Vector2(span,27)
	if not _limit.visible:
		_name.position.y = cy-38
		_value.position.y = cy-2
	queue_redraw()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += minf(delta,.06)
		queue_redraw()


func _draw() -> void:
	var view := Rect2(Vector2.ZERO,size)
	var texture := Sites.plate(_id)
	var height := maxf(1.,ceilf(maxf(size.x/864.,size.y/288.)))
	var ext := size/height
	var landmark := Sites.center(_id)
	var from := (landmark-ext*Vector2(.52,.36)).clamp(Vector2.ZERO,(texture.get_size()-ext).max(Vector2.ZERO))
	draw_texture_rect_region(texture,view,Rect2(from.round(),ext))
	draw_texture_rect(_veil,view,false)
	var point := (size*Vector2(.80,.51)+Vector2(0,sin(2.*_time)*2)).round()
	var scale := minf(.82,minf((size.y-8.)/264.,(size.x*.39)/319.))
	var area := (Guardian.CELL*scale).round()
	var hue := Sites.light(_id)
	Glow.glow(self,point,area.x*1.76,Color(SHADE,.81))
	Glow.glow(self,point,area.x*1.54,Color(hue,.36+.09*sin(_time*2.)))
	draw_texture_rect_region(Guardian.ATLAS[_id],Rect2((point-area*.5).round(),area),Guardian.region(0))
	draw_rect(view.grow(-.5),Color("ac805788"),false)
	draw_rect(Rect2(0,0,2,size.y),hue)
	draw_rect(Rect2(1,0,size.x-2,2),Color(hue,.45))
