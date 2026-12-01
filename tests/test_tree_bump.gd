extends "res://tests/playthrough.gd"
# Reprodução do travamento relatado: depois de esbarrar numa árvore, setas para
# a esquerda e para cima não moviam a jogadora (só a seta para baixo). A causa:
# com a seta para cima ainda segurada, a esquerda era ignorada e ela continuava
# empurrando a árvore. Agora vale a última seta apertada.
# Uso: godot --headless --path . -s res://tests/test_tree_bump.gd
# Apaga o save e a telemetria locais.

func hold(action: String, on: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = on
	Input.parse_input_event(e)

func free_at(pos: Vector2) -> bool:
	return not player()._tile_blocked(pos - player().global_position)

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTETREE")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	var p := player()

	# Procura tiles com árvore ao norte e livres a oeste (na Trees, perto do início).
	var spots: Array = []
	for t in map().get_node("Node2D/Trees").get_children():
		if spots.size() >= 6:
			break
		if not str(t.scene_file_path).ends_with("bigtree.tscn"):
			continue
		for c in t.get_children():
			if c is CollisionShape2D:
				var r: Rect2 = c.get_global_transform() * Rect2(-c.shape.size / 2, c.shape.size)
				var below := Vector2(floorf((r.get_center().x - 8) / 16) * 16 + 8, floorf((r.end.y + 8 - 8) / 16) * 16 + 8)
				p.player_spawn(below, Vector2(0, -1))
				await physics_frame
				if free_at(below) and p._tile_blocked(Vector2.UP) and not p._tile_blocked(Vector2.LEFT) \
						and not p._tile_blocked(Vector2.DOWN):
					spots.append(below)
	print("pontos de teste: %d" % spots.size())

	var stuck := 0
	var cases := [
		["toques", [["ui_up", 0.4], ["ui_left", 0.15], ["ui_up", 0.15], ["ui_left", 0.15]]],
		["segura e troca", [["ui_up", 0.6], ["ui_left", 0.6]]],
		["sobreposto", [["ui_up+ui_left", 0.6]]],
	]
	for s in spots:
		for case in cases:
			p.player_spawn(s, Vector2(0, -1))
			await create_timer(0.2).timeout
			for step in case[1]:
				var acts: PackedStringArray = step[0].split("+")
				for a in acts:
					hold(a, true)
					await create_timer(0.03).timeout
				await create_timer(step[1]).timeout
				for a in acts:
					hold(a, false)
				await create_timer(0.05).timeout
			await create_timer(0.4).timeout
			var moved: bool = p.global_position != s
			# Depois do esbarrão, a seta para a esquerda tem de andar sempre.
			var before: Vector2 = p.global_position
			hold("ui_left", true)
			await create_timer(0.5).timeout
			hold("ui_left", false)
			await create_timer(0.4).timeout
			var left_ok: bool = p.global_position.x < before.x or p._tile_blocked(Vector2.LEFT)
			# Com cima e esquerda seguradas juntas, vale a última apertada (esquerda).
			if case[0] == "sobreposto" and not moved:
				left_ok = false
			if not left_ok:
				stuck += 1
				print("  TRAVOU em %s (%s): estado %s, is_moving %s, input %s, stop %s" % [
					s, case[0], p.player_state, p.is_moving, p.input_direction, p.stop_input])
			else:
				print("  ok %s (%s) andou: %s" % [s, case[0], moved])
	check(spots.size() > 0, "achou pontos ao lado de árvores")
	check(stuck == 0, "não trava depois de esbarrar em árvore")
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
