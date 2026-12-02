extends "res://tests/playthrough.gd"
# Missões opcionais e moradores do mapa por telas:
#   - missão bloqueada enquanto a jogadora não conhece o grupo de símbolos;
#   - missão concluída (exercícios certos) dá 2 pontos de domínio; repetida, 1;
#   - professor da trilha fechado antes do ginásio 3;
#   - moradores falam as dicas.
# Uso: godot --headless --path . -s res://tests/test_missoes.gd
# Apaga o save e a telemetria locais.

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTEMISSAO")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	var DB = root.get_node("DialogueBox")
	var npcs: Dictionary = St().TOWN_NPCS

	print("== Bloqueios")
	await talk_at(npcs.motorista[0])
	await create_timer(0.3).timeout
	check(DB.active, "motorista fala")
	await pump(func(): return idle())
	check(not GS.flag("missao_horarios"), "sem quantificadores, a missão fica bloqueada")
	check(GS.can_enter("lab_escape") != "", "laboratório fechado antes do ginásio 3")

	print("== Missões concluídas")
	GS.unlocked = ["rep", "quant", "anchor", "outros"]
	for m in [["motorista", "horarios", "quant"], ["vigia", "placas", "quant"], ["porteiro", "cracha", "anchor"], ["locutor", "radio", "anchor"]]:
		var before: int = GS.mastery[m[2]]
		await talk_at(npcs[m[0]][0])
		await pump(func(): return idle())
		check(GS.flag("missao_" + m[1]), "missão %s concluída" % m[1])
		check(GS.mastery[m[2]] == before + 2, "missão %s deu experiência (%d -> %d)" % [m[1], before, GS.mastery[m[2]]])
		var again: int = GS.mastery[m[2]]
		await talk_at(npcs[m[0]][0])
		await pump(func(): return idle())
		check(GS.mastery[m[2]] == again + 1, "repetir a missão dá 1 ponto (%d -> %d)" % [again, GS.mastery[m[2]]])

	print("== Dicas dos moradores")
	for id in ["estudante1", "estudante2", "morador"]:
		await talk_at(npcs[id][0])
		await create_timer(0.3).timeout
		check(DB.active, "%s fala" % id)
		await pump(func(): return idle())

	var csv := FileAccess.get_file_as_string("user://telemetria.csv")
	check(csv.contains("missao_horarios_1"), "exercícios das missões na telemetria")
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
