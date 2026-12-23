# Run from godot/ with godot --headless -s ../tools/atlas.gd -- input.png output.webp
extends SceneTree

func _initialize():
	var args := OS.get_cmdline_user_args()
	var source := Image.load_from_file(args[0])
	source.convert(Image.FORMAT_RGBA8)
	var pixels := source.get_data()
	# Threshold the paper matte before downsampling. Leave a soft antialiased edge.
	for i in range(3, pixels.size(), 4):
		pixels[i] = roundi(smoothstep(0.84, 0.94, pixels[i] / 255.0) * 255)
	var sheet := Image.create_from_data(source.get_width(),source.get_height(),false,Image.FORMAT_RGBA8,pixels)
	sheet.fix_alpha_edges()
	sheet.resize(1024,1024,Image.INTERPOLATE_LANCZOS)
	quit(sheet.save_webp(args[1], true, 0.9))
