extends "res://tests/playthrough.gd"
# Portas dos prédios: entra por cada tile logo abaixo de cada porta (andando
# para cima), confere que os tiles ao lado da porta não levam para dentro e
# grava a captura de cada prédio com as portas (vermelho) e o tile de saída
# (contorno verde), onde a jogadora fica ao sair.
# Uso: SHOTS=<pasta> godot --path . -s res://tests/shot_doors.gd   (com janela)
# Apaga o save e a telemetria locais.

var shots := OS.get_environment("SHOTS")

func mark(holder: Node, r: Rect2, color: Color, filled: bool) -> Node2D:
	var n := Node2D.new()
	n.z_index = 50
	n.draw.connect(func():
		var rr := Rect2(Vector2.ZERO, r.size)
		if filled:
			n.draw_rect(rr, Color(color, 0.45), true)
		n.draw_rect(rr.grow(-0.5), color, false, 1.0))
	holder.add_child(n)
	n.global_position = r.position
	return n

# Anda para cima a partir de pos; diz se entrou no prédio iid.
func try_enter(iid: String, pos: Vector2) -> bool:
	await teleport(pos, Vector2(0, -1))
	await walk("ui_up", 0.35)
	var ok: bool = await wait_map(GS.interior_scene(iid), 2.0) and GS.current_interior == iid
	if ok:
		await create_timer(0.6).timeout
		await pump(func(): return idle(), 40)
		await leave_building()
		await create_timer(0.6).timeout
		await pump(func(): return idle(), 40)
	return ok

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://scenes/SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTEPORTAS")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	# Todas as portas abertas, para a captura e a entrada.
	GS.step = GS.Step.FINISHED
	for g in GS.GROUPS:
		GS.mastery[g] = 100
	for iid in GS.INTERIORS:
		var cfg: Dictionary = GS.INTERIORS[iid]
		await teleport(cfg.exit, Vector2(0, -1))
		await create_timer(0.3).timeout
		var holder: Node = map().get_node("Node2D")
		var marks := []
		for r in cfg.doors:
			marks.append(mark(holder, r, Color(1, 0.15, 0.15), true))
		marks.append(mark(holder, Rect2(cfg.exit, Vector2(16, 16)), Color(0.2, 1, 0.3), false))
		player().get_node("Camera2D").reset_smoothing()
		await create_timer(0.3).timeout
		await process_frame
		if shots != "":
			root.get_texture().get_image().save_png("%s/porta_%s.png" % [shots, iid])
		for m in marks:
			m.queue_free()
		for r in cfg.doors:
			var cols := int(r.size.x / 16)
			for c in cols:
				var below := Vector2(r.position.x + c * 16, r.end.y)
				check(await try_enter(iid, below), "%s: entra pelo tile %s" % [iid, below])
			# Ao lado da porta (mesma fileira de baixo), andar para cima não entra.
			for side in [Vector2(r.position.x - 16, r.end.y), Vector2(r.end.x, r.end.y)]:
				player().global_position = side
				if player()._tile_blocked(Vector2.ZERO):
					continue   # o tile do lado nem é chão
				var covered := false
				for other in cfg.doors:
					covered = covered or (other as Rect2).has_point(side + Vector2(8, -8))
				if not covered:
					check(not await try_enter(iid, side), "%s: o tile %s, ao lado da porta, não entra" % [iid, side])
		print("%s: portas %s, saída %s" % [iid, cfg.doors, cfg.exit])
	# Medicina: calçada alta. De frente, o degrau bloqueia; sobe-se pelas
	# escadas laterais (da esquerda e da direita) e, lá em cima, anda-se livre.
	# Posições relativas às portas (valem em qualquer mapa).
	var p := player()
	var d0: Rect2 = GS.INTERIORS.medicina.doors[0]
	var d1: Rect2 = GS.INTERIORS.medicina.doors[1]
	var ex: Vector2 = GS.INTERIORS.medicina.exit
	var left_stair := Vector2(d0.position.x - 32, ex.y + 16)
	var right_stair := Vector2(d1.end.x + 16, ex.y + 16)
	p.global_position = ex + Vector2(0, 48)
	check(p._tile_blocked(Vector2.UP), "medicina: o degrau da frente bloqueia a subida")
	p.global_position = left_stair
	check(not p._tile_blocked(Vector2.RIGHT), "medicina: a escada da esquerda leva à calçada")
	p.global_position = right_stair
	check(not p._tile_blocked(Vector2.LEFT), "medicina: a escada da direita leva à calçada")
	# Ao lado da calçada, junto à parede, é bloqueado: só se sobe pela escada.
	p.global_position = left_stair
	check(p._tile_blocked(Vector2.UP), "medicina: junto à parede, ao lado da calçada, não se passa")
	p.global_position = right_stair
	check(p._tile_blocked(Vector2.UP), "medicina: idem do lado direito")
	for x in range(int(d0.position.x) - 16, int(d1.end.x), 16):
		p.global_position = Vector2(x, ex.y)
		check(not p._tile_blocked(Vector2.ZERO), "medicina: calçada andável em (%d, %d)" % [x, ex.y])
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
