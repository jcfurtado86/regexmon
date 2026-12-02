extends SceneTree
# Captura da abertura (logos SERDE, CCC e UNIFAP) quando todas estão visíveis.
# Uso: SHOTS=<pasta> godot --path . -s res://tests/shot_splash.gd   (com janela)
func _initialize() -> void:
	_run()

func _run() -> void:
	var splash = load("res://scenes/Splash.tscn").instantiate()
	root.add_child(splash)
	await create_timer(3.0).timeout
	await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/splash.png")
	quit(0)
