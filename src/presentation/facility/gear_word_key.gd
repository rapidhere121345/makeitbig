extends Control
## Decode the two title words and any extra rolls on the selected item.
## The neighbouring comparison shows the resulting change to the whole build.
const Inscriptions := preload("inscriptions.gd")
const Names := preload("res://src/localization/gear_names.gd")
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Readable := preload("res://src/presentation/player_readable_build.gd")
const MIN_ROW_HEIGHT := 25.0
var _rolls: Array[Dictionary] = []
var _capacity := 0
var _show_capacity := false
var _caption := ""


func _init() -> void:
	name = "GearWordKey"
	size_flags_vertical = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	clip_contents = true


func present(item: Dictionary, readable: Readable, traits: Dictionary, capacity := 0) -> void:
	_rolls = rolls(item,readable,traits,maxi(2,capacity))
	_capacity = capacity if not item.is_empty() and _rolls.size()==item.get("affixes",[]).size() else 0
	_show_capacity = false
	_localize()


# Keep the same grid footprint when moving between items. If the item
# already has a full list beside it, show what can still fit at the forge.
func show_capacity(value: bool) -> void:
	if _show_capacity==value:
		return
	_show_capacity = value
	_localize()


## Item order determines the prefix and suffix. Extra rolls contribute
## their actual bonus even when they have no word in the display title.
static func rolls(item: Dictionary, readable: Readable, traits: Dictionary, limit: int) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var affixes: Array = item.get("affixes",[])
	if readable.item_registry and item.get("base_item_id","") in Names.BASES:
		for i in mini(limit,affixes.size()):
			if not affixes[i] is Dictionary or i>=traits.affixes.size():
				continue
			var family: String = affixes[i].get("family_id","")
			var word := Names.affix_label(family,i)
			var tier := int(affixes[i].get("tier",0))
			var mod: Dictionary = readable.item_registry.modifier_for_affix(family,tier)
			if mod.is_empty() or mod.parameter not in Names.STATS:
				continue
			entries.append({"word":word,"stat":Names.STATS[mod.parameter],"mod":mod,"tier":tier,
				"short_word":Names.affix_word(family,0) if i>=2 else word,
				"tone":traits.affixes[i].color,"glyph":Icons.icon(mod.parameter)})
	return entries


func _notification(what: int) -> void:
	if what==NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_localize()


func _localize() -> void:
	var lines := PackedStringArray()
	_caption = tr("%d / %d affixes") % [_rolls.size(),_capacity] if _capacity>0 else ""
	if _show_capacity and _capacity>0:
		lines.append(_caption)
	for roll in _rolls:
		roll.title = tr(roll.word)
		roll.compact = tr(roll.short_word)
		roll.label = tr(roll.stat)
		roll.amount = Inscriptions.amount(roll.mod)
		lines.append("%s  ·  %s  %s" % [roll.title,roll.label,roll.amount])
	accessibility_name = "\n".join(lines)
	queue_redraw()


# Even a two-column bag with its pager has 100 logical pixels left.
# Use the original two-line key whenever all the bonuses fit that way.
func visible_rolls() -> int:
	if _show_capacity and _capacity>0:
		return 0
	return mini(_rolls.size(),floori(size.y/MIN_ROW_HEIGHT))


func _draw() -> void:
	if _show_capacity and _capacity>0:
		_draw_capacity()
		return
	var named := visible_rolls()
	if named == 0:
		return
	var space := floorf(size.y/named)
	var full := space>=46
	var step := minf(56,space) if full else minf(space,36)
	var face := Shell.data_font()
	for i in named:
		var row := _rolls[i]
		var hue: Color = row.tone
		var y := i*step+floorf((step-(46 if full else 25))/2.0)
		draw_rect(Rect2(0,y,3,2),hue)
		draw_rect(Rect2(5,y,size.x-5,1),Color(hue,0.26))
		var baseline := y+19
		var width := size.x-3
		var stat_width := face.get_string_size(row.label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		var amount_width := face.get_string_size(row.amount,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		var word_width := face.get_string_size(row.title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		var title: String = row.title
		# The row order already indicates its forge position. Drop just
		# the ordinal if it would touch the amount in this language.
		if word_width+amount_width+4>width:
			title = row.compact
			word_width = face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		var icon_pad := 0 if full or word_width+amount_width+28>width else 24
		draw_string(face,Vector2(icon_pad,baseline),title,HORIZONTAL_ALIGNMENT_LEFT,-1,18,hue.lightened(.21))
		draw_string(face,Vector2(width-amount_width,baseline),row.amount,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Inscriptions.LIGHT)
		if row.glyph!=null and (full or icon_pad>0):
			draw_texture_rect(row.glyph,Rect2(0,y+(24 if full else 3),20,20),false)
		if full:
			draw_string(face,Vector2(24,baseline+22),row.label,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Shell.BONE)
			if width-24-stat_width>=row.tier*5+2:
				for n in row.tier:
					draw_rect(Rect2(width-4-5*n,baseline+12,3,6),hue)


func _draw_capacity() -> void:
	if size.y < 25:
		return
	var tokens := size.y >= 64 and size.x >= 36*_capacity
	var span := minf(46, floorf(size.x/_capacity))
	var y := clampf(floorf((size.y-(64 if tokens else 25))/2.0),0,16)
	var face := Shell.data_font()
	var label := face.get_string_size(_caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var ornament := floorf((size.x-label)*0.5)-8
	if ornament>=5:
		for x in [0,size.x-ornament]:
			draw_rect(Rect2(x,y+12,ornament,1),Color("715637"))
	draw_string(face,Vector2(0,y+18),_caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,18,Shell.NEUTRAL)
	if not tokens:
		return
	for i in _capacity:
		var p := Vector2(floorf((size.x-_capacity*span)*0.5+span*(i+0.5)),y+43)
		var filled := i < _rolls.size()
		var edge := Color("4b5768")
		if filled:
			edge = _rolls[i].tone
		_socket(p,edge)
		if not filled:
			draw_rect(Rect2(p.x-4,p.y-1,8,2),edge)
		elif _rolls[i].glyph:
			draw_texture_rect(_rolls[i].glyph,Rect2(p-Vector2(12,12),Vector2(24,24)),false)
			var rank: int = _rolls[i].tier
			for j in rank:
				draw_rect(Rect2(p.x-2*rank+j*4,p.y+14,3,3),edge)


func _socket(p: Vector2, edge: Color) -> void:
	var dark := Color("070d17")
	draw_rect(Rect2(p.x-11,p.y-15,22,30),dark)
	draw_rect(Rect2(p.x-15,p.y-11,30,22),dark)
	for sign_x in [-1,1]:
		var x: float = p.x+15*sign_x
		draw_rect(Rect2(x,p.y-9,1,19),Color(edge,0.65))
		var y: float = p.y+15*sign_x
		draw_rect(Rect2(p.x-9,y,19,1),Color(edge,0.65))
		for sign_y in [-1,1]:
			for j in 3:
				var d := Vector2((14-2*j)*sign_x,(10+2*j)*sign_y)
				draw_rect(Rect2(p+d-Vector2.ONE,Vector2(2,2)),edge)
