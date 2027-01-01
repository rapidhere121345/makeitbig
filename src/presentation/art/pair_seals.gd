extends RefCounted
## The cut stone identifies a rune. The circlet identifies a Law.
## Only the two first-clear effects bear the larger engraved pictures.
const Ui := preload("res://src/presentation/ui_kit.gd")
const ATLAS := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01 + "/pair_seals.png")
const EFFECTS := ["breeding_split", "pack_hunt_mark"]
static var _cache := {}


static func icon(id: String) -> Texture2D:
	var index := EFFECTS.find(id)
	if index<0:
		return null
	if not _cache.has(index):
		var cut := AtlasTexture.new()
		cut.atlas = ATLAS
		cut.region = Rect2(32*index,0,32,32)
		cut.filter_clip = true
		_cache[index] = cut
	return _cache[index]


static func mark(canvas: Control, center: Vector2, law: bool) -> void:
	var target := Rect2(center.round()-Vector2(7,7),Vector2(14,14))
	canvas.draw_texture_rect_region(ATLAS,target,Rect2(14 if law else 0,32,14,14))


static func with_icon(id: String, label: Label) -> Control:
	var picture := icon(id)
	if picture==null:
		return label
	var row := HBoxContainer.new()
	row.name = "RuneSeal" if id==EFFECTS[0] else "LawSeal"
	row.add_theme_constant_override("separation",8)
	row.add_child(Ui.icon_node(picture,Vector2(32,32),false,TextureRect.STRETCH_SCALE))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	return row


static func badge(texture: TextureRect, id: String) -> void:
	var picture := icon(id)
	if picture==null:
		return
	var stamp := Ui.icon_node(picture,Vector2(32,32),false,TextureRect.STRETCH_SCALE)
	texture.add_child(stamp)
	# This is mounted before the range lays out its row.
	stamp.name = "EffectSeal"
	stamp.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	stamp.offset_left = -24
	stamp.offset_top = -31
	stamp.offset_right = 8
	stamp.offset_bottom = 1
