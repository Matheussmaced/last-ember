## Gera assets/splash.png (abertura do jogo, no lugar da logo da engine).
## Precisa de janela: godot --path . res://tools/make_splash.tscn
extends Node

func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 360)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var holder := Control.new()
	holder.theme = UITheme.build()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp.add_child(holder)
	var screen := LoadingScreen.new(false, 7, true)
	screen.animated = false
	holder.add_child(screen)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	img.save_png("res://assets/splash.png")
	print("SPLASH_OK")
	get_tree().quit()
