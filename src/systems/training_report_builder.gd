class_name TrainingReportBuilder
extends RefCounted

const EarlyInterfaceVocabularyScript = preload("res://src/content/early_interface_vocabulary.gd")


static func build_report(resolved: Dictionary, preset_id: String) -> Dictionary:
	var fingerprint := String(resolved.build_fingerprint)
	var event_data: Dictionary = resolved.total_events
	var event_value := BigValue.from_components(int(event_data.get("layer", 0)), float(event_data.get("magnitude", 0.0)))
	var event_display := event_value.to_short_string(4) if event_value != null else str(float(resolved.total_events_float))
	return {
		"preset_id": preset_id,
		"build_fingerprint": fingerprint,
		"training_seed": training_seed(fingerprint),
		"p": float(resolved.final_parameters.p),
		"R": float(resolved.R),
		"g": int(resolved.generation_count),
		"event_count": float(resolved.total_events_float),
		"event_count_display": event_display,
		"event_count_value": event_data.duplicate(true),
		"growth_curve": growth_curve(resolved, event_display),
		"action": action(resolved),
		"state": String(resolved.growth_classification),
		"report": "p=%.2f, R=%.2f, g=%d, events=%s: %s" % [float(resolved.final_parameters.p), float(resolved.R), int(resolved.generation_count), event_display, String(resolved.growth_classification)],
	}


static func trial_chance(p: float) -> float:
	return minf(1.0,p+0.02)


## Reuse the Ranger growth equation, including both required connections.
## These hypothetical changes never enter a profile or an evidence report.
static func experiment(resolved: Dictionary, chance: bool, speed: bool, lifetime: bool) -> Dictionary:
	var params: Dictionary = resolved.final_parameters.duplicate()
	if chance:
		params.p = trial_chance(params.p)
	if speed:
		params.v *= 1.10
	if lifetime:
		params.T *= 1.12
	var model := RangerProgression.new().growth_model(params, resolved.connected_interfaces)
	var shown: String = model.total_events.to_short_string(4)
	var sample := {"R":model.R, "generation_count":model.g, "total_events_float":model.total_events_float}
	return {
		"ratio": model.R,
		"turns": model.g,
		"expected": shown,
		"growth_curve": growth_curve(sample,shown),
	}


## Deterministic, non-negative training seed derived only from the resolved
## build fingerprint. A fingerprint is SHA-256 hex, so its first 52 bits are
## already uniformly distributed; taking them verbatim keeps the mapping stable
## across processes and restarts without wall-clock time or global RNG while
## staying below JSON's 53-bit exact-integer ceiling for persisted reports.
static func training_seed(fingerprint: String) -> int:
	if fingerprint.length() < 13:
		return 0
	return ("0x" + fingerprint.substr(0, 13)).hex_to_int()


## Training-page growth curve: 4-6 strictly increasing, de-duplicated sample
## generations across 0..g that always include G0 and Gg. Every point is a
## fresh dictionary carrying generation:int and events_display:String (plus
## events_float when the value is a finite host float). The final point reuses
## the authoritative event_count_display verbatim; intermediate points are the
## expected cumulative event count through that generation, derived only from
## the same resolved Build's R and g, so the curve never aliases stored state.
static func growth_curve(resolved: Dictionary, final_display: String) -> Array:
	var R := float(resolved.get("R", 0.0))
	var g := maxi(0, int(resolved.get("generation_count", 0)))
	var curve: Array = []
	for generation_value in growth_sample_generations(g):
		var generation := int(generation_value)
		var point := {"generation": generation, "events_display": ""}
		if generation == g:
			point["events_display"] = final_display
			var final_float := float(resolved.get("total_events_float", 0.0))
			if is_finite(final_float) and not is_nan(final_float):
				point["events_float"] = final_float
		else:
			var cumulative: BigValue = expected_cumulative_events(R, generation)
			if cumulative == null:
				point["events_display"] = "0"
			else:
				point["events_display"] = cumulative.to_short_string(4)
				if cumulative.layer == 0:
					point["events_float"] = cumulative.magnitude
		curve.append(point)
	return curve


## Distinct ascending generations across 0..g: six evenly spaced samples when
## g >= 5, every generation for shorter runs, and just [0] when g == 0.
static func growth_sample_generations(g: int) -> Array:
	if g < 0:
		return [0]
	var count := mini(g + 1, 6)
	if count <= 1:
		return [0]
	var generations: Array = []
	for index in count:
		generations.append(roundi(float(index) * float(g) / float(count - 1)))
	return generations


## Expected cumulative events through generation k: sum_{i=0}^{k} R^i, matching
## the authoritative ArrowModel finite-series semantics (linear inside the
## critical epsilon, 1.0 when R <= 0). Returns a BigValue so astronomically
## large totals never overflow into INF or NaN.
static func expected_cumulative_events(R: float, generation: int) -> BigValue:
	if generation < 0:
		return BigValue.from_float(0.0)
	if R <= 0.0:
		return BigValue.from_float(1.0)
	if absf(R - 1.0) <= PiercingArrowModel.EPSILON:
		return BigValue.from_float(float(generation + 1))
	var terms := generation + 1
	var ordinary := (pow(R, float(terms)) - 1.0) / (R - 1.0)
	if is_finite(ordinary) and not is_nan(ordinary):
		return BigValue.from_float(ordinary)
	# log10((R^terms - 1) / (R - 1)) stays representable once pow() overflows.
	var leading_log := float(terms) * log(R) / log(10.0)
	var correction := 0.0
	if leading_log < 16.0:
		correction = log(1.0 - pow(10.0, -leading_log)) / log(10.0)
	return BigValue.from_power10(leading_log + correction - log(R - 1.0) / log(10.0))


## Exactly one executable sentence for the training page. Missing interfaces
## win over the growth-state sentence in breedable_event then
## branch_target_history order; remaining gaps are listed in one sentence.
## No full formulas and no power/TTK/range recommendations.
static func action(resolved: Dictionary) -> String:
	var missing_ids := {}
	for entry in (resolved.get("missing_interfaces", []) as Array):
		if _is_text(entry):
			missing_ids[String(entry)] = true
	if missing_ids.has("breedable_event"):
		return EarlyInterfaceVocabularyScript.ADVICE_GLOVES
	if missing_ids.has("branch_target_history"):
		return EarlyInterfaceVocabularyScript.ADVICE_RING
	if not missing_ids.is_empty():
		var ids := missing_ids.keys()
		ids.sort()
		var names: Array[String] = []
		for id in ids:
			# Keep unknown IDs in the diagnostic report only.
			names.append(EarlyInterfaceVocabularyScript.player_name(String(id), true))
		return "Look for gear with %s." % ", ".join(names)
	match String(resolved.get("growth_classification", "")):
		"convergent":
			return EarlyInterfaceVocabularyScript.ADVICE_CHAIN
		"critical":
			return EarlyInterfaceVocabularyScript.ADVICE_CRITICAL
		"exponential":
			return EarlyInterfaceVocabularyScript.ADVICE_COMBAT
		_:
			return EarlyInterfaceVocabularyScript.ADVICE_VERIFY


static func _is_text(value: Variant) -> bool:
	return typeof(value) == TYPE_STRING or typeof(value) == TYPE_STRING_NAME
