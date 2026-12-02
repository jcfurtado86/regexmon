extends "res://tests/playthrough.gd"
# Ferramenta: capturas do Town com tiles marcados (vermelho: MARKS_A, azul:
# MARKS_B, listas JSON de [x, y]) centradas em pontos dados.
# Uso: MARKS_A=<json> MARKS_B=<json> PTS="x,y;..." PREFIX=<nome> SHOTS=<pasta>
#      godot --path . -s res://tests/shot_marks.gd
# Apaga o save e a telemetria locais.
func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate(); sm.name = "SceneManager"; root.add_child(sm); current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("MARCAS")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	var p := player()
	p.get_node("Sprite").modulate.a = 0.0
	root.get_node("HUD").layer = -100
	var cam: Camera2D = p.get_node("Camera2D")
	cam.zoom = Vector2(0.75, 0.75)
	var a: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("MARKS_A")))
	var b: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("MARKS_B")))
	var layer := Node2D.new()
	layer.z_index = 100
	layer.draw.connect(func():
		for t in a:
			layer.draw_rect(Rect2(t[0], t[1], 16, 16), Color(1, 0, 0, 0.45))
		for t in b:
			layer.draw_rect(Rect2(t[0], t[1], 16, 16), Color(0, 0.4, 1, 0.45)))
	map().get_node("Node2D").add_child(layer)
	layer.global_position = Vector2.ZERO   # marcas em coordenadas globais
	var pts := OS.get_environment("PTS").split(";")
	for i in pts.size():
		var xy := pts[i].split(",")
		p.global_position = Vector2(float(xy[0]), float(xy[1]))
		cam.reset_smoothing()
		for k in 4:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s_%02d.png" % [OS.get_environment("SHOTS"), OS.get_environment("PREFIX"), i])
	quit(0)
