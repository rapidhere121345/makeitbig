extends RefCounted
## Split Shot needs both first-clear effects. A transfer can put either on
## a different base, so look for the effect itself in the current inventory.

static func piece(profile: Dictionary, gloves: bool) -> Dictionary:
	var prop := "rune_id" if gloves else "law_id"
	var effect := "breeding_split" if gloves else "pack_hunt_mark"
	var node := "mainline_03_first_elite" if gloves else "mainline_05_growth_gate"
	var slot := "gloves" if gloves else "ring_1"
	var worn: String = profile.get("active_build",{}).get("equipped_item_ids",{}).get(slot,"")
	var found := {"id":"","lost":node in profile.get("progression",{}).get("completed_node_ids",[]),
		"base":"turnfeather_gloves" if gloves else "hawk_eye_ring"}
	for item in profile.get("inventory",{}).get("equipment",[]):
		if not item is Dictionary or item.get(prop,"")!=effect or item.get("slot",slot)!=slot:
			continue
		found.id = item.get("instance_id","")
		found.base = item.get("base_item_id",found.base)
		found.lost = false
		if found.id==worn:
			break
	return found


## Used when previewing or wearing just one half of the pair.
static func missing(profile: Dictionary, need_gloves: bool) -> String:
	var partner := piece(profile,need_gloves)
	if partner.lost:
		return "Split Shot was salvaged. The first clear only awards it once." if need_gloves else "Shared Prey was salvaged. The first clear only awards it once."
	if not partner.id.is_empty():
		return "To split arrows, equip the Split Shot gloves in your bag." if need_gloves else "To split arrows, equip the Shared Prey ring in your bag."
	return "Shared Prey needs the Split Shot gloves from Main 03." if need_gloves else "Split Shot needs the Shared Prey ring from Main 05."
