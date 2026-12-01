extends SceneTree
# Ferramenta: lista os tufos de grama alta que encostam (mesmo que só um pedaço)
# na base de uma árvore (a colisão do tronco). Esses tufos saem do mapa: árvore
# pode ficar sobre a grama, mas sem grama alta embaixo.
# Uso: OUT=<arquivo.json> godot --headless --path . -s res://tests/grass_under_trees.gd

const TREES := ["bigtree", "Tree_camp", "gardentree"]

func _initialize():
	var town: Node2D = load("res://Town.tscn").instantiate()
	root.add_child(town)
	var cells := {}
	for g in town.get_node("Grasses").get_children():
		var k := Vector2i(floori((g.global_position.x - 8) / 16), floori((g.global_position.y - 8) / 16))
		if not cells.has(k):
			cells[k] = []
		cells[k].append(str(g.name))
	var remove := {}
	for t in town.get_node("Node2D/Trees").get_children():
		if not str(t.scene_file_path).get_file().get_basename() in TREES:
			continue
		for c in t.get_children():
			if c is CollisionShape2D and c.shape is RectangleShape2D:
				var r: Rect2 = c.get_global_transform() * Rect2(-c.shape.size / 2, c.shape.size)
				for cy in range(floori((r.position.y - 8) / 16), floori((r.end.y - 8 - 0.01) / 16) + 1):
					for cx in range(floori((r.position.x - 8) / 16), floori((r.end.x - 8 - 0.01) / 16) + 1):
						for name in cells.get(Vector2i(cx, cy), []):
							remove[name] = true
	var f := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
	f.store_string(JSON.stringify(remove.keys()))
	print("tufos sob árvores: %d" % remove.size())
	quit(0)
