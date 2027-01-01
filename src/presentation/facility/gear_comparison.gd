extends Control
## A second reading of a swap when the viewport has room. The main table
## already accounts for multipliers. Only the item's own rolls belong here.
signal coverage_changed(complete: bool)

const Words := preload("gear_word_key.gd")
const Detail := preload("item_detail.gd")
const Stats := preload("inscriptions.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const INK := Color("0a1420")
const PALE := Color("fff0c9")
const AMBER := Color("ffcb7e")
const JADE := Color("78e4c3")
const MUTED := Color("b5c9dd")
var _items: Array[Dictionary] = []
var _lines := 0
var _changed := -1
var _layout := {}


static func add_to(parent: VBoxContainer, host, before: Dictionary, after: Dictionary, forecast: Dictionary = {}) -> Control:
	if before.is_empty() or after.is_empty():
		return null
	var pair := new()
	pair.name = "GearComparison"
	pair.texture_filter = TEXTURE_FILTER_NEAREST
	pair.size_flags_vertical = SIZE_EXPAND_FILL
	pair.mouse_filter = MOUSE_FILTER_IGNORE
	var families: Dictionary = host.facility_data.get("affix_families",{})
	for item: Dictionary in [before,after]:
		var glyph := Gear.icon(String(item.get("base_item_id","")))
		if glyph==null:
			pair.free()
			return null
		var traits := Detail.item_traits(item,families)
		var rolls := Words.rolls(item,host.readable_build,traits,4)
		pair._lines = maxi(pair._lines,rolls.size())
		pair._items.append({"title":host.item_display_name(item),"glyph":glyph,"rolls":rolls})
	if pair._lines==0:
		pair.free()
		return null
	pair._changed = int(forecast.get("affected_affix_index",-1))
	pair._items[0].heading = "Worn" if forecast.is_empty() else "On the anvil"
	pair._items[1].heading = "If equipped" if forecast.is_empty() else "After forging"
	parent.size_flags_vertical = SIZE_EXPAND_FILL
	parent.add_child(pair)
	pair._localize()
	pair.resized.connect(pair._reflow)
	return pair


func _notification(what: int) -> void:
	if what==NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_localize()


func _localize() -> void:
	var text := PackedStringArray()
	for item in _items:
		item.label = tr(item.title)
		item.description = tr(item.heading)
		text.append(item.description+"  ·  "+item.label)
		for roll in item.rolls:
			roll.title = tr(roll.word)
			roll.amount = Stats.amount(roll.mod)
			roll.effect = tr(roll.stat)
			text.append("%s  ·  %s  %s" % [roll.title,roll.effect,roll.amount])
	accessibility_name = "\n".join(text)
	_reflow()


func _reflow() -> void:
	_layout = _measure()
	coverage_changed.emit(not _layout.is_empty() and not _layout.one)
	queue_redraw()


func _wrap(face: Font, title: String, available: float) -> PackedStringArray:
	var lines := PackedStringArray()
	# Keep a suffix like "of Focus" on one line.
	var row := ""
	var parts := title.split(" of ",true,1)
	var words := parts[0].split(" ")
	if parts.size()>1:
		words.append("of "+parts[1])
	for word: String in words:
		var phrase := word if row.is_empty() else row+" "+word
		if not row.is_empty() and face.get_string_size(phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>available:
			lines.append(row)
			phrase = word
		row = phrase
	if not row.is_empty():
		lines.append(row)
	return lines


func _measure() -> Dictionary:
	var width := floorf(size.x/2.0)-18
	if width<260 or size.y<81:
		return {}
	var face := Shell.data_font()
	var extra := 0
	for item in _items:
		item.lines = _wrap(face,item.label,width-64)
		if item.lines.size()>2:
			return {}
		if item.lines.size()==2:
			extra = 22
	# In a short Forge window answer the single question on the anvil.
	# The inspection window still shows every line of the full item.
	var one := _changed>=0 and _changed<_lines and size.y<57+extra+24*_lines
	var count := 1 if one else _lines
	var snug := size.y < 76+extra+27*count
	var header := (51 if snug else 62)+extra
	var space := size.y-(6 if snug else 14)
	if space<header+24*count:
		return {}
	var step := minf(44,floorf((space-header)/count))
	return {"width":width,"count":count,"one":one,"step":step,"snug":snug,"header":header}


func _draw() -> void:
	if _layout.is_empty():
		return
	var face := Shell.data_font()
	var width: float = _layout.width
	var header: int = _layout.header
	var step: float = _layout.step
	var count: int = _layout.count
	var one: bool = _layout.one
	var snug: bool = _layout.snug
	var height := header+step*count
	var top := floorf((size.y-height)/2)
	for index in 2:
		var x := index*(width+36)
		var item := _items[index]
		var tone := JADE if index else AMBER
		draw_rect(Rect2(x,top,width,header-2),INK)
		draw_rect(Rect2(x,top,width,1),Color(tone,0.43))
		draw_rect(Rect2(x,top,4,2),tone)
		Gleam.glow(self,Vector2(x+28,top+floorf(header/2.0)),53,Color(tone,0.22))
		draw_texture_rect(item.glyph,Rect2(x+4,top+(1 if snug else 5),48,48),false)
		draw_string(face,Vector2(x+58,top+(19 if snug else 23)),item.description,HORIZONTAL_ALIGNMENT_LEFT,-1,18,tone)
		var point := 21 if face.get_string_size(item.label,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<=width-65 else 18
		for i in item.lines.size():
			draw_string(face,Vector2(x+58,top+(42 if snug else 49)+22*i),item.lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,point,PALE)
		for line in count:
			var i := _changed if one else line
			var y := top+header+line*step
			if i==_changed:
				draw_rect(Rect2(x,y,width,step-1),Color(tone,0.095))
			if i<item.rolls.size():
				_draw_roll(face,item.rolls[i],x,y,width,step)
			elif i==_changed or i==0:
				var empty := tr("Open affix slot") if i==_changed else tr("Base only")
				draw_string(face,Vector2(x+6,y+floorf(step/2)+7),empty,HORIZONTAL_ALIGNMENT_LEFT,-1,18,MUTED)
	var arrow := Vector2(width+18,top+floorf(header/2.0))
	for i in 5:
		for sign_y in [-1,1]:
			draw_rect(Rect2(arrow+Vector2(2*i-4,(4-i)*2*sign_y),Vector2(3,3)),AMBER)


func _draw_roll(face: Font, roll: Dictionary, x: float, top: float, width: float, height: float) -> void:
	var center := floorf(top+height*0.5)
	var hue: Color = roll.tone
	var amount_width := face.get_string_size(roll.amount,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var end := x+width-4-amount_width
	var word := face.get_string_size(roll.title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var stat := face.get_string_size(roll.effect,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var room := end-x-word-stat-16
	var gap := 58 if room>=58 else 32 if room>=32 else 4
	var left := x+gap
	var text_x := minf(maxf(left+word+10,x+width*0.43),end-stat-6)
	draw_rect(Rect2(x,top+height-1,width,1),Color("284059"))
	if roll.glyph and gap>=32:
		draw_texture_rect(roll.glyph,Rect2(x+2,center-12,24,24),false)
	if gap>=58:
		for i in roll.tier:
			draw_rect(Rect2(x+30+i*5,center-4,3,9),hue)
	draw_string(face,Vector2(left,center+7),roll.title,HORIZONTAL_ALIGNMENT_LEFT,-1,18,hue.lightened(0.24))
	if text_x>=left+word+4:
		draw_string(face,Vector2(text_x,center+7),roll.effect,HORIZONTAL_ALIGNMENT_LEFT,-1,18,MUTED)
	draw_string(face,Vector2(end,center+7),roll.amount,HORIZONTAL_ALIGNMENT_LEFT,-1,18,PALE)
