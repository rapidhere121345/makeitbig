extends RefCounted
## Both the floor and the character sheet show the exact rolled base item.
const SHEET := preload("res://art/production/p1/side_cast_v01/gear.png")
const ITEMS := [
	"ashwood_longbow", "swift_recurve_bow", "lineage_quiver", "farwatch_quiver",
	"turnfeather_gloves", "piercer_gloves", "hawk_eye_ring", "vitality_ring",
]
const LIGHTS := ["fcb655","70dacf","f58d61","a6c8ff","75e7d2","ff985e","54f3c5","ff637d"]
const Ground := preload("res://src/presentation/grounding_effects.gd")
static var _icons: Dictionary = {}

static func icon(canonical_id: String) -> AtlasTexture:
	var id := canonical_id.trim_prefix("equipment.")
	if _icons.has(id):
		return _icons[id]
	var slot := ITEMS.find(id)
	if slot == -1:
		return null
	var result := AtlasTexture.new()
	result.atlas = SHEET
	result.region = Rect2(slot % 4 * 64, floori(slot / 4.0) * 64, 64, 64)
	result.filter_clip = true
	_icons[id] = result
	return result

static func draw_drop(canvas: CanvasItem, drop: Dictionary, feet: Vector2, tick: int) -> void:
	var id := String(drop.item.base_item_id)
	var sprite := icon(id)
	if sprite == null:
		return
	var index := ITEMS.find(id)
	var glow := Color(LIGHTS[index])
	var affix_count := (drop.item.get("affixes", []) as Array).size()
	if affix_count >= 2:
		glow = Color("ffbc52") if affix_count >= 3 else Color("71e1ff")
		for i in affix_count:
			var pip := feet + Vector2((2*i-affix_count+1)*6,-64)
			canvas.draw_rect(Rect2(pip-Vector2(4,4),Vector2(8,8)),Color("131629"))
			canvas.draw_rect(Rect2(pip-Vector2(2,2),Vector2(4,4)),glow)
	var age := tick - int(drop.spawned_tick)
	var t := clampf(age / 10.0, 0.0, 1.0)
	var rise := roundf(84.0 * t * (1.0-t))
	var extent := 50.0 if index < 2 else 40.0
	var p := feet - Vector2(0, rise)
	Ground.draw_contact(canvas,feet-Vector2(0,2),Vector2(34,9),0.6)
	Ground.draw_pool(canvas,feet,52,glow,0.45)
	# Short, staggered motes keep thin items visible on high-contrast paving.
	for i in 3:
		var u := posmod(age+i*12,36)/36.0
		var mote := feet+Vector2(13*(i-1),-8-44*u)
		canvas.draw_rect(Rect2(mote.round(),Vector2(2,4)),Color(glow.lightened(0.36),sin(u*PI)))
	canvas.draw_texture_rect(sprite, Rect2((p-Vector2(extent*0.5,extent-3)).round(),Vector2.ONE*extent),false)
	var glint := posmod(age+index*7,55)
	if glint < 10:
		var length := roundf(5.0*sin(glint*PI/10.0))
		var center := p+Vector2(10,-extent+9)
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			canvas.draw_line(center-axis*length,center+axis*length,glow.lightened(0.65),2)
