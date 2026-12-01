extends SceneTree
# Ferramenta (não é teste): calcula, para cada cena de objeto do Town, quanto a
# origem deve descer para ficar 16 px acima da base do objeto (onde ele toca o
# chão). Com a origem ali, o y-sort segue a regra: a jogadora com os pés acima
# da base fica atrás; abaixo, na frente. A posição dela é o topo do tile e os
# pés ficam 16 px abaixo, por isso "base - 16".
#   - com colisão retangular: a base é o fim da colisão mais baixa;
#   - chão plano (campo, quadra, bancos): o topo do desenho, para a jogadora
#     sempre passar por cima;
#   - sem colisão (peças do RU): o fim do desenho.
# Uso: OUT=<arquivo.json> godot --headless --path . -s res://tests/ysort_origins.gd

const FOLDERS := ["Buildings", "Extras", "Lights", "Trees"]
const FLAT := ["Campo", "Gym", "Bench"]
const SKIP := ["Entrance"]   # o pórtico fica sempre por cima (z_index 1)

func _initialize():
	var town: Node2D = load("res://Town.tscn").instantiate()
	var scenes := {}
	for f in FOLDERS:
		for n in town.get_node("Node2D/" + f).get_children():
			scenes[n.scene_file_path] = true
	for n in town.get_node("Node2D").get_children():
		if str(n.scene_file_path).get_file().get_basename() in FLAT:
			scenes[n.scene_file_path] = true
	var out := {}
	for path in scenes:
		var kind := str(path).get_file().get_basename()
		if kind in SKIP:
			continue
		var inst: Node2D = load(path).instantiate()
		var base := -INF
		var sprite := Rect2()
		for c in inst.get_children():
			if c is Sprite2D and c.texture:
				sprite = c.transform * c.get_rect()
			elif c is CollisionShape2D and c.shape is RectangleShape2D and not c.disabled \
					and not (str(c.name).begins_with("Calcada") or str(c.name) == "Degrau"):
				var r := Rect2(-c.shape.size / 2, c.shape.size)
				base = maxf(base, (c.transform * r).end.y)
		if kind in FLAT:
			base = sprite.position.y
		elif base == -INF:
			base = sprite.end.y
		out[path] = floorf(base) - 16.0
		inst.free()
	var f := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	print("cenas: %d" % out.size())
	quit(0)
