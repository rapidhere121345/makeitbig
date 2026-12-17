extends RefCounted
## All terms retained in units of half a hit. Different terms never
## overwrite one another. The ordinary damage path uses the same sum.
const Number := preload("res://src/systems/spire_number.gd")
var target: Number
var peak: Number = Number.decimal(0, 0)
var terms := {}
var coefficients := {}
var carries := {}
var won := false
var matching := 0
var peak_half := false

func _init(goal: Number) -> void:
	target = goal

func add(term: Number, halves := 2) -> void:
	if won or halves not in [1, 2]:
		return
	var key := term.label()
	terms[key] = term
	coefficients[key] = coefficients.get(key, 0) + halves
	if term.compare(peak) >= 0:
		peak = term
		peak_half = coefficients[key] == 1
	var comparison := term.compare(target)
	if comparison > 0:
		won = true
		return
	if target.layers == 1:
		# Exact decimal carries let ten 10^99 hits beat 10^100.
		var exponent := 0 if term.layers == 0 else term.tip
		var units := halves * (term.tip if term.layers == 0 else 1)
		while units > 0 and exponent < target.tip:
			units += int(carries.get(exponent, 0))
			carries[exponent] = units % 10
			units /= 10
			exponent += 1
		matching += units
	elif comparison == 0:
		matching += halves
	# For the other authored goals (10 ↑↑ 3 and above), adjacent
	# smaller reachable terms differ by far more than all contacts in
	# the finite fight. In particular a tip is strictly below 10^10.
	# No sum of those terms can supply even one missing half.
	won = matching >= 2

func ordinary(power: int, count: int) -> void:
	# Split the exact integer product into decimal places before carrying.
	var exponent := 0
	while count > 0:
		var amount := (count % 10) * power
		if amount > 0:
			var unit: Number = Number.decimal(exponent)
			var key := unit.label()
			terms[key] = unit
			coefficients[key] = coefficients.get(key,0) + amount * 2
			if target.layers == 1:
				var places := exponent
				var carry := amount * 2
				while carry > 0 and places < target.tip:
					carry += int(carries.get(places,0))
					carries[places] = carry % 10
					carry /= 10
					places += 1
				matching += carry
				won = matching >= 2
		count /= 10
		exponent += 1

func progress() -> float:
	if won:
		return 1.0
	if target.layers == 1:
		return (matching + int(carries.get(target.tip - 1, 0)) * 0.1 + int(carries.get(target.tip - 2, 0)) * 0.01) * 0.5
	return 0.5 * matching
