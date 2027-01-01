class_name EquipmentComparison
extends GridContainer
## A same-context comparison of the authoritative current and replacement builds.
const Estimate := preload("res://src/presentation/shot_estimate.gd")
const Names := preload("res://src/localization/gear_names.gd")
const LABELS := Names.STATS
const GAIN := Color("66dfce")
const LOSS := Color("ff947e")
const ORDER := ["p", "damage", "max_health", "T", "v", "d", "turn", "critical_chance"]

var _gain := ShellTheme.PROXY
var _loss := ShellTheme.WARNING
var _everlife := false
var _stat_width := 120.0
var _current_width := 78.0
var chance_hints := {}


func _init(dark_table := false, everlife := false, compact := false) -> void:
	_everlife = everlife
	# The smaller numbers on the dark side-view workbenches need lighter ink.
	if dark_table:
		_stat_width = 128.0 if compact else 194.0
		_current_width = 68.0 if compact else 78.0
		_gain = GAIN
		_loss = LOSS


func present(current: Dictionary, replacement: Dictionary, result_heading: String = "When Equipped", current_build: Dictionary = {}, next_build: Dictionary = {}) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	columns = 4
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("h_separation", 8)
	add_theme_constant_override("v_separation", 5)
	var rows := comparison_rows(current, replacement)
	if rows.is_empty():
		_cell("No comparison available", ShellTheme.NEUTRAL)
		return
	for title in ["Build Stats", "Current", result_heading, "Changes"]:
		_cell(title, ShellTheme.NEUTRAL)
	var changes := _growth_rows(current_build, next_build)
	for row in rows:
		if not bool(row.changed): continue
		changes += 1
		if _everlife and row.key=="max_health":
			# Keep the actual base values, without an upgrade arrow for a
			# health change that can no longer help or harm the Ranger.
			for value in [row.label,row.before_text,_value(row.key,replacement[row.key]),"Inactive"]:
				_cell(value,ShellTheme.NEUTRAL)
				(get_child(-1) as Label).tooltip_text = PlayerReadableBuild.EVERLIFE_HINT
			continue
		var color: Color = _gain if bool(row.improves) else _loss
		_cell(row.label, ShellTheme.BONE)
		(get_child(-1) as Label).tooltip_text = Names.HINTS.get(row.key,"")
		_cell(row.before_text, ShellTheme.NEUTRAL)
		_cell(row.after_text, color)
		var delta := String(row.delta_text)
		var compact := delta.replace(" percentage point", " point")
		_cell(compact, color)
		(get_child(-1) as Label).tooltip_text = delta
		if row.key in chance_hints:
			for i in range(-3,0):
				(get_child(i) as Label).tooltip_text = chance_hints[row.key] + "\n" + tr(delta) if i==-1 else chance_hints[row.key]
	if changes == 0:
		_cell("Identical stat values", ShellTheme.NEUTRAL)
		_cell("—", ShellTheme.NEUTRAL)
		_cell("Compare runes and Laws", ShellTheme.BONE)
		_cell("—", ShellTheme.NEUTRAL)


## The resolver accounts for missing split effects, talents and travel time.
## These estimates never grant Training evidence or personal records.
func _growth_rows(current: Dictionary, replacement: Dictionary) -> int:
	var added := 0
	for key in ["R", "generation_count"]:
		if not _finite_number(current.get(key)) or not _finite_number(replacement.get(key)):
			continue
		var before := float(current[key])
		var after := float(replacement[key])
		if is_equal_approx(before, after):
			continue
		var color := _gain if after > before else _loss
		_cell("Arrows per hit" if key == "R" else "Last generation", ShellTheme.BONE)
		var hint := "Expected arrows after one hit. Above 1, a generation grows on average." if key == "R" else "Possible turns at the build’s full range before the arrows expire."
		(get_child(-1) as Label).tooltip_text = hint
		var digits := 4 if key == "R" else 0
		_cell(_number(before,digits),ShellTheme.NEUTRAL)
		_cell(_number(after,digits),color)
		_cell(("+" if after > before else "−") + _number(absf(after - before), digits), color)
		added += 1
	var estimate := Estimate.change(current,replacement)
	if not estimate.is_empty():
		var hue := _gain if estimate.gain else _loss
		_cell("Est. hits per shot",ShellTheme.BONE)
		var label := get_child(-1) as Label
		label.name = "EstimatedHits"
		label.tooltip_text = Estimate.HELP
		_cell(estimate.before,ShellTheme.NEUTRAL)
		(get_child(-1) as Label).tooltip_text = estimate.full_before
		_cell(estimate.after,hue)
		(get_child(-1) as Label).tooltip_text = estimate.full_after
		_cell(estimate.delta,hue)
		added += 1
	return added


## Compare only shared, finite values published by the domain preview. A missing
## value is unknown, not zero; a shorter turn time is an improvement.
static func comparison_rows(current: Dictionary, replacement: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for key: String in ORDER:
		if not _finite_number(current.get(key)) or not _finite_number(replacement.get(key)):
			continue
		var before := float(current[key])
		var after := float(replacement[key])
		var delta := after - before
		var delta_text := ("+" if delta > 0 else "−") + _number(absf(delta), 2)
		if key in ["p", "critical_chance"]:
			var points := _number(absf(delta) * 100.0, 2)
			delta_text = ("+" if delta > 0 else "−") + points + (" percentage point" if points=="1" else " percentage points")
		elif key == "turn":
			delta_text = ("Faster " if delta < 0 else "Slower ") + _number(absf(delta), 4) + "s"
		elif key == "T":
			delta_text += "s"
		rows.append({"key": key, "label": LABELS[key], "changed": not is_equal_approx(before, after),
			"before_text": _value(key, before), "after_value": _value(key, after),
			"after_text": ("↑ " if after > before else "↓ ") + _value(key, after),
			"delta_text": delta_text, "improves": after < before if key == "turn" else after > before})
	return rows

static func _finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

static func _value(key: String, value: float) -> String:
	if key in ["p", "critical_chance"]: return _number(value * 100.0, 2) + "%"
	# The turn bonus from a single roll can be shorter than 0.01 seconds.
	if key == "turn": return _number(value, 4) + "s"
	if key == "T": return _number(value, 2) + "s"
	return _number(value, 2)

static func _number(value: float, decimals: int) -> String:
	var text := String.num(value, decimals)
	return text.rstrip("0").rstrip(".") if text.contains(".") else text

func _cell(text_value: String, color: Color) -> void:
	var label := Label.new()
	label.text = text_value
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := get_child_count() % columns
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if column == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	if column == 0:
		label.custom_minimum_size.x = _stat_width
	elif column == 1:
		label.size_flags_horizontal = Control.SIZE_SHRINK_END
		label.custom_minimum_size.x = _current_width
	elif get_child_count() == 2:
		# At 1024px the equal-width share can split "When Equipped".
		# Reserve this translation's width and keep wrapping available.
		var heading := ShellTheme.body_font().get_string_size(tr(text_value), HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		label.custom_minimum_size.x = ceilf(heading.x)
	add_child(label)
