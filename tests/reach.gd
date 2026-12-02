extends "res://tests/playthrough.gd"
# Ferramenta: todos os tiles alcançáveis a pé a partir do início do jogo
# (busca em largura com o teste de bloqueio da jogadora). Grava em JSON, para
# comparar o mapa antes e depois de mudanças (buracos em paredes de mata etc.).
# Uso: OUT=<arquivo.json> godot --headless --path . -s res://tests/reach.gd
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
	sm.start_new_game("ALCANCE")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	await physics_frame
	var space: PhysicsDirectSpaceState2D = map().get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(8, 8)
	q.shape = r
	q.collision_mask = 6
	var start: Vector2 = GS.START_POS
	var seen := {start: true}
	var queue: Array[Vector2] = [start]
	var head := 0
	while head < queue.size():
		var cur: Vector2 = queue[head]
		head += 1
		for d in [Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)]:
			var n: Vector2 = cur + d
			if seen.has(n) or absf(n.x) > 4200 or absf(n.y) > 2800:
				continue
			q.transform = Transform2D(0, n + Vector2(8, 8))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			seen[n] = true
			queue.append(n)
	var f := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
	f.store_string(JSON.stringify(queue.map(func(v): return [int(v.x), int(v.y)])))
	print("alcançáveis: %d" % queue.size())
	quit(0)
