extends SceneTree
## A title is derived from the current roll. Moving the item or refining
## its tier does not change the words, rolling a new family does.
const Names := preload("res://src/localization/gear_names.gd")
const Model := preload("res://src/presentation/models/equipment_presentation_model.gd")
const Readable := preload("res://src/presentation/player_readable_build.gd")
const Locale := preload("res://src/localization/game_locale.gd")
const KeyWords := preload("res://src/presentation/facility/gear_word_key.gd")
const Inscriptions := preload("res://src/presentation/facility/inscriptions.gd")
const Exchange := preload("res://src/presentation/facility/chance_exchange.gd")
const Comparison := preload("res://src/presentation/equipment_comparison.gd")
const Traits := preload("res://src/presentation/facility/item_detail.gd")
const Socket := preload("res://src/presentation/equipment_backpack_grid.gd").ItemSocket
const Stats := preload("res://src/presentation/side_gear.gd")
const Assert := preload("res://tests/helpers/assert.gd")
var chinese := preload("res://src/localization/game_translation.gd").new()
var failures: Array[String] = []
var pairs := 0


func _initialize() -> void:
	Locale.acquire()
	var readable := Readable.new()
	var data = readable.item_registry
	_check_marks(data)
	var pigments := {}
	for key: String in data.affix_families:
		var sample := {"affixes":[{"family_id":key,"tier":1}]}
		var color: Color = Traits.item_traits(sample,data.affix_families).affixes[0].color
		Assert.expect(Traits.item_traits(sample,{key:true}).affixes[0].color==color and
			not pigments.has(color) and color.get_luminance()>0.60,"stable bright mark for "+key,failures)
		pigments[color] = true
	var model := Model.new(readable,data.base_items,data.affix_families)
	var names := {}
	var ascii := RegEx.new()
	ascii.compile("[a-zA-Z]")
	Locale.select("zh_CN")
	for base: String in data.base_items:
		var source: Dictionary = data.base_items[base]
		Assert.expect(base in Names.BASES and Names.BASES[base][0]==source.name,"catalog name "+base,failures)
		var families: Array[String] = []
		for key: String in data.affix_families:
			var family: Dictionary = data.affix_families[key]
			Assert.expect(key in Names.FAMILIES and Names.FAMILIES[key][0]==family.parameter and
				Names.STATS.has(family.parameter),"naming vocabulary "+key,failures)
			if source.slot in family.compatible_slots:
				families.append(key)
		var item := {"base_item_id":base,"affixes":[],"slot":source.slot}
		_check(model,item,names,ascii)
		for key in families:
			item.affixes = [{"family_id":key,"tier":1}]
			_check(model,item,names,ascii)
			for other in families:
				if other==key:
					continue
				item.affixes.append({"family_id":other,"tier":3})
				_check(model,item,names,ascii)
				item.affixes.pop_back()
	_pickup_rows(data)
	_check_readings(readable)
	_check_exchange(readable)
	_key_words(readable)
	_search(model)
	Locale.select("en")
	_key_words(readable)
	_search(model)
	Assert.expect(Stats.stat(data.modifier_for_affix("piercing_continuation",2))=="Chain Chance  +7 points" and
		Stats.stat(data.modifier_for_affix("critical_chance",1))=="Crit Chance  +8 points" and
		Stats.stat(data.modifier_for_affix("piercing_continuation",2),true)=="Chain Chance  +7 percentage points" and
		Stats.stat(data.modifier_for_affix("projectile_speed",1))=="Arrow Speed  +10%","points and percent are different",failures)
	Locale.release()
	if failures.is_empty():
		print("PASS test_gear_names.gd   ",pairs," distinct titles in each language")
	for issue in failures:
		printerr(issue)
	quit(0 if failures.is_empty() else 1)


func _pickup_rows(data) -> void:
	var face := Stats.Shell.data_font()
	var prior := Locale.current()
	for language in ["en","zh_CN"]:
		Locale.select(language)
		for key in Names.FAMILIES:
			var mods := [data.modifier_for_affix("turn_response",1),
				data.modifier_for_affix("piercing_continuation",2),data.modifier_for_affix(key,4)]
			var rows := Stats.pickup_lines({"modifiers":mods,"modifier":mods[0]},face)
			Assert.expect(rows.size()==3,"three rolls must survive the pickup "+key,failures)
			for i in rows.size():
				var line: Dictionary = rows[i]
				var stat_name := Locale.text(Names.STATS[mods[i].parameter])
				Assert.expect(line.icon!=null and line.text.begins_with(stat_name)
					and face.get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=236,
					"each pickup line fits beside the belt "+key+" "+language,failures)
	Locale.select(prior)


func _check_marks(data) -> void:
	var image := Socket.STAMPS.get_image()
	var faces := {}
	var regions := {}
	for key: String in data.affix_families:
		var face := ""
		for tier in range(1,5):
			var roll := {"affixes":[{"family_id":key,"tier":tier}]}
			var affix: Dictionary = Traits.item_traits(roll,data.affix_families).affixes[0]
			var region := Rect2i(Socket.mark_region(affix))
			var identity := "%s tier %d" % [key,tier]
			Assert.expect(affix.parameter==data.modifier_for_affix(key,tier).parameter and
				region.size==Vector2i(16,16) and not regions.has(region),"unambiguous socket "+identity,failures)
			if not region.has_area():
				continue
			regions[region] = true
			var cut := image.get_region(region)
			var symbol := cut.get_region(Rect2i(0,0,16,12)).get_data().hex_encode()
			if tier==1:
				face = symbol
				Assert.expect(not faces.has(face),"distinct symbol "+key,failures)
				faces[face] = true
			Assert.expect(face==symbol,"changing tier changed the symbol for "+identity,failures)
			for i in 4:
				var lit := cut.get_pixel(1+i*4,14).get_luminance()>0.4
				Assert.expect(lit==(i<tier),"wrong tier dots on "+identity,failures)
	Assert.expect(faces.size()==8 and regions.size()==32 and not Socket.mark_region({"tier":1}).has_area()
		and not Socket.mark_region({"tier":5,"parameter":"p"}).has_area(),"unknown roll borrowed a symbol",failures)


func _check(model: Model, item: Dictionary, names: Dictionary, ascii: RegEx) -> void:
	var snapshot := item.duplicate(true)
	var name := model.display_name(item)
	var zh := Locale.text(name)
	Assert.expect(not name.is_empty() and not name.contains("_") and not zh.is_empty() and ascii.search(zh)==null,
		"untranslated or empty title "+name+" / "+zh,failures)
	Assert.expect(name not in names and zh not in names,"duplicate "+name+" / "+zh,failures)
	names[name] = true
	names[zh] = true
	var face := Stats.Shell.data_font()
	for title: String in [name,zh]:
		var size := Stats.pickup_size(face,title)
		Assert.expect(size>=18 and size<=21 and
			face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=260,
			"pickup title must clear the six-skill bar "+title,failures)
	pairs += 1
	var refined := item.duplicate(true)
	for affix: Dictionary in refined.affixes:
		affix.tier = 4
	Assert.expect(name==model.display_name(refined) and item==snapshot,"tier changed title "+name,failures)
	Assert.expect(Locale.text("Equip and Apply · "+name).contains(zh),"nested name "+name,failures)


func _key_words(readable: Readable) -> void:
	var key := KeyWords.new()
	var face := Stats.Shell.data_font()
	var data = readable.item_registry
	for family: String in Names.FAMILIES:
		var stat: String = Locale.text(Names.STATS[Names.FAMILIES[family][0]])
		for slot in [2,3]:
			var term := Locale.text(Names.affix_label(family,slot))
			Assert.expect(term=="%d · %s"%[slot+1,Locale.text(Names.FAMILIES[family][1])]
				and face.get_string_size(term,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=130,
				"extra keyword and forge position "+term,failures)
		for tier in range(1,5):
			var mod: Dictionary = data.modifier_for_affix(family,tier)
			var amount := Inscriptions.amount(mod)
			for slot in 2:
				var word := Locale.text(Names.affix_word(family,slot))
				var required := face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
				required += face.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
				Assert.expect(required<=151 and face.get_string_size(stat,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=131,
					"bag key must fit "+word+" "+amount,failures)
				var total := required+face.get_string_size(stat,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
				Assert.expect(total+20<=260,"comparison must fit "+word+" "+stat+" "+amount,failures)
	var item := {"base_item_id":"ashwood_longbow","affixes":[
		{"family_id":"turn_response","tier":3},{"family_id":"critical_chance","tier":2},
		{"family_id":"piercing_continuation","tier":1}]}
	key.present(item,readable,Traits.item_traits(item,data.affix_families))
	var lines := key.accessibility_name.split("\n")
	Assert.expect(lines.size()==2 and lines[0].contains(Locale.text("Agile")) and lines[0].contains(Locale.text("Turn Time"))
		and lines[1].contains(Locale.text("of Focus")) and lines[1].contains(Locale.text("Crit Chance")),
		"prefix and suffix match the inspected item",failures)
	item.affixes.append({"family_id":"carrier_power","tier":4})
	key.present(item,readable,Traits.item_traits(item,data.affix_families),4)
	key.size = Vector2(158,100)
	Assert.expect(key.visible_rolls()==4,"every searchable bonus fits below a paged bag",failures)
	key.show_capacity(true)
	Assert.expect(key.visible_rolls()==0,"do not duplicate a full side by side comparison",failures)
	lines = key.accessibility_name.split("\n")
	Assert.expect(lines.size()==5 and lines[0].contains("4 / 4")
		and lines[3].begins_with("3 · "+Locale.text("Echoing")) and lines[3].contains(Locale.text("Chain Chance"))
		and lines[4].begins_with("4 · "+Locale.text("Mighty")) and lines[4].contains(Locale.text("Damage"))
		and Names.affix_word("carrier_power",3).is_empty(),"extra rows match the forge without renaming the item",failures)
	key.present({},readable,{})
	Assert.expect(key.accessibility_name.is_empty(),"filters do not leave an old key behind",failures)
	key.free()


func _check_exchange(readable: Readable) -> void:
	var worn := {"base_item_id":"piercer_gloves","slot":"gloves","instance_id":"old","affixes":[]}
	var bag := {"base_item_id":"turnfeather_gloves","slot":"gloves","instance_id":"new","affixes":[
		{"family_id":"turn_response","tier":1},{"family_id":"piercing_continuation","tier":2}]}
	var snapshot := {"inventory_equipment":[worn,bag],"active_build":{"equipped_item_ids":{"gloves":"old"}},
		"resolved_build":{"final_parameters":{"p":0.31,"critical_chance":0.0}}}
	var preview := {"ok":true,"final_parameters":{"p":0.32,"critical_chance":0.0}}
	var current: Dictionary = snapshot.resolved_build.final_parameters
	var rows := Exchange.rows(snapshot,bag,preview,readable)
	Assert.expect(rows.size()==1 and rows.p.worn=="+6 points" and rows.p.bag=="+7 points" and
		rows.p.totals=="31%  →  32%","chance bonuses explain the one point gain",failures)
	var hint: String = Exchange.hints(rows).get("p","")
	Assert.expect(hint.contains(Locale.text("Worn")) and hint.contains(Locale.text("+6 points")) and
		not hint.contains("points"),"gear contributions in local language",failures)
	for sign in [1,-1]:
		var delta: String = Comparison.comparison_rows(current,{"p":current.p+0.01*sign})[0].delta_text
		var unit := "+" if sign==1 else "−"
		Assert.expect(delta==unit+"1 percentage point" and Locale.text(delta)==Locale.text(unit+"1 point")
			and Locale.text(delta)!=delta,"single percentage point",failures)
	Assert.expect(Exchange.rows(snapshot,worn,preview,readable).is_empty() and
		Exchange.rows(snapshot,bag,{"ok":false,"final_parameters":preview.final_parameters},readable).is_empty() and
		Exchange.rows(snapshot,bag,{},readable).is_empty() and
		Exchange.rows(snapshot,bag,{"final_parameters":{"p":NAN}},readable).is_empty(),
		"only show valid swaps",failures)
	bag.base_item_id = "piercer_gloves"
	bag.affixes.append({"family_id":"critical_chance","tier":1})
	worn.affixes = [{"family_id":"critical_chance","tier":2}]
	current.critical_chance = 1.0
	preview.final_parameters = {"p":0.38,"critical_chance":1.0}
	rows = Exchange.rows(snapshot,bag,preview,readable)
	Assert.expect(rows.size()==2 and rows.p.bag=="+13 points" and rows.critical_chance.worn=="+12 points"
		and rows.critical_chance.bag=="+8 points" and rows.critical_chance.totals=="100%  →  100%"
		and is_zero_approx(rows.critical_chance.change),"stack whole items and trust resolver caps",failures)
	snapshot.forecast_view = {}
	Assert.expect(Exchange.rows(snapshot,bag,preview,readable).is_empty(),"forge outcomes are hypothetical",failures)


func _check_readings(readable: Readable) -> void:
	var turn: Dictionary = Comparison.comparison_rows({"turn":0.1456},{"turn":0.1424})[0]
	Assert.expect(turn.before_text=="0.1456s" and turn.after_text=="↓ 0.1424s" and turn.delta_text=="Faster 0.0032s",
		"one small turn roll must not read as a zero second change",failures)
	Assert.expect(Locale.text("−6 points")==Locale.text("%s percentage points")%"−6" and
		Locale.text("+7 points")==Locale.text("%s percentage points")%"+7",
		"chance change translates to percentage points",failures)
	var text := Inscriptions.new()
	var subject := {"base_item_id":"ashwood_longbow","affixes":[]}
	for family: String in Names.FAMILIES:
		var parameter: String = Names.FAMILIES[family][0]
		var help: String = Names.HINTS[parameter]
		var rolls := [{"family_id":family,"tier":2}]
		var slots: Array = readable.item_registry.affix_families[family].compatible_slots
		subject.base_item_id = "ashwood_longbow" if "main_hand" in slots else "turnfeather_gloves"
		# A second roll changes the forecast note while the prefix stays put.
		if family!="projectile_speed":
			rolls.push_front({"family_id":"projectile_speed","tier":1})
		subject.affixes = rolls
		text.present(subject,readable,{})
		Assert.expect(text.reading().begins_with(Names.HINTS.v),"primary affix note "+family,failures)
		var shown := text.reading(family)
		Assert.expect(shown.begins_with(help) and Locale.text(shown).begins_with(chinese.render(help))
			and chinese.render(help)!=help,"forecast affix note "+family,failures)
		if family=="piercing_continuation":
			Assert.expect(shown.contains("20% chance plus 7 percentage points gives 27%") and Locale.text(shown).contains("27%")
				and not Locale.text(shown).contains("pp"),"translated percentage point example",failures)
	subject.base_item_id = "ashwood_longbow"
	subject.affixes = []
	text.present(subject,readable,{})
	Assert.expect(text.reading()==Names.HINTS.damage,"plain bow retained a previous roll",failures)
	text.free()


func _search(model: Model) -> void:
	var bow := {"base_item_id":"ashwood_longbow","slot":"main_hand","affixes":[
		{"family_id":"critical_chance","tier":2},{"family_id":"seeking_distance","tier":1},
		{"family_id":"projectile_speed","tier":2},{"family_id":"piercing_continuation","tier":3}]}
	var other := {"base_item_id":"swift_recurve_bow","slot":"main_hand","affixes":[]}
	var items: Array[Dictionary] = [bow,other]
	_check_word_boundaries(model,bow,other)
	var reversed := bow.duplicate(true)
	reversed.affixes = [bow.affixes[1],bow.affixes[0]]
	var same := bow.duplicate(true)
	same.affixes[0].tier = 4
	var pair: Array[Dictionary] = [reversed,bow,same]
	for name_text: String in ["Keen  Ash Longbow OF REACH",chinese.render("Keen Ash Longbow of Reach")]:
		var matches := model.filter_sort(pair,{"keyword":name_text})
		Assert.expect(matches.size()==2 and bow in matches and same in matches and reversed not in matches,
			"full names preserve order across tiers "+name_text,failures)
	for search: String in ["Keen + Ash Longbow + of Reach","reach + focus"]:
		Assert.expect(model.filter_sort(pair,{"keyword":search}).size()==3,"stat pairs match either order "+search,failures)
	Assert.expect(model.display_name(bow)=="Keen Ash Longbow of Reach","wrong title order",failures)
	for words: String in ["Keen", "reach + bow", "of Focus", "precision", "Echoing + speed", "of Echoes", chinese.render("of Echoes"), "Chain Chance", "crit speed", "continuation", chinese.render("Keen")+" "+chinese.render("Range"), chinese.render("Crit Chance"), chinese.render("Chain Chance")]:
		Assert.expect(model.filter_sort(items,{"keyword":words})==[bow],"search "+words,failures)
	Assert.expect(model.filter_sort(items,{"family":"seeking_distance","min_tier":2}).is_empty(),
		"higher unrelated stat qualified tier I range",failures)
	Assert.expect(model.filter_sort(items,{"family":"piercing_continuation","min_tier":3})==[bow],
		"fourth stat did not qualify for tier filter",failures)
	for alias: String in ["Gale Recurve","Swiftstring Recurve",chinese.render("Swiftstring Recurve"),chinese.render("Gale Recurve")]:
		Assert.expect(model.filter_sort(items,{"keyword":alias})==[other],"alias "+alias,failures)
	var replacement := bow.duplicate(true)
	replacement.affixes[1].family_id = "turn_response"
	Assert.expect(model.display_name(replacement)=="Keen Ash Longbow of Agility","rewritten suffix",failures)
	replacement.name = "A keepsake"
	Assert.expect(model.display_name(replacement)=="A keepsake","explicit name replaced",failures)

# An exact label describes a single bonus. A partial query can still
# find a name, and + joins independent criteria.
func _check_word_boundaries(model: Model, bow: Dictionary, recurve: Dictionary) -> void:
	var turns := {"base_item_id":"turnfeather_gloves","slot":"gloves","affixes":[
		{"family_id":"turn_response","tier":1}]}
	var timer := {"base_item_id":"hawk_eye_ring","slot":"ring_1","affixes":[
		{"family_id":"turn_response","tier":1},{"family_id":"projectile_lifetime","tier":2}]}
	var life := {"base_item_id":"piercer_gloves","slot":"gloves","affixes":[
		{"family_id":"maximum_health","tier":1}]}
	var quiver := {"base_item_id":"lineage_quiver","slot":"off_hand","affixes":[]}
	var other := {"base_item_id":"farwatch_quiver","slot":"off_hand","affixes":[
		{"family_id":"projectile_lifetime","tier":2}]}
	var sample: Array[Dictionary] = [bow,recurve,turns,timer,life,quiver,other]
	for test: Array in [
		["Ring",timer],["ring + of Time",timer],["turn time + ring",timer],
		["life",life],["Gloves + life",life],["gloves + chain chance",life],
		["Swift",bow],["of Speed",bow],["lineage quiver",quiver],
		["Gale Rec",recurve],["swiftst",recurve],["Ech",bow],
		[chinese.render("Bow")+"＋"+chinese.render("of Echoes"),bow],
	]:
		Assert.expect(model.filter_sort(sample,{"keyword":test[0]})==[test[1]],"precise search "+test[0],failures)
	var duration := model.filter_sort(sample,{"keyword":"of   Time"})
	Assert.expect(duration.size()==2 and timer in duration and other in duration,
		"of Time matched Turn Time or an innate base modifier",failures)
	var continuation := model.filter_sort(sample,{"keyword":"Chain Chance"})
	Assert.expect(continuation.size()==2 and bow in continuation and life in continuation,
		"Chain Duration and Crit Chance should not qualify as Chain Chance",failures)
