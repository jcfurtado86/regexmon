extends "res://tests/playthrough.gd"
# Capturas das missões secundárias (cada fala, exercício e conclusão) e da dica
# na batalha, que aparece no quadro do topo a partir do 2º erro.
# Uso: SHOTS=<pasta> godot --path . -s res://tests/shot_missoes.gd   (com janela)
# Apaga o save e a telemetria locais.
var shots := OS.get_environment("SHOTS")

func shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [shots, name])

# Conversa com o NPC e captura cada tela nova de fala ou de escolha.
func play_mission(npc: String) -> void:
	var DB = root.get_node("DialogueBox")
	await talk_at(St().TOWN_NPCS[npc][0])
	var last := ""
	var n := 0
	for i in 80:
		await create_timer(0.35).timeout
		if idle():
			break
		if not DB.active:
			continue
		var page: String = DB._text_label.text + str(DB._choosing)
		if page != last:
			last = page
			n += 1
			await shot("missao_%s_%02d" % [npc, n])
		if DB._choosing:
			var pick := 0
			if not DB._choice_options.has("Ajudar"):
				pick = quiz_answer(DB._choice_options)
				if OS.get_environment("ERRAR") != "":
					pick = (pick + 1) % DB._choice_options.size()   # resposta errada, para ver a explicação
			for k in pick:
				await press("ui_down")
			if n > 0:
				await shot("missao_%s_%02d_escolha" % [npc, n])
		await press("z")

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("MISSOES")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	GS.step = GS.Step.GYM3
	GS.unlocked = ["rep", "quant", "anchor", "outros"]
	var npcs := [] if OS.get_environment("SO_BATALHA") != "" else ["vigia", "motorista", "porteiro", "locutor"]
	if OS.get_environment("ERRAR") != "":
		npcs = ["vigia"]
	for npc in npcs:
		await play_mission(npc)
		await pump(func(): return idle())

	if OS.get_environment("ERRAR") != "":
		quit(0)
		return
	# Dica na batalha: dois ataques errados (o 2º erro mostra a dica no quadro do topo).
	sm.transition_to_battle("res://scenes/batalha/battle_scene.tscn", GS.enemy_data_for("grama_lista"))
	await pump(func(): return map().name == "BattleScene", 30)
	var bm = map().get_node("battle_menu_control")
	var errors := 0
	for i in 60:
		await create_timer(0.3).timeout
		if bm.arrow.visible and not bm.typing_mode and not bm.input_blocked:
			if errors == 2:
				await create_timer(0.4).timeout
				await shot("batalha_dica_menu")
				break
			bm.text_input.text = "0"   # não casa com nenhum desafio de lista
			bm._update_underline("0")
			await shot("batalha_erro_%d_resposta" % (errors + 1))
			bm.selected = bm.Option.ATACAR
			await press("z")
			errors += 1
			await create_timer(0.6).timeout
			await shot("batalha_erro_%d" % errors)
		else:
			await press("z")
	print("\n%d falha(s)." % failures)
	quit(0)
