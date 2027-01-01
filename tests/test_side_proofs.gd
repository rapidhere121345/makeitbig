extends SceneTree
## Saved interval fragments and a guardian defeat occupy independent slots.
const Marks := preload("res://src/presentation/proof_marks.gd")
const Roads := preload("res://src/systems/farther_along.gd")
const Train := preload("res://src/presentation/art/gauge_train.gd")
const Art := preload("res://src/presentation/art/guardian_sites.gd")
const Body := preload("res://src/presentation/proof_regalia.gd")
const Spirit := preload("res://src/presentation/spire_guardian.gd")
const Spire := preload("res://src/systems/spire_path.gd")
const Field := preload("res://src/presentation/side_field.gd")
const Battle := preload("res://src/game/side_battle.gd")
var failures: Array[String] = []


func _initialize() -> void:
	for place in Roads.SITES:
		_marks(place)
		_actor(place,Body.SHEETS[place])
		if place in Body.MARCH:
			_actor(place,Body.MARCH[place])
	for place in Spire.ROADS:
		_expect(place in Art.HALLS,place+" has its own hall")
		_spirit(place,Spirit.ATLAS[place])
	var stops := Art.ENDS.get_image()
	_expect(stops.get_size()==Vector2i(36*Art.HALLS.size(),104),"both limits in each hall")
	for i in Art.HALLS.size():
		var post := stops.get_region(Rect2i(36*i,0,36,104)).get_used_rect()
		_expect(post.size.x>=24 and post.end.y==101 and post.position.y<10,"bridge post "+str(i))
	_clockwork()
	for key in Art.HALLS:
		_bridge(key)
	_expect(Body.pose_index(1)==2 and Body.pose_index(0)==3 and Body.pose_index(-5)==4,
		"guardian contact begins on the damaging tick")
	for message in failures:
		printerr(message)
	print("PASS test_side_proofs.gd" if failures.is_empty() else "FAIL test_side_proofs.gd")
	quit(0 if failures.is_empty() else 1)


func _marks(place: String) -> void:
	var marks := ["other0"]
	for index in [3,1,0,2]:
		_expect(not Roads.complete(marks,place) and Marks.seals(place,marks)!=15,place+" needs every fragment")
		marks.append(place+str(index))
		_expect(Marks.seals(place,marks) & (1<<index)!=0,place+" earned fragment appears immediately")
		_expect(Marks.count_marks(Marks.seals(place,marks))==marks.size()-1,place+" accurate mark count")
	_expect(Roads.complete(marks,place) and Marks.seals(place,marks)==15,place+" all seals lit")


func _actor(place: String, atlas: Texture2D) -> void:
	var art := atlas.get_image()
	for i in 6:
		var region := Rect2i(Body.region(i))
		var used := art.get_region(region).get_used_rect()
		_expect(used.size.x>100 and used.size.y>80 and used.end.y>=300,place+" planted pose "+str(i))
		_expect(region.size==Vector2i(Body.CELL) and Rect2i(Vector2i.ZERO,art.get_size()).encloses(region),
			place+" full pose "+str(i))


func _spirit(place: String, atlas: Texture2D) -> void:
	var art := atlas.get_image()
	var frames := {}
	for i in 6:
		var region := Rect2i(Spirit.region(i))
		var cell := art.get_region(region)
		var used := cell.get_used_rect()
		var mask := cell.get_data()
		var code := hash(mask)
		_expect(not frames.has(code),place+" distinct moving pose "+str(i))
		frames[code] = true
		_expect(used.size.x>94 and used.size.y>87,place+" keeper body "+str(i))
		_expect(Rect2i(1,1,region.size.x-2,region.size.y-2).encloses(used),
			place+" keeper has clear edges "+str(i))


func _clockwork() -> void:
	var atlas := Art.CLOCKWORK.get_image()
	var cells := {}
	for i in Train.TEETH.size():
		var steps := Train.frames(i)
		_expect(Train.cell(i,steps)==Train.cell(i,0),"quarter-turn loop")
		var turn := Train.angle(i,1)-Train.angle(i,0)
		_expect(is_equal_approx(turn*Train.TEETH[i]*Train.STEPS,TAU),"matched teeth per tick")
		if i>0:
			var distance := Vector2(Train.PIVOTS[0]-Train.PIVOTS[i]).length()
			_expect(absf(distance-1.5*(Train.TEETH[0]+Train.TEETH[i]))<0.2,"gear pitch")
		for j in steps:
			var rect := Train.cell(i,j)
			var bounds := atlas.get_region(rect).get_used_rect()
			_expect(not cells.has(rect) and bounds.has_area() and
				Rect2i(Vector2i.ZERO,rect.size).grow(-1).encloses(bounds),"unique, unclipped clockwork cel")
			cells[rect] = true
	_expect(cells.size()*Train.CELL*Train.CELL==atlas.get_width()*atlas.get_height(),"clockwork strip")


func _bridge(place: String) -> void:
	var painting := Art.plate(place)
	var image := Art.bridge(place).get_image()
	_expect(painting.get_size()==Vector2(864,288) and Rect2(Vector2.ZERO,painting.get_size()).has_point(
		Art.center(place)),place+" landmark within horizon")
	_expect(image.get_width()*2>=Battle.LENGTH*2+40,place+" bridge covers both camera stops")
	var row := (Field.FLOOR_Y-432)/2
	for x in image.get_width():
		if image.get_pixel(x,row).a<.99:
			failures.append(place+" gap at foot level, x = "+str(x))
			break


func _expect(condition: bool, reason: String) -> void:
	if not condition:
		failures.append(reason)
