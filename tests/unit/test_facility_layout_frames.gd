extends SceneTree
const Layout = preload("res://src/presentation/facility_layout.gd")

func _initialize() -> void:
	var errors: Array[String] = []
	for outer in [Vector2(1024,576),Vector2(1280,720),Vector2(1366,768),Vector2(1600,900),Vector2(1920,1080),Vector2(1600,1000)]:
		for route in ["loadout","forge"]:
			var frame := Layout.frame(outer,route)
			var weights: Array = Layout.LOADOUT_WEIGHTS if route == "loadout" else Layout.FORGE_WEIGHTS
			var rectangles := Layout.columns(frame,weights)
			for index in rectangles.size():
				var rect: Rect2 = rectangles[index]
				if not Rect2(Vector2.ZERO,frame).encloses(rect): errors.append("column outside frame")
				if rect.size.x < 270 or rect.position.x != floorf(rect.position.x): errors.append("narrow or fractional column")
				if index > 0 and rect.intersects(rectangles[index-1]): errors.append("overlapping columns")
			if frame.x != minf(outer.x - 64, Layout.MAX_CONTENT_WIDTH): errors.append("unstable or unbounded content width")
	if Layout.FORGE_WEIGHTS != [0.36,0.64]: errors.append("forge weights are not the approved 0.36 / 0.64 split")
	# The shipped logical canvas is 1280x720 and the loadout body it leaves is 1216x570:
	# the frame is not a preference, it is the rectangle the reported regions are
	# measured against, so a change to either number has to fail here.
	if Layout.frame(Vector2(1280,720),"loadout") != Vector2(1216,570): errors.append("loadout frame is not the shipped 1216x570")
	if Layout.frame(Vector2(1280,720),"forge") != Vector2(1216,540): errors.append("forge frame is not the shipped 1216x540")
	if Layout.frame(Vector2(1600,900),"forge") != Vector2(1536,720): errors.append("adaptive forge frame is not 1536x720 at 1600x900")
	if Layout.frame(Vector2(1366,768),"loadout") != Vector2(1302,618): errors.append("1366x768 loadout does not use the available readable frame")
	if Layout.frame(Vector2(1600,900),"loadout") != Vector2(1536,750): errors.append("1600x900 loadout does not use the available height")
	if Layout.frame(Vector2(1600,1000),"loadout") != Vector2(1536,850): errors.append("1600x1000 loadout lost its extra reading space")
	if Layout.frame(Vector2(1920,1080),"loadout") != Vector2(1536,900): errors.append("large logical loadout frames must stay within 1536x900")
	if Layout.frame(Vector2(1600,900),"training") != Vector2(1536,660): errors.append("1600x900 supporting page does not use the available height")
	if Layout.frame(Vector2(1600,1000),"forge") != Vector2(1536,820): errors.append("1600x1000 forge frame is not 1536x820")
	var hd_frame := Layout.frame(Vector2(1920,1080),"forge")
	var hd_columns := Layout.columns(hd_frame,Layout.FORGE_WEIGHTS)
	if hd_frame != Vector2(1536,900): errors.append("1920x1080 forge frame is not bounded at 1536x900")
	if hd_columns.size() != 2 or (hd_columns[0] as Rect2).intersects(hd_columns[1]) or (hd_columns[0] as Rect2).end.x > (hd_columns[1] as Rect2).position.x:
		errors.append("1920x1080 forge columns are missing or overlap")
	_check_loadout_regions(errors)
	# A geometry calculation cannot certify rendered or first-screen visual fit.
	print("FACILITY_LAYOUT ","pass" if errors.is_empty() else "fail"," ",errors)
	quit(0 if errors.is_empty() else 1)


## The comparison has its own vertical budget, independent of the hero.
func _check_loadout_regions(errors: Array[String]) -> void:
	for outer in [Vector2(1024,576),Vector2(1280,720),Vector2(1366,768),Vector2(1600,900),Vector2(1920,1080),Vector2(1600,1000)]:
		var frame := Layout.frame(outer,"loadout")
		var workspace := Vector2(frame.x,maxf(570.0,frame.y))
		var label := "loadout %dx%d" % [int(outer.x),int(outer.y)]
		var regions := Layout.loadout_regions(workspace)
		var slots: Rect2 = regions.slots
		var hero: Rect2 = regions.hero
		var locked: Rect2 = regions.locked
		var compare: Rect2 = regions.compare
		if hero.position != Vector2.ZERO or hero.size.y != 192 or hero.size.x < 256:
			errors.append("%s: the Ranger must fit fully in the left column" % label)
		if slots.position != Vector2(hero.end.x + Layout.ROW_GAP, 0) or slots.end.x != workspace.x:
			errors.append("%s: the four slots must occupy the right column" % label)
		if locked.position != Vector2(0, hero.end.y + Layout.ROW_GAP) or locked.end != Vector2(hero.end.x, workspace.y):
			errors.append("%s: skills must fill the remaining space under the Ranger" % label)
		if compare.position != Vector2(slots.position.x, slots.end.y + Layout.ROW_GAP) or compare.end != workspace:
			errors.append("%s: the backpack must fill the column under the slots" % label)
		if compare.size.y < 420 or compare.position.y >= hero.end.y:
			errors.append("%s: the comparison lost first-screen space" % label)
		for rect: Rect2 in [slots,hero,locked,compare]:
			if not Rect2(Vector2.ZERO,workspace).encloses(rect): errors.append("%s: a loadout region leaves the workspace" % label)
		if slots.intersects(hero) or locked.intersects(compare): errors.append("%s: two loadout regions overlap" % label)
