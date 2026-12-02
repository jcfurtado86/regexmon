extends "res://tests/playthrough.gd"
# Capturas em outro idioma (REGEXMON_LANG=en): tela inicial, fala, HUD, batalha,
# grimório, mapa e livro da biblioteca, para revisar a tradução.
# Uso: REGEXMON_LANG=en SHOTS=<pasta> godot --path . -s res://tests/shot_idioma.gd   (com janela)
# Apaga o save e a telemetria locais.
var shots := OS.get_environment("SHOTS")

func shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/idioma_%s.png" % [shots, name])

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.5).timeout
	await shot("0_titulo")
	sm.start_new_game("IDIOMA")
	await create_timer(1.0).timeout
	await shot("1_fala")
	await pump(func(): return idle())
	await shot("2_hud")
	check(await enter_building("cc"), "entra no CC")
	await create_timer(1.0).timeout
	await shot("3_chico")
	await pump(func(): return GS.step == GS.Step.MET_CHICO and idle())
	sm.transition_to_battle("res://scenes/batalha/battle_scene.tscn", GS.enemy_data_for("grama_lista"))
	await pump(func(): return map().name == "BattleScene", 30)
	await create_timer(1.5).timeout
	await shot("4_batalha")
	var bm = map().get_node("battle_menu_control")
	map().get_node("dialog_control").visible = false
	map().get_node("selector_menu_control").visible = false
	bm.current_mode = "defense"
	bm.open_battle_menu()
	await create_timer(0.5).timeout
	await shot("5_defesa")
	bm.current_mode = "attack_1"
	bm.open_battle_menu()
	await create_timer(0.5).timeout
	await shot("6_ataque")
	print("\n%d falha(s)." % failures)
	quit(0)
