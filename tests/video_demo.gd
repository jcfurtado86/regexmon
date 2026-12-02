extends SceneTree
# Roteiro do vídeo de demonstração da v2.0 (docs/demo.mp4 e docs/demo.gif).
# Gravar com o Movie Maker do Godot (tempo fixo, independe da máquina), com som:
#   REGEXMON_SOM=1 godot --path . --resolution 1280x720 --fixed-fps 30 \
#         --write-movie build/demo/demo.avi -s res://tests/video_demo.gd
# Apaga o save local.

const SPLASH := preload("res://scenes/Splash.tscn")

var sm: Node
var GS: Node
var St: Node
var DB: Node

func _initialize():
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func press(action: String, after := 0.6) -> void:
	var e := InputEventAction.new(); e.action = action; e.pressed = true
	Input.parse_input_event(e)
	await wait(0.05)
	var r := InputEventAction.new(); r.action = action; r.pressed = false
	Input.parse_input_event(r)
	await wait(after)

# Anda n tiles numa direção (segurando a seta: 4 tiles por segundo).
func walk(action: String, tiles: int) -> void:
	var e := InputEventAction.new(); e.action = action; e.pressed = true
	Input.parse_input_event(e)
	await wait(tiles * 0.25 + 0.05)
	var r := InputEventAction.new(); r.action = action; r.pressed = false
	Input.parse_input_event(r)
	await wait(0.35)
	# troca de tela: espera a câmera deslizar
	while player() and player().stop_input:
		await wait(0.1)

# Lê n páginas de diálogo em ritmo de leitura e acelera o resto.
func read(pages: int, pace := 2.2) -> void:
	for i in pages:
		if not (DB.active or St.busy):
			return
		await wait(pace)
		await press("z", 0.25)
	while DB.active or St.busy:
		if map().name == "BattleScene":
			return
		await press("z", 0.2)

func map() -> Node:
	return sm.current_map()

func player() -> Node:
	return get_first_node_in_group("player")

func teleport(pos: Vector2, dir := Vector2(0, -1)) -> void:
	player().player_spawn(pos, dir)
	await wait(0.4)

func enter(iid: String) -> void:
	await teleport(GS.INTERIORS[iid].exit)
	await walk("ui_up", 1)
	await wait(1.4)

func leave() -> void:
	await teleport(GS.INTERIOR_SPAWN, Vector2(0, 1))
	await walk("ui_down", 1)
	await wait(1.4)

# ---------------------------------------------------------------
# Batalha
# ---------------------------------------------------------------
func bm() -> Node:
	return map().get_node("battle_menu_control")

func wait_menu() -> void:
	for i in 60:
		var m := map()
		if m.name == "BattleScene" and m.get_node("battle_menu_control").arrow.visible \
				and not m.get_node("battle_menu_control").input_blocked:
			return
		await press("z", 0.9)

func type_answer(text: String, after := 1.4) -> void:
	await wait_menu()
	await wait(1.8)
	var b := bm()
	await press("z", 0.3)            # abre a digitação
	for i in text.length() + 1:
		b.text_input.text = text.left(i)
		b._on_typing(b.text_input.text)
		await wait(0.1)
	await wait(0.5)
	b.stop_typing()
	b.selected = b.Option.ATACAR
	await press("z", after)          # lança

func start_battle(data: Dictionary) -> void:
	sm.transition_to_battle("res://scenes/batalha/battle_scene.tscn", data)
	await wait(2.4)
	await press("z", 0.8)   # fecha a introdução
	await press("z", 1.0)   # LUTAR

func finish_battle() -> void:
	for i in 40:
		if map().name != "BattleScene" and not sm.get_node("ScreenTransition/AnimationPlayer").is_playing():
			break
		await press("z", 0.7)
	await wait(0.8)

func auto_battles(until: Callable) -> void:
	for i in 160:
		if until.call():
			break
		var m := map()
		if m.name == "BattleScene" and m.get_node("battle_menu_control").arrow.visible \
				and not m.get_node("battle_menu_control").input_blocked:
			var b = m.get_node("battle_menu_control")
			b.text_input.text = b._debug_answer()
			b._update_underline(b.text_input.text)
			b.selected = b.Option.ATACAR
			await wait(0.5)
		await press("z", 0.45)

# ---------------------------------------------------------------
func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	GS = root.get_node("GameState"); St = root.get_node("Story"); DB = root.get_node("DialogueBox")
	var S = GS.Step

	# 1. Abertura com as logos
	var splash = SPLASH.instantiate()
	splash.set_process_unhandled_input(false)
	splash.set("_leaving", true)   # o vídeo controla a troca de cena
	root.add_child(splash)
	await wait(4.2)
	splash.queue_free()

	# 2. Tela inicial e código do participante
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await wait(3.0)
	for i in 4:
		await press("ui_down", 0.35)   # mostra as opções (até IDIOMA)
	for i in 4:
		await press("ui_up", 0.2)
	await wait(0.4)
	await press("z", 0.8)
	for ch in ["A", "A0", "A07"]:
		sm._title._code_edit.text = ch
		await wait(0.25)
	await wait(0.8)
	sm._title._start_new()
	await wait(1.0)

	# 3. Despertar em frente ao Bloco de CC; entra e fala com o Vô Chico
	await read(2, 2.0)
	await wait(0.4)
	await walk("ui_up", 3)
	await wait(1.6)
	await read(4, 2.0)
	await wait(0.6)

	# 4. Sai e anda até o campo: a câmera desliza para a tela de baixo
	await walk("ui_down", 1)
	await wait(1.6)
	await walk("ui_down", 6)
	await walk("ui_left", 1)
	await walk("ui_down", 6)
	# acerta a posição: logo acima da luz, olhando para ela
	await teleport(St.TOWN_NPCS.faisca[0] - Vector2(0, 16), Vector2(0, 1))
	await press("z", 0.3)
	await read(2, 2.0)

	# 5. Menu MAPA com zoom
	await wait(0.5)
	St.show_map()
	await wait(2.2)
	await press("z", 1.6)
	await press("z", 1.8)
	await press("ui_cancel", 0.8)
	St.busy = false

	# 6. Treino com a Vó Rita (pula para depois dela) e encontro na grama
	GS.unlock("rep", ["grama_lista", "grama_lista_negada"])
	GS.completed["treino"] = true
	GS.advance_to(S.TRAINED)
	await start_battle(GS.enemy_data_for("grama_lista"))
	await type_answer("y")
	await press("z", 1.2)    # fecha "acertou"
	await press("z", 1.0)    # LUTAR -> defesa
	await type_answer("[abc]")
	await finish_battle()
	GS.pending_grass.clear()
	GS.mastery["rep"] = 16

	# 7. Ginásio 1 na Quadra: dois erros e a dica
	await teleport(St.TOWN_NPCS.rival_quadra[0] + Vector2(0, 16))
	await wait(0.8)
	await press("z", 0.2)
	await read(1, 2.0)
	await type_answer("1ds", 1.6)        # 1º erro (feitiço 1.d.s)
	await type_answer("1xds", 1.6)       # 2º erro: a dica aparece
	await wait_menu()
	await wait(4.0)                      # tempo para ler a dica
	await type_answer("1zd3s", 1.2)      # acerto
	await auto_battles(func(): return map().name != "BattleScene" and not St.busy and not DB.active)
	await read(3, 1.8)

	# 8. Grimório
	await wait(0.6)
	St.show_grimorio()
	await wait(2.4)
	await press("ui_down", 0.6)
	await press("ui_down", 1.2)
	await press("ui_right", 2.4)
	await press("ui_cancel", 0.8)
	St.busy = false

	# 9. Biblioteca Central: uma estante e o livro
	await enter("biblioteca")
	await teleport(Vector2(16, 48))
	await press("z", 0.6)
	await wait(2.6)
	await press("ui_right", 2.4)
	await press("ui_cancel", 0.8)
	await press("ui_down", 0.3)
	await press("ui_down", 0.3)
	await press("z", 0.8)
	await leave()

	# 10. Porta trancada pelo domínio
	GS.unlock("quant", [])
	await teleport(GS.INTERIORS.ru.exit)
	await walk("ui_up", 1)
	await read(1, 3.2)

	# 11. Trilha dos Laboratórios (pula os ginásios 2 e 3)
	GS.unlock("anchor", [])
	GS.mastery = {"rep": 20, "quant": 20, "anchor": 20}
	GS.pending_grass.clear()
	GS.advance_to(S.GYM3)
	await enter("lab_escape")
	await teleport(St.INTERIOR_NPCS.lab_escape.prof_escape[0] + Vector2(0, 16))
	await press("z", 0.3)
	# lê a explicação do professor até o primeiro exercício e sai dele
	for i in 12:
		if DB._choosing:
			break
		await wait(2.0)
		await press("z", 0.3)
	await wait(2.5)
	await press("ui_cancel", 0.8)
	if DB._choosing:
		await press("ui_cancel", 0.8)
	for lab in ["escape", "ou", "grupo"]:
		GS.set_flag("lab_" + lab)
	GS.unlock("outros", [])
	for f in ["rival_estrada", "guardiao_1", "guardiao_2", "guardiao_3"]:
		GS.set_flag(f)
	await leave()

	# 12. Batalha final na Medicina e fim
	await enter("medicina")
	await read(2, 2.2)
	await auto_battles(func(): return GS.step == S.FINISHED)
	await read(6, 2.2)
	await wait(1.5)
	quit()
