extends Node
## Photographs the letters the damage numbers are made of, in the game's own
## font, for tools/pack_fx.py to put on the effects sheet.
##
##   godot --path . res://scenes/test/fx_glyphs.tscn -- OUTFOLDER/glyphs
##
## Writes OUTFOLDER/glyphs_fill.png, _edge.png (the same letters, fatter: the
## outline) and .json (where each is, and how far on the next one starts).

const LETTERS := "0123456789.,+-!/%xABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwyz"
const SIZE := 72
const TALL := 96
const EDGE := 17
const PAD := 12.0
const WIDE := 1024


func _ready() -> void:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 1.15
	var places := {}
	var at := Vector2(0.0, 0.0)
	for letter: String in LETTERS:
		var along := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		var wide := ceilf(along + PAD * 2.0)
		if at.x + wide > WIDE:
			at = Vector2(0.0, at.y + TALL)
		places[letter] = [at.x, at.y, wide, along]
		at.x += wide
	var out := OS.get_cmdline_user_args()[0]
	for edge: bool in [false, true]:
		var view := SubViewport.new()
		view.size = Vector2i(WIDE, int(at.y) + TALL)
		view.transparent_bg = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var paper := Node2D.new()
		paper.draw.connect(func() -> void:
			for letter: String in places:
				var spot := Vector2(places[letter][0] + PAD, places[letter][1] + 70.0)
				if edge:
					paper.draw_string_outline(
						font, spot, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, EDGE)
				paper.draw_string(font, spot, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE))
		view.add_child(paper)
		add_child(view)
		for _i in 4:
			await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s_%s.png" % [out, "edge" if edge else "fill"])
	var file := FileAccess.open(out + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"size": SIZE, "tall": TALL, "pad": PAD, "at": places}))
	file.close()
	get_tree().quit()
