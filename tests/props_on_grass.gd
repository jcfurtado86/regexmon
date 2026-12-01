extends SceneTree
# Ferramenta: lista os objetos do mapa (menos as flores) cuja base encosta,
# mesmo que só um pedaço, em grama alta, e propõe a posição livre mais próxima
# (em passos de tile) sem grama, sem colisão e sem encostar em outro objeto já
# movido. A base é a colisão do objeto; sem colisão, o desenho inteiro.
# Só lê o mapa; grava a proposta em JSON.
# Uso: OUT=<arquivo.json> godot --headless --path . -s res://tests/props_on_grass.gd

const FOLDERS := ["Buildings", "Extras", "Lights", "Trees"]

func foot(n: Node2D) -> Rect2:
	# Poste: o tile da colisão. Banco (sem colisão): o desenho inteiro.
	for c in n.get_children():
		if c is CollisionShape2D and c.shape is RectangleShape2D:
			return c.get_global_transform() * Rect2(-c.shape.size / 2, c.shape.size)
	for c in n.get_children():
		if c is Sprite2D and c.texture:
			return c.get_global_transform() * c.get_rect()
	return Rect2()

func _initialize():
	var town: Node2D = load("res://Town.tscn").instantiate()
	root.add_child(town)
	await physics_frame
	await physics_frame
	var grass: Array[Rect2] = []
	var cells := {}
	for g in town.get_node("Grasses").get_children():
		var r := Rect2(g.global_position, Vector2(16, 16))
		grass.append(r)
		cells[Vector2i(floori((r.position.x - 8) / 16), floori((r.position.y - 8) / 16))] = true
	var on_grass := func(r: Rect2) -> int:
		var n := 0
		# Células da grade da jogadora: bordas em 16k + 8.
		for cy in range(floori((r.position.y - 8) / 16) - 1, floori((r.end.y - 8) / 16) + 1):
			for cx in range(floori((r.position.x - 8) / 16) - 1, floori((r.end.x - 8) / 16) + 1):
				if cells.has(Vector2i(cx, cy)):
					var gr := Rect2(Vector2(cx, cy) * 16 + Vector2(8, 8), Vector2(16, 16)).intersection(r)
					if gr.get_area() > 0:
						n += 1
		return n
	var space := town.get_world_2d().direct_space_state
	var props: Array = []
	for f in FOLDERS:
		for n in town.get_node("Node2D/" + f).get_children():
			props.append(n)
	for n in town.get_node("Node2D").get_children():
		if str(n.scene_file_path).get_file().get_basename() == "Bench":
			props.append(n)
	var claimed: Array[Rect2] = []
	var out := []
	for n in props:
		var fr := foot(n)
		var hits: int = on_grass.call(fr)
		if hits == 0:
			continue
		var best = null
		for dist in range(1, 7):
			var cands := []
			for dy in range(-dist, dist + 1):
				for dx in range(-dist, dist + 1):
					if maxi(absi(dx), absi(dy)) == dist:
						cands.append(Vector2(dx, dy) * 16)
			cands.sort_custom(func(a, b): return a.length() < b.length())
			for d in cands:
				var r := Rect2(fr.position + d, fr.size)
				if on_grass.call(r) > 0:
					continue
				var q := PhysicsShapeQueryParameters2D.new()
				var sh := RectangleShape2D.new()
				sh.size = r.size - Vector2(2, 2)
				q.shape = sh
				q.transform = Transform2D(0, r.get_center())
				q.collision_mask = 2 | 4
				var hit := space.intersect_shape(q, 4).filter(func(h): return h.collider != n)
				if not hit.is_empty():
					continue
				if claimed.any(func(c): return c.intersects(r)):
					continue
				best = d
				claimed.append(Rect2(fr.position + d, fr.size))
				break
			if best != null:
				break
		out.append({"name": str(n.name), "parent": str(town.get_path_to(n.get_parent())),
			"scene": n.scene_file_path.get_file(), "pos": [n.position.x, n.position.y],
			"global": [n.global_position.x, n.global_position.y], "grass": hits, "move": [best.x, best.y] if best != null else null})
	var f := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	print("sobre grama: %d" % out.size())
	quit(0)
