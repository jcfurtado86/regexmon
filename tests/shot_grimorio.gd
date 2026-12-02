extends "res://tests/playthrough.gd"
# Grimório: abre, navega pelas abas e
# grava capturas. Confere que abre, troca de aba, rola a lista e fecha.
# Uso: SHOTS=<pasta> godot --path . -s res://tests/shot_grimorio.gd   (com janela)
# Apaga o save e a telemetria locais.

var shots := OS.get_environment("SHOTS")

func shot(name: String) -> void:
	if shots == "":
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(shots + "/grim_" + name + ".png")

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTEGRIM")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	# Meio da jornada: dois grupos aprendidos, alguns Regexmons vistos e vencidos.
	GS.unlocked = ["rep", "quant"]
	GS.mastery = {"rep": 9, "quant": 3, "anchor": 0}
	for id in ["treino", "grama_lista", "grama_lista_negada", "ginasio1_1"]:
		GS.completed[id] = true
		GS.seen[id] = true
	GS.seen["ginasio1_2"] = true
	var G = root.get_node("Grimorio")
	for style in ["livro"]:
		G.style = style
		G._sel = [0, 0]
		G._top = [0, 0]
		G._tab = 0
		root.get_node("Story").show_grimorio()
		await create_timer(0.4).timeout
		check(G.active and G.visible, "%s: grimório abre" % style)
		await press("ui_down")
		await shot(style + "_1_simbolo")
		for i in 8:
			await press("ui_down")
		check(G._top[0] > 0, "%s: a lista rola" % style)
		await shot(style + "_2_bloqueado")
		await press("ui_right")
		check(G._tab == 1, "%s: troca para a aba Regexmons" % style)
		await press("ui_down")
		await press("ui_down")
		await shot(style + "_3_regexmon")
		await press("ui_down")
		await press("ui_down")
		await shot(style + "_4_visto")
		await press("ui_down")
		await shot(style + "_5_desconhecido")
		await press("ui_cancel")
		await create_timer(0.4).timeout
		check(not G.active and not root.get_node("Story").busy, "%s: ESC fecha" % style)
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
