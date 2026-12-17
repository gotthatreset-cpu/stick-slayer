extends Node
## A picture of what is behind the title, with the logo where the menu puts it.
##
##   godot --path . res://scenes/test/shoot_title.tscn -- OUT.png WIDTH HEIGHT [world=1] [stage=1] [seconds=3]

func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	SaveManager.wipe()
	AudioManager.enabled = false
	var args := OS.get_cmdline_user_args()
	var size := Vector2i(int(args[1]), int(args[2]))
	DisplayServer.window_set_size(size)
	get_window().size = size
	var o := {}
	for arg: String in args.slice(3):
		var parts := arg.split("=", true, 1)
		o[parts[0]] = parts[1] if parts.size() > 1 else "yes"
	Hero.crowns = int(o.get("world", "1")) - 1
	Hero.enter_world(int(o.get("world", "1")))
	Hero.best_stage = int(o.get("stage", "1"))
	Hero.stage = Hero.best_stage
	var back := MenuBackdrop.new()
	add_child(back)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/sprites/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var wide := minf(size.x - 32.0, 560.0) if size.y > size.x else clampf(size.x * 0.38, 420.0, 640.0)
	logo.size = Vector2(wide, wide * logo.texture.get_height() / logo.texture.get_width())
	logo.position = Vector2((size.x - wide) * 0.5, size.y * 0.04) if size.y > size.x \
		else Vector2(size.x * 0.045, size.y * 0.09)
	add_child(logo)
	await get_tree().create_timer(float(o.get("seconds", "3"))).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
