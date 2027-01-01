extends RefCounted
## A continuous view from the Ranger at the gate to the actual destination.
## Both panels crop from a focal point and retain the source proportions.
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const Landscape := preload("res://src/presentation/side_terrain/landscape.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const SET := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const RANGER := preload(SET+"/gatewatch.png")
const ORDERS := preload(SET+"/orders.png")
const LANDMARKS := {
	"snowbound_road": Vector2(450,110),
	"ruined_village": Vector2(472,120),
	"river_crossing": Vector2(351,128),
	"quarry_pass": Vector2(322,126),
	"colossus_approach": Vector2(435,124),
}
enum { LOCKED, COMPLETE, CONTRACT, REPEATABLE, COMBAT, PROXY }


static func stamp(index: int) -> AtlasTexture:
	var seal := AtlasTexture.new()
	seal.atlas = ORDERS
	seal.region = Rect2(24*index,0,24,24)
	seal.filter_clip = true
	return seal


static func order(node: Dictionary) -> AtlasTexture:
	if node.get("completed",false) and not node.get("repeatable",false):
		return stamp(COMPLETE)
	if not node.get("available",false):
		return stamp(LOCKED)
	if node.get("id","")=="auto_certification":
		return stamp(PROXY)
	if node.has("hunt_rank") or node.get("id","")=="threshold_colossus":
		return stamp(COMBAT)
	return stamp(REPEATABLE if node.get("repeatable",false) else CONTRACT)


static func horizon(layout_id: String) -> Texture2D:
	return Landscape.SKY[maxi(0,Landscape.LAYOUTS.find(layout_id))]


static func frame(view: TextureRect, source: Texture2D, focus: Vector2, anchor := Vector2(0.5,0.5)) -> void:
	if view.size.x<1 or view.size.y<1:
		return
	var extent := source.get_size()
	var scale := maxf(1,maxf(view.size.x/extent.x,view.size.y/extent.y))
	var span := (view.size/scale).round().min(extent)
	var tile := view.texture as AtlasTexture
	if tile==null:
		tile = AtlasTexture.new()
		tile.filter_clip = true
	tile.atlas = source
	tile.region = Rect2((focus-span*anchor).clamp(Vector2.ZERO,extent-span).floor(),span)
	view.texture = tile


static func portrait() -> PanelContainer:
	var view := PanelContainer.new()
	view.name = "RangerAtTheGate"
	view.custom_minimum_size.y = 74
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.size_flags_stretch_ratio = 1.5
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var art := TextureRect.new()
	art.name = "GatePortrait"
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = Control.TEXTURE_FILTER_NEAREST
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Keep the eye clear of the title and the right-hand trim, even in a tall column.
	art.resized.connect(frame.bind(art,RANGER,Vector2(365,49),Vector2(0.75,0.38)))
	view.add_child(art)
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color("060e1df7"),Color("050c14aa"),Color("030e1900")])
	fade.gradient.offsets = PackedFloat32Array([0,0.24,0.58])
	fade.fill_to = Vector2(1,0)
	fade.height = 4
	fade.width = 128
	var shadow := TextureRect.new()
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.texture = fade
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(shadow)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left",19)
	margin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	view.add_child(margin)
	var heading := Label.new()
	heading.name = "LoadoutHeading"
	heading.text = "Current Loadout"
	heading.add_theme_font_override("font",Shell.ui_font())
	heading.add_theme_font_size_override("font_size",22)
	heading.add_theme_color_override("font_color",Color("ffefd0"))
	heading.add_theme_color_override("font_outline_color",Shell.INK)
	heading.add_theme_constant_override("outline_size",5)
	margin.add_child(heading)
	view.add_child(Frame.new(Frame.Kind.FRAME))
	return view


## Illustrated index of fixed stops, possible regions and the chosen road.
static func postcard(layout_id: String, title: String, height: int, pixels := 22) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size.y = height
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var painting := TextureRect.new()
	painting.name = "View"
	painting.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center: Vector2 = LANDMARKS.get(layout_id,LANDMARKS.snowbound_road)
	painting.resized.connect(frame.bind(painting,horizon(layout_id),center))
	card.add_child(painting)
	var veil := TextureRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0,Color("060e1900"))
	fade.gradient.set_color(1,Color("030a15f0"))
	fade.gradient.set_offset(0,0.25)
	fade.fill_to = Vector2.DOWN
	fade.height = 128
	fade.width = 2
	veil.texture = fade
	card.add_child(veil)
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left",16)
	inset.add_theme_constant_override("margin_bottom",10)
	inset.add_theme_constant_override("margin_right",16)
	card.add_child(inset)
	var label := Label.new()
	label.name = "Landmark"
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = "DisplayLabel"
	label.text = title
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color", Color("fff0cf"))
	label.add_theme_color_override("font_outline_color",Color("071326"))
	label.add_theme_constant_override("outline_size",5)
	inset.add_child(label)
	card.add_child(Frame.new(Frame.Kind.FRAME))
	return card
