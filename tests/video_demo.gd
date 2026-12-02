extends SceneTree
# Roteiro do vídeo de demonstração (docs/demo.gif).
# Gravar com o Movie Maker do Godot (tempo fixo, independe da máquina):
#   godot --path . --resolution 640x360 --fixed-fps 30 \
#         --write-movie build/demo/demo.avi -s res://tests/video_demo.gd
# Apaga o save local.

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

func hold(action: String, t: float) -> void:
	var e := InputEventAction.new(); e.action = action; e.pressed = true
	Input.parse_input_event(e)
	await wait(t)
	var r := InputEventAction.new(); r.action = action; r.pressed = false
	Input.parse_input_event(r)
	await wait(0.4)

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
	await wait(0.3)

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

func type_answer(text: String, after := 1.2) -> void:
	await wait_menu()
	await wait(1.6)
	var b := bm()
	for i in text.length() + 1:
		b.text_input.text = text.left(i)
		b._update_underline(b.text_input.text)
		await wait(0.09)
	b.selected = b.Option.ATACAR
	b.update_arrow()
	await wait(0.6)
	await press("z", after)

func start_battle(data: Dictionary) -> void:
	sm.transition_to_battle("res://scenes/batalha/battle_scene.tscn", data)
	await wait(2.2)
	await press("z", 0.8)   # fecha a introdução
	await press("z", 1.0)   # LUTAR

func finish_battle() -> void:
	for i in 40:
		if map().name != "BattleScene" and not sm.get_node("ScreenTransition/AnimationPlayer").is_playing():
			break
		await press("z", 0.7)
	await wait(0.8)

# ---------------------------------------------------------------
func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	GS = root.get_node("GameState"); St = root.get_node("Story"); DB = root.get_node("DialogueBox")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	var S = GS.Step

	# 1. Tela inicial e código do participante
	await wait(3.5)
	await press("z", 0.8)
	for ch in ["A", "A0", "A07"]:
		sm._title._code_edit.text = ch
		await wait(0.25)
	await wait(0.8)
	sm._title._start_new()
	await wait(1.0)

	# 2. Despertar em frente ao Bloco de CC
	await read(2, 2.0)
	await wait(0.5)

	# 3. Entra no Bloco de CC: Vô Chico
	await hold("ui_up", 0.6)
	await wait(1.5)
	await read(4, 2.0)
	await wait(0.6)

	# sai do prédio
	await teleport(Vector2(80, 192), Vector2(0, 1))
	await hold("ui_down", 0.4)
	await wait(1.6)

	# 4. A luz no campo de futebol
	await teleport(Vector2(2680, 1368))
	await wait(0.8)
	await press("z", 0.2)
	await read(2, 2.0)

	# 5. Treino com a Vó Rita (pula para depois dela)
	GS.unlock("rep", ["grama_lista", "grama_lista_negada"])
	GS.completed["treino"] = true
	GS.advance_to(S.TRAINED)

	# 6. Encontro na grama (roteirizado): ataque e defesa
	await start_battle(GS.enemy_data_for("grama_lista"))
	await type_answer("y")
	await press("z", 1.2)    # fecha "acertou"
	await press("z", 1.0)    # LUTAR -> defesa
	await type_answer("[abc]")
	await finish_battle()
	GS.pending_grass.clear()
	GS.mastery["rep"] = 5

	# 7. Ginásio 1: dois erros e a dica no quadro
	await teleport(Vector2(984, 1464))
	await wait(0.8)
	await press("z", 0.2)
	await read(1, 2.0)
	await wait_menu()
	await type_answer("1ds", 1.5)        # 1º erro (feitiço 1.d.s)
	await wait_menu()
	await type_answer("1xds", 1.5)       # 2º erro: aparece a dica
	await wait_menu()
	await wait(4.0)                      # tempo para ler a dica
	await type_answer("1zd3s", 1.2)      # acerto
	# o resto do ginásio, acelerado
	for i in 80:
		if map().name != "BattleScene" and not St.busy:
			break
		var m := map()
		if m.name == "BattleScene" and m.get_node("battle_menu_control").arrow.visible:
			var b = m.get_node("battle_menu_control")
			b.text_input.text = b._debug_answer()
			b._update_underline(b.text_input.text)
			b.selected = b.Option.ATACAR
			b.update_arrow()
			await wait(0.4)
		await press("z", 0.5)
	await read(3, 1.8)

	# 8. Grimório com o domínio
	await wait(0.6)
	St.show_grimorio()
	await read(2, 2.6)

	# 9. Porta trancada pelo requisito de domínio
	GS.unlock("quant", [])
	await teleport(GS.INTERIORS.ru.exit)
	await hold("ui_up", 0.3)
	await wait(0.5)
	await read(1, 3.2)

	# 10. Batalha final e fim (pula os ginásios 2 e 3)
	GS.unlock("anchor", [])
	GS.unlock("outros", [])
	GS.mastery = {"rep": 8, "quant": 8, "anchor": 8}
	GS.pending_grass.clear()
	GS.advance_to(S.GYM3)
	await teleport(GS.INTERIORS.medicina.exit)
	await hold("ui_up", 0.4)
	await wait(1.5)
	await read(2, 2.2)
	for i in 120:
		if GS.step == S.FINISHED:
			break
		var m := map()
		if m.name == "BattleScene" and m.get_node("battle_menu_control").arrow.visible:
			var b = m.get_node("battle_menu_control")
			b.text_input.text = b._debug_answer()
			b._update_underline(b.text_input.text)
			b.selected = b.Option.ATACAR
			b.update_arrow()
			await wait(0.3)
		await press("z", 0.4)
	await read(6, 2.2)
	await wait(1.0)
	quit()
