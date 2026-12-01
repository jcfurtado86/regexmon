extends "res://tests/playthrough.gd"
# Revisão da ordem de desenho de todos os sprites do mapa em relação à jogadora.
# Uso: SHOTS=<pasta> godot --path . -s res://tests/review_ysort.gd   (com janela)
# Apaga o save e a telemetria locais.
#
# Regra: se a jogadora está acima do objeto na tela (pés na base dele ou acima),
# aparece atrás; se está abaixo (pés abaixo da base), aparece na frente. A base
# é onde o objeto toca o chão: o fim da colisão; sem colisão, o fim do desenho.
# Chão plano (campo, quadra, bancos, grama) fica sempre por baixo da jogadora,
# e o pórtico da entrada e os telhados girados do prédio em X, sempre por cima.
#
# Só conta tiles onde a jogadora consegue ficar (sem colisão) e cujo desenho
# dela encosta no do objeto. Confere todas as instâncias com a ordem do motor
# (z, y arredondado ao pixel, ordem da árvore) e, para um objeto de cada tipo,
# grava a captura na frente e atrás e mede na tela quanto da jogadora aparece.

const FOLDERS := ["Buildings", "Extras", "Lights", "Trees"]
const GROUND := ["Grasses", "Flowers"]   # decoração de chão, fora do Node2D
const FLAT := ["Campo", "Gym", "Bench", "Flower", "TallGrass"]
const ALWAYS_OVER := ["Entrance"]

var shots := OS.get_environment("SHOTS")
var space: PhysicsDirectSpaceState2D

func shot(name: String) -> Image:
	await process_frame
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	if shots != "":
		img.save_png(shots + "/" + name + ".png")
	return img

func kind_of(n: Node) -> String:
	var k := str(n.scene_file_path).get_file().get_basename()
	return k if k != "" else str(n.name).rstrip("0123456789")

func sprite_of(body: Node) -> CanvasItem:
	if body is Sprite2D or body is AnimatedSprite2D:
		return body
	for c in body.get_children():
		if (c is Sprite2D and c.texture) or c is AnimatedSprite2D:
			return c
	return null

func sprite_rect(body: Node) -> Rect2:
	var s := sprite_of(body)
	if s == null:
		return Rect2()
	if s is AnimatedSprite2D:
		var tex: Texture2D = s.sprite_frames.get_frame_texture(s.animation, s.frame)
		var r := Rect2(Vector2.ZERO, tex.get_size())
		if s.centered:
			r.position = -r.size / 2
		return s.get_global_transform() * Rect2(r.position + s.offset, r.size)
	return s.get_global_transform() * (s as Sprite2D).get_rect()

# Base do objeto, calculada aqui sem olhar a origem que o jogo ajustou.
func base_of(body: Node) -> float:
	var b := -INF
	for c in body.get_children():
		# As formas da calçada alta da Medicina (laterais e degrau) não são a base:
		# quem está em cima da calçada fica na frente do prédio.
		if c is CollisionShape2D and c.shape is RectangleShape2D and not c.disabled \
				and not (str(c.name).begins_with("Calcada") or str(c.name) == "Degrau"):
			var r := Rect2(-c.shape.size / 2, c.shape.size)
			b = maxf(b, (c.get_global_transform() * r).end.y)
	return b if b != -INF else sprite_rect(body).end.y

func z_of(n: CanvasItem) -> int:
	var z := 0
	var cur: Node = n
	while cur is CanvasItem:
		z += (cur as CanvasItem).z_index
		if not (cur as CanvasItem).z_as_relative:
			break
		cur = cur.get_parent()
	return z

func sort_y(n: Node2D) -> float:
	var cur := n
	while cur.get_parent() is Node2D and not (cur.get_parent() as Node2D).y_sort_enabled:
		cur = cur.get_parent()
	return cur.global_position.y

# Como o motor desenha: z, y arredondado para o pixel e, no empate, a árvore.
# Quem não está no mesmo grupo de ordenação segue a ordem da árvore.
func drawn_over(a: CanvasItem, b: CanvasItem) -> bool:
	if not _in_sort(b):
		return a.is_greater_than(b)
	if z_of(a) != z_of(b):
		return z_of(a) > z_of(b)
	var ya := roundf(sort_y(a))
	var yb := roundf(sort_y(b))
	if ya != yb:
		return ya > yb
	return a.is_greater_than(b)

# Ordena junto com a jogadora quem está dentro do Node2D do mapa.
func _in_sort(n: Node) -> bool:
	return player().get_parent().is_ancestor_of(n)

func free_tile(pos: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(8, 8)
	q.shape = r
	q.transform = Transform2D(0, pos + Vector2(8, 8))
	q.collision_mask = 6   # o mesmo teste do Player._tile_blocked
	return space.intersect_shape(q, 1).is_empty()

func expect_over(o: Node2D, k: String, feet: float, base: float) -> bool:
	if k in FLAT:
		return true
	# O pórtico e os telhados girados do prédio em X ficam sempre por cima:
	# uma borda diagonal não tem uma base só.
	if k in ALWAYS_OVER or (k == "Gym_roof" and o.rotation != 0):
		return false
	return feet > base

func _run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetria.csv"))
	GS = root.get_node("GameState")
	sm = load("res://SceneManager.tscn").instantiate()
	sm.name = "SceneManager"
	root.add_child(sm)
	current_scene = sm
	await create_timer(1.0).timeout
	sm.start_new_game("TESTEREV")
	await create_timer(0.5).timeout
	await pump(func(): return idle())
	await physics_frame
	var holder := map().get_node("Node2D")
	space = holder.get_world_2d().direct_space_state
	var p := player()
	var cam: Camera2D = p.get_node("Camera2D")

	var objs: Array = []
	for f in FOLDERS:
		for n in holder.get_node(f).get_children():
			if n is Node2D:
				objs.append(n)
	for g in GROUND:
		for n in map().get_node(g).get_children():
			objs.append(n)
	for n in holder.get_children():
		if n is Node2D and n != p and not (n.name in FOLDERS) and sprite_rect(n).size != Vector2.ZERO:
			objs.append(n)   # bancos soltos e NPCs

	# Grade espacial dos desenhos, para escolher capturas em que só o objeto
	# testado encosta na jogadora (senão outro objeto mais abaixo, como uma
	# árvore, cobre ela com razão e a captura não diz nada).
	var cells := {}
	for o in objs:
		if kind_of(o) in FLAT:
			continue
		var r := sprite_rect(o)
		for cy in range(int(floor(r.position.y / 64)), int(floor(r.end.y / 64)) + 1):
			for cx in range(int(floor(r.position.x / 64)), int(floor(r.end.x / 64)) + 1):
				var key := Vector2i(cx, cy)
				if not cells.has(key):
					cells[key] = []
				cells[key].append(o)
	var alone := func(o: Node, pr: Rect2) -> bool:
		for cy in range(int(floor(pr.position.y / 64)), int(floor(pr.end.y / 64)) + 1):
			for cx in range(int(floor(pr.position.x / 64)), int(floor(pr.end.x / 64)) + 1):
				for other in cells.get(Vector2i(cx, cy), []):
					if other != o and sprite_rect(other).intersects(pr):
						return false
		return true

	var bad := {}
	var samples := {}   # tipo -> {"frente": [obj, pos, distância], "atras": [...]}
	var tiles := 0
	for o in objs:
		var sr := sprite_rect(o)
		if sr.size == Vector2.ZERO:
			continue
		var k := kind_of(o)
		var base := base_of(o)
		# Tiles (grade 16k + 8) cujo desenho da jogadora (y-4 .. y+16) encosta no objeto.
		var x0 := floorf((sr.position.x - 8 - 15) / 16.0) * 16 + 8
		var y0 := floorf((sr.position.y - 8 - 15) / 16.0) * 16 + 8
		for ty in range(int(y0), int(sr.end.y + 4), 16):
			for tx in range(int(x0), int(sr.end.x), 16):
				var pos := Vector2(tx, ty)
				if not Rect2(pos + Vector2(1, -3), Vector2(14, 18)).intersects(sr) or not free_tile(pos):
					continue
				tiles += 1
				p.global_position = pos
				var want := expect_over(o, k, pos.y + 16, base)
				if drawn_over(p, o) != want:
					if not bad.has(k):
						bad[k] = []
					bad[k].append("%s em %s (pés %d, base %.1f, %s)" % [
						o.name, pos, pos.y + 16, base, "devia ficar na frente" if want else "devia ficar atrás"])
				var side := "frente" if want else "atras"
				if not samples.has(k):
					samples[k] = {}
				# Prefere o tile mais encostado na base (o caso mais difícil).
				var dist := absf(pos.y + 16 - base)
				var cur = samples[k].get(side)
				if (cur == null or dist < cur[2]) and alone.call(o, Rect2(pos + Vector2(1, -3), Vector2(14, 18))):
					samples[k][side] = [o, pos, dist]
	print("tiles verificados: %d em %d objetos" % [tiles, objs.size()])
	for k in bad:
		print("  %s: %d errados, ex.: %s" % [k, bad[k].size(), bad[k][0]])
	check(bad.is_empty(), "regra frente/atrás em todos os objetos")

	var screen_bad := 0
	for k in samples:
		for side in ["frente", "atras"]:
			if not samples[k].has(side):
				continue
			p.global_position = samples[k][side][1]
			cam.reset_smoothing()
			var img := await shot("%s_%s" % [k, side])
			var shown := _visible_fraction(img, p)
			var ok := shown > 0.95 if side == "frente" else true
			if not ok:
				screen_bad += 1
			print("  tela %-22s %-6s %3d%% da jogadora visível%s" % [k, side, int(shown * 100), "" if ok else "  <-- ERRO"])
	check(screen_bad == 0, "na tela, a jogadora aparece inteira quando está na frente")
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)

# Fração dos pixels opacos do sprite da jogadora que aparecem iguais na tela.
func _visible_fraction(img: Image, p: Node2D) -> float:
	var spr: Sprite2D = p.get_node("Sprite")
	var tex_img: Image = spr.texture.get_image()
	if tex_img.is_compressed():
		tex_img.decompress()
	var fw := tex_img.get_width() / spr.hframes
	var fh := tex_img.get_height() / spr.vframes
	var fx := (spr.frame % spr.hframes) * fw
	var fy := (spr.frame / spr.hframes) * fh
	var sc := Vector2(img.get_size()) / Vector2(root.get_visible_rect().size)
	var total := 0
	var same := 0
	for yy in fh:
		for xx in fw:
			var c := tex_img.get_pixel(fx + xx, fy + yy)
			if c.a < 0.9:
				continue
			var lx := xx if not spr.flip_h else fw - 1 - xx
			var scr: Vector2 = spr.get_global_transform_with_canvas() * (Vector2(lx, yy) + spr.offset + Vector2(0.5, 0.5))
			var px := img.get_pixelv(Vector2i(scr * sc))
			total += 1
			if absf(px.r - c.r) + absf(px.g - c.g) + absf(px.b - c.b) < 0.15:
				same += 1
	return float(same) / maxf(1, total)
