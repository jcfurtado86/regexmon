extends "res://tests/playthrough.gd"
# Capturas do caminho final até a Medicina (depois dos laboratórios): rival na
# estrada oeste (C1), os três guardiões da estrada norte (B1 a B3) e o vilão.
# Uso: SHOTS=<pasta> godot --path . -s res://tests/shot_caminho_final.gd   (com janela)
# Apaga o save e a telemetria locais.
var shots := OS.get_environment("SHOTS")
var n := 0

func shot(name: String) -> void:
	await process_frame
	await process_frame
	n += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [shots, n, name])

# Avança falas e batalhas como o pump, capturando a primeira fala, a tela de
# batalha e o fim de cada encontro.
func play(tag: String, done: Callable) -> void:
	var DB = root.get_node("DialogueBox")
	var saw_battle := false
	var saw_talk := false
	for i in 400:
		if done.call() and idle():
			break
		var cur := map()
		if cur.name == "BattleScene":
			var b = cur.get_node("battle_menu_control")
			if not saw_battle and b.arrow.visible and not b.input_blocked:
				saw_battle = true
				await shot(tag + "_batalha")
			if b.arrow.visible and not b.typing_mode and not b.input_blocked:
				await key(KEY_F10)
		elif DB.active and not saw_talk:
			saw_talk = true
			await create_timer(0.3).timeout
			await shot(tag + "_fala")
		await press("z")
	await shot(tag + "_depois")

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("FINAL")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	# Depois do ginásio 3 e da Trilha dos Laboratórios.
	GS.unlocked = ["rep", "quant", "anchor", "outros"]
	GS.mastery = {"rep": 20, "quant": 20, "anchor": 20}
	GS.step = GS.Step.GYM3
	for lab in ["escape", "ou", "grupo"]:
		GS.set_flag("lab_" + lab)
	GS.changed.emit()

	# Medicina ainda fechada
	await teleport(GS.INTERIORS.medicina.exit)
	await walk("ui_up", 0.35)
	await create_timer(0.5).timeout
	await shot("medicina_fechada")
	await pump(func(): return idle())

	# Rival: entra na tela C1 pela estrada
	await teleport(St().TOWN_NPCS.rival_estrada[0] + Vector2(0, 48), Vector2(0, -1))
	await create_timer(0.6).timeout
	await play("rival", func(): return GS.flag("rival_estrada"))

	# Guardiões
	for g in [1, 2, 3]:
		var p: Vector2 = St().TOWN_NPCS["guardiao_%d" % g][0]
		await teleport(p + (Vector2(48, 0) if g < 3 else Vector2(0, 48)), Vector2(0, -1))
		await create_timer(0.6).timeout
		await play("guardiao%d" % g, func(): return GS.flag("guardiao_%d" % g))

	# Medicina aberta: vilão
	check(await enter_building("medicina"), "entra na Medicina")
	await create_timer(0.8).timeout
	await play("vilao", func(): return GS.step == GS.Step.FINISHED)
	quit(0)
