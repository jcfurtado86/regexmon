extends "res://tests/playthrough.gd"
# Mapa do campus (menu MAPA): abre, mostra a jogadora e o objetivo e fecha.
# Uso: SHOTS=<pasta> godot --path . -s res://tests/shot_mapa_menu.gd   (com janela)
# Apaga o save e a telemetria locais.
func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTEMAPA")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	var M = root.get_node("MapaCampus")
	St().show_map()
	await create_timer(0.5).timeout
	check(M.active and M.visible, "mapa abre")
	check(M._goal.visible, "objetivo marcado")
	if OS.get_environment("SHOTS") != "":
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/mapa_menu.png")
	await press("ui_cancel")
	await create_timer(0.4).timeout
	check(not M.active and not St().busy, "ESC fecha o mapa")
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
