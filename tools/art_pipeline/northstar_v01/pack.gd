extends SceneTree
## Generate each platform size from the retained pixel master. Raw PNG input
## makes a rebuild independent of the local .godot import cache.
const SOURCE := "res://docs/art-production/northstar-v01/source/"
const OUTPUT := "res://art/production/p1/northstar_v01/"


func _initialize() -> void:
	for folder in ["voices","passes","halls"]:
		if DirAccess.make_dir_recursive_absolute(OUTPUT+folder)!=OK:
			printerr("Could not create ",folder)
			quit(1)
			return
	var master := Image.new()
	var err := master.load_png_from_buffer(FileAccess.get_file_as_bytes(SOURCE + "northstar.png"))
	if err != OK or master.get_size() != Vector2i(1254, 1254):
		printerr("Missing or invalid northstar source")
		quit(1)
		return
	for n in [128, 256, 1024]:
		var icon := master.duplicate() as Image
		icon.resize(n, n, Image.INTERPOLATE_LANCZOS)
		if icon.save_png(OUTPUT + "seal_%d.png" % n) != OK:
			printerr("Could not write the %d px seal" % n)
			quit(1)
			return
	if not preload("affix_marks.gd").new().write(OUTPUT):
		printerr("Could not cut the item stamps and socket plates")
		quit(1)
		return
	if not preload("quills.gd").new().write(OUTPUT):
		printerr("Could not stamp Iven's trial ledger")
		quit(1)
		return
	if not preload("shrine.gd").new().write(OUTPUT):
		printerr("Could not cut the two wayside stones")
		quit(1)
		return
	if not preload("freight.gd").new().write(OUTPUT):
		printerr("Could not paint Taren's cart")
		quit(1)
		return
	if not preload("signboards.gd").new().write(OUTPUT):
		printerr("Could not build the shop signs")
		quit(1)
		return
	if not preload("pair_seals.gd").new().write(OUTPUT):
		printerr("Could not cut the split seals")
		quit(1)
		return
	if not preload("margins.gd").new().write(OUTPUT):
		printerr("Could not engrave the stage margins")
		quit(1)
		return
	if not preload("lanterns.gd").write(OUTPUT):
		printerr("Could not paint the journal lights")
		quit(1)
		return
	if not preload("bindings.gd").write(OUTPUT):
		printerr("Could not write the metal bindings")
		quit(1)
		return
	if not preload("snowbank.gd").new().write(OUTPUT):
		printerr("Could not paint the snowbank")
		quit(1)
		return
	if not preload("enamel.gd").write(SOURCE,OUTPUT):
		printerr("Could not cut the enamel sheet")
		quit(1)
		return
	if not preload("enamel.gd").atlas_file(SOURCE,OUTPUT,"wardrobe",Vector2i(1448,1086),3,64,58):
		printerr("Could not cut the wardrobe sheet")
		quit(1)
		return
	if not preload("enamel.gd").atlas_file(SOURCE,OUTPUT,"currency",Vector2i(2172,724),1,64,58,3):
		printerr("Could not strike the silver tokens")
		quit(1)
		return
	if not preload("enamel.gd").atlas_file(SOURCE,OUTPUT,"measures",Vector2i(1254,1254),3,48,43,3):
		printerr("Could not cut the training instruments")
		quit(1)
		return
	for strip in ["bindings","returns"]:
		if not preload("enamel.gd").atlas_file(SOURCE,OUTPUT,strip,Vector2i(1254,1254),3,48,43,3):
			printerr("Could not cut "+strip)
			quit(1)
			return
	if not preload("enamel.gd").atlas_file(SOURCE,OUTPUT,"gifts",Vector2i(1254,1254),4,64,56):
		printerr("Could not cut the Ranger medallions")
		quit(1)
		return
	if not preload("endposts.gd").write(SOURCE,OUTPUT):
		printerr("Could not pack the bridge stops")
		quit(1)
		return
	if not preload("keepers.gd").write(SOURCE,OUTPUT):
		printerr("Could not pack the four proof guardians")
		quit(1)
		return
	if not preload("rifts.gd").breaches(SOURCE,OUTPUT):
		printerr("Could not make the Spire impact strip")
		quit(1)
		return
	if not preload("spirits.gd").write(SOURCE,OUTPUT):
		printerr("Could not register the Spire spirits")
		quit(1)
		return
	if not preload("wings.gd").write(SOURCE,OUTPUT):
		printerr("Could not assemble the summit wings")
		quit(1)
		return
	if not preload("halls.gd").write(SOURCE,OUTPUT) or not preload("causeway.gd").new().write(OUTPUT):
		printerr("Could not paint the guardian sites")
		quit(1)
		return
	if not preload("spire_bridges.gd").new().write_spire(OUTPUT):
		printerr("Could not dress the Spire walkways")
		quit(1)
		return
	if not preload("proxy.gd").write(SOURCE,OUTPUT):
		printerr("Could not fit the proxy and its cores")
		quit(1)
		return
	if not preload("orders.gd").write(SOURCE,OUTPUT):
		printerr("Could not make the contract seals")
		quit(1)
		return
	if not _details():
		printerr("Could not pack the lanterns and trade goods")
		quit(1)
		return
	if not _mill_row():
		printerr("Could not pack the four houses")
		quit(1)
		return
	if not _portraits():
		printerr("Missing or invalid cast portrait source")
		quit(1)
		return
	if not preload("meridian.gd").write(OUTPUT):
		printerr("Could not cut the Colossus dial")
		quit(1)
		return
	if not preload("sunspikes.gd").write(SOURCE,OUTPUT):
		printerr("Could not forge the Colossus pillars")
		quit(1)
		return
	if not preload("rifts.gd").write(SOURCE,OUTPUT):
		printerr("Could not pack ice, rock and thorns")
		quit(1)
		return
	if not preload("missiles.gd").write(SOURCE,OUTPUT):
		printerr("Could not forge the arrowheads")
		quit(1)
		return
	if not preload("fletching.gd").write(OUTPUT):
		printerr("Could not fold the returning arrows")
		quit(1)
		return
	if not preload("omens.gd").write(SOURCE,OUTPUT):
		printerr("Could not pack the roadside relics")
		quit(1)
		return
	if not preload("buckle.gd").write(SOURCE,OUTPUT):
		printerr("Could not pack the skill art")
		quit(1)
		return
	if not preload("chronicle.gd").new().write(OUTPUT):
		printerr("Could not paint the illustrated journal")
		quit(1)
		return
	for pages in [
		preload("tower_watch.gd"), preload("messenger.gd"),
		preload("field_kit.gd"), preload("notebook.gd")
	]:
		if not pages.new().write(OUTPUT):
			printerr("Could not paint the town memories")
			quit(1)
			return
	if not preload("crests.gd").new().write(OUTPUT):
		printerr("Could not paint the road emblems")
		quit(1)
		return
	if not preload("shop_cat.gd").new().write(OUTPUT):
		printerr("Could not paint the shop cat")
		quit(1)
		return
	if not preload("cargo.gd").write(SOURCE,OUTPUT):
		printerr("Could not pack the winter supplies")
		quit(1)
		return
	if not preload("mains.gd").new().write(OUTPUT):
		printerr("Could not build the town heat main")
		quit(1)
		return
	if not preload("paving.gd").new().write(OUTPUT):
		printerr("Could not set the paving")
		quit(1)
		return
	if not preload("vistas.gd").write(SOURCE,OUTPUT):
		printerr("Could not paint the road horizons")
		quit(1)
		return
	if not preload("fragments.gd").write(SOURCE,OUTPUT):
		printerr("Could not pack the roadside stamps")
		quit(1)
		return
	if not preload("millrace.gd").new().write(OUTPUT):
		printerr("Could not build the mill and quarry mechanisms")
		quit(1)
		return
	if not preload("briers.gd").new().write(OUTPUT):
		printerr("Could not draw the near scrub")
		quit(1)
		return
	if not preload("actions.gd").write(SOURCE,OUTPUT):
		printerr("Could not pack the character poses")
		quit(1)
		return
	if not preload("glisten.gd").write(OUTPUT):
		printerr("Could not cut the glints")
		quit(1)
		return
	if not preload("leaders.gd").write(SOURCE,OUTPUT):
		printerr("Could not pack the elite poses")
		quit(1)
		return
	print("Packed the Northstar artwork and roadside scenery")
	quit(0)


func _portraits() -> bool:
	var sheet := Image.new()
	var err := sheet.load_png_from_buffer(FileAccess.get_file_as_bytes(SOURCE + "voices.png"))
	if err != OK or sheet.get_size() != Vector2i(1374, 1145):
		return false
	var cast := ["mira", "leia", "oren", "taren", "iven", "ranger"]
	for i in cast.size():
		# Leave the grid seams outside every 4:5 cell.
		var corner := Vector2i(458 * (i % 3) + 5, (i / 3) * 572 + 6)
		var page := sheet.get_region(Rect2i(corner, Vector2i(448, 560)))
		page.resize(128, 160, Image.INTERPOLATE_LANCZOS)
		if page.save_png(OUTPUT + "voices/" + cast[i] + ".png") != OK:
			return false
	return true


func _mill_row() -> bool:
	var master := Image.new()
	var err := master.load_png_from_buffer(FileAccess.get_file_as_bytes(SOURCE + "inn.png"))
	if err != OK or master.get_size() != Vector2i(1254,1254):
		return false
	# Leave a little breathing room around each cutout and align all the
	# doorsteps on row 327 of a 336 px cell. The clock is painted in-game.
	var street := Image.create(672,672,false,Image.FORMAT_RGBA8)
	for i in 4:
		var origin := Vector2i(627*(i%2), 581*(i/2))
		var cell := master.get_region(Rect2i(origin,Vector2i(627,581 if i < 2 else 668)))
		cell.resize(314,291 if i < 2 else 334,Image.INTERPOLATE_LANCZOS)
		var pos := Vector2i(336*(i%2)+11, 45 if i<2 else 338)
		street.blit_rect(cell,Rect2i(Vector2i.ZERO,cell.get_size()),pos)
	return street.save_png(OUTPUT+"mill_row.png")==OK



func _details() -> bool:
	var master := Image.new()
	if master.load_png_from_buffer(FileAccess.get_file_as_bytes(SOURCE+"fittings.png")) != OK:
		return false
	if master.get_size()!=Vector2i(1254,1254):
		return false
	# Paint each fitting once at its actual street size. Align the hanging
	# row at its pivot, the other two rows on their contact line.
	var atlas := Image.create(384,384,false,Image.FORMAT_RGBA8)
	var heights := [42, 102, 34, 41, 39, 52, 44, 44, 24]
	for i in 9:
		var y: int = [0,442,825][i/3]
		var height: int = [440,380,420][i/3]
		var cell := master.get_region(Rect2i((i%3)*418,y,418,height))
		for row in cell.get_height():
			for x in cell.get_width():
				if cell.get_pixel(x,row).a<0.38:
					cell.set_pixel(x,row,Color.TRANSPARENT)
		var bounds := cell.get_used_rect()
		if mini(bounds.size.x,bounds.size.y)<180:
			return false
		var art := cell.get_region(bounds)
		art.fix_alpha_edges()
		var h: int = heights[i]
		var w := roundi(art.get_width()*h/float(art.get_height()))
		art.resize(w,h,Image.INTERPOLATE_LANCZOS)
		var origin := Vector2i(128*(i%3)+(128-w)/2,128*(i/3)+(0 if i<3 else 128-h))
		atlas.blit_rect(art,Rect2i(Vector2i.ZERO,art.get_size()),origin)
	return atlas.save_png(OUTPUT+"fittings.png")==OK
