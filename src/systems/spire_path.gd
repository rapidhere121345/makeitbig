extends RefCounted
## Chapter equipment is separate from ordinary affixes. Each technique
## changes one aspect of an existing skill. The Crown only closes the path.
const N := preload("res://src/systems/spire_number.gd")
const ROADS := ["archive","loom","kiln","vault","gauge","zero"]
const ROUTES := {
	"archive":["Twin-Seal Archive","Twin-Seal Archivist","river_crossing",1200,"Build 100 charge. Mark spends it as an exponent."],
	"loom":["Threefold Loom","Threefold Weaver","ruined_village",1500,"Bind a Mark to Dash to raise ten to its result."],
	"kiln":["Return Kiln","Keeper of Embers","quarry_pass",1800,"Wear the Crown and return a tower through fresh hits."],
	"vault":["Echo Vault","Keeper of Echoes","snowbound_road",2100,"Seal a pattern of three hits. Fold the whole pattern."],
	"gauge":["Sealed Height Gauge","The Last Measure","river_crossing",2400,"Keep the return alive through another fold."],
	"zero":["Silent Spire","Spire Zero","colossus_approach",5400,"Route the returned result into the next operation order."],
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
	"steel":["Iron nock","Power charges every impact."],
	"feather":["Gale nock","Speed charges each hit. Moving adds six."],
	"glass":["Glass nock","A critical hit earns triple charge."],
	"fork":["Branch nock","Returning groups gain charge with each generation."],
	"ink":["Ember seal","Mark raises ten to your charge. Return feeds the result back."],
	"script":["Pattern seal","Three impacts and 30 charge make a pattern of three."],
	"prism":["Prism seal","Critical hits count twice. A pattern costs 42 charge."],
	"release":["Loose string","Mark deals its damage at once."],
	"echo":["Echo step","Raise ten to the seal. Turning path can route a pattern as an order."],
	"fold":["Fold step","Dash repeats a sealed process at the next order."],
	"open":["Open circuit","Spend the result without returning it."],
	"crown":["Crown of Return","Return a finished Dash to a fresh sequence."],
	"height":["Straight path","Add another layer or fold each time."],
	"order":["Turning path","After three folds, use the result as the next order."],
	"surge":["Long path","Fold once more before routing the order. Longer reach."],
	"guard":["Woven ward","Absorb one interruption every four seconds."],
	"spring":["Quick clasp","Faster Dash recovery. Shorter return window."],
	"twin":["Split clasp","Two half hits. The second lands six ticks later."],
}
const REWARDS := {
	"archive":["echo","glass"], "loom":["crown","spring"], "kiln":["script","fold"],
	"vault":["prism","fork"], "gauge":["order","surge"], "zero":["twin"],
}
const FINDS := {
	"side_targeted_equipment":"glass", "side_affix_and_law_tallies":"fork",
	"stonechannel_ironfall":"twin", "stonechannel_prism":"prism"
}
const SCENES := [
	["The Silent Spire","Victory. Iven records the hit. The Flow-Regulating Socket is safe to remove.","Wanderer  ·  This one can come with us.","Take the socket"],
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

static func discovery(data: Dictionary) -> String:
	# Research lets repeat hunts substitute for later equipment drops.
	if data.wins.has("loom"):
		for id in ["script","fold","prism","twin","order","surge"]:
			if id not in data.owned:
				return id
	return ""

static func change(data: Dictionary, key: String, choice: String) -> bool:
	match key:
		"kit":
			data.active = 1 - int(data.active)
		"auto":
			data.auto = not data.auto
		"study":
			var part := discovery(data)
			if part == "" or data.study < 2:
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
	for kit in data.kits:
		if not kit is Array or kit.size() != PARTS.size():
			return false
		for i in kit.size():
			if kit[i] not in PARTS[i] or kit[i] not in data.owned:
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
