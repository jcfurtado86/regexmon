extends "res://tests/playthrough.gd"
# Teste da interface da batalha: seletor, fala do seletor, Lv de dois dígitos
# e a linha do feitiço com letras de perna (g, j, p, q, y).
# Uso: godot --path . -s res://tests/test_battle_ui.gd   (com janela, para as capturas)
# SHOTS=<pasta> grava capturas de tela. Apaga o save e a telemetria locais.

var shots := OS.get_environment("SHOTS")

func shot(name: String) -> void:
	if shots == "":
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(shots + "/bat_" + name + ".png")

func selector() -> Node:
	return map().get_node("selector_menu_control")

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTEBAT")
	await create_timer(0.5).timeout
	await pump(func(): return idle())

	# Lv 15: todos os grupos liberados e no domínio máximo.
	for g in GS.GROUPS:
		if not GS.unlocked.has(g):
			GS.unlocked.append(g)
		GS.mastery[g] = 100

	print("== Abertura: setas durante a fala não movem o seletor")
	sm.transition_to_battle("res://scenes/batalha/battle_scene.tscn", GS.enemy_data_for("ginasio3_3"))
	await create_timer(2.2).timeout
	check(map().name == "BattleScene", "batalha aberta")
	await shot("0_abertura")
	await press("ui_down")
	await press("ui_down")
	await press("ui_up")
	await press("ui_down")
	check(selector().selected_option == 0, "seletor parado durante a fala: %d" % selector().selected_option)
	await press("z")
	await create_timer(0.4).timeout
	check(selector().selected_option == 0, "seletor abre em LUTAR")
	check(selector().prompt_label.text.begins_with("Sufixomon quer lutar"), "fala do seletor: " + selector().prompt_label.text)
	await shot("1_seletor")

	print("== Lv de dois dígitos")
	var lv: Label = map().get_node("Player/LevelLabel")
	check(lv.text == "Lv15", "Lv mostrado: " + lv.text)

	print("== Menu de ataque: linha do feitiço com g")
	await press("z")              # LUTAR
	await pump(func(): return map().get_node("battle_menu_control").arrow.visible, 20)
	await create_timer(0.4).timeout
	var bm = map().get_node("battle_menu_control")
	var l2: Label = bm.label2
	check(l2.size.y >= 13, "linha do feitiço com altura para a perna do g (%.1f)" % l2.size.y)
	await shot("2_ataque")

	print("== Errar o ataque: fala do seletor muda")
	bm.text_input.text = "xyz"
	bm.selected = bm.Option.ATACAR
	bm.update_arrow()
	await press("z")
	await create_timer(0.4).timeout
	await press("z")
	await create_timer(0.4).timeout
	for i in 6:
		if selector().visible and not map().get_node("dialog_control").visible:
			break
		await press("z")
	check(selector().prompt_label.text.begins_with("Sufixomon resistiu"), "fala depois do erro: " + selector().prompt_label.text)
	await shot("3_seletor_erro")

	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
