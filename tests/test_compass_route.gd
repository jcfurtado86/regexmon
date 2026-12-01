extends "res://tests/playthrough.gd"
# Bússola até a Medicina com pontos intermediários: saindo da Engenharia, quem
# só segue a bússola (passo a passo, sempre para o tile livre que mais aproxima
# do alvo apontado) chega à porta, sem ficar presa em beco sem saída.
# Uso: godot --headless --path . -s res://tests/test_compass_route.gd
# Apaga o save e a telemetria locais.

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTEBUSSOLA")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	await physics_frame
	var HUD = root.get_node("HUD")
	var p := player()
	var route: Array = HUD.ROUTES.medicina
	var door: Vector2 = GS.INTERIORS.medicina.exit
	var pos: Vector2 = GS.INTERIORS.predio.exit
	var visits := {}
	var steps := 0
	while pos != door and steps < 2000:
		var target: Vector2 = HUD.route_target(route, pos)
		if target == GS.INTERIORS.medicina.door:
			target = door
		var best = null
		var best_d := INF
		for d in [Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)]:
			var n: Vector2 = pos + d
			p.global_position = pos
			if n != door and p._tile_blocked(d / 16):
				continue
			# Evita andar em círculos: tile já visitado custa mais.
			var dd: float = n.distance_to(target) + 24.0 * visits.get(n, 0)
			if dd < best_d:
				best_d = dd
				best = n
		if best == null:
			break
		pos = best
		visits[pos] = visits.get(pos, 0) + 1
		steps += 1
	var loops := visits.values().filter(func(v): return v > 1).size()
	print("passos seguindo a bússola: %d (caminho mínimo: 683), tiles repetidos: %d" % [steps, loops])
	check(pos == door, "chega à porta da Medicina só seguindo a bússola (parou em %s)" % pos)
	check(steps <= 760, "sem desvio grande (%d passos)" % steps)
	# Antes (sem os pontos), a bússola apontava direto para a porta.
	var straight: Vector2 = (GS.INTERIORS.medicina.door - GS.INTERIORS.predio.exit).normalized()
	var now: Vector2 = (HUD.route_target(route, GS.INTERIORS.predio.exit) - GS.INTERIORS.predio.exit).normalized()
	print("na saída da Engenharia a bússola aponta para %s (antes: %s)" % [now, straight])
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
