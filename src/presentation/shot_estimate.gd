extends RefCounted
## Expected cumulative hits from one shot, including generation zero.
## The resolver and Training use this same full-range model. Keep the
## layered values intact until the last step of fitting them to a table.
const Counts := preload("res://src/presentation/count_text.gd")
const HELP := "Full-range estimate for one shot with a target at every turn. Real chains can end early."


static func total(build: Dictionary) -> BigValue:
	var data: Variant = build.get("total_events")
	if not data is Dictionary:
		return null
	var layer: Variant = data.get("layer")
	var value: Variant = data.get("magnitude")
	if not (layer is int or layer is float) or not (value is int or value is float):
		return null
	if not is_finite(layer) or layer<0 or layer>9007199254740991 or layer!=floor(layer) or not is_finite(value):
		return null
	return BigValue.from_components(int(layer),value)


static func _short(value: BigValue) -> String:
	return Counts.estimate(value)


static func _factor(smaller: BigValue,larger: BigValue,gain: bool) -> String:
	var gap := larger.log10_float()-smaller.log10_float()
	if not is_finite(gap):
		return "▲" if gain else "▼"
	if gap<0.005:
		var percent := 100*(pow(10.0,gap if gain else -gap)-1.0)
		if absf(percent)<0.01:
			return "▲ <0.01%" if gain else "▼ <0.01%"
		return ("+" if gain else "−")+String.num(absf(percent),2).trim_suffix(".0")+"%"
	var scale := BigValue.from_power10(gap)
	return ("×" if gain else "÷")+_short(scale)


static func change(current: Dictionary,replacement: Dictionary) -> Dictionary:
	var old := total(current)
	var next := total(replacement)
	if not old or not next or old.is_zero() or next.is_zero():
		return {}
	var before := _short(old)
	var after := _short(next)
	if before==after:
		return {}
	var gain := old.compare(next)<0
	return {"before":before,"after":after,"gain":gain,
		"full_before":Counts.estimate(old,true),"full_after":Counts.estimate(next,true),
		"delta":_factor(old,next,true) if gain else _factor(next,old,false)}
