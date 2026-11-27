extends SceneTree
## Vista entera de cada página pedida.
func _init() -> void:
	_run()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	for id in args.slice(1):
		var level := Level.load_level(id)
		var sim := Sim.new()
		sim.setup(level.mode, level)
		var view := LevelView.new()
		root.add_child(view)
		view.manual = true
		view.reduce_effects = true
		view.setup(sim, level)
		view.camera.zoom = view.camera.overview_zoom()
		view.camera.center = sim.size * 0.5
		for i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(id + ".png"))
		view.queue_free()
		await process_frame
	quit()
