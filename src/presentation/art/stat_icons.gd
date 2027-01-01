extends RefCounted
## The same nine marks appear on the range and on the equipment it tests.
const SOURCE := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01 + "/measures.png")
const KEYS := ["p","v","T","d","turn","damage","critical_chance","max_health","split"]
static var _cache := {}


static func icon(parameter: String) -> AtlasTexture:
	var index := KEYS.find(parameter)
	if index<0:
		return null
	if not _cache.has(index):
		var image := AtlasTexture.new()
		image.atlas = SOURCE
		image.region = Rect2(48*(index%3),48*(index/3),48,48)
		image.filter_clip = true
		_cache[index] = image
	return _cache[index]
