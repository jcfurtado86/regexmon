extends "res://tests/playthrough.gd"
# Rival e guardiões bloqueiam a saída da tela rumo à Medicina:
#   - o guarda acompanha a jogadora de lado ao longo da passagem;
#   - o desafio começa com ENTER, de frente para ele;
#   - depois de perder, a passagem continua bloqueada;
#   - vencido, o guarda some e a passagem abre.
# Uso: godot --headless --path . -s res://tests/test_guardas.gd
# Apaga o save e a telemetria locais.
const MAPA := preload("res://scripts/mapa/MapaTelas.gd")

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("GUARDAS")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	GS.unlocked = ["rep", "quant", "anchor", "outros"]
	GS.mastery = {"rep": 20, "quant": 20, "anchor": 20}
	GS.step = GS.Step.GYM3
	for lab in ["escape", "ou", "grupo"]:
		GS.set_flag("lab_" + lab)
	GS.changed.emit()
	await create_timer(0.3).timeout

	var rival = St()._npcs["rival_estrada"]
	check(rival.visible and not rival._line.is_empty(), "rival na saída norte da C1 (%d tiles de passagem)" % rival._line.size())
	check(MAPA.code_of(rival.global_position) == "C1", "rival na tela C1: %s" % rival.global_position)

	# Acompanha de lado: a jogadora vai para a ponta da passagem, 3 tiles abaixo.
	var line: Array = rival._line
	var a: Vector2 = line[0]
	var b: Vector2 = line[line.size() - 1]
	var far: Vector2 = a if a.distance_to(rival.global_position) > b.distance_to(rival.global_position) else b
	await teleport(far + Vector2(0, 48), Vector2(0, -1))
	await create_timer(1.5).timeout
	check(absf(rival.global_position.x - player().global_position.x) < 1, "o rival acompanha a jogadora (rival x=%d, jogadora x=%d)" % [rival.global_position.x, player().global_position.x])

	# Tenta passar: anda para cima até encostar; encostar não começa nada.
	await walk("ui_up", 1.0)
	await create_timer(0.8).timeout
	check(map().name != "BattleScene" and MAPA.code_of(player().global_position) == "C1", "encostar não começa a batalha nem deixa passar")
	# ENTER de frente: desafio. Perde de propósito.
	await press("z")
	await pump(func(): return map().name == "BattleScene", 40)
	check(map().name == "BattleScene", "ENTER de frente para o rival começa a batalha")
	await pump(func(): return idle(), 200, true)
	check(not GS.flag("rival_estrada"), "rival vence a jogadora (derrota de propósito)")
	# Ainda bloqueado: segurar para cima não sai da C1.
	await walk("ui_up", 1.5)
	await pump(func(): return idle(), 60, true)
	check(MAPA.code_of(player().global_position) == "C1", "depois de perder, a passagem continua fechada")

	# Vencido, o guarda some e a passagem abre.
	await pump(func(): return idle(), 60, true)
	await create_timer(0.4).timeout
	await teleport(guard_front("rival_estrada"), Vector2(0, -1))
	await pump(func(): return GS.flag("rival_estrada") and idle(), 400)
	check(GS.flag("rival_estrada"), "rival vencido")
	await create_timer(0.4).timeout
	rival = St()._npcs["rival_estrada"]   # o mapa foi recarregado depois da batalha
	check(not rival.visible, "rival sai da passagem")
	await teleport(rival.global_position + Vector2(0, 16), Vector2(0, -1))
	await walk("ui_up", 1.2)
	await create_timer(1.0).timeout
	check(MAPA.code_of(player().global_position) == "B1", "passagem aberta: jogadora chega à B1 (%s)" % MAPA.code_of(player().global_position))

	# Guardiões também ficam nas saídas.
	for n in [1, 2, 3]:
		var g = St()._npcs["guardiao_%d" % n]
		check(not g._line.is_empty(), "guardião %d com passagem na tela %s (%d tiles)" % [n, g.guard_screen, g._line.size()])
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
