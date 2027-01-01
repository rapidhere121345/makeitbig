extends OptionButton
## Read only the recorded behavior of a shot. Earlier saves know the
## chance, generations and expected hits, but have no snapshot of the bow.
const UiKit := preload("res://src/presentation/ui_kit.gd")
const Quills := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/quills.png")
const Counts := preload("res://src/presentation/count_text.gd")
const LABELS := [
	["Fading Chain","Single Arrow","Fading Split"],
	["Steady Chain","Steady Arrow","Steady Split"],
	["Growing Chain","Growing Chain","Growing Split"],
]
static var _icons := {}
var _entries: Array
var _visible_rows := 8


func _init(entries: Array) -> void:
	UiKit.configure_picker(self)
	name = "SavedBuildSelector"
	accessibility_name = "Saved build to compare"
	fit_to_longest_item = false
	size_flags_horizontal = SIZE_EXPAND_FILL
	texture_filter = TEXTURE_FILTER_NEAREST
	_entries = entries
	_fill()
	item_selected.connect(recall)
	get_popup().about_to_popup.connect(_opening)
	get_popup().window_input.connect(_navigate)


func _opening() -> void:
	var popup := get_popup()
	if item_count==0:
		return
	var area := get_viewport_rect().size
	var font := popup.get_theme_font("font")
	var points := popup.get_theme_font_size("font_size")
	var text_height := font.get_string_size(get_item_text(0),HORIZONTAL_ALIGNMENT_LEFT,-1,points).y
	var row := maxf(28,text_height)+popup.get_theme_constant("v_separation")
	var margin := popup.get_theme_stylebox("panel").get_minimum_size().y
	var local_scale := get_screen_transform().get_scale().y
	_visible_rows = clampi(floori((area.y*0.59-margin)/row),3,8)
	popup.max_size = Vector2i(ceili(area.x*local_scale),roundi((_visible_rows*row+margin)*local_scale))
	# The menu does not know its scroll range until it has laid out the rows.
	var entry := selected
	if entry<0:
		return
	await get_tree().process_frame
	if not popup.visible:
		return
	_point_to(entry)
	await get_tree().process_frame
	if popup.visible and popup.get_focused_item()==entry:
		popup.scroll_to_item(entry)


func _point_to(index: int) -> void:
	var popup := get_popup()
	popup.set_focused_item(index)
	popup.scroll_to_item(index)


func _navigate(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or item_count==0:
		return
	var popup := get_popup()
	var target := popup.get_focused_item()
	if target<0:
		target = selected
	match event.keycode:
		KEY_HOME:
			target = 0
		KEY_END:
			target = item_count-1
		KEY_PAGEUP, KEY_PAGEDOWN:
			var rows := _visible_rows-1
			target += rows if event.keycode==KEY_PAGEDOWN else -rows
		_:
			return
	_point_to(clampi(target,0,item_count-1))
	popup.set_input_as_handled()


func recall(index: int) -> void:
	select(index)
	var copies: int = _entries[index].copies
	tooltip_text = tr("%d saved builds share this curve.")%copies if copies>1 else ""


func _fill() -> void:
	var old := maxi(selected,0)
	clear()
	for i in _entries.size():
		var entry: Dictionary = _entries[i]
		add_icon_item(stamp(entry),choice(entry))
		if entry.copies>1:
			get_popup().set_item_tooltip(i,tr("%d saved builds share this curve.")%entry.copies)
	if old<_entries.size():
		recall(old)


func _notification(what: int) -> void:
	if what==NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_fill()


static func branches(chance: Variant, ratio: float) -> int:
	# At zero we cannot infer a branch count. Never assume an old item
	# had a pair of effects just because the current bow can split.
	if not (chance is float or chance is int) or not is_finite(chance) or chance<=0 or chance>1:
		return 0
	if is_equal_approx(ratio,chance):
		return 1
	return 2 if is_equal_approx(ratio,2*chance) else 0


static func tone(ratio: float) -> int:
	match PiercingArrowModel.growth_state(ratio):
		PiercingArrowModel.STATE_CRITICAL:
			return 1
		PiercingArrowModel.STATE_EXPONENTIAL:
			return 2
	return 0


static func stamp(record: Dictionary) -> Texture2D:
	var mark := Vector2i(record.branches,tone(record.ratio))
	if mark not in _icons:
		var cut := AtlasTexture.new()
		cut.atlas = Quills
		cut.region = Rect2(mark*28,Vector2i(28,28))
		cut.filter_clip = true
		_icons[mark] = cut
	return _icons[mark]


func title(record: Dictionary) -> String:
	return tr(LABELS[tone(record.ratio)][record.branches])


static func percent(p: float) -> String:
	return String.num(p*100.0,2).trim_suffix(".0")+"%"


func choice(entry: Dictionary) -> String:
	var reading := "R %s"%entry.R
	if entry.branches>0:
		reading = "%s × %d"%[percent(entry.p),entry.branches]
	var parts := PackedStringArray([title(entry),reading,tr("G%d")%int(entry.g)])
	if entry.hits.is_valid_float() and is_finite(float(entry.hits)) and float(entry.hits)>0:
		var amount := Counts.compact(float(entry.hits))
		parts.append(tr("≈1 hit") if amount=="1" else tr("≈%s hits")%amount)
	return "  ·  ".join(parts)


func change(record: Dictionary, current: Dictionary) -> String:
	var now_r := float(current.get("R",current.get("r",0.0)))
	var now_p: Variant = current.get("p")
	var now_b := branches(now_p,now_r)
	if record.branches==0 or now_b==0:
		return tr("Compare a previous trial with the current build. Gear stays equipped.")
	var parts := PackedStringArray()
	if not is_equal_approx(record.p,now_p):
		parts.append(tr("Chain Chance  %s → %s")%[percent(record.p),percent(now_p)])
	if record.branches!=now_b:
		parts.append(tr("Arrows on success  %d → %d")%[record.branches,now_b])
	if parts.is_empty():
		if record.g!=current.g:
			return tr("Same branching. Only the number of generations changed.")
		return tr("Different builds, same arrow growth.")
	return "   ·   ".join(parts)


## Group only identical evidence. Two bows with identical training
## curves need one line in the list, but still own separate reports.
static func order(records: Array) -> Array:
	var unique := {}
	for record: Dictionary in records:
		var key := [record.ratio,record.g,record.hits,record.p,record.growth_curve]
		if key in unique:
			unique[key].copies+=1
			continue
		var line := record.duplicate()
		line.copies = 1
		line.position = unique.size()
		unique[key] = line
	var sorted := unique.values()
	sorted.sort_custom(func(a: Dictionary,b: Dictionary)->bool:
		if a.ratio!=b.ratio:
			return a.ratio>b.ratio
		if a.g!=b.g:
			return a.g>b.g
		return a.position<b.position)
	return sorted
