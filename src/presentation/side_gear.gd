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

# Raise only the sprite, keeping the pickup point anchored to its real tile.
static func clearance(at: float, shrine_x: float, treasure: bool) -> int:
	if absf(at - shrine_x) * 2.0 >= (72 if treasure else 99):
		return 0
	return 94 if treasure else 169


static func draw_drop(canvas: CanvasItem, drop: Dictionary, feet: Vector2, tick: int, near := false, height := 0) -> void:
	var id := String(drop.item.base_item_id)
	var sprite := icon(id)
	if sprite == null:
		return
	var index := ITEMS.find(id)
	var glow := Color(LIGHTS[index])
	var age := tick - int(drop.spawned_tick)
	var lift := height + (17.0 + roundf(2.0*sin(age*0.15)) if near else 0.0)
	var t := clampf(age / 10.0, 0.0, 1.0)
	var rise := roundf(84.0 * t * (1.0-t))
	lift += rise
	var affix_count := (drop.item.get("affixes", []) as Array).size()
	if affix_count >= 2:
		glow = Color("ffbc52") if affix_count >= 3 else Color("71e1ff")
		for i in affix_count:
			var pip := feet + Vector2((2*i-affix_count+1)*6,-64-lift)
			canvas.draw_rect(Rect2(pip-Vector2(4,4),Vector2(8,8)),Color("131629"))
			canvas.draw_rect(Rect2(pip-Vector2(2,2),Vector2(4,4)),glow)
	var extent := 58.0 if near or height > 0 else (46.0 if index < 2 else 38.0)
	var p := feet - Vector2(0, lift)
	Ground.draw_contact(canvas,feet-Vector2(0,2),Vector2(34,9),0.6)
	Ground.draw_pool(canvas,feet,52,glow,0.45)
	# Short, staggered motes keep thin items visible on high-contrast paving.
	for i in 3:
		var u := posmod(age+i*12,36)/36.0
		var mote := feet+Vector2(13*(i-1),-8-44*u)
		canvas.draw_rect(Rect2(mote.round(),Vector2(2,4)),Color(glow.lightened(0.36),sin(u*PI)))
	var rect := Rect2((p-Vector2(extent*0.5,extent-3)).round(),Vector2.ONE*extent)
	if near or height > 0:
		Ground.draw_pool(canvas,rect.get_center(),58,glow,0.26)
		if height > 0:
			for i in 6:
				var spark := feet - Vector2(0, i * lift / 6.0)
				canvas.draw_rect(Rect2(spark.round()-Vector2(1,4),Vector2(2,4)),Color(glow,0.68))
		for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			canvas.draw_texture_rect(sprite,Rect2(rect.position+offset*2,rect.size),false,Color("121325"))
	canvas.draw_texture_rect(sprite,rect,false,Color.WHITE if near else Color("d1d5e2"))
	var glint := posmod(age+index*7,55)
	if glint < 10:
		var length := roundf(5.0*sin(glint*PI/10.0))
		var center := p+Vector2(10,-extent+9)
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			canvas.draw_line(center-axis*length,center+axis*length,glow.lightened(0.65),2)


# A confirmed pickup flies towards the moving Ranger and dissolves.
static func collect(canvas: CanvasItem, base_id: String, start: Vector2, chest: Vector2, t: float) -> void:
	var sprite := icon(base_id)
	if sprite == null:
		return
	var u := smoothstep(0.0,0.8,t)
	var center := start.lerp(chest,u) - Vector2(0,48*sin(PI*u))
	var extent := roundf(54-38*u)
	var glow := Color(LIGHTS[ITEMS.find(base_id)])
	Ground.draw_pool(canvas,center,52,glow,0.28*(1-t))
	if t < 0.8:
		var rect := Rect2((center-Vector2.ONE*extent*0.5).round(),Vector2.ONE*extent)
		canvas.draw_texture_rect(sprite,rect,false,Color(Color.WHITE,1.0-u*u))
	for i in 7:
		var k := clampf((t-0.48)*2.0,0.0,1.0)
		var pos := center + Vector2.from_angle(i*TAU/7)*(10+28*k)
		canvas.draw_rect(Rect2(pos.round(),Vector2(3,5)),Color(glow.lightened(0.5),sin(PI*t)))
