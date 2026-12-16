extends RefCounted
## Keep the observed field record separate from the expected growth in Training.


static func readings(result: Dictionary) -> Dictionary:
	var run: Variant = result.get("arrow_run")
	if not run is Dictionary:
		return {}
	for key in ["shots", "hits", "peak", "generation", "failed", "lost", "expired", "blocked", "previous_peak"]:
		var value: Variant = run.get(key)
		if not (value is float or value is int) or not is_finite(value) or value < 0:
			return {}
	return run


static func headline(run: Dictionary) -> String:
	if int(run.peak) == 0:
		return _translate("No arrows landed")
	if int(run.peak) > int(run.previous_peak) and int(run.peak) > 1:
		return _translate("New record  ·  %d arrows landed together") % int(run.peak)
	return _translate("Largest group  %d    ·    Record  %d") % [int(run.peak), maxi(run.peak, run.previous_peak)]


static func performance(run: Dictionary) -> String:
	return _translate("%d shots\n%d arrow hits\n%d generations reached") % [int(run.shots), int(run.hits), int(run.generation) + (1 if run.hits > 0 else 0)]


static func endings(run: Dictionary) -> String:
	return _translate("No continuation  %d\nTarget lost  %d\nExpired  %d\nBlocked  %d") % [int(run.failed), int(run.lost), int(run.expired), int(run.blocked)]


static func town_note(run: Dictionary) -> String:
	if int(run.peak) > int(run.previous_peak) and int(run.peak) > 1:
		return _translate("Iven · %d arrows hit together. I had to draw a wider column.") % int(run.peak)
	if run.blocked > 0 and run.hits == 0:
		return _translate("Iven · I marked the blows the shield stopped. Watch for the opening.")
	if run.expired > 0:
		return _translate("Iven · Some arrows ran out of time. Could you fit another turn into the same flight?")
	if run.lost > run.failed:
		return _translate("Iven · The chain lost its next target. Try the same shot in a tighter crowd.")
	if run.peak <= 1:
		return _translate("Iven · One mark per hit so far. What would it take for one arrow to leave two?")
	return _translate("Iven · Your best is still %d. I left a little room in the margin.") % int(run.previous_peak)


static func _translate(message: String) -> String:
	return String(TranslationServer.translate(message))
