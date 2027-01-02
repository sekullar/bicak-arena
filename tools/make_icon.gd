extends SceneTree
## Turns drawings into pictures for tools/make_icon.py. After --: pairs of a drawing and a size, file.svg=256; the picture lies beside it.


func _init() -> void:
	for job in OS.get_cmdline_user_args():
		var file := job.get_slice("=", 0)
		var size := int(job.get_slice("=", 1))
		var picture := Image.new()
		# Twice as large and then halved: the edges become calmer.
		if picture.load_svg_from_string(FileAccess.get_file_as_string(file), size * 2.0 / 1024.0) != OK:
			quit(1)
			return
		picture.resize(size, size, Image.INTERPOLATE_LANCZOS)
		picture.save_png("%s_%d.png" % [file.get_basename(), size])
	quit()
