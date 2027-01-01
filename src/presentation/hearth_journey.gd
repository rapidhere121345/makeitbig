extends RefCounted
## Use the same milestones for the street, title fires and return text.
const LEGENDS := [
	"The tower's fire is fading.\nTake the old road home to Hearthside.",
	"One more window shines tonight.\nBring back enough to heat the hall.",
	"The road past the Colossus lies open.\nLet the proxy take the next watch.",
	"The cold can no longer kill you.\nFind the socket in the Silent Spire.",
	"The outer pipes are warm again.\nMira has saved you a seat by the door.",
]


static func stage(profile: Dictionary) -> int:
	if int(profile.get("spire",{}).get("ending",0))>5:
		return 4
	if profile.get("immortality",{}).get("unlocked",false):
		return 3
	var progress: Dictionary = profile.get("progression",{})
	if progress.get("threshold_colossus_defeated",false):
		return 2
	return 1 if "mainline_01_first_hunt" in progress.get("completed_node_ids",[]) else 0
