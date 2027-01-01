extends RefCounted
## A read-only itinerary shared by the street and Chronicle. No visit, page
## turn or language switch earns a mark, opens a gate or changes a record.
const Trials := preload("res://src/systems/farther_along.gd")
const Spire := preload("res://src/systems/spire_path.gd")
const Marks := preload("res://src/presentation/proof_marks.gd")
const Hunts := preload("res://src/systems/stonechannel.gd")
var pages: Array[String] = []
var marks := {}
var count := 0
var wins := {}
var target := ""
var immortal := false
var ending := 0
var hunts := -1


func _init(profile: Dictionary) -> void:
	var progress: Dictionary = profile.get("progression",{})
	var records: Dictionary = profile.get("immortality",{})
	immortal = records.get("unlocked",false)
	if progress.get("early_game_complete",false):
		hunts = 0
		var cleared: Dictionary = progress.get("repeatable_completion_counts",{})
		for hunt in Hunts.FAMILIES:
			hunts += clampi(int(cleared.get(hunt,0)),0,Hunts.MAX_RANK)
	if not immortal and hunts<0 and not progress.get("threshold_colossus_defeated",false):
		return
	var saved: Array = records.get("proofs",[])
	var unfinished := ""
	pages.append("patrol")
	for id: String in Trials.SITES:
		pages.append(id)
		var flags := Marks.seals(id,saved)
		marks[id] = flags
		count += Marks.count_marks(flags)
		if flags!=15 and (unfinished.is_empty() or (flags!=0 and marks[unfinished]==0)):
			unfinished = id
	if immortal or Trials.ready(saved):
		pages.append("altar")
	if not immortal:
		if hunts>=0 or count>0:
			target = "altar" if unfinished.is_empty() else unfinished
		return
	var spire: Dictionary = profile.get("spire",{})
	wins = spire.get("wins",{}).duplicate()
	for id in Spire.ROADS:
		if Spire.available({"wins":wins},id):
			pages.append(id)
			if target.is_empty() and not wins.has(id):
				target = id
	ending = int(spire.get("ending",0))
	if home():
		pages.append("home")
		target = "home"
	elif ending>0 or target.is_empty():
		target = "zero"


func home() -> bool:
	return ending>Spire.SCENES.size()


func heading() -> String:
	if home():
		return tr("Outer heating restored")
	if ending>0:
		return tr("Finish the journey")
	if immortal:
		return tr("Silent Spire  ·  %s") % (tr("Spire Zero") if target=="zero" else place(target))
	if target=="altar":
		return tr("Everlife Altar")
	return tr("Trials of Everlife  ·  %d/%d") % [count,4*Trials.SITES.size()]


func guidance() -> String:
	if home():
		return tr("Leia takes the watch. Mira has a seat by the door.")
	if ending>0:
		return tr("Press P and open the Silent Spire to finish the journey.")
	if immortal:
		return tr("Press P and open the Silent Spire. Try %s.") % place(target)
	if target=="altar":
		return tr("Press P to review the choice at the Everlife Altar.")
	if count==0:
		return tr("Press P to face four guardians and earn their marks.")
	return tr("Press P to collect the missing marks at %s.") % place(target)


func place(id: String) -> String:
	if id in Trials.SITES:
		return tr(Trials.SITES[id][0])
	if id in Spire.ROUTES:
		return tr(Spire.ROUTES[id][0])
	match id:
		"altar": return tr("Everlife Altar")
		"patrol": return tr("Auto patrol")
		"home": return tr("Hearthside")
	return ""


func hunts_summary() -> String:
	return tr("Stonechannel hunts  ·  %d/%d") % [hunts,Hunts.MAX_RANK*Hunts.FAMILIES.size()] if hunts>=0 else ""
