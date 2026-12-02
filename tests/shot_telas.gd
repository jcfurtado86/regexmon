extends "res://tests/playthrough.gd"
# Captura de todas as telas do jogo: as telas do mapa do campus (Town.tscn) e
# a sala de cada prédio (scenes/interiores/), com todos os personagens visíveis.
# Uso: SHOTS=<pasta> godot --path . -s res://tests/shot_telas.gd   (com janela)
# Apaga o save e a telemetria locais.
const MAPA := preload("res://scripts/mapa/MapaTelas.gd")

func save(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), name])

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTETELAS")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	GS.step = GS.Step.GYM3
	for id in St()._npcs:
		St()._npcs[id].set_active(true)
	player().visible = false
	var cam: Camera2D = map().get_node("CameraTelas")
	cam.set_process(false)
	for code in MAPA.SCREENS:
		cam.global_position = MAPA.origin_of(code)
		await create_timer(0.15).timeout
		await save("tela_" + code)
	player().visible = true
	for iid in GS.INTERIORS:
		GS.current_interior = iid
		sm.change_scene_and_spawn_player(GS.interior_scene(iid), GS.INTERIOR_SPAWN, Vector2(0, -1))
		await create_timer(0.4).timeout
		for id in St()._npcs:
			St()._npcs[id].set_active(true)
		await save("sala_" + iid)
	print("\n%d falha(s)." % failures)
	quit(0)
