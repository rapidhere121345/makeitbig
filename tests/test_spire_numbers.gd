extends SceneTree
const N := preload("res://src/systems/spire_number.gd")
const Damage := preload("res://src/systems/spire_damage.gd")
const Chain := preload("res://src/systems/spire_sequence.gd")
const Path := preload("res://src/systems/spire_path.gd")
var failed := 0

func verify(condition: bool, message: String) -> void:
	if not condition:
		failed += 1
		printerr("- ", message)

func _initialize() -> void:
	verify(N.expand(2,1,3,100000) == 8, "exponent")
	verify(N.expand(2,2,3,100000) == 16, "tower")
	verify(N.expand(2,3,3,100000) == 65536, "repeat a tower")
	verify(N.expand(3,2,3,N.TRIPLE) == N.process(2).tip, "finite H2")
	verify(N.expand(3,3,3,N.TRIPLE) == -1, "refuse an unsafe expansion")
	for i in range(1,10):
		verify(N.decimal(i).tip == N.expand(10,1,i,N.LIMIT), "integer witness")
	verify(N.tower(3).compare(N.decimal(10,2)) == 0, "decimal canonical form")
	verify(N.process(2).compare(N.decimal(12)) == 1 and N.process(2).compare(N.decimal(13)) == -1, "adjacent powers")
	verify(N.process(3).compare(N.tower(9000)) > 0, "order dominates reachable heights")
	var damage := Damage.new(N.decimal(100))
	for i in 9:
		damage.add(N.decimal(99))
	verify(not damage.won, "below 10^100")
	damage.add(N.decimal(99))
	verify(damage.won, "additive crossing")
	damage = Damage.new(N.process(4,64))
	var value: N = N.process(4)
	for i in range(1,64):
		verify(value.label() == "g%d" % i and value.compare(damage.target) < 0, "correct order operand")
		damage.add(value)
		value = value.as_order()
	verify(not damage.won, "all earlier terms below g64")
	damage.add(value,1)
	verify(not damage.won, "partial settlement")
	damage.add(value,1)
	verify(damage.won, "two partial settlements")
	damage = Damage.new(N.process(4,64))
	damage.add(N.process(5,64))
	verify(damage.won, "stronger non-reference solution")
	verify(N.valid(value.record()) and not N.valid([0,0,1,0]) and not N.valid([1,3,0,0]), "valid encodings")
	_test_sequence()
	print("PASS test_spire_numbers.gd" if failed == 0 else "FAIL spire numbers")
	quit(int(failed != 0))

func _test_sequence() -> void:
	var data := Path.fresh()
	verify(Path.valid(data) and not Path.change(data,"equip","crown"),"unearned circuit")
	data.wins = {"archive":1,"loom":1}
	for site in data.wins:
		for part in Path.REWARDS[site]:
			Path.grant(data,part)
	verify(Path.valid(data) and not Path.change(data,"study",""),"research needs a budget")
	data.study = 4
	verify(Path.change(data,"study","") and Path.change(data,"study","") and data.study == 0,"repeat hunts can fund fold")
	verify(Path.change(data,"equip","script") and data.kits[1][1]=="ink","independent kits")
	data.kits[1][0] = "crown"
	verify(not Path.valid(data),"reject mismatched slot")
	var run := Chain.new("zero",["steel","script","fold","crown","order","twin"],1.0)
	run.mark(1)
	run.dash(2)
	verify(run.sealed == null and run.retained == null and run.ledger.terms.is_empty(),"no free mark")
	for i in 3:
		run.contact(120.0,1,0,false,100,false)
	run.mark(3)
	run.dash(9)
	verify(run.ledger.peak_half and run.pending != null and run.retained.tip == N.TRIPLE,"split settlement")
	run.struck(11)
	run.advance(15)
	verify(run.pending == null and run.retained == null and run.ledger.peak_half and run.breaks == 1,"interrupt loses the delayed half")
	for i in 3:
		run.contact(120.0,1,0,false,100,false)
	run.mark(40)
	run.advance(41+run.window)
	run.dash(42+run.window)
	verify(run.breaks == 2 and run.ledger.peak_half,"expired transfer cannot execute")
	var fast := Chain.new("zero",["steel","script","fold","crown","surge","guard"],1.0)
	for i in 5:
		for j in 3:
			fast.contact(100.0,1,0,false,100,false)
		fast.mark(30*i)
		fast.dash(30*i+6)
	verify(fast.ledger.peak.record()==[0,0,2,5] and not fast.ledger.won,"delay routing for one additional fold")
