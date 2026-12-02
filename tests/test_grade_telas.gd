extends "res://tests/playthrough.gd"
# Revisão da grade do mapa do campus (Town.tscn): tudo o que a jogadora
# toca está na grade dela (tiles com bordas em 16k + 8):
#   - colisões retangulares (prédios, carros, postes, bancos, decoração, mata):
#     bordas em bordas de tile e tamanho múltiplo de 16;
#   - grama alta, flores e pombos: no canto de um tile;
#   - personagens e portas: no canto de um tile.
# Peças giradas (sem colisão retangular alinhada) ficam de fora.
# Uso: godot --headless --path . -s res://tests/test_grade_telas.gd
# Apaga o save e a telemetria locais.

func on_grid(v: float) -> bool:
	var d := fposmod(v - 8.0, 16.0)
	return d < 0.01 or d > 15.99   # tolera arredondamento (15,9999 = 0)

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTEGRADE")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	var town := map()
	var bad := {}
	var counted := {}
	var note := func(kind: String, what: String) -> void:
		if not bad.has(kind):
			bad[kind] = []
		bad[kind].append(what)
	# Colisões retangulares.
	for body in town.find_children("*", "CollisionObject2D", true, false):
		# Só o que bloqueia (áreas de grama e de porta não bloqueiam; ficam na conta de baixo).
		if body.is_in_group("player") or body is Area2D:
			continue
		for c in body.get_children():
			if not (c is CollisionShape2D) or not (c.shape is RectangleShape2D) or c.disabled:
				continue
			var t: Transform2D = c.get_global_transform()
			if not is_zero_approx(fposmod(t.get_rotation(), PI / 2)):
				continue   # peça girada
			var r: Rect2 = t * Rect2(-c.shape.size / 2, c.shape.size)
			var kind := str(body.scene_file_path).get_file().get_basename()
			if kind == "":
				kind = str(body.name).rstrip("0123456789").trim_prefix("@").get_slice("@", 0)
			counted[kind] = counted.get(kind, 0) + 1
			if not (on_grid(r.position.x) and on_grid(r.position.y) and on_grid(r.end.x) and on_grid(r.end.y)):
				note.call(kind, "%s %s" % [body.name, r])
	# Grama, flores e pombos (canto do tile).
	for folder in ["Grasses", "Flowers"]:
		for n in town.get_node(folder).get_children():
			var p: Vector2 = n.global_position
			var kind := str(n.scene_file_path).get_file().get_basename()
			if kind == "":
				kind = str(n.name)
			counted[folder] = counted.get(folder, 0) + 1
			if not (on_grid(p.x) and on_grid(p.y)):
				note.call(folder, "%s %s" % [n.name, p])
	# Personagens e portas.
	for id in St().TOWN_NPCS:
		var p: Vector2 = St().TOWN_NPCS[id][0]
		if not (on_grid(p.x) and on_grid(p.y)):
			note.call("personagem", "%s %s" % [id, p])
	for iid in GS.INTERIORS:
		for r in GS.INTERIORS[iid].doors:
			if not (on_grid(r.position.x) and on_grid(r.position.y) and int(r.size.x) % 16 == 0 and int(r.size.y) % 16 == 0):
				note.call("porta", "%s %s" % [iid, r])
		for key in ["door", "exit"]:
			var p: Vector2 = GS.INTERIORS[iid][key]
			if not (on_grid(p.x) and on_grid(p.y)):
				note.call("porta", "%s %s %s" % [iid, key, p])
	print("conferidos: ", counted)
	for kind in bad:
		print("  fora da grade: %s (%d), ex.: %s" % [kind, bad[kind].size(), bad[kind].slice(0, 3)])
	check(bad.is_empty(), "tudo o que a jogadora toca está na grade")
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
