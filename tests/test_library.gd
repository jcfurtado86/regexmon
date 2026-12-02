extends "res://tests/playthrough.gd"
# Teste da Biblioteca Central: porta, estantes, bibliotecária e exercício.
# Uso: godot --path . -s res://tests/test_library.gd   (com janela, para as capturas)
# SHOTS=<pasta> grava capturas de tela. Apaga o save e a telemetria locais.

var shots := OS.get_environment("SHOTS")

func shot(name: String) -> void:
	if shots == "":
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(shots + "/bib_" + name + ".png")

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTEBIB")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	var DB = root.get_node("DialogueBox")

	print("== Porta da biblioteca")
	await teleport(GS.INTERIORS.biblioteca.exit, Vector2(0, -1))
	await shot("0_fachada")
	check(await enter_building("biblioteca"), "entra na biblioteca (aberta desde o início)")
	await create_timer(0.6).timeout
	await shot("1_sala")

	print("== Estantes bloqueiam a passagem")
	# Coluna 2, embaixo da Estante_4 (pé na fileira 6): para na fileira 7.
	await teleport(Vector2(32, 144), Vector2(0, -1))
	await walk("ui_up", 1.5)
	await create_timer(0.4).timeout
	check(player().global_position == Vector2(32, 112), "para embaixo da estante (y=112): %s" % player().global_position)

	print("== Bibliotecária")
	await talk_at(root.get_node("Story").INTERIOR_NPCS.biblioteca.bibliotecaria[0])
	await create_timer(0.3).timeout
	check(DB.active, "bibliotecária fala")
	await shot("2_bibliotecaria")
	await pump(func(): return idle())

	var BR = root.get_node("BookReader")
	var St = root.get_node("Story")

	print("== Estante 1 (introdução): livro, virar páginas, fechar com ESC")
	await teleport(Vector2(16, 48), Vector2(0, -1))   # embaixo da Estante_0
	await press("z")
	await create_timer(0.4).timeout
	check(BR.active, "estante abre o livro")
	check(BR._title.text == "O que é uma regex", "título do livro: " + BR._title.text)
	await shot("3_livro_p1")
	await press("ui_right")
	check(BR._page == 1, "seta direita vira a página")
	await shot("4_livro_p2")
	await press("ui_left")
	check(BR._page == 0, "seta esquerda volta")
	await press("ui_cancel")
	await create_timer(0.4).timeout
	check(not BR.active and DB._choosing, "ESC fecha o livro e abre o menu da estante")
	await shot("5_menu_estante")
	await press("ui_down")
	await press("ui_down")
	await press("z")              # Sair
	await create_timer(0.4).timeout
	check(not DB.active and not St.busy, "Sair encerra a estante")

	print("== Estante 2 (ponto e lista): leitura completa e exercícios")
	var shelf: Dictionary = St._library[1]
	await teleport(Vector2(48, 48), Vector2(0, -1))   # embaixo da Estante_1
	await press("z")
	await create_timer(0.4).timeout
	var pages := 0
	while BR.active and pages < 40:
		pages += 1
		if pages == 6:
			await shot("6_livro_meio")
		await press("z")
	await create_timer(0.3).timeout
	check(pages >= shelf.pages.size(), "leu %d páginas (o livro tem %d no arquivo)" % [pages, shelf.pages.size()])
	check(DB._choosing, "menu depois da leitura")
	await press("z")              # Fazer os exercícios
	await create_timer(0.4).timeout
	for i in shelf.exercises.size():
		var ex: Dictionary = shelf.exercises[i]
		# Acerta as duas primeiras e erra a última, para ver os dois retornos.
		var target: int = int(ex.answer) if i < 2 else (int(ex.answer) + 1) % ex.options.size()
		await pump(func(): return DB._choosing, 10)
		for k in target:
			await press("ui_down")
		await shot("7_exercicio_%d" % (i + 1))
		await press("z")
		await create_timer(0.4).timeout
		await shot("8_retorno_%d" % (i + 1))
		await press("z")
	await create_timer(0.4).timeout
	await shot("9_placar")
	check(DB.active and DB._text_label.text.contains("2 de 3"), "placar: " + DB._text_label.text)
	await press("z")
	await pump(func(): return DB._choosing, 10)
	await press("ui_down")
	await press("ui_down")
	await press("z")
	await create_timer(0.4).timeout
	check(not DB.active and not St.busy, "sai da estante")
	var csv := FileAccess.get_file_as_string("user://telemetria.csv")
	check(csv.contains("biblioteca_lista_1") and csv.contains("biblioteca_lista_3"), "exercícios registrados na telemetria")
	check(csv.contains("estudo,rep,,defesa,[a-z][0-9]"), "exercício de regex registrado como defesa")

	print("== Última estante (fileira de baixo)")
	await teleport(Vector2(240, 112), Vector2(0, -1))   # embaixo da Estante_7
	await press("z")
	await create_timer(0.4).timeout
	check(BR.active and BR._title.text == "Escape, ou e grupo", "última estante: " + BR._title.text)
	await shot("10_ultima_estante")
	await press("ui_cancel")
	await pump(func(): return DB._choosing, 10)
	await press("ui_down")
	await press("ui_down")
	await press("z")

	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
