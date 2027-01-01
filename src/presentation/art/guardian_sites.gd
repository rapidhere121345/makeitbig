extends RefCounted
## The board, field and debrief share a landmark and a pair of light colors.
const DIR := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/halls/"
const CLOCKWORK := preload(DIR+"clockwork.png")
const ENDS := preload(DIR+"endposts.png")
const CAPS := [24,11,12,27,15,10,16,8,17,15]
const LAMPS := ["ff911f","58eeff","ffe644","ce64ff","70ffc9","ff497d","ff8429","99eafa","ffdf96","dfacff"]
const HALLS := {
	"iron":[preload(DIR+"iron.png"),preload(DIR+"iron_floor.png"),"70283a","ffb148",Vector2(341,90)],
	"prism":[preload(DIR+"prism.png"),preload(DIR+"prism_floor.png"),"3b518c","b6ecff",Vector2(516,81)],
	"blight":[preload(DIR+"blight.png"),preload(DIR+"blight_floor.png"),"315962","ffdf8a",Vector2(210,76)],
	"hush":[preload(DIR+"hush.png"),preload(DIR+"hush_floor.png"),"694b85","ffdaa4",Vector2(610,108)],
	"archive":[preload(DIR+"archive.png"),preload(DIR+"archive_floor.png"),"26524c","ffe5a0",Vector2(290,101)],
	"loom":[preload(DIR+"loom.png"),preload(DIR+"loom_floor.png"),"75334e","ffcd85",Vector2(386,99)],
	"kiln":[preload(DIR+"kiln.png"),preload(DIR+"kiln_floor.png"),"aa3240","ffad65",Vector2(273,65)],
	"vault":[preload(DIR+"vault.png"),preload(DIR+"vault_floor.png"),"1f498c","abf7ff",Vector2(502,72)],
	"gauge":[preload(DIR+"gauge.png"),preload(DIR+"gauge_floor.png"),"304d60","ffeca5",Vector2(254,76)],
	"zero":[preload(DIR+"zero.png"),preload(DIR+"zero_floor.png"),"49387f","c9baff",Vector2(211,89)],
}


static func plate(id: String) -> Texture2D:
	return HALLS[id][0]


static func bridge(id: String) -> Texture2D:
	return HALLS[id][1]


static func sky(id: String) -> Color:
	return Color(HALLS[id][2])


static func light(id: String) -> Color:
	return Color(HALLS[id][3])


static func center(id: String) -> Vector2:
	return HALLS[id][4]
