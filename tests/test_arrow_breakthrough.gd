extends SceneTree

const Ledger := preload("res://src/game/application/arrow_ledger.gd")
const Notes := preload("res://src/presentation/arrow_notes.gd")
const Reports := preload("res://src/systems/training_report_builder.gd")
const Resolver := preload("res://src/systems/build_resolver.gd")
const Counts := preload("res://src/presentation/count_text.gd")
const Estimate := preload("res://src/presentation/shot_estimate.gd")
const Comparison := preload("res://src/presentation/equipment_comparison.gd")
const Locale := preload("res://src/localization/game_locale.gd")

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _run() -> void:
	var resolved := Resolver.new().resolve_fixture("calibration_convergent")
	var snapshot := resolved.duplicate(true)
	var baseline := Reports.experiment(resolved, false, false, false)
	var changed := Reports.experiment(resolved, true, false, false)
	var combined := Reports.experiment(resolved, true, true, true)
	_expect(is_equal_approx(baseline.ratio, 0.98) and is_equal_approx(changed.ratio, 1.02), "cross the boundary")
	_expect(combined.turns > changed.turns and combined.expected != changed.expected, "speed and lifetime change the outcome")
	_expect(snapshot == resolved, "experiment mutated the underlying build")
	var disconnected := resolved.duplicate(true)
	disconnected.connected_interfaces = ["breedable_event"]
	_expect(is_equal_approx(Reports.experiment(disconnected, true, false, false).ratio, 0.51), "missing mark was ignored")

	var comparison := Comparison.new()
	comparison.present(resolved.final_parameters, resolved.final_parameters, "When Equipped",
		{"R": 0.98, "generation_count": 80}, {"R": 1.02, "generation_count": 77})
	_expect(comparison.get_child_count() == 12 and comparison.get_child(6).text == "1.02", "growth preview missing")
	var first := {"R":0.98,"total_events":{"layer":0,"magnitude":42.5144947476205}}
	var second := {"R":1.04,"total_events":{"layer":0,"magnitude":972.869854281914}}
	var gain := Estimate.change(first,second)
	_expect(gain.before=="42.51" and gain.after=="972.87" and gain.delta=="×22.88","self-found shot estimates")
	_expect(Estimate.change(second,first).delta=="÷22.88","reversing the comparison")
	_expect(Estimate.change(first,first).is_empty() and Estimate.change(first,{}).is_empty(),"invented totals")
	var large := {"total_events":{"layer":1,"magnitude":600.0}}
	var larger := {"total_events":{"layer":1,"magnitude":602.0}}
	_expect(Estimate.change(large,larger).delta=="×100","large estimates lost their ratio")
	comparison.present(resolved.final_parameters,resolved.final_parameters,"When Equipped",first,second)
	var estimate := comparison.get_node_or_null("EstimatedHits") as Label
	_expect(estimate and estimate.text=="Est. hits per shot" and comparison.get_child(-1).text=="×22.88",
		"comparison did not distinguish the full-range estimate from landed hits")
	comparison.free()

	var a := {"shots": 9, "hits": 30, "peak": 8, "generation": 5, "expired": 1, "lost": 2, "blocked": 1, "failed": 5}
	var b := {"shots": 7, "hits": 21, "peak": 16, "generation": 4, "expired": 0, "lost": 1, "blocked": 0, "failed": 6}
	var result := {"expedition": true, "outcome": "victory", "room_results": [{"arrow_trace": a}, {"arrow_trace": b}]}
	Ledger.attach(result, {})
	var run := Notes.readings(result)
	_expect(run == {"shots": 16, "hits": 51, "peak": 16, "generation": 5, "expired": 1, "lost": 3, "blocked": 1, "failed": 11, "previous_peak": 0}, "aggregation across the expedition")
	_expect(Ledger.record(result) == 16, "landed record")
	var next := {"expedition": true, "outcome": "defeat", "room_results": [{"arrow_trace": a}]}
	Ledger.attach(next, JSON.parse_string(JSON.stringify(result)))
	_expect(next.arrow_record == 16 and next.arrow_run.previous_peak == 16, "lost record on retry")
	var classic := {"outcome": "victory"}
	Ledger.attach(classic, next)
	_expect(Ledger.record(classic) == 16 and Notes.readings(classic).is_empty(), "classic result confused with side-view evidence")
	_expect(Notes.readings({"arrow_run":{"peak": 999}}).is_empty(), "partial evidence")
	var missing := {"expedition": true, "outcome": "victory", "room_results": [{"arrow_trace": a}, {}]}
	Ledger.attach(missing, {})
	_expect(Notes.readings(missing).is_empty(), "partial run was counted")
	Locale.install()
	Locale.select("en")
	_expect(Counts.compact(44946885.0)=="44.95M" and Counts.compact(19612.0)=="19,612","familiar English units")
	_expect(Counts.compact(999999999.0)=="1B" and Counts.compact(99999999999999980.0)=="1e17","carry across large units")
	_expect(Counts.estimate(BigValue.from_power10(600.0))=="1e600","layered estimate lost its exponent")
	_expect(Counts.estimate(BigValue.from_float(44946885.92),true)=="44,946,885.92","precise estimate grouping")
	var single := {"hits":231,"shots":178,"peak":1,"generation":4,"previous_peak":1}
	_expect(Notes.headline(single)=="1.3 hits per shot    ·    Reached G4","plain shot impact on the first road")
	single.hits = 1
	single.shots = 310
	_expect(Notes.headline(single).begins_with("<0.01 hits per shot"),"a rare hit must not display as zero")
	_expect(Notes.headline(run).contains("16") and Notes.town_note(run).contains("16"), "new record feedback")
	var home := {"ending":6,"best":[0,0,64,4],"best_half":false}
	_expect(Notes.hearthside_record(run,{}).contains("16") and
		Notes.hearthside_record(run,home).contains("Graham’s number"),"distinguish expedition arrows from a Spire hit")
	home.best = [0,0,64,27]
	home.best_half = true
	_expect(Notes.hearthside_record({},home).contains("Past Graham"),"a larger split hit")
	Locale.select("zh_CN")
	_expect(not Notes.hearthside_record({},home).contains("Graham"),"translated homecoming")
	_expect(Counts.compact(44946885.0)==Locale.text("%s × 10,000")%"4495" and Counts.compact(99999999.0)==Locale.text("%s × 100,000,000")%"1","localized ten-thousand units")
	_expect(not Notes.headline(run).contains("record") and not Notes.town_note(run).contains("Iven"), "localized notes")
	Locale.shutdown()
	for error in failures:
		printerr(error)
	print("PASS test_arrow_breakthrough" if failures.is_empty() else "FAIL test_arrow_breakthrough")
	quit(0 if failures.is_empty() else 1)
