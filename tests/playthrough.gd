extends SceneTree

# Dados no idioma do teste (REGEXMON_LANG; padrão: português). Scripts -s não têm autoloads.
const I18N := preload("res://scripts/autoload/I18n.gd")
# Teste de ponta a ponta: joga a história inteira simulando o teclado.
# Uso: godot --headless --path . -s res://tests/playthrough.gd
# Apaga o save local antes de começar.

var sm: Node
var GS: Node
var failures := 0
# Multiplica as pausas entre teclas (1.0 = teste rápido; a demonstração usa mais).
var pace := 1.0

func _initialize():
	_run()

func check(ok: bool, msg: String) -> void:
	print(("  ok   " if ok else "  FALHA ") + msg)
	if not ok:
		failures += 1

func press(action: String, hold := 0.05, after := 0.3) -> void:
	var e := InputEventAction.new(); e.action = action; e.pressed = true
	Input.parse_input_event(e)
	await create_timer(hold).timeout
	var r := InputEventAction.new(); r.action = action; r.pressed = false
	Input.parse_input_event(r)
	await create_timer(after * pace).timeout

func key(code: Key) -> void:
	var e := InputEventKey.new(); e.keycode = code; e.physical_keycode = code; e.pressed = true
	Input.parse_input_event(e)
	await create_timer(0.05).timeout
	var r := InputEventKey.new(); r.keycode = code; r.physical_keycode = code; r.pressed = false
	Input.parse_input_event(r)
	await create_timer(0.25 * pace).timeout

func map() -> Node:
	return sm.current_map()

func player() -> Node:
	return get_first_node_in_group("player")

func idle() -> bool:
	var st = root.get_node("Story")
	return map().name != "BattleScene" and not st.busy and not root.get_node("DialogueBox").active \
		and not sm.get_node("ScreenTransition/AnimationPlayer").is_playing()

# Avança diálogos e batalhas até a condição valer.
# wrong = true responde vazio (para testar derrota).
func pump(cond: Callable, max_iter := 600, wrong := false) -> bool:
	for i in max_iter:
		if cond.call():
			return true
		var cur := map()
		if cur.name == "BattleScene":
			var bm = cur.get_node("battle_menu_control")
			if bm.arrow.visible and not bm.typing_mode and not bm.input_blocked:
				if wrong:
					bm.text_input.text = ""
					bm.selected = bm.Option.ATACAR
					bm.update_arrow()
				else:
					await key(KEY_F10)
				await press("z")
				continue
		var DBc = root.get_node("DialogueBox")
		if DBc._choosing:
			for k in quiz_answer(DBc._choice_options):
				await press("ui_down")
		await press("z")
	return cond.call()

func walk(action: String, seconds: float) -> void:
	await press(action, seconds, 0.2)

func teleport(pos: Vector2, dir := Vector2(0, -1)) -> void:
	player().player_spawn(pos, dir)
	await create_timer(0.2 * pace).timeout

func wait_map(scene_path: String, timeout := 5.0) -> bool:
	var t := 0.0
	while t < timeout:
		if map().scene_file_path == scene_path and idle_transition():
			return true
		await create_timer(0.2).timeout
		t += 0.2
	return false

func idle_transition() -> bool:
	return not sm.get_node("ScreenTransition/AnimationPlayer").is_playing()

func enter_building(iid: String) -> bool:
	var cfg: Dictionary = GS.INTERIORS[iid]
	await teleport(cfg.exit, Vector2(0, -1))
	await walk("ui_up", 0.35)
	return await wait_map(GS.interior_scene(iid)) and GS.current_interior == iid

func leave_building() -> bool:
	await teleport(GS.INTERIOR_SPAWN, Vector2(0, 1))
	await walk("ui_down", 0.35)
	return await wait_map(GS.MAP_TOWN)

# Tile logo em frente a um guarda de saída (rival e guardiões), do lado de dentro da tela.
func guard_front(id: String) -> Vector2:
	var g = St()._npcs[id]
	return g.global_position - g.guard_dir * 16

func St() -> Node:
	return root.get_node("Story")

var _answers := {}   # opções de exercício -> índice da resposta certa (livros, trilha, missões)

func quiz_answer(options: Array) -> int:
	if _answers.is_empty():
		var lib = JSON.parse_string(FileAccess.get_file_as_string(I18N.data_path("biblioteca.json")))
		var mis = JSON.parse_string(FileAccess.get_file_as_string(I18N.data_path("missoes.json")))
		for item in lib.estantes + mis.labs + mis.missions:
			for ex in item.exercises:
				_answers[str(ex.options)] = int(ex.answer)
	return _answers.get(str(options), 0)

func talk_at(npc_tile: Vector2) -> void:
	await teleport(npc_tile + Vector2(0, 16), Vector2(0, -1))
	await press("z")

func grass_battles() -> void:
	var guard := 0
	while not GS.pending_grass.is_empty() and guard < 10:
		guard += 1
		var before: int = GS.pending_grass.size()
		sm.transition_to_battle("res://scenes/batalha/battle_scene.tscn", GS.next_grass_enemy())
		await pump(func(): return GS.pending_grass.size() < before and idle())
	check(GS.pending_grass.is_empty(), "encontros roteirizados da grama concluídos")

# Treino extra na grama até o domínio pedido pelo ginásio (GYM_MASTERY).
func train(group: String) -> void:
	var guard := 0
	while GS.mastery_level(group) < GS.GYM_MASTERY and guard < 20:
		guard += 1
		sm.transition_to_battle("res://scenes/batalha/battle_scene.tscn", GS.next_grass_enemy())
		await pump(func(): return map().name == "BattleScene", 30)
		await pump(func(): return map().name != "BattleScene" and idle(), 300)
	print("  treino: %s Lv %d em %d batalha(s)" % [group, GS.mastery_level(group), guard])
	check(GS.mastery_level(group) >= GS.GYM_MASTERY, "treino na grama até %s Lv %d" % [group, GS.GYM_MASTERY])

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	check(sm._title != null and sm._title.visible, "tela inicial aparece")
	sm.start_new_game("TESTE01")
	await create_timer(0.5).timeout
	var S = GS.Step

	print("== Início")
	check(GS.step == S.START, "começa na etapa START")
	check(player().global_position == GS.START_POS, "jogadora em frente ao Bloco de CC")
	await pump(func(): return idle())

	print("== Porta trancada (DEPLA antes da hora)")
	await teleport(GS.INTERIORS.depla.exit)
	await walk("ui_up", 0.3)
	await create_timer(0.5).timeout
	check(root.get_node("DialogueBox").active, "mensagem de porta trancada aparece")
	await pump(func(): return idle())
	check(map().scene_file_path == GS.MAP_TOWN, "continua no Town")

	print("== Bloco de CC e Vô Chico")
	check(await enter_building("cc"), "entra no Bloco de CC")
	await pump(func(): return GS.step == S.MET_CHICO and idle())
	check(GS.step == S.MET_CHICO, "conversa com o Vô Chico concluída")
	check(await leave_building(), "sai do Bloco de CC")
	check(player().global_position == GS.INTERIORS.cc.exit, "reaparece na porta do CC")

	print("== Luz no campo")
	await talk_at(St().TOWN_NPCS.faisca[0])
	await pump(func(): return GS.step == S.GOT_REP and idle())
	check(GS.unlocked.has("rep"), "representantes liberados")

	print("== Grama bloqueada antes do treino")
	check(not GS.grass_enabled(), "sem encontros antes do treino")

	print("== DEPLA e Vó Rita (treino)")
	check(await enter_building("depla"), "entra no DEPLA")
	await talk_at(St().INTERIOR_NPCS.depla.vo_rita[0])
	await pump(func(): return GS.step == S.TRAINED and idle())
	check(GS.completed.has("treino"), "batalha de treino vencida")
	check(GS.pending_grass.size() == 2, "2 encontros roteirizados de lista na grama")
	check(await leave_building(), "sai do DEPLA")

	print("== Rival exige treino na grama")
	await talk_at(St().TOWN_NPCS.rival_quadra[0])
	await pump(func(): return idle())
	check(GS.step == S.TRAINED, "rival recusa antes do treino")
	await grass_battles()
	await train("rep")

	print("== Derrota na Quadra (3 erros)")
	await talk_at(St().TOWN_NPCS.rival_quadra[0])
	await pump(func(): return map().name == "BattleScene", 30)
	await pump(func(): return idle(), 100, true)
	check(GS.step == S.TRAINED and not GS.completed.has("ginasio1_1"), "derrota não avança a história")

	print("== Ginásio 1 (Quadra)")
	await talk_at(St().TOWN_NPCS.rival_quadra[0])
	await pump(func(): return GS.step == S.GYM1 and idle())
	check(GS.unlocked.has("quant"), "quantificadores liberados")
	await grass_battles()
	await train("quant")

	print("== Ginásio 2 (RU)")
	check(await enter_building("ru"), "entra no RU")
	await talk_at(St().INTERIOR_NPCS.ru.rival_ru[0])
	await pump(func(): return GS.step == S.GYM2 and idle())
	check(GS.unlocked.has("anchor"), "âncoras liberadas")
	check(await leave_building(), "sai do RU")
	await grass_battles()
	await train("anchor")

	print("== Ginásio 3 (Prédio)")
	check(await enter_building("predio"), "entra no prédio de Engenharia")
	await talk_at(St().INTERIOR_NPCS.predio.rival_predio[0])
	await pump(func(): return GS.step == S.GYM3 and idle())
	check(not GS.unlocked.has("outros"), "os avós mandam para a Trilha dos Laboratórios")
	check(await leave_building(), "sai do prédio")

	print("== Medicina fechada antes da trilha")
	check(GS.can_enter("medicina") != "", "Medicina pede a trilha e os guardiões")

	print("== Trilha dos Laboratórios")
	for lab in ["escape", "ou", "grupo"]:
		check(await enter_building("lab_" + lab), "entra no laboratório: " + lab)
		await talk_at(St().INTERIOR_NPCS["lab_" + lab]["prof_" + lab][0])
		await pump(func(): return idle())
		check(await leave_building(), "sai do laboratório: " + lab)
	check(GS.labs_done(), "três laboratórios concluídos")
	check(GS.unlocked.has("outros"), "símbolos 'outros' liberados pela trilha")

	print("== Rival na estrada oeste")
	await teleport(guard_front("rival_estrada"), Vector2(0, -1))
	await pump(func(): return GS.flag("rival_estrada") and idle())
	check(GS.flag("rival_estrada") and GS.completed.has("rival_revisao"), "rival vencido ao entrar na tela")

	print("== Guardiões da estrada norte")
	for n in [1, 2, 3]:
		await teleport(guard_front("guardiao_%d" % n), St()._npcs["guardiao_%d" % n].guard_dir)
		await pump(func(): return GS.flag("guardiao_%d" % n) and idle())
		check(GS.flag("guardiao_%d" % n), "guardião %d vencido" % n)
	check(GS.trail_done(), "trilha completa")

	print("== Batalha final (Medicina)")
	check(await enter_building("medicina"), "entra no Bloco de Medicina")
	await pump(func(): return GS.step == S.FINISHED and idle())
	check(GS.completed.has("final_vilao"), "vilão vencido")
	check(GS.step == S.FINISHED, "jogo concluído")

	print("== Save e telemetria")
	check(GS.has_save(), "save gravado")
	var csv := FileAccess.get_file_as_string("user://telemetria.csv").split("\n", false)
	check(csv.size() > 40, "telemetria com %d linhas" % csv.size())
	check(csv.size() > 1 and csv[1].contains("TESTE01"), "código do participante na telemetria")
	check(GS.mastery_level("rep") >= 3 and GS.mastery_level("quant") >= 3 and GS.mastery_level("anchor") >= 3, "domínio Lv 3+ nos três grupos")

	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
