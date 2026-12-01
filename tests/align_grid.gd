extends SceneTree
# Ferramenta (não é teste): calcula o alinhamento dos objetos do Town à grade da
# jogadora. A jogadora anda em tiles de 16 px cujas bordas ficam em x, y ≡ 8
# (mod 16) nas coordenadas globais (o Town tem deslocamento (184, 152)).
#
# Para cada cena com colisão retangular (prédios, veículos, postes...):
#   - a colisão passa a ter tamanho múltiplo de 16 (arredondado), mantendo a
#     borda esquerda e a base no lugar dentro da cena (arredondadas ao pixel,
#     para o objeto andar só pixels inteiros e o desenho não borrar);
# Para cada objeto de Buildings, Extras, Lights e os soltos no Node2D:
#   - a posição muda (no máximo 8 px em cada eixo) para a borda esquerda e a
#     base da colisão caírem em bordas de tile; sem colisão, vale o desenho.
# Prédios montados em peças (RU, ginásio, Reitoria, arquibancadas, fileiras de
# carros) andam juntos: peças cujos desenhos se tocam formam um grupo, e o grupo
# inteiro anda o deslocamento da peça principal (a maior com colisão
# retangular, sem giro). Peças giradas só andam com o grupo.
#
# Uso: OUT=<arquivo.json> godot --headless --path . -s res://tests/align_grid.gd
# Não altera nada: só grava o plano em JSON, aplicado depois por um script.

const FOLDERS := ["Buildings", "Extras", "Lights", "Trees", "Grasses"]
const LOOSE := ["Bench"]

func snap_size(v: float) -> float:
	return maxf(16.0, floorf(v / 16.0 + 0.5) * 16.0)

func snap_edge(v: float) -> float:
	# Borda de tile mais próxima (bordas em 16k + 8).
	return floorf((v - 8.0) / 16.0 + 0.5) * 16.0 + 8.0

# Peças do mesmo conjunto andam juntas; um poste encostado num carro, não.
const FAMILIES := ["Reitoria", "Restaurant", "Gym", "University", "Lab", "PredioGenerico", "Stand", "Bus"]

func _family(n: Node) -> String:
	var k := str(n.scene_file_path).get_file().get_basename()
	for f in FAMILIES:
		if k.begins_with(f) or (f == "Gym" and k == "Gym_roof"):
			return "Gym" if f == "Restaurant" else f
	return ""

func _same_set(a: Node2D, b: Node2D, _shapes: Dictionary) -> bool:
	return _family(a) != "" and _family(a) == _family(b)

func _initialize():
	var town: Node2D = load("res://Town.tscn").instantiate()
	root.add_child(town)
	var plan := {"shapes": {}, "nodes": [], "skipped": []}

	# 1) Formas de colisão de cada cena usada.
	var scenes := {}
	var objs: Array = []
	for f in FOLDERS:
		for n in town.get_node("Node2D/" + f).get_children():
			objs.append(n)
	for n in town.get_node("Node2D").get_children():
		if str(n.scene_file_path).get_file().get_basename() in LOOSE:
			objs.append(n)
	for n in objs:
		scenes[n.scene_file_path] = true
	for path in scenes:
		var inst: Node = load(path).instantiate()
		for c in inst.get_children():
			if c is CollisionShape2D and c.shape is RectangleShape2D and c.rotation == 0 and c.scale == Vector2.ONE:
				var size: Vector2 = c.shape.size
				var left: float = roundf(c.position.x - size.x / 2)
				var bottom: float = roundf(c.position.y + size.y / 2)
				var ns := Vector2(snap_size(size.x), snap_size(size.y))
				plan.shapes[path] = {
					"node": str(c.name), "old_size": [size.x, size.y], "old_pos": [c.position.x, c.position.y],
					"size": [ns.x, ns.y], "pos": [left + ns.x / 2, bottom - ns.y / 2],
				}
		inst.free()

	# 2) Grupos de peças que se tocam (união e busca).
	var rects := {}
	for n in objs:
		var r := Rect2()
		for c in n.get_children():
			if c is Sprite2D and c.texture:
				r = c.get_global_transform() * c.get_rect()
		rects[n] = r
	var group := {}
	for n in objs:
		group[n] = n
	var root_of := func(x) -> Node:
		while group[x] != x:
			x = group[x]
		return x
	var fam_objs: Array = objs.filter(func(n): return _family(n) != "")
	for i in fam_objs.size():
		for j in range(i + 1, fam_objs.size()):
			var a1: Rect2 = rects[fam_objs[i]]
			var b1: Rect2 = rects[fam_objs[j]]
			if a1.size != Vector2.ZERO and b1.size != Vector2.ZERO and a1.grow(1).intersects(b1) \
					and _same_set(fam_objs[i], fam_objs[j], plan.shapes):
				var ra: Node = root_of.call(fam_objs[i])
				var rb: Node = root_of.call(fam_objs[j])
				if ra != rb:
					group[rb] = ra
	var members := {}
	for n in objs:
		var r: Node = root_of.call(n)
		if not members.has(r):
			members[r] = []
		members[r].append(n)

	# 3) Deslocamento de cada grupo, pela peça principal.
	for r in members:
		var list: Array = members[r]
		var anchor: Node2D = null
		var best := -1.0
		for n in list:
			var nd := n as Node2D
			var ok_tf: bool = nd.rotation == 0 and nd.scale.is_equal_approx(Vector2.ONE)
			var area: float = (rects[n] as Rect2).get_area()
			var has_shape: bool = plan.shapes.has(nd.scene_file_path)
			# Prefere quem tem colisão; entre eles, o maior desenho.
			var score: float = area + (1e9 if has_shape else 0.0)
			if ok_tf and score > best:
				best = score
				anchor = nd
		if anchor == null:
			for n in list:
				plan.skipped.append({"name": str(n.name), "why": "grupo sem peça de referência"})
			continue
		var rect := Rect2()
		var shape = plan.shapes.get(anchor.scene_file_path)
		if shape != null:
			var s2 := Vector2(shape.size[0], shape.size[1])
			var p2 := Vector2(shape.pos[0], shape.pos[1])
			rect = Rect2(anchor.global_position + p2 - s2 / 2, s2)
		else:
			rect = rects[anchor]
		var d := Vector2(snap_edge(rect.position.x) - rect.position.x, snap_edge(rect.end.y) - rect.end.y)
		d = d.round()
		for n in list:
			var nd := n as Node2D
			plan.nodes.append({
				"name": str(nd.name), "parent": str(town.get_path_to(nd.get_parent())),
				"scene": nd.scene_file_path.get_file(), "group": str(anchor.name), "group_size": list.size(),
				"old": [nd.position.x, nd.position.y], "new": [nd.position.x + d.x, nd.position.y + d.y],
				"delta": [d.x, d.y],
			})
	var out := OS.get_environment("OUT")
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(plan, "  "))
	f.close()
	var moved: int = plan.nodes.filter(func(e): return e.delta != [0.0, 0.0]).size()
	print("formas: %d, objetos: %d (movidos: %d), ignorados: %d" % [plan.shapes.size(), plan.nodes.size(), moved, plan.skipped.size()])
	quit(0)
