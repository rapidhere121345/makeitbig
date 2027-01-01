extends RefCounted
## Keep the observed field record separate from the expected growth in Training.
const Spire := preload("res://src/systems/spire_path.gd")
const Record := preload("res://src/systems/shot_record.gd")
const Count := preload("res://src/presentation/count_text.gd")
const SHOTS := "Piercing Arrow shots fired. Volley and Frost Ring are separate skills."
const HITS := "Hits from Piercing Arrow, including every arrow in its chain."
const GENERATION := "G0 is the first arrow. Each time it chains, the new arrows advance one generation."
const SIMULTANEOUS := "The largest group of arrows to land together from a single shot."


const STOPS := {"":"In flight","failed":"Next roll failed","expired":"Chain expired",
	"blocked":"Hit a shield","lost":"No next target","cleared":"Pack cleared","ended":"Fight ended"}


static func stop_reason(stop: String) -> String:
	return _translate(STOPS.get(stop,"In flight"))


# Results before the shot record have no group history. Do not infer one
# from a peak or an average. Reloading JSON can turn whole numbers into floats.
static func best_shot(result: Dictionary, run: Dictionary) -> Dictionary:
	var legs: Variant = result.get("room_results")
	if run.is_empty() or not legs is Array or legs.is_empty() or not legs.back() is Dictionary:
		return {}
	var entry: Variant = legs.back().get("best_shot")
	if not entry is Dictionary or not entry.get("waves") is Array:
		return {}
	var waves: Array = entry.waves
	if waves.size()<2 or waves.size()>Record.LIMIT or entry.get("stop","")=="" or not STOPS.has(entry.get("stop")):
		return {}
	var amount: Variant = entry.get("hits")
	var length: Variant = entry.get("length")
	if not _whole(amount) or not _whole(length) or amount>run.hits or length>run.generation+1:
		return {}
	if length<waves.size() or not _whole(waves[0]) or waves[0]!=1 or (length>waves.size() and waves.size()<6):
		return {}
	var total := 0.
	for hit in waves:
		if not _whole(hit) or hit>run.peak:
			return {}
		total += hit
	if (length==waves.size() and total!=amount) or (length>waves.size() and total>=amount):
		return {}
	return entry


static func _whole(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value) and value>0 and floorf(value)==value


static func shot_terms(shot: Dictionary, expanded := false) -> PackedStringArray:
	var parts := PackedStringArray()
	var waves: Array = shot.waves
	var skip := 0 if expanded else maxi(0,waves.size()-6)
	for i in waves.size():
		if i==2 and (skip>0 or shot.length>waves.size()):
			parts.append("…")
		if i<2 or i>=2+skip:
			parts.append(Count.compact(waves[i]))
	return parts


# Keep the original arrow and the finishing group on one line.
static func shorten(parts: PackedStringArray) -> void:
	if parts.size()<=3:
		return
	if not parts.has("…"):
		parts[1] = "…"
	parts.remove_at(2 if parts[1]=="…" else 1)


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
	if int(run.peak) == 1 and int(run.shots)>0:
		var rate := float(run.hits) / float(run.shots)
		var average := "<0.01" if rate>0 and rate<0.01 else Count.compact(rate)
		var label := _translate("1 hit per shot") if average=="1" else _translate("%s hits per shot")%average
		return label+"    ·    "+_translate("Reached %s")%(_translate("G%d")%int(run.generation))
	var peak := Count.compact(run.peak)
	if int(run.peak) > int(run.previous_peak):
		return _translate("New record  ·  %s arrows hit together") % peak
	return _translate("%s arrows together  ·  Best %s") % [peak,Count.compact(run.previous_peak)]


static func performance(run: Dictionary) -> String:
	var rank := _translate("G%d") % int(run.generation) if run.hits>0 else "—"
	return _translate("%d shots\n%d arrow hits\nPeak generation  %s") % [int(run.shots),int(run.hits),rank]


static func endings(run: Dictionary) -> String:
	return _translate("No follow-up  %d\nTarget lost  %d\nExpired  %d\nBlocked  %d") % [int(run.failed), int(run.lost), int(run.expired), int(run.blocked)]


# A Spire best is the value of a single hit. The expedition ledger counts
# arrows instead. Mark the homecoming even if an older hunt is still saved.
static func hearthside_record(run: Dictionary, spire: Dictionary) -> String:
	if int(spire.get("ending",0))>Spire.SCENES.size() and Spire.N.valid(spire.get("best")):
		var best := Spire.reading(spire.best,spire.get("best_half",false))
		if best==Spire.goal("zero").label():
			return _translate("Iven · I wrote Graham’s number. Mira added “hot soup” in the margin.")
		return _translate("Iven · Past Graham’s number. I left a line for whatever comes next.")
	return town_note(run) if not run.is_empty() else ""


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
	return _translate("Iven · Your best is still %d arrows. I left a little room in the margin.") % int(run.previous_peak)


static func _translate(message: String) -> String:
	return String(TranslationServer.translate(message))
