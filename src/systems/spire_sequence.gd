extends RefCounted
## One fight owns these receipts. Only the summary and a measured peak
## cross the save boundary. No historical result is a combat input.
const Path := preload("res://src/systems/spire_path.gd")
const N := preload("res://src/systems/spire_number.gd")
const Ledger := preload("res://src/systems/spire_damage.gd")
var id: String
var kit: Array
var ledger: Ledger
var charge := 0
var beats := 0
var first_term := ""
var contacts := 0
var loops := 0
var breaks := 0
var retained: N
var sealed: N
var pending: N
var due := 0
var deadline := 0
var dash_target := 0
var ward_until := 0
var last_notice := ""
var last_term := ""
var notice_tick := -100
var limit: int
var window: int
var silence_until := 0
var folds := 0

func _init(road: String, slots: Array, lifetime: float) -> void:
	id = road
	kit = slots.duplicate()
	ledger = Ledger.new(Path.goal(id))
	limit = Path.ROUTES[id][3]
	window = roundi(lifetime * 3.0) + (12 if "spring" in kit else 72)

func pattern() -> bool:
	return kit[1] != "ink"

func cost() -> int:
	if pattern():
		return 42 if "prism" in kit else 30
	return 100 if "release" in kit or retained == null else 10

func ready() -> bool:
	return charge >= cost() and (not pattern() or beats >= 3)

func contact(amount: float, count: int, generation: int, critical: bool, speed: float, moving: bool) -> void:
	# Each group makes one contact. Branch mass contributes its binary
	# length, computed without a floating logarithm.
	var weight := 0
	while count > 1:
		weight += 1
		count >>= 1
	var gain := maxi(1, floori(amount / 10.0))
	match kit[0]:
		"feather": gain = floori(speed / 44.0) + (6 if moving else 0)
		"glass": gain = gain * 3 if critical else maxi(1, gain - 3)
		"fork": gain = 10 + generation * 3 + weight * 2
	charge += gain + weight
	contacts += 1
	beats += 2 if critical and kit[1] == "prism" else 1

func advance(tick: int) -> void:
	if pending != null and tick >= due:
		ledger.add(pending,1)
		pending = null
	if (retained != null or sealed != null) and tick > deadline:
		_interrupt(tick, "Return expired")

func can_mark(tick: int) -> bool:
	return ready() and sealed == null and pending == null and tick >= silence_until

func mark(tick: int) -> void:
	if not can_mark(tick):
		return
	# The pattern seal groups three verified beats and hands one
	# exponentiation of three by three to the successor.
	if pattern():
		sealed = N.process(1)
		beats = 0
		charge = 0
	else:
		sealed = N.decimal(charge) if retained == null else retained.exponentiate()
		charge = 0
		beats = 0
	deadline = tick + window
	if kit[2] == "release":
		_pay(sealed,tick)
		sealed = null

func dash(tick: int) -> void:
	dash_target = 0
	if sealed == null or tick > deadline:
		return
	var paid: N
	if kit[2] == "echo" and not pattern():
		paid = sealed.exponentiate()
	elif kit[2] == "echo" and pattern() and kit[4] == "order":
		# Echo can route the pattern value directly into the order.
		paid = N.process(sealed.tip) if retained == null else retained.as_order()
	elif kit[2] == "fold" and pattern():
		# Each completed fold repeats the previous operation. The first
		# turns powers into towers. Later the routing Law can send a
		# completed expression itself into the order parameter.
		var required := 4 if kit[4] == "surge" else 3
		if retained != null and kit[4] != "height" and folds >= required:
			paid = retained.as_order()
		else:
			var source: N = sealed if retained == null else retained
			paid = source.fold()
	else:
		_interrupt(tick, "Seal and Dash do not match")
		return
	folds += 1
	if retained != null:
		loops += 1
	sealed = null
	retained = paid if kit[3] == "crown" else null
	deadline = tick + window
	_pay(paid,tick)

func _pay(result: N, tick: int) -> void:
	last_term = result.label()
	if first_term == "":
		first_term = last_term
	last_notice = ""
	notice_tick = tick
	if kit[5] == "twin":
		ledger.add(result,1)
		pending = result
		due = tick + 6
	else:
		ledger.add(result)

func struck(tick: int) -> void:
	if "guard" in kit and tick >= ward_until:
		ward_until = tick + 120
		last_notice = "Ward held"
		notice_tick = tick
		return
	silence_until = tick + 17
	charge /= 2
	beats = 0
	_interrupt(tick,"Sequence broken")

func _interrupt(tick: int, reason: String) -> void:
	# An unsettled split loses its second half. Already landed damage stays.
	retained = null
	sealed = null
	pending = null
	dash_target = 0
	folds = 0
	breaks += 1
	last_notice = reason
	notice_tick = tick

func diagnostic() -> String:
	if ledger.won:
		return "Victory"
	if contacts == 0:
		return "Land Piercing Arrow first."
	if kit[2] != "release" and (kit[2] == "fold") != pattern() and not (pattern() and kit[4] == "order"):
		return "Seal and Dash do not match"
	if breaks > 0:
		return "Dodge the pulses or fit a ward."
	if kit[2] == "release":
		return "Equip a step to carry Mark into Dash."
	if kit[3] == "open":
		return "The return path is open."
	if not pattern():
		return "A taller tower cannot raise the order."
	if kit[4] == "height":
		return "Route the result into the order."
	return "Keep firing and shorten the gap between returns."

func report(tick: int) -> Dictionary:
	return {"id":id, "loops":loops,"breaks":breaks,"tick":tick,"peak":ledger.peak.record(),"half":ledger.peak_half,
		"first":first_term,"kit":kit.duplicate(),"charge":charge,"contacts":contacts,"won":ledger.won,"note":diagnostic()}
