extends RefCounted
## A proof occupies 940 world units. A 192-pixel parallax range keeps the
## landmark visible under the name strip even with a wall behind the Ranger.
const SCENES := {"iron":"foundry","prism":"prismcourt","blight":"glasshouse","hush":"belfry",
	"archive":"stacks","loom":"silk","kiln":"oroboros","vault":"resonance",
	"gauge":"astrolabe","zero":"summit","eclipse":"zenith"}


static func write(source: String, output: String) -> bool:
	var here := DirAccess.open(output)
	if here==null or here.make_dir_recursive("halls")!=OK:
		return false
	for k in SCENES:
		var picture := Image.new()
		if picture.load_png_from_buffer(FileAccess.get_file_as_bytes(source+SCENES[k]+".png"))!=OK:
			return false
		if picture.get_size()!=Vector2i(2172,724):
			return false
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(864,288,Image.INTERPOLATE_LANCZOS)
		if picture.save_png(output+"halls/"+k+".png")!=OK:
			return false
	return true
