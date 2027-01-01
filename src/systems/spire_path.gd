extends RefCounted
## Chapter equipment is separate from ordinary affixes. Each technique
## changes one aspect of an existing skill. The Crown only closes the path.
const N := preload("res://src/systems/spire_number.gd")
const ROADS := ["archive","loom","kiln","vault","gauge","zero"]
const ROUTES := {
	"archive":["Twin-Seal Archive","Twin-Seal Archivist","river_crossing",1200,"Build 100 charge. Mark raises ten to that power."],
	"loom":["Threefold Loom","Threefold Weaver","ruined_village",1500,"Cast Mark, then Dash to stack a second power of ten."],
	"kiln":["Return Kiln","Keeper of Embers","quarry_pass",1800,"Keep the tower growing. Return each Dash through the Crown."],
	"vault":["Echo Vault","Keeper of Echoes","snowbound_road",2100,"Seal three hits, then fold the pattern twice."],
	"gauge":["Sealed Height Gauge","The Last Measure","river_crossing",2400,"Keep your chain intact for a third fold."],
	"zero":["Silent Spire","Spire Zero","colossus_approach",5400,"Let each answer set the number of ↑ signs in the next cast."],
}
const SOCKETS := ["Piercing Arrow","Hunter's Mark","Dash","Crown","Return path","Ward"]
const PARTS := [
	["steel","feather","glass","fork"],
	["ink","script","prism"],
	["release","echo","fold"],
	["open","crown"],
	["height","order","surge"],
	["guard","spring","twin"]
]
const NAMES := {
	"steel":["Iron nock","Hits build charge based on arrow damage."],
	"feather":["Gale nock","Faster arrows build more charge. +6 while moving."],
	"glass":["Glass nock","Triple base charge on crits. Other hits lose up to 3."],
	"fork":["Branch nock","+3 charge per generation. Larger groups add more."],
	"ink":["Ember seal","Mark raises ten to the power of your charge."],
	"script":["Pattern seal","30 charge and 3 beats seal 27. Each group adds 1 beat."],
	"prism":["Prism seal","42 charge and 3 beats. A critical group adds 2 beats."],
	"release":["Loose string","Mark hits at once. No Dash or return."],
	"echo":["Echo step","Stack powers of ten, or use a pattern with Turning path."],
	"fold":["Fold step","Each fold adds one ↑ between the two threes."],
	"open":["Open circuit","Each result ends the chain."],
	"crown":["Crown of Return","Use the last Dash result in your next cast."],
	"height":["Straight path","Keep adding one ↑ with each return."],
	"order":["Turning path","Fold 3 times. Then each result sets the next ↑ count."],
	"surge":["Long path","Fold 4 times. Then each result sets the next ↑ count."],
	"guard":["Woven ward","Absorb one interruption every four seconds."],
	"spring":["Quick clasp","Dash cooldown −0.3 s. Return window −2 s."],
	"twin":["Split clasp","Deal half now and half after 0.2 s."],
}
const REWARDS := {
	"archive":["echo","glass"], "loom":["crown","spring"], "kiln":["script","fold"],
	"vault":["prism","fork"], "gauge":["order","surge"], "zero":["twin"],
}
const FINDS := {
	"side_targeted_equipment":"glass", "side_affix_and_law_tallies":"fork",
	"stonechannel_ironfall":"twin", "stonechannel_prism":"prism"
}
const BEYOND := "You passed Graham’s number. Iven closes his ledger. The Flow-Regulating Socket is safe to remove."
const SCENES := [
	["The Silent Spire","You reached Graham’s number. Iven closes his ledger. The Flow-Regulating Socket is safe to remove.","Wanderer  ·  This one can come with us.","Take the socket"],
	["Beyond the scale","Discernible scale  ·  TREE(3)\nCorresponding entity  ·  Unknown","Another response lies beyond the last mark.","Go home"],
	["The outer stretch","Oren matches the socket to the template. Mira opens one valve. Leia checks the seam twice.","Iven  ·  Outer section tested. Inner section unopened.","Enter Hearth Hall"],
	["A seat by the door","Leia moves the stool back to the door. Taren sets down his pack. Mira finally sits.","Taren  ·  What was really up there?\nWanderer  ·  I don't know.","Sit down"],
	["Hearthside","The wind still blows under the door. This time the bowl is hot.","Mira  ·  It's warm enough to sit here now. Come and eat.","Keep playing"],
]
const LINES := {
	"archive":"Iven  ·  The first seal worked. What could take its result?",
	"loom":"Oren  ·  The crown closes a path. You still have to walk it.",
	"kiln":"Leia  ·  Each time it comes back, the light reaches another window.",
	"vault":"Iven  ·  The whole sequence went into the next step.",
	"gauge":"Mira  ·  Bring back what we can use. Leave the rest sealed.",
	"zero":"Leia  ·  The stool is back by the door.",
}

static func goal(id: String) -> N:
	match id:
		"archive": return N.decimal(100)
		"loom": return N.tower(3)
		"kiln": return N.tower(10)
		"vault": return N.process(3)
		"gauge": return N.process(4)
		"zero": return N.process(4,64)
	return null

static func fresh() -> Dictionary:
	var first := ["steel","ink","release","open","height","guard"]
	return {"wins":{}, "owned":first + ["feather"], "kits":[first,first.duplicate()],
		"active":0, "auto":false, "best":[0,0,0,0],"best_half":false, "ending":0, "last":{}, "study":0}

static func reading(value: Array, half: bool) -> String:
	return N.restore(value).label() + (" / 2" if half else "")

static func state(profile: Dictionary) -> Dictionary:
	return profile.spire.duplicate(true) if profile.has("spire") else fresh()

static func available(data: Dictionary, id: String) -> bool:
	var i := ROADS.find(id)
	return i == 0 or (i > 0 and data.wins.has(ROADS[i-1])) or (id == "zero" and data.wins.has("loom"))

static func grant(data: Dictionary, id: String) -> void:
	if id not in data.owned:
		data.owned.append(id)

static func road_drop(profile: Dictionary, id: String) -> void:
	if not profile.immortality.unlocked or not FINDS.has(id):
		return
	var data := state(profile)
	grant(data, FINDS[id])
	data.study += 1
	profile.spire = data

static func research_options(data: Dictionary) -> Array[String]:
	var options: Array[String] = []
	if data.wins.has("loom"):
		for id in ["script","fold","prism","twin","order","surge"]:
			if id not in data.owned:
				options.append(id)
	return options


static func discovery(data: Dictionary) -> String:
	var options := research_options(data)
	return options[0] if not options.is_empty() else ""

# Optional records keep older saves valid. Only completed runs enter this table.
static func best_run(data: Dictionary, id: String) -> Dictionary:
	return data.get("records",{}).get(id,{}).get("auto" if data.auto else "manual",{})

static func record_win(data: Dictionary, report: Dictionary, automatic: bool) -> void:
	if not report.won or report.tick <= 0:
		return
	var modes: Dictionary = data.get_or_add("records",{}).get_or_add(report.id,{})
	var entry: Dictionary = modes.get_or_add("auto" if automatic else "manual",{
		"kit":report.kit.duplicate(), "tick":report.tick, "clean":false, "alternate":false})
	entry.clean = entry.clean or report.breaks == 0
	for i in [1,2,4]:
		if entry.kit[i] != report.kit[i]:
			entry.alternate = true
	if report.tick < entry.tick:
		entry.tick = report.tick
		entry.kit = report.kit.duplicate()

static func _valid_records(data: Dictionary) -> bool:
	var records = data.get("records",{})
	if not records is Dictionary:
		return false
	for id in records:
		if not data.wins.has(id) or not records[id] is Dictionary:
			return false
		for mode in records[id]:
			var entry = records[id][mode]
			if mode not in ["manual","auto"] or not entry is Dictionary:
				return false
			if not _whole(entry.get("tick")) or entry.tick < 1 or entry.tick > ROUTES[id][3]:
				return false
			if not entry.get("alternate") is bool or not entry.get("clean") is bool:
				return false
			if not _valid_kit(entry.get("kit"),data.owned):
				return false
	return true

static func _valid_kit(kit: Variant, owned: Array) -> bool:
	if not kit is Array or kit.size() != PARTS.size():
		return false
	for i in kit.size():
		if kit[i] not in PARTS[i] or kit[i] not in owned:
			return false
	return true

static func change(data: Dictionary, key: String, choice: String) -> bool:
	match key:
		"load_best":
			var best := best_run(data,choice)
			if best.is_empty() or not _valid_kit(best.get("kit"),data.owned):
				return false
			data.kits[int(data.active)] = best.kit.duplicate()
		"kit":
			data.active = 1 - int(data.active)
		"auto":
			data.auto = not data.auto
		"study":
			var part := discovery(data) if choice == "" else choice
			if part not in research_options(data) or data.study < 2:
				return false
			data.study -= 2
			grant(data, part)
		"advance":
			if data.ending < 1 or data.ending > SCENES.size():
				return false
			data.ending += 1
		"recall":
			if data.ending <= SCENES.size():
				return false
			data.ending = 1
		"equip":
			if choice not in data.owned:
				return false
			for i in PARTS.size():
				if choice in PARTS[i]:
					data.kits[int(data.active)][i] = choice
					return true
			return false
		_:
			return false
	return true

static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var base := fresh()
	for key in base:
		if not data.has(key):
			return false
		if base[key] is int:
			if not _whole(data[key]):
				return false
		elif typeof(data[key]) != typeof(base[key]):
			return false
	if data.active > 1 or data.kits.size() != 2 or data.ending > SCENES.size()+1 or not N.valid(data.best):
		return false
	if data.wins.has("zero") != (data.ending > 0):
		return false
	for id in data.wins:
		if id not in ROADS or not _whole(data.wins[id]) or data.wins[id] < 1 or not available(data,id):
			return false
		for part in REWARDS[id]:
			if part not in data.owned:
				return false
	var seen := {}
	for part in data.owned:
		if not part is String or not NAMES.has(part) or seen.has(part):
			return false
		seen[part] = true
	if ("crown" in data.owned) != data.wins.has("loom"):
		return false
	if not _valid_records(data):
		return false
	for kit in data.kits:
		if not _valid_kit(kit,data.owned):
			return false
	if not data.last.is_empty():
		if data.last.get("id") not in ROADS or not N.valid(data.last.get("peak")) or not data.last.get("won") is bool:
			return false
		if not data.last.get("half") is bool or not data.last.get("first") is String or not data.last.get("kit") is Array or data.last.kit.size() != PARTS.size():
			return false
		for i in PARTS.size():
			if data.last.kit[i] not in PARTS[i] or data.last.kit[i] not in data.owned:
				return false
		for field in ["loops","breaks","tick","charge","contacts"]:
			if not _whole(data.last.get(field)):
				return false
		if not data.last.get("note") is String:
			return false
	return true

static func _whole(v: Variant) -> bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(v) and v >= 0 and v <= 9007199254740991 and int(v) == v
