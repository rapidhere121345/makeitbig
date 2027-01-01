extends Control
## The workbench borrows space left by the live build and its shot diagram.
## A close view of the actual sprite sits in the lantern light. No minimum
## height means it never pushes an action out of reach on a short display.
const TABLE := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01 + "/workcloth.png")
const Gear := preload("res://src/presentation/side_gear.gd")
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const Names := preload("res://src/localization/gear_names.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Readable := preload("res://src/presentation/player_readable_build.gd")
var _table := StyleBoxTexture.new()
var _item: Texture2D
var _mark: Texture2D
var _stat := ""
var _hint := ""
var _heading := ""
var _text := ""


static func add_to(parent: Container, item: Dictionary, parameter: String, profile: Dictionary) -> void:
	var art := Gear.icon(String(item.get("base_item_id","")))
	if not art or parameter not in Names.HINTS:
		return
	var cloth := new()
	cloth.name = "KitCloth"
	cloth.size_flags_vertical = SIZE_EXPAND_FILL
	cloth.mouse_filter = MOUSE_FILTER_IGNORE
	cloth.texture_filter = TEXTURE_FILTER_NEAREST
	cloth._table.texture = TABLE
	cloth._table.set_texture_margin_all(28)
	cloth._item = art
	cloth._mark = Icons.icon(parameter)
	cloth._stat = Names.STATS[parameter]
	cloth._hint = Names.HINTS[parameter]
	if parameter=="max_health" and Readable.immortal(profile):
		cloth._hint = Readable.EVERLIFE_HINT
	parent.size_flags_vertical = SIZE_EXPAND_FILL
	parent.add_child(cloth)
	cloth._translate()


func _notification(what: int) -> void:
	if what==NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_translate()


func _translate() -> void:
	_heading = tr(_stat)
	_text = tr(_hint)
	accessibility_name = _heading+"  ·  "+_text
	queue_redraw()


func _draw() -> void:
	var h := minf(floorf(size.x/3),size.y-8)
	if h<110 or size.x<425:
		return
	var face := Shell.data_font()
	var tx := floorf(size.x*0.32)
	var width := floorf(size.x*0.92)-tx
	var body := face.get_multiline_string_size(_text,HORIZONTAL_ALIGNMENT_LEFT,width,18)
	if body.y+64>h:
		return
	var y := floorf((size.y-h)/2)
	draw_style_box(_table,Rect2(0,y,size.x,h))
	var span := 128 if h>=157 else 96 if h>=125 else 80
	var image := Rect2(floorf(tx*0.55-span*0.5),floorf(y+(h-span)/2),span,span)
	draw_texture_rect(_item,Rect2(image.position+Vector2(4,5),image.size),false,Color("050818ad"))
	draw_texture_rect(_item,image,false)
	var top := floorf((size.y-body.y-36)/2)
	draw_texture_rect(_mark,Rect2(tx-2,top,28,28),false)
	draw_string(face,Vector2(tx+34,top+22),_heading,HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("ffd597"))
	draw_multiline_string(face,Vector2(tx,top+36+face.get_ascent(18)),_text,HORIZONTAL_ALIGNMENT_LEFT,width,18,-1,Color("fff2d6"))
