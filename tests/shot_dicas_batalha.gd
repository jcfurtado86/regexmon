extends "res://tests/playthrough.gd"
# Capturas das dicas na batalha (a partir do 2º erro, no quadro do topo):
#   ataque: 2 ataques errados;
#   defesa: 1 ataque errado, ataque certo e 1 defesa errada (2º erro da batalha).
# Uso: SHOTS=<pasta> godot --path . -s res://tests/shot_dicas_batalha.gd   (com janela)
# Apaga o save e a telemetria locais.
var shots := OS.get_environment("SHOTS")
var n := 0

func shot(name: String) -> void:
	await process_frame
	await process_frame
	n += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [shots, n, name])

func bm():
	return map().get_node("battle_menu_control")

# Espera o menu de resposta (avançando falas).
func wait_menu() -> void:
	for i in 60:
		if map().name != "BattleScene":
			return
		var b = bm()
		if b.arrow.visible and not b.typing_mode and not b.input_blocked:
			return
		await press("z")
		await create_timer(0.25).timeout

func answer(text: String, name: String) -> void:
	await wait_menu()
	if map().name != "BattleScene":
		return
	var b = bm()
	if text == "<certo>":
		text = b._debug_answer()
	b.text_input.text = text
	b._update_underline(text)
	await shot(name + "_resposta")
	b.selected = b.Option.ATACAR
	await press("z")
	await create_timer(0.7).timeout
	await shot(name + "_fala")

func battle(id: String) -> void:
	sm.transition_to_battle("res://scenes/batalha/battle_scene.tscn", GS.enemy_data_for(id))
	await pump(func(): return map().name == "BattleScene", 30)
	await create_timer(1.0).timeout

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("DICAS")
	await create_timer(0.5).timeout
	await pump(func(): return idle())

	# Ataque: [xyz]
	await battle("grama_lista")
	await answer("a", "ataque_erro1")
	await answer("b", "ataque_erro2_dica")
	await wait_menu()
	await shot("ataque_menu_com_dica")

	await pump(func(): return idle(), 200, true)
	# Defesa
	await pump(func(): return idle(), 200)
	await battle("grama_lista_negada")
	await answer("0", "defesa_ataque_erro1")
	await answer("<certo>", "defesa_ataque_certo")
	await answer("[a-z]", "defesa_erro2_dica")
	await wait_menu()
	await shot("defesa_menu_com_dica")
	quit(0)
