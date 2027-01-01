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
		run = combine(run,leg.arrow_trace)
		if run.is_empty():
			return
	if run.shots == 0:
		return
	run["previous_peak"] = best
	result["arrow_run"] = run
	result["arrow_record"] = maxi(best, run.peak)


## The live record and the settled result share one count convention. The
## previous legs and current trace belong to the caller and stay unchanged.
static func combine(previous: Dictionary, trace: Dictionary) -> Dictionary:
	var run := {}
	for key in TOTALS:
		var count := _count(trace.get(key))
		var total := _count(previous.get(key,0))
		if count<0 or total<0:
			return {}
		run[key] = total + mini(count,0x7fffffffffffffff-total)
	for key in MAXIMA:
		var value := _count(trace.get(key))
		var best := _count(previous.get(key,0))
		if value<0 or best<0:
			return {}
		run[key] = maxi(value,best)
	return run


static func record(result: Dictionary) -> int:
	return maxi(0, _count(result.get("arrow_record")))


static func _count(value: Variant) -> int:
	if value is int:
		return value
	if value is float and is_finite(value) and value == floorf(value):
		return int(value)
	return -1
