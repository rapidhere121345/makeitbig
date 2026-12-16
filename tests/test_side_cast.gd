extends SceneTree

const Cast := preload("res://src/presentation/side_actors.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
var failures: Array[String] = []

func _initialize() -> void:
	var body := Cast.CAST.get_image()
	var boss := Cast.GIANTS.get_image()
	for i in 72:
		_check_frame(body, i, false)
	for i in 19:
		_check_frame(boss, i, true)
	var seen := {}
	var items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/early_items.json"))
	for item in items.base_items:
		var icon := Gear.icon(item.id)
		if icon == null or icon != Gear.icon("equipment."+item.id) or seen.has(icon.region):
			failures.append("Missing or reused item "+item.id)
			continue
		seen[icon.region] = true
		if not icon.atlas.get_image().get_region(Rect2i(icon.region)).get_used_rect().has_area():
			failures.append("Blank icon "+item.id)
	if Gear.icon("equipment_slot.main_hand") != null or Gear.icon("unknown") != null:
		failures.append("Non-equipment inherited a gear cell")
	for id in ["mira","leia","oren","iven","taren"]:
		var frames := {}
		for i in 60:
			frames[Cast.frame_index(id,"idle",i/10.0)] = true
		if frames.size()<3 or frames.has(-1):
			failures.append("Missing resident work poses "+id)
	_expect_frame("ranger","town",0,8)
	_expect_frame("ranger","guard",0,10)
	_expect_frame("ranger","quick",-1,11)
	_expect_frame("ranger","shoot",-1,15)
	_expect_frame("ranger","shoot",0,16)
	_expect_frame("ranger","dead",18,23)
	_expect_frame("charging_raider","charge",0,38)
	_expect_frame("fan_ranged","strike",0,47)
	_expect_frame("melee_pursuer","strike",-1,28)
	_expect_frame("melee_pursuer","strike",0,29)
	_expect_frame(Cast.BOSS,"slam",-1,3)
	_expect_frame(Cast.BOSS,"slam",0,4)
	_expect_frame(Cast.BOSS,"sweep",0,7)
	_expect_frame(Cast.AWAKENED,"sweep",0,13)
	_expect_frame(Cast.AWAKENED,"lane",0,11)
	_expect_frame(Cast.AWAKENED,"dead",12,17)
	for msg in failures:
		printerr("- ",msg)
	print("PASS test_side_cast.gd" if failures.is_empty() else "FAIL test_side_cast.gd")
	quit(0 if failures.is_empty() else 1)

func _check_frame(image: Image, frame: int, giant: bool) -> void:
	var rect := Rect2i(Cast.region(frame,giant))
	if not Rect2i(Vector2i.ZERO,image.get_size()).encloses(rect):
		failures.append("Outside atlas "+str(frame))
		return
	var used := image.get_region(rect).get_used_rect()
	var floor_gap := rect.size.y-used.end.y
	if used.size.x < 20 or used.size.y < 25 or floor_gap < 8 or floor_gap > 13:
		failures.append("Empty or ungrounded frame %d at %s" % [frame,used])

func _expect_frame(kind: String, pose: String, ticks: int, expected: int) -> void:
	if Cast.frame_index(kind,pose,ticks/30.0) != expected:
		failures.append("%s %s at tick %d" % [kind,pose,ticks])
