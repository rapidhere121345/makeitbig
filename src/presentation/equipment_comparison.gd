class_name EquipmentComparison
extends GridContainer
## A same-context comparison of the authoritative current and replacement builds.
const LABELS := {"p":"Continuation Chance", "T":"Arrow Chain Lifetime", "v":"Arrow Speed", "d":"Range", "turn":"Turn Time", "damage":"Damage", "critical_chance":"Critical Chance", "max_health":"Health"}
const ORDER := ["p", "damage", "max_health", "T", "v", "d", "turn", "critical_chance"]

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
		var color: Color = ShellTheme.PROXY if bool(row.improves) else ShellTheme.WARNING
		_cell(row.label, ShellTheme.BONE)
		_cell(row.before_text, ShellTheme.NEUTRAL)
		_cell(row.after_text, color)
		var delta := String(row.delta_text)
		var compact := delta.replace(" percentage points", " pp")
		if row.key == "turn":
			var direction := "Faster " if row.improves else "Slower "
			compact = tr(direction) + delta.trim_prefix(direction)
		_cell(compact, color)
		(get_child(-1) as Label).tooltip_text = delta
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
		var color := ShellTheme.PROXY if after > before else ShellTheme.WARNING
		_cell("Avg. successors" if key == "R" else "Generations", ShellTheme.BONE)
		var hint := "Expected arrows after one hit. Above 1, a generation grows on average." if key == "R" else "Possible turns at the build’s full range before the arrows expire."
		(get_child(-1) as Label).tooltip_text = hint
		var digits := 4 if key == "R" else 0
		_cell(_number(before, digits), ShellTheme.NEUTRAL)
		_cell(_number(after, digits), color)
		_cell(("+" if after > before else "−") + _number(absf(after - before), digits), color)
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
			delta_text = ("+" if delta > 0 else "−") + _number(absf(delta) * 100.0, 1) + " percentage points"
		elif key == "turn":
			delta_text = ("Faster " if delta < 0 else "Slower ") + _number(absf(delta), 2) + "s"
		elif key == "T":
			delta_text += "s"
		rows.append({"key": key, "label": LABELS[key], "changed": not is_equal_approx(before, after),
			"before_text": _value(key, before), "after_text": ("↑ " if after > before else "↓ ") + _value(key, after),
			"delta_text": delta_text, "improves": after < before if key == "turn" else after > before})
	return rows

static func _finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

static func _value(key: String, value: float) -> String:
	if key in ["p", "critical_chance"]: return _number(value * 100.0, 1) + "%"
	if key in ["turn", "T"]: return _number(value, 2) + "s"
	return _number(value, 1)

static func _number(value: float, decimals: int) -> String:
	var text := String.num(value, decimals)
	return text.rstrip("0").rstrip(".") if text.contains(".") else text

func _cell(text_value: String, color: Color) -> void:
	var label := Label.new()
	label.text = text_value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := get_child_count() % columns
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if column == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	if column == 0:
		label.custom_minimum_size.x = 194.0
	elif column == 1:
		label.size_flags_horizontal = Control.SIZE_SHRINK_END
		label.custom_minimum_size.x = 78.0
	add_child(label)
