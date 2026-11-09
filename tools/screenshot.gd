extends SceneTree
## Developer aid: saves PNGs of every screen at the current window size.
## Run (needs a window, not --headless):
##   godot --path . --resolution 1280x720 -s tools/screenshot.gd -- <output_dir>
## <output_dir> defaults to user://shots.


func _initialize() -> void:
	var out_dir := "user://shots"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var nav := root.get_node("SceneNav")
	var size := DisplayServer.window_get_size()
	for name in nav.SCREENS:
		nav.params = {"activity_id": "wash_hands"}
		var screen: Node = (load(nav.SCREENS[name]) as PackedScene).instantiate()
		root.add_child(screen)
		for i in 3:
			await process_frame
		var image := root.get_texture().get_image()
		image.save_png("%s/%s_%dx%d.png" % [out_dir, name, size.x, size.y])
		screen.queue_free()
		await process_frame
	quit()
