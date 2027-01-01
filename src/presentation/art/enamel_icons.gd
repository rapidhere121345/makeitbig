extends RefCounted
## One icon size for small controls, station markers and section titles.
const Art := preload("art_sets.gd")
const ATLAS := preload(Art.NORTHSTAR_V01 + "/enamel.png")
const KEYS := [
	"gate","talents","journal","news",
	"settings","contract","loadout","forge",
	"training","proxy","cache","inspect",
	"pause","report","star","light",
]
const STEP := 40
static var _icons := {}


static func get_icon(key: String) -> AtlasTexture:
	if _icons.has(key):
		return _icons[key]
	var index := KEYS.find(key)
	if index < 0:
		return null
	var region := AtlasTexture.new()
	region.atlas = ATLAS
	region.region = Rect2((index%4)*STEP,(index/4)*STEP,STEP,STEP)
	region.filter_clip = true
	_icons[key] = region
	return region
