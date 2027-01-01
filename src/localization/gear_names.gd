extends RefCounted

## Only the player-facing title changes. No generated name, translation or
## sort index becomes an equipment identity or a new random roll.
## Each entry keeps the original catalog title searchable.
const BASES := {
	"ashwood_longbow": ["Ash Longbow", "Ash Longbow"],
	"swift_recurve_bow": ["Swiftstring Recurve", "Gale Recurve"],
	"lineage_quiver": ["Lineage Quiver", "Hourglass Quiver"],
	"farwatch_quiver": ["Farwatch Quiver", "Farwatch Quiver"],
	"turnfeather_gloves": ["Guiding Fletch Gloves", "Guide Gloves"],
	"piercer_gloves": ["Piercestring Gloves", "Piercer Gloves"],
	"hawk_eye_ring": ["Hawkeye Ring", "Hawkeye Ring"],
	"vitality_ring": ["Vitality Ring", "Vitality Ring"],
}
## Socket order is preserved through a tier change. A rewrite in one of
## the first two sockets changes just that word of the name.
const FORMER_EFFECTS := {"breeding_split":"Breeding Split", "pack_hunt_mark":"Pack Hunt Mark"}
const FAMILIES := {
	"piercing_continuation": ["p", "Echoing", "of Echoes"],
	"projectile_lifetime": ["T", "Lasting", "of Time"],
	"projectile_speed": ["v", "Swift", "of Speed"],
	"seeking_distance": ["d", "Seeking", "of Reach"],
	"turn_response": ["turn", "Agile", "of Agility"],
	"carrier_power": ["damage", "Mighty", "of Might"],
	"critical_chance": ["critical_chance", "Keen", "of Focus"],
	"maximum_health": ["max_health", "Stout", "of Vigor"],
}
const HINTS := {
	"p": "Chance a hit sends another arrow onward. Split Shot and Shared Prey send two on success.",
	"T": "Every arrow in a chain shares one timer. More time lets the chain grow longer.",
	"v": "Faster arrows reach the next target sooner.",
	"d": "How far you can shoot and how far each arrow can seek its next target.",
	"turn": "A shorter turn lets the next arrow fly sooner after a hit.",
	"damage": "Damage carried by each arrow before critical hits and other bonuses.",
	"critical_chance": "A critical shot carries 1.5× base damage through its entire chain.",
	"max_health": "More health lets you take bigger hits before you fall.",
}
const STATS := {
	"p":"Chain Chance", "T":"Chain Duration", "v":"Arrow Speed", "d":"Range",
	"turn":"Turn Time", "damage":"Damage", "critical_chance":"Crit Chance", "max_health":"Max Health",
}


static func base_title(item: Dictionary, published: String) -> String:
	var pair: Array = BASES.get(item.get("base_item_id",""),[])
	# Keep hand-authored and unknown titles intact.
	return pair[1] if not pair.is_empty() and published==pair[0] else published


static func affix_word(family: String, index: int) -> String:
	if index<0 or index>1 or family not in FAMILIES:
		return ""
	return FAMILIES[family][1+index]


static func title(item: Dictionary, published: String) -> String:
	return " ".join(title_words(item,published)).strip_edges()


static func title_words(item: Dictionary, published: String) -> Array:
	var names: Array = BASES.get(item.get("base_item_id",""),[])
	var rolls: Variant = item.get("affixes",[])
	if names.is_empty() or published not in names or not rolls is Array:
		return ["",published,""]
	var words := ["",names[1],""]
	for i in mini(2,rolls.size()):
		var entry: Variant = rolls[i]
		if entry is Dictionary:
			var family: String = str(entry.get("family_id",entry.get("family","")))
			words[2*i] = affix_word(family,i)
	return words


# Extra rolls keep their forging position and their searchable family
# word. Only the first two contribute to the equipment title.
static func affix_label(family: String, index: int) -> String:
	if family not in FAMILIES:
		return "Bonus"
	return "%d · %s" % [index+1,affix_word(family,0)] if index>=2 else affix_word(family,index)


## Compose only exact, known titles, leaving prose and item IDs alone.
## All three parts can then be searched or translated on a live locale
## change without storing the resulting combinations in a content file.
static func install(messages: Dictionary) -> void:
	for family: String in FAMILIES:
		var word := affix_word(family,0)
		for index in [2,3]:
			messages[affix_label(family,index)] = "%d · %s" % [index+1,messages.get(word,word)]
	for pair: Array in BASES.values():
		var base: String = pair[1]
		var translated := String(messages.get(base,base))
		for prefix: Array in FAMILIES.values():
			var name := "%s %s" % [prefix[1],base]
			var first := String(messages.get(prefix[1],prefix[1]))+translated
			messages[name] = first
			for suffix: Array in FAMILIES.values():
				var extra := " "+String(suffix[2])
				var end := "·"+String(messages.get(suffix[2],suffix[2]))
				messages[name+extra] = first+end
				messages[base+extra] = translated+end
