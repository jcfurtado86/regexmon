extends CharacterBody2D

signal player_moving_signal
signal player_stopped_signal
signal player_entering_door_signal
signal player_entered_door_signal

const LandingDustEffect = preload("res://scenes/mapa/LandingDustEffect.tscn")

@export var walk_speed = 4.0
@export var jump_speed = 4.0
const TILE_SIZE = 16

@onready var anim_tree = $AnimationTree
@onready var anim_state = anim_tree.get("parameters/playback")
@onready var ray = $RayCast2D
@onready var ledge_ray = $LedgeRayCast2D
@onready var door_ray = $DoorRayCast2D

@onready var shadow = $Shadow
var jumping_over_ledge: bool = false

enum PlayerState { IDLE, TURNING, WALKING }
enum FacingDirection { LEFT, RIGHT, UP, DOWN}

var player_state = PlayerState.IDLE
var facing_direction = FacingDirection.DOWN
var initial_position = Vector2(0 ,0)
var input_direction = Vector2(0 ,1)
var is_moving = false
var stop_input = false
var percent_moved_to_next_tile = 0.0
var _bump_ms := 0   # último esbarrão (um "tump" por esbarrão, não a cada quadro)

func _ready():
	add_to_group("player")
	$Sprite.visible = true
	anim_tree.active = true
	shadow.visible = false
	initial_position = position
	anim_tree.set("parameters/Walk/blend_position", input_direction)
	anim_tree.set("parameters/Idle/blend_position", input_direction)
	anim_tree.set("parameters/Turn/blend_position", input_direction)
	
		
func player_spawn(location: Vector2, direction: Vector2):
	input_direction = direction
	global_position = location
	# Encaixa na grade do mapa (a posição local do Player é múltipla de 16).
	position = position.snapped(Vector2(TILE_SIZE, TILE_SIZE))
	initial_position = position
	is_moving = false
	jumping_over_ledge = false
	percent_moved_to_next_tile = 0.0
	if direction.x > 0: facing_direction = FacingDirection.RIGHT
	elif direction.x < 0: facing_direction = FacingDirection.LEFT
	elif direction.y < 0: facing_direction = FacingDirection.UP
	elif direction.y > 0: facing_direction = FacingDirection.DOWN
	
	anim_tree.set("parameters/Walk/blend_position", input_direction)
	anim_tree.set("parameters/Idle/blend_position", input_direction)
	anim_tree.set("parameters/Turn/blend_position", input_direction)
		

func facing_vector() -> Vector2:
	match facing_direction:
		FacingDirection.LEFT: return Vector2.LEFT
		FacingDirection.RIGHT: return Vector2.RIGHT
		FacingDirection.UP: return Vector2.UP
	return Vector2.DOWN

func _unhandled_input(event):
	if not is_physics_processing() or stop_input or is_moving:
		return
	if event.is_action_pressed("z"):
		Story.interact_from(self)
	elif OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		Story.debug_teleport()

# A animação de virar chama finished_turning() no último instante (0,1 s), mas
# o AnimationTree às vezes pula a chave que cai bem no fim: a jogadora ficava
# presa no estado TURNING e as setas paravam de responder. O tempo garante a saída.
const TURN_TIME_MS := 120
var _turn_started_ms := 0

func _physics_process(delta):
	_update_held()
	if player_state == PlayerState.TURNING:
		if Time.get_ticks_msec() - _turn_started_ms >= TURN_TIME_MS:
			finished_turning()
		return
	if stop_input:
		return
	elif is_moving == false:
		process_player_input()
	elif input_direction != Vector2.ZERO:
		move(delta)
	else:
		is_moving = false

# Setas seguradas, na ordem em que foram apertadas: vale a última. Antes a
# direção antiga só era trocada quando a tecla dela era solta; segurando a seta
# para cima contra uma árvore e apertando a esquerda, a jogadora continuava
# empurrando a árvore e parecia travada.
const DIRS := {"ui_up": Vector2.UP, "ui_down": Vector2.DOWN, "ui_left": Vector2.LEFT, "ui_right": Vector2.RIGHT}
var _held: Array[String] = []

func _update_held() -> void:
	for a in DIRS:
		if Input.is_action_just_pressed(a):
			_held.erase(a)
			_held.append(a)
	_held = _held.filter(func(a): return Input.is_action_pressed(a))
	# Teclas que já estavam seguradas (por exemplo, ao sair de um diálogo).
	for a in DIRS:
		if Input.is_action_pressed(a) and not _held.has(a):
			_held.push_front(a)

func process_player_input():
	input_direction = DIRS[_held.back()] if not _held.is_empty() else Vector2.ZERO

	if input_direction != Vector2.ZERO:
		anim_tree.set("parameters/Walk/blend_position", input_direction)
		anim_tree.set("parameters/Idle/blend_position", input_direction)
		anim_tree.set("parameters/Turn/blend_position", input_direction)
	
		# Como no Zelda de Game Boy: vira e anda no mesmo toque (sem o toque só
		# para virar). Um passo é sempre um tile; segurando, continua andando.
		need_to_turn()
		player_state = PlayerState.WALKING
		anim_state.travel("Walk")
		initial_position = position
		is_moving = true
	else:
		player_state = PlayerState.IDLE
		anim_state.travel("Idle")
		
func need_to_turn():
	var new_facing_direction
	if input_direction.x < 0:
		new_facing_direction = FacingDirection.LEFT
	if input_direction.x > 0:
		new_facing_direction = FacingDirection.RIGHT
	if input_direction.y < 0:
		new_facing_direction = FacingDirection.UP
	if input_direction.y > 0:
		new_facing_direction = FacingDirection.DOWN
	
	if facing_direction != new_facing_direction:
		facing_direction = new_facing_direction
		return true
	facing_direction = new_facing_direction
	return false
		
		
func finished_turning():
	player_state = PlayerState.IDLE
	
func entered_door():
	emit_signal("player_entered_door_signal")
	
						
func move(delta):
	var desired_step: Vector2 = input_direction * TILE_SIZE / 2
	
	ray.target_position  = desired_step
	ray.force_raycast_update()
	ledge_ray.target_position = desired_step
	ledge_ray.force_raycast_update()
	door_ray.target_position = desired_step
	door_ray.force_raycast_update()
	
	if door_ray.is_colliding():
		var door = door_ray.get_collider()
		if percent_moved_to_next_tile == 0.0 and door and door.has_method("is_locked") and door.is_locked():
			is_moving = false
			player_state = PlayerState.IDLE
			anim_state.travel("Idle")
			Story.door_locked(door.interior_id)
			return
		if percent_moved_to_next_tile == 0.0:
			emit_signal("player_entering_door_signal")
			Audio.sfx("porta")
			stop_input = true
			$AnimationPlayer.play("Dissapear")
			#$Camera2D.set_enabled(false)	
		percent_moved_to_next_tile += walk_speed * delta
		if percent_moved_to_next_tile >= 1.0:
			position = initial_position + (input_direction * TILE_SIZE)
			percent_moved_to_next_tile = 0.0
			is_moving = false
		else:
			position = initial_position + (TILE_SIZE * input_direction * percent_moved_to_next_tile)
			
		
	elif (ledge_ray.is_colliding() && input_direction == Vector2(0, 1)) or jumping_over_ledge:
		percent_moved_to_next_tile += walk_speed * delta
		if percent_moved_to_next_tile >= 2.0:
			position = initial_position + (input_direction * TILE_SIZE * 2)
			percent_moved_to_next_tile = 0.0
			is_moving = false
			shadow.visible = false
			jumping_over_ledge = false
			var dust_effect = LandingDustEffect.instantiate()
			dust_effect.position = position
			get_tree().current_scene.get_child(0).get_child(0).add_child(dust_effect)
		else:
			jumping_over_ledge = true
			shadow.visible = true
			var input = input_direction.y * TILE_SIZE * percent_moved_to_next_tile
			position.y = initial_position.y + (-0.96 - 0.53 * input + 0.05 * pow(input, 2))
			
	# O bloqueio é decidido uma vez, no início do passo, olhando o tile de destino.
	# Antes o raio era refeito a cada quadro: um objeto que ocupava só parte do
	# tile (poste, carro) parava a jogadora no meio do caminho, fora da grade.
	elif percent_moved_to_next_tile > 0.0 or not _tile_blocked(input_direction):
		
		if percent_moved_to_next_tile == 0.0:
			emit_signal("player_moving_signal")
		percent_moved_to_next_tile += walk_speed * delta
		if percent_moved_to_next_tile >= 1.0:
			position = initial_position + (TILE_SIZE * input_direction)
			percent_moved_to_next_tile = 0.0
			is_moving = false
			emit_signal("player_stopped_signal")
		else:
			position = initial_position + (TILE_SIZE * input_direction * percent_moved_to_next_tile)
	else:
		# Esbarrou: toca o "tump" (o intervalo mínimo do Audio evita repetir a cada quadro).
		if not stop_input and Time.get_ticks_msec() - _bump_ms > 400:
			Audio.sfx("parede", 1.0, -6.0)
		_bump_ms = Time.get_ticks_msec()
		is_moving = false
		percent_moved_to_next_tile = 0.0

# Há algo sólido (World ou Ledge) na parte central do tile vizinho?
func _tile_blocked(dir: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8, 8)
	query.shape = rect
	query.transform = Transform2D(0.0, global_position + Vector2(8, 8) + dir * TILE_SIZE)
	query.collision_mask = ray.collision_mask
	query.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

func freeze():
	set_physics_process(false)
	velocity = Vector2.ZERO
	# Congelar no meio de um passo deixava a jogadora fora da grade: volta ao tile de origem.
	if is_moving and not jumping_over_ledge and percent_moved_to_next_tile > 0.0:
		position = initial_position
		percent_moved_to_next_tile = 0.0
		is_moving = false
	input_direction = Vector2.ZERO

func unfreeze():
	set_physics_process(true)
