extends Node
## Photographs the real main menu.
##
##   godot --path . res://scenes/test/shoot_menu.tscn -- OUT.png WIDTH HEIGHT [seconds=3]

func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	AudioManager.enabled = false
	var args := OS.get_cmdline_user_args()
	var size := Vector2i(int(args[1]), int(args[2]))
	DisplayServer.window_set_size(size)
	get_window().size = size
	var menu := (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(menu)
	await get_tree().create_timer(float(args[3].trim_prefix("seconds=")) if args.size() > 3 else 3.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
