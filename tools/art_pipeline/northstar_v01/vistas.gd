extends RefCounted
## Lock the five skies to the 2 px brush of the valley. The upper margin above
## the eclipse keeps its thin ring clear of a boss's name and status.
const PAINTINGS := ["dawn","cataract","delve","ashvale","threshold"]


static func write(src: String, output: String) -> bool:
	for key in PAINTINGS:
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(src+key+".png")) != OK:
			return false
		if image.get_size() != Vector2i(2172,724):
			return false
		image.resize(864,288,Image.INTERPOLATE_LANCZOS)
		image.convert(Image.FORMAT_RGB8)
		var sky := Image.create(864,360,false,Image.FORMAT_RGB8)
		var border := 36 if key=="threshold" else 0
		sky.blit_rect(image,Rect2i(0,0,864,288),Vector2i(0,border))
		for y in border:
			for x in 864:
				var u := absf(y-float(border))/border
				var c := image.get_pixel(x,maxi(0,(border-y-1)/3))
				sky.set_pixel(x,y,c.lerp(Color("140e22"),smoothstep(0.0,0.96,u)*0.88))
		# Extend reflections beneath the viaducts, using material from the bottom
		# of each painting. Keep the recesses dark where the action bar appears.
		for y in range(border+288,360):
			var depth := y-border-287
			var sample := 287-mini(28,(depth-1)/3)
			if key=="cataract":
				sample = 287-roundi(25.0*absf(sin(float(depth-1)*0.039)))
			for x in 864:
				var c := image.get_pixel(x,sample)
				var u := smoothstep(284,359,y)
				sky.set_pixel(x,y,c.lerp(Color("0b1023"),u*0.88))
		if sky.save_png(output+"passes/"+key+".png") != OK:
			return false
	return true
