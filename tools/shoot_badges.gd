extends Node
## Photographs every land for ZoneBadge: assets/sprites/land_badges.png, one
## 256 x 176 picture to a land, side by side in zones.json's order.
##
##   godot --path . --rendering-method mobile res://scenes/test/shoot_badges.tscn
##
## The pictures are the real lands, so after a land changes, run this again.

const TILE := Vector2i(256, 176)
const OUT := "res://assets/sprites/land_badges.png"


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	SaveManager.wipe()
	AudioManager.enabled = false
	var shot := TILE * 2
	DisplayServer.window_set_size(shot)
	get_window().size = shot
	var sheet := Image.create(TILE.x * ZoneManager.zone_count(), TILE.y, false, Image.FORMAT_RGB8)
	for i in ZoneManager.zone_count():
		var back := MenuBackdrop.new()
		back.land_index = i
		add_child(back)
		await get_tree().create_timer(2.2).timeout
		await RenderingServer.frame_post_draw
		var picture := back.picture()
		var whole := picture.get_size()
		var cut := Vector2i(mini(whole.x, whole.y * TILE.x / TILE.y), mini(whole.y, whole.x * TILE.y / TILE.x))
		picture = picture.get_region(Rect2i((whole - cut) / 2, cut))
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, TILE), Vector2i(TILE.x * i, 0))
		back.queue_free()
		await get_tree().process_frame
	sheet.save_png(ProjectSettings.globalize_path(OUT))
	print("wrote ", OUT)
	get_tree().quit()
