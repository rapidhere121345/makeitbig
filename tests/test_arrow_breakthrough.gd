extends SceneTree

const Ledger := preload("res://src/game/application/arrow_ledger.gd")
const Notes := preload("res://src/presentation/arrow_notes.gd")
const Reports := preload("res://src/systems/training_report_builder.gd")
const Resolver := preload("res://src/systems/build_resolver.gd")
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
	_expect(Notes.headline(run).contains("16") and Notes.town_note(run).contains("16"), "new record feedback")
	Locale.select("zh_CN")
	_expect(not Notes.headline(run).contains("record") and not Notes.town_note(run).contains("Iven"), "localized notes")
	Locale.shutdown()
	for error in failures:
		printerr(error)
	print("PASS test_arrow_breakthrough" if failures.is_empty() else "FAIL test_arrow_breakthrough")
	quit(0 if failures.is_empty() else 1)
