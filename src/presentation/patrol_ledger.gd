extends VBoxContainer
## Counts are settled items and clears. The narrow strip tracks only
## the current hunt. A filter match stays in the bag until inspected.
signal inspect_requested

const Estimate := preload("res://src/presentation/shot_estimate.gd")
const Inscriptions := preload("res://src/presentation/facility/inscriptions.gd")
const Roads := preload("res://src/systems/farther_along.gd")
const Names := preload("res://src/localization/gear_names.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Receipt := preload("res://src/presentation/result/reward_tray.gd")
const Traits := preload("res://src/presentation/facility/item_detail.gd")
const SATCHEL := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/satchel.png")
const GOLD := Color("ffd38d")
const GREEN := Color("8eedcf")
const MIST := Color("c3d6e9")
const INK := Color("0a1222")
const CAUSES := {
	"failed":"Raise Chain Chance",
	"expired":"Extend Chain Duration",
	"lost":"Try a denser pack",
	"blocked":"Watch for the shield to open",
}
var _title: Label
var _track: Control
var _counts: Label
var _trace: Label
var _progress := 0
var _goal := 0


func setup(profile: Dictionary, data: Dictionary) -> void:
	name = "PatrolLedger"
	add_theme_constant_override("separation",3)
	_title = _text(self,"PatrolProgress",22,GREEN)
	_track = Control.new()
	_track.custom_minimum_size.y = 8
	_track.draw.connect(_draw_track)
	_track.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_track)
	if not data.active and data.get("found_id","")!="":
		for item in profile.inventory.equipment:
			if item.instance_id==data.found_id:
				_found(data.get("find",{}).get("item",item),data)
				break
	_counts = _text(self,"PatrolReceipts",18,Color("f5e7d2"))
	_trace = _text(self,"PatrolInsight",18,MIST)
	report(data)


func _found(item: Dictionary, data: Dictionary) -> void:
	var readable := PlayerReadableBuild.new()
	var base: Dictionary = readable.item_registry.base_items.get(item.base_item_id,{})
	var keepsake := TextureRect.new()
	keepsake.name = "ReturnedGear"
	keepsake.texture_filter = TEXTURE_FILTER_NEAREST
	keepsake.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	keepsake.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	keepsake.texture = SATCHEL
	keepsake.custom_minimum_size = Vector2(100,128)
	keepsake.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(keepsake)
	# Keep the lantern visible while the name and its two readings stay
	# legible against the gold needle, even on a two-line title.
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.offsets = PackedFloat32Array([0.0,0.59,0.77,0.92])
	gradient.gradient.colors = PackedColorArray([Color("07101c59"),Color("07101ce3"),Color("07101cc4"),Color("07101c00")])
	var shade := TextureRect.new()
	shade.texture = gradient
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	keepsake.add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	keepsake.add_child(row)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = 13
	row.offset_right = -85
	row.add_theme_constant_override("separation",13)
	var art := Receipt.Pick.new()
	art.name = "PatrolTrophy"
	art.selected = true
	art.subject = Gear.icon(item.base_item_id)
	art.traits = Traits.item_traits(item,readable.item_registry.affix_families)
	art.focus_mode = FOCUS_NONE
	art.tooltip_text = "Inspect find"
	art.pressed.connect(inspect_requested.emit)
	art.custom_minimum_size = Vector2(76,76)
	art.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(art)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.size_flags_vertical = SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation",2)
	row.add_child(words)
	var title := _text(words,"PatrolDrop",21,GOLD)
	title.text = tr(Names.title(item,base.get("name","Unknown Base")))
	title.add_theme_constant_override("outline_size",5)
	title.add_theme_color_override("font_outline_color",INK)
	var stats := _text(words,"PatrolEffect",18,MIST)
	var find: Dictionary = data.get("find",{})
	var before: Dictionary = find.get("before",{})
	var after: Dictionary = find.get("after",{})
	var comparison := Estimate.change(before,after)
	if comparison.is_empty():
		stats.text = _match(item,data,readable)
		return
	var previous := tr("G%d")%int(before.generation_count)
	var next := tr("G%d")%int(after.generation_count)
	stats.text = data.growth_change + "    ·    " + previous + " → " + next
	var hits := _text(words,"PatrolExpectedHits",19,GREEN if comparison.gain else Color("ffac91"))
	hits.text = tr("Est. hits per shot")+"   "+comparison.delta
	hits.tooltip_text = comparison.full_before+"  →  "+comparison.full_after+"\n"+tr(Estimate.HELP)
	hits.mouse_filter = MOUSE_FILTER_PASS


func _match(item: Dictionary, data: Dictionary, readable: PlayerReadableBuild) -> String:
	var family := String(data.get("target",""))
	if family in Names.FAMILIES:
		for affix: Dictionary in item.affixes:
			if affix.family_id == family:
				var tier := int(affix.tier)
				var mod: Dictionary = readable.item_registry.modifier_for_affix(family,tier)
				var word := tr(Names.STATS[Names.FAMILIES[family][0]])
				return word+"  "+tr(readable.tier_label(tier))+"   "+Inscriptions.amount(mod)
	if data.get("growth_change","")!="":
		return data.growth_change
	return tr("Affixes  %d")%item.affixes.size()


func report(data: Dictionary) -> void:
	_progress = data.packs
	_goal = data.total
	_track.visible = data.active
	_track.queue_redraw()
	if data.active:
		_title.text = tr("%s  ·  %d / %d packs")%[tr(Roads.PATROLS[data.road]),_progress,_goal]
	else:
		_title.text = tr(data.reason) if data.reason!="" else ""
		if data.get("found_id","")!="" and data.road in Roads.PATROLS:
			_title.text = tr("On return  ·  %s")%tr(Roads.PATROLS[data.road])
	_title.visible = _title.text!=""
	_counts.visible = data.road!="" and (not data.active or data.cleared>0)
	_counts.text = tr("Clears  %d    ·    Items  %d    ·    Largest group  %d")%[data.cleared,data.items,data.peak]
	var trace: Dictionary = data.get("last_trace",{})
	var cause := ""
	var most := 0
	for key in CAUSES:
		if trace.get(key,0)>most:
			most = trace[key]
			cause = CAUSES[key]
	var hits := int(trace.get("hits",0))
	var shots := int(trace.get("shots",0))
	_trace.visible = shots>0
	if _trace.visible:
		_trace.text = tr("Last hunt  ·  %s hits from %s shots")%[Estimate.Counts.compact(hits),Estimate.Counts.compact(shots)]
		_trace.tooltip_text = tr(cause) if most>0 else ""
		_trace.mouse_filter = MOUSE_FILTER_PASS


func _draw_track() -> void:
	if _goal<=0:
		return
	var width := _track.size.x/_goal
	for i in _goal:
		var p := roundf(width*i)
		var w := maxf(1.,roundf(width*(i+1))-p-2)
		var tint := GREEN if i<_progress else (GOLD if i==_progress else Color("31435c"))
		_track.draw_rect(Rect2(p,0,w,8),INK)
		_track.draw_rect(Rect2(p,1,w,5),tint)
		_track.draw_rect(Rect2(p+1,1,w-2,1),tint.lightened(.32))


func _text(parent: Control, control_name: String, pixels: int, tint: Color) -> Label:
	var view := Label.new()
	view.name = control_name
	view.add_theme_color_override("font_color",tint)
	view.add_theme_font_size_override("font_size",pixels)
	view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(view)
	return view
