extends "res://tests/playthrough.gd"
# Ferramenta: menor caminho a pé no Town entre dois tiles (busca em largura com o
# mesmo teste de bloqueio da jogadora) e os pontos de virada desse caminho.
# Usada para medir o caminho mínimo entre dois pontos (por exemplo, no teste da bússola).
# Uso: FROM=x,y TO=x,y godot --headless --path . -s res://tests/route.gd
# Apaga o save e a telemetria locais.

func vec(s: String) -> Vector2:
	var p := s.split(",")
	return Vector2(float(p[0]), float(p[1]))

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("ROTA")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	await physics_frame
	var from := vec(OS.get_environment("FROM"))
	var to := vec(OS.get_environment("TO"))
	var space: PhysicsDirectSpaceState2D = map().get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(8, 8)
	q.shape = r
	q.collision_mask = 6
	var free := func(p: Vector2) -> bool:
		q.transform = Transform2D(0, p + Vector2(8, 8))
		return space.intersect_shape(q, 1).is_empty()
	var prev := {from: from}
	var queue: Array[Vector2] = [from]
	var head := 0
	var found := false
	while head < queue.size():
		var cur: Vector2 = queue[head]
		head += 1
		if cur == to:
			found = true
			break
		for d in [Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)]:
			var n: Vector2 = cur + d
			if prev.has(n) or absf(n.x) > 4000 or absf(n.y) > 2600:
				continue
			if n != to and not free.call(n):
				continue
			prev[n] = cur
			queue.append(n)
	if not found:
		print("SEM CAMINHO (%d tiles visitados)" % queue.size())
		quit(1)
		return
	var path: Array[Vector2] = [to]
	while path[-1] != from:
		path.append(prev[path[-1]])
	path.reverse()
	print("passos: %d" % (path.size() - 1))
	# Pontos de virada (onde a direção muda).
	var corners: Array[Vector2] = []
	for i in range(1, path.size() - 1):
		if path[i] - path[i - 1] != path[i + 1] - path[i]:
			corners.append(path[i])
	corners.append(to)
	print("viradas: %d" % corners.size())
	print("PATH " + JSON.stringify(path.map(func(v): return [int(v.x), int(v.y)])))
	quit(0)
