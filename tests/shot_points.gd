extends "res://tests/playthrough.gd"
# Ferramenta: capturas da tela centradas em pontos do Town (para comparar antes
# e depois de mudanças no mapa). A jogadora fica escondida.
# Uso: PTS="x,y;x,y" PREFIX=<nome> SHOTS=<pasta> [HUD=1] godot --path . -s res://tests/shot_points.gd
# Apaga o save e a telemetria locais.
func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate(); sm.name = "SceneManager"; root.add_child(sm); current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("FOTOS")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	var cam: Camera2D = player().get_node("Camera2D")
	player().get_node("Sprite").modulate.a = 0.0
	player().get_node("Shadow").modulate.a = 0.0
	if OS.get_environment("HUD") != "1":
		root.get_node("HUD").layer = -100   # HUD=1 mantém a faixa e a bússola
	var pts := OS.get_environment("PTS").split(";")
	for i in pts.size():
		var p := pts[i].split(",")
		player().global_position = Vector2(float(p[0]), float(p[1]))
		cam.reset_smoothing()
		for k in 4:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s_%02d.png" % [OS.get_environment("SHOTS"), OS.get_environment("PREFIX"), i])
	quit(0)
