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
