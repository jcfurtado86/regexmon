extends "res://tests/playthrough.gd"
# Teste do mapa do campus (Town.tscn, em telas): a partir do início, percorre todos
# os tiles alcançáveis a pé e confere que:
#   - nenhum tile alcançável fica fora das telas (MapaTelas.gd): não dá para sair do mapa;
#   - em cada borda entre duas telas, os dois lados são iguais (livre/livre ou
#     bloqueado/bloqueado): a transição nunca termina de frente para uma colisão;
#   - as portas, a faísca, o rival e o treinador são alcançáveis.
#   - cada personagem fica num tile livre, alcançável por algum lado.
# Uso: godot --headless --path . -s res://tests/test_mapa_telas.gd
# Apaga o save e a telemetria locais.

const TW := 640
const TH := 352
const ORIGIN := Vector2(8, 8)

var space: PhysicsDirectSpaceState2D

func blocked(tile: Vector2, ignore_npcs := false) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	if ignore_npcs:
		var rids: Array[RID] = []
		for npc in get_nodes_in_group("npc"):
			rids.append(npc._body.get_rid())
		q.exclude = rids
	var r := RectangleShape2D.new()
	r.size = Vector2(8, 8)
	q.shape = r
	q.transform = Transform2D(0, tile + Vector2(8, 8))
	q.collision_mask = 6
	return not space.intersect_shape(q, 1).is_empty()

func screen_code(p: Vector2, rows: String) -> String:
	var c := floori((p.x + 8 - ORIGIN.x) / TW)
	var r := floori((p.y + 8 - ORIGIN.y) / TH)
	if r < 0 or r >= rows.length() or c < 0:
		return ""
	return rows[r] + str(c + 1)

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTETELAS")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	await physics_frame
	check(sm.current_map_path() == "res://scenes/mapa/Town.tscn", "o jogo usa o mapa do campus")
	var MAPA = load("res://scripts/mapa/MapaTelas.gd")
	var plan := {"screens": MAPA.SCREENS}
	var rows: String = MAPA.ROWS
	space = map().get_world_2d().direct_space_state
	# Busca em largura a partir do início.
	var start: Vector2 = GS.START_POS
	var seen := {start: true}
	var queue: Array[Vector2] = [start]
	var head := 0
	var outside := []
	while head < queue.size():
		var cur: Vector2 = queue[head]
		head += 1
		if not plan.screens.has(screen_code(cur, rows)):
			outside.append(cur)
			continue
		for d in [Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)]:
			var n: Vector2 = cur + d
			if seen.has(n) or blocked(n):
				continue
			seen[n] = true
			queue.append(n)
	print("tiles alcançáveis: %d" % queue.size())
	check(outside.is_empty(), "nenhum tile alcançável fora das telas %s" % [outside.slice(0, 5)])
	# Bordas entre telas.
	var bad := []
	for code in plan.screens:
		var r := rows.find(code[0])
		var c := int(code.substr(1)) - 1
		var o := ORIGIN + Vector2(c * TW, r * TH)
		if plan.screens.has(rows[r] + str(c + 2)):
			for k in TH / 16:
				var a := o + Vector2(TW - 16, k * 16)
				if blocked(a) != blocked(a + Vector2(16, 0)) and (seen.has(a) or seen.has(a + Vector2(16, 0))):
					bad.append(a)
		if r + 1 < rows.length() and plan.screens.has(rows[r + 1] + str(c + 1)):
			for k in TW / 16:
				var a := o + Vector2(k * 16, TH - 16)
				if blocked(a) != blocked(a + Vector2(0, 16)) and (seen.has(a) or seen.has(a + Vector2(0, 16))):
					bad.append(a)
	check(bad.is_empty(), "bordas entre telas sem colisão de um lado só %s" % [bad.slice(0, 5)])
	# Pontos da história alcançáveis (o tile em frente).
	for iid in GS.INTERIORS:
		check(seen.has(GS.INTERIORS[iid].exit), "saída de %s alcançável (%s)" % [iid, GS.INTERIORS[iid].exit])
	var St = root.get_node("Story")
	# Cada personagem num tile livre da cena e com o tile de baixo (de onde se fala) alcançável.
	for id in St.TOWN_NPCS:
		var npc_tile: Vector2 = St.TOWN_NPCS[id][0]
		check(not blocked(npc_tile, true), "%s num tile livre (%s)" % [id, npc_tile])
	for id in St.TOWN_NPCS:
		var p: Vector2 = St.TOWN_NPCS[id][0]
		var near := false
		for d in [Vector2(0, 16), Vector2(0, -16), Vector2(16, 0), Vector2(-16, 0)]:
			near = near or seen.has(p + d)
		check(near, "%s alcançável (%s)" % [id, p])
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
