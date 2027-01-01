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

func _test_advice() -> void:
	var inactive := Chain.new("zero",Path.fresh().kits[0],1.)
	verify(inactive.diagnostic().begins_with("Land"),"start with an actual hit")
	inactive.contact(150.,1,0,false,140.,false)
	verify(inactive.diagnostic().contains("meter"),"help with the first charge")
	var kits := [
		["ink","release","open","height","carry Mark"],
		["script","release","open","height","27"],
		["script","fold","open","height","Crown"],
		["ink","echo","crown","height","tower"],
		["script","fold","crown","height","One ↑"],
		["script","fold","crown","order","gap"],
	]
	for scenario in kits:
		var kit := ["steel",scenario[0],scenario[1],scenario[2],scenario[3],"guard"]
		var run := Chain.new("zero",kit,1.)
		for i in 3:
			run.contact(500.,1,0,false,140.,false)
		run.mark(5)
		if scenario[1]!="release":
			verify(run.diagnostic().begins_with("Dash"),"explain how to release a sealed Mark")
		run.dash(10)
		var record := run.ledger.peak.record()
		verify(run.diagnostic().contains(scenario[4]),"diagnostic for "+str(kit))
		verify(run.ledger.peak.record()==record and run.loops==0,"no free operations from a forecast")
		if scenario[3]=="order":
			run.struck(14)
			run.struck(18)
			verify(run.diagnostic().contains("recharges"),"explain an interruption through the ward")


func _initialize() -> void:
	_test_advice()
	var book := Path.fresh()
	verify(Path.valid(book) and Path.best_run(book,"archive").is_empty(),"legacy kit without times")
	book.wins.archive = 1
	for reward in Path.REWARDS.archive:
		Path.grant(book,reward)
	var clear := {"id":"archive","tick":80,"breaks":1,"kit":book.kits[0].duplicate(),"won":true}
	Path.record_win(book,clear,false)
	clear.tick = 100
	clear.breaks = 0
	Path.record_win(book,clear,false)
	verify(Path.valid(book) and Path.best_run(book,"archive").tick == 80 and Path.best_run(book,"archive").clean,"achievements independent from speed")
	book.auto = true
	verify(not Path.change(book,"load_best","archive"),"no borrowed manual entry")
	Path.record_win(book,clear,true)
	verify(Path.best_run(book,"archive").tick == 100,"separate Auto best")
	book.records.archive.auto.kit[0] = "invalid"
	verify(not Path.valid(book),"unknown record parts rejected")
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
	var alt := data.duplicate(true)
	verify(Path.change(alt,"study","order") and alt.study == 2 and "order" in alt.owned,"choose a research part out of order")
	verify(not Path.change(alt,"study","order") and not Path.change(alt,"study","forged") and alt.study == 2,"reject repeat and unknown research")
	var sample := Chain.sample(["steel","script","fold","crown","order","guard"])
	verify(sample.size() == 5 and sample[2] == "g1" and sample[4] == "g3","bench uses the order path")
	verify(Chain.sample(["steel","ink","fold","crown","order","guard"]).is_empty(),"incompatible seal")
	verify(Chain.sample(data.kits[0]) == ["10^100","10^100","10^100","10^100","10^100"],"starter has no return")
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
	verify(run.diagnostic()=="Dash before the violet bar runs out.","an expired seal needs timing advice")
	verify(run.last_term=="" and not run.first_term.is_empty(),"drop stale cast without erasing record")
	var fast := Chain.new("zero",["steel","script","fold","crown","surge","guard"],1.0)
	for i in 5:
		for j in 3:
			fast.contact(100.0,1,0,false,100,false)
		fast.mark(30*i)
		fast.dash(30*i+6)
	verify(fast.ledger.peak.record()==[0,0,2,5] and not fast.ledger.won,"delay routing for one additional fold")
	verify(fast.current_returns()==4 and fast.loops==4,"first cast arms a return")
	fast.struck(131)
	verify(fast.current_returns()==4 and fast.retained!=null,"a ward preserves the streak")
	fast.struck(132)
	verify(fast.current_returns()==0 and fast.loops==4 and fast.ledger.peak.depth==2,"restart the active chain only")
