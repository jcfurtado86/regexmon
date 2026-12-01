extends SceneTree
# Ferramenta: flores só no gramado normal. Lista as flores que encostam em grama
# alta e sugere tiles de gramado livres (tile mais comum do chão, sem grama
# alta, sem colisão e sem objeto em cima) perto de pontos dados.
# Com SCATTER=1, espalha canteiros (2 ou 3 flores) por todo o gramado do mapa,
# com os centros a pelo menos 112 px uns dos outros (sorteio com semente fixa).
# Uso: OUT=<arquivo.json> NEAR="x,y;x,y" [SCATTER=1] godot --headless --path . -s res://tests/flowers_plan.gd

func _initialize():
	var town: Node2D = load("res://Town.tscn").instantiate()
	root.add_child(town)
	await physics_frame
	await physics_frame
	var tm: TileMap = town.get_node("OverworldTileMap")
	var freq := {}
	for cell in tm.get_used_cells(0):
		var k := "%s:%s" % [tm.get_cell_source_id(0, cell), tm.get_cell_atlas_coords(0, cell)]
		freq[k] = freq.get(k, 0) + 1
	var keys := freq.keys()
	keys.sort_custom(func(a, b): return freq[a] > freq[b])
	print("tiles mais comuns: ", keys.slice(0, 6).map(func(k): return "%s=%d" % [k, freq[k]]))
	var grass := {}
	for g in town.get_node("Grasses").get_children():
		grass[Vector2i(floori((g.global_position.x - 8) / 16), floori((g.global_position.y - 8) / 16))] = true
	var objs: Array[Rect2] = []
	var all_objs: Array = town.get_node("Node2D").get_children()
	for f in ["Buildings", "Extras", "Lights", "Trees"]:
		all_objs.append_array(town.get_node("Node2D/" + f).get_children())
	for n in all_objs:
		for c in n.get_children():
			if c is Sprite2D and c.texture:
				objs.append(c.get_global_transform() * c.get_rect())
	var space := town.get_world_2d().direct_space_state
	var lawn := func(p: Vector2) -> bool:
		# p = canto de um tile da grade da jogadora
		var cell := tm.local_to_map(tm.to_local(p + Vector2(8, 8)))
		var k := "%s:%s" % [tm.get_cell_source_id(0, cell), tm.get_cell_atlas_coords(0, cell)]
		if k != keys[0]:
			return false
		var gi := Vector2i(floori((p.x - 8) / 16), floori((p.y - 8) / 16))
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if grass.has(gi + Vector2i(dx, dy)):
					return false
		var r := Rect2(p - Vector2(8, 8), Vector2(32, 32))
		for o in objs:
			if o.intersects(r):
				return false
		var q := PhysicsShapeQueryParameters2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(14, 14)
		q.shape = sh
		q.transform = Transform2D(0, p + Vector2(8, 8))
		q.collision_mask = 2 | 4 | 8
		return space.intersect_shape(q, 1).is_empty()
	var out := {"lawn_tile": keys[0], "flowers_on_grass": [], "spots": []}
	for f in town.get_node("Flowers").get_children():
		var gi := Vector2i(floori((f.global_position.x - 8) / 16), floori((f.global_position.y - 8) / 16))
		var near := false
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				near = near or grass.has(gi + Vector2i(dx, dy))
		print("flor %s em %s: %s" % [f.name, f.global_position, "grama alta" if near else "ok"])
		if near:
			out.flowers_on_grass.append(str(f.name))
	for item in OS.get_environment("NEAR").split(";", false):
		var xy := item.split(",")
		var a := Vector2(float(xy[0]), float(xy[1]))
		var found := []
		for rad in range(2, 12):
			for dy in range(-rad, rad + 1):
				for dx in range(-rad, rad + 1):
					if maxi(absi(dx), absi(dy)) != rad:
						continue
					var p := a + Vector2(dx, dy) * 16
					# Espalhadas: nem na mesma linha nem na mesma coluna das outras.
					if lawn.call(p) and found.all(func(q): return q.distance_to(p) >= 32 and q.x != p.x and q.y != p.y):
						found.append(p)
					if found.size() >= 3:
						break
				if found.size() >= 3:
					break
			if found.size() >= 3:
				break
		out.spots.append(found.map(func(v): return [v.x, v.y]))
	if OS.get_environment("SCATTER") == "1":
		var rng := RandomNumberGenerator.new()
		rng.seed = 2026
		var cells: Array = []
		for cell in tm.get_used_cells(0):
			if "%s:%s" % [tm.get_cell_source_id(0, cell), tm.get_cell_atlas_coords(0, cell)] == keys[0]:
				cells.append(tm.to_global(tm.map_to_local(cell)) - Vector2(8, 8))
		# embaralha com a semente fixa
		for i in range(cells.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = cells[i]; cells[i] = cells[j]; cells[j] = tmp
		var taken: Array = []
		for f in town.get_node("Flowers").get_children():   # flores já plantadas
			taken.append(f.global_position)
		for p in out.spots:
			for q in p:
				taken.append(Vector2(q[0], q[1]))
		var centers: Array = []
		for c in cells:
			if not lawn.call(c) or centers.any(func(o): return o.distance_to(c) < 112) \
					or taken.any(func(o): return o.distance_to(c) < 64):
				continue
			centers.append(c)
			var bed := [c]
			for d in [Vector2(16, 16), Vector2(-16, 16), Vector2(16, -16), Vector2(32, 0), Vector2(0, 32)]:
				if bed.size() >= rng.randi_range(2, 3):
					break
				if lawn.call(c + d):
					bed.append(c + d)
			out.spots.append(bed.map(func(v): return [v.x, v.y]))
		print("canteiros espalhados: %d" % centers.size())
	var fh := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
	fh.store_string(JSON.stringify(out, "  "))
	quit(0)
