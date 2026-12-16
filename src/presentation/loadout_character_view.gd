class_name LoadoutCharacterView
extends Control
## The studio shows the same fixed appearance as the side-view Ranger.
const Actors := preload("res://src/presentation/side_actors.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const VIEW := Vector2(192,192)
const HEIGHT := 142.0
var _crest := TextureRect.new()

func _init() -> void:
	custom_minimum_size = VIEW
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crest.name = "RangerCrest"
	_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crest.show_behind_parent = true
	_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crest.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_crest.self_modulate = Color(1,1,1,0.7)
	add_child(_crest)
	_crest.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

func refresh() -> void:
	_crest.texture = Shell.crafted_texture("crest")
	queue_redraw()

func frame_report() -> Dictionary:
	var src := Actors.region(Actors.RANGER_IDLE)
	return {
		"drawing": Rect2(Vector2.ZERO,Actors.CAST.get_size()).encloses(src),
		"clip": "ranger.east.idle", "frame": Actors.RANGER_IDLE,
		"cell": [int(src.size.x),int(src.size.y)],
		"anchor": [int(src.size.x/2),int(src.size.y)-8],
		"display_pixels": [int(VIEW.x),int(VIEW.y)],
		"render_texture_path": Actors.CAST.resource_path,
		"notes": [],
	}

func _draw() -> void:
	var feet := (size*0.5+Vector2(11,HEIGHT*0.5)).round()
	Ground.draw_contact(self,feet-Vector2(0,3),Vector2(110,14),0.58)
	Actors.draw(self,"ranger",feet,HEIGHT,1,"idle",0.0)
