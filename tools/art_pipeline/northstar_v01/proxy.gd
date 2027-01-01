extends RefCounted
## The boot of the sixth core crosses the regular grid by four source
## pixels. Place the cut on the clear strip between the prism and boots.
static func write(source: String, output: String) -> bool:
	var image := Image.new()
	for name in ["automaton.png","reliquary.png"]:
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(source+name))!=OK:
			return false
		if image.get_size()!=Vector2i(1536,1024):
			return false
		image.resize(516,344,Image.INTERPOLATE_LANCZOS)
		if image.save_png(output+name)!=OK:
			return false
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(source+"vigil.png"))!=OK:
		return false
	if image.get_size()!=Vector2i(1163,1353):
		return false
	image.resize(480,558,Image.INTERPOLATE_LANCZOS)
	if image.save_png(output+"vigil.png")!=OK:
		return false
	for file in ["compass.png","satchel.png"]:
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(source+file))!=OK:
			return false
		if image.get_size()!=Vector2i(2172,724):
			return false
		image.resize(552,184,Image.INTERPOLATE_LANCZOS)
		if image.save_png(output+file)!=OK:
			return false
	return preload("enamel.gd").atlas_file(source,output,"cores",Vector2i(1536,1024),2,64,58,3,[0,512,1000,1536])
