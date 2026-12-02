extends Node2D
# Personagem parado no mapa. Criado em tempo de execução pelo Story.
# A posição é o canto superior esquerdo do tile (mesma convenção do Player).
# Folhas de 4 quadros 16x32: 0 = direita, 1 = costas, 2 = esquerda, 3 = frente.

var npc_id := ""
var _sprite: Sprite2D
var _body: StaticBody2D

func setup(id: String, texture: Texture2D, tint := Color.WHITE, frames := 4) -> void:
	npc_id = id
	name = "NPC_" + id
	add_to_group("npc")

	_sprite = Sprite2D.new()
	_sprite.texture = texture
	_sprite.hframes = frames
	_sprite.frame = 3 if frames == 4 else 0
	_sprite.centered = false
	_sprite.offset = Vector2(0, 16 - texture.get_height())
	_sprite.modulate = tint
	add_child(_sprite)

	# Bloqueia a passagem da jogadora (camada 2 = World, a mesma do RayCast do Player).
	_body = StaticBody2D.new()
	_body.collision_layer = 2
	_body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 16)
	shape.shape = rect
	shape.position = Vector2(8, 8)
	_body.add_child(shape)
	add_child(_body)

func set_active(on: bool) -> void:
	visible = on
	_body.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for c in _body.get_children():
		c.set_deferred("disabled", not on)

# Vira para a jogadora durante a conversa.
func face(dir: Vector2) -> void:
	if _sprite.hframes != 4:
		return
	if dir.x > 0:
		_sprite.frame = 0
	elif dir.x < 0:
		_sprite.frame = 2
	elif dir.y < 0:
		_sprite.frame = 1
	else:
		_sprite.frame = 3

# ---------------------------------------------------------------
# Guarda de saída (rival e guardiões da estrada): fica na saída da tela que
# leva à próxima e acompanha a jogadora de lado, como um goleiro, sempre entre
# ela e a passagem. O desafio começa com ENTER, de frente para ele (como os
# outros personagens).
# ---------------------------------------------------------------

const MAPA := preload("res://scripts/mapa/MapaTelas.gd")
const GUARD_STEP_TIME := 0.16
var guard_screen := ""
var guard_dir := Vector2.ZERO        # direção da saída (para fora da tela)
var _line: Array[Vector2] = []       # tiles da passagem, onde o guarda anda
var _moving := false

# Monta a linha de guarda: os tiles livres na fileira (ou coluna) logo antes da
# borda da tela, no trecho da passagem que contém o ponto de saída.
func setup_guard(screen: String, side: String) -> void:
	guard_screen = screen
	guard_dir = {"N": Vector2.UP, "S": Vector2.DOWN, "E": Vector2.RIGHT, "W": Vector2.LEFT}[side]
	await get_tree().physics_frame
	await get_tree().physics_frame
	var o: Vector2 = MAPA.origin_of(screen)
	var exit: Vector2 = MAPA.exit_point(screen, side)
	var vertical := guard_dir.x == 0   # saída em cima ou embaixo: o guarda anda na horizontal
	var along := Vector2.RIGHT if vertical else Vector2.DOWN
	var count := int((MAPA.SCREEN.x if vertical else MAPA.SCREEN.y) / 16)
	var base := exit - guard_dir * 16
	var tiles: Array[Vector2] = []
	for i in count:
		var p := Vector2(o.x + i * 16, base.y) if vertical else Vector2(base.x, o.y + i * 16)
		if _free(p) and _free(p + guard_dir * 16):
			tiles.append(p)
	var seed := Vector2.INF
	for t in tiles:
		if seed == Vector2.INF or t.distance_to(base) < seed.distance_to(base):
			seed = t
	if seed == Vector2.INF:
		push_warning("Guarda %s sem passagem na tela %s" % [npc_id, screen])
		return
	var line: Array[Vector2] = [seed]
	for dir in [along, -along]:
		var p: Vector2 = seed + dir * 16
		while tiles.has(p):
			line.append(p)
			p += dir * 16
	_line = line
	global_position = _closest(base)
	face(-guard_dir)

func _free(p: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(8, 8)
	q.shape = r
	q.transform = Transform2D(0.0, p + Vector2(8, 8))
	q.collision_mask = 2
	q.exclude = [_body.get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()

func _closest(p: Vector2) -> Vector2:
	var best: Vector2 = _line[0]
	for t in _line:
		if (t - p).abs().dot(Vector2.ONE) < (best - p).abs().dot(Vector2.ONE):
			best = t
	return best

func _physics_process(_delta: float) -> void:
	if _line.is_empty() or not visible or _moving:
		return
	var player = get_tree().get_first_node_in_group("player")
	if player == null or Story.busy or DialogueBox.active:
		return
	if MAPA.code_of(player.global_position) != guard_screen:
		return
	var ptile: Vector2 = player.global_position
	# Jogadora logo em frente: fica parado, olhando para ela.
	if ptile + guard_dir * 16 == global_position:
		face(-guard_dir)
		return
	# Acompanha a jogadora ao longo da passagem.
	var proj := Vector2(ptile.x, global_position.y) if guard_dir.x == 0 else Vector2(global_position.x, ptile.y)
	var target := _closest(proj)
	if target == global_position:
		face(-guard_dir)
		return
	var next := global_position + (target - global_position).sign() * 16
	if next == ptile:
		return
	_moving = true
	face((target - global_position).sign())
	var tw := create_tween()
	tw.tween_property(self, "global_position", next, GUARD_STEP_TIME)
	await tw.finished
	_moving = false
