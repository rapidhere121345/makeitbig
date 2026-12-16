extends RefCounted
## Iven's field notes live in the existing last-result save slot. Only the
## landed record carries forward. No reward, unlock or Training evidence
## depends on the notes, including on older saves without a trace.

const TOTALS := ["shots", "hits", "expired", "lost", "failed", "blocked"]
const MAXIMA := ["peak", "generation"]


static func attach(result: Dictionary, previous: Dictionary) -> void:
	var best := record(previous)
	if best > 0:
		result["arrow_record"] = best
	if not result.get("expedition", false) or result.get("outcome") not in ["victory", "defeat", "final_victory"]:
		return
	var legs: Variant = result.get("room_results", [])
	if not legs is Array or legs.is_empty():
		return
	var run := {}
	for leg in legs:
		if not leg is Dictionary or not leg.get("arrow_trace") is Dictionary:
			return
		var trace: Dictionary = leg.arrow_trace
		for key in TOTALS:
			var count := _count(trace.get(key))
			if count < 0:
				return
			var total := int(run.get(key, 0))
			run[key] = total + mini(count, 0x7fffffffffffffff - total)
		for key in MAXIMA:
			var value := _count(trace.get(key))
			if value < 0:
				return
			run[key] = maxi(value, int(run.get(key, 0)))
	if run.shots == 0:
		return
	run["previous_peak"] = best
	result["arrow_run"] = run
	result["arrow_record"] = maxi(best, run.peak)


static func record(result: Dictionary) -> int:
	return maxi(0, _count(result.get("arrow_record")))


static func _count(value: Variant) -> int:
	if value is int:
		return value
	if value is float and is_finite(value) and value == floorf(value):
		return int(value)
	return -1
