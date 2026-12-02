extends Node2D

@export var battle_scene_path: String = "res://scenes/batalha/battle_scene.tscn"

@onready var anim_player = $AnimationPlayer

const grass_overlay_texture = preload("res://assets/Grass/stepped_tall_grass.png")
const GrassStepEffect = preload("res://scenes/mapa/GrassStepEffect.tscn")

var grass_overlay: TextureRect = null
var grass_step = null
var player_inside: bool = false
var _player: Node2D
# Quadro do último sorteio: há tufos duplicados no mapa, e um passo só pode
# sortear uma vez.
static var _rolled_frame := -1
# Probabilidade (0 a 1) de encontro a cada passo na grama.
# Use 1.0 para forçar batalhas durante testes.
@export var encounter_chance := 0.08

func _ready():
	# A grama fica fora do Node2D (desenhada antes dele, sempre por baixo).
	_player = owner.get_node("Node2D/Player")
	_player.player_moving_signal.connect(player_exiting_grass)
	_player.player_stopped_signal.connect(player_in_grass)
	

func player_exiting_grass():
	player_inside = false
	if is_instance_valid(grass_overlay):
		grass_overlay.queue_free()
	
func player_in_grass():
	if player_inside == true:
		grass_step = GrassStepEffect.instantiate()
		grass_step.position = global_position
		get_tree().current_scene.get_child(0).get_child(0).add_child(grass_step)
				
		grass_overlay = TextureRect.new()
		grass_overlay.texture = grass_overlay_texture
		grass_overlay.position = global_position
		get_tree().current_scene.get_child(0).get_child(0).add_child(grass_overlay)
		
		# A maior parte da grama está na grade 16k e a jogadora na 16k + 8: ela
		# encosta em até 4 tufos ao mesmo tempo, e cada um sorteava o encontro
		# (perto de 50% por passo em vez de 16%). Só sorteia o tufo sob o centro
		# dela; o centro cai na borda entre 4 tufos, e a borda esquerda/superior
		# pertence ao tufo.
		var center := _player.global_position + Vector2(8, 8)
		if not Rect2(global_position, Vector2(16, 16)).has_point(center):
			return
		if _rolled_frame == Engine.get_physics_frames():
			return
		_rolled_frame = Engine.get_physics_frames()
		# Sem símbolos ainda (antes do treino com a Vó Rita), a grama não tem encontros.
		if not GameState.grass_enabled() or Story.busy or DialogueBox.active:
			return
		# Encontros roteirizados pendentes aparecem com mais frequência.
		var chance := encounter_chance * (2.0 if not GameState.pending_grass.is_empty() else 1.0)
		if randf() < chance:
			get_node("/root/SceneManager").transition_to_battle(
				battle_scene_path,
				GameState.next_grass_enemy()
			)

func _on_area_2d_body_entered(_body):
	player_inside = true
	Audio.sfx("grama", randf_range(0.9, 1.1), -4.0)
	anim_player.play("Stepped")
	
func _on_area_2d_body_exited(_body):
	player_inside = false
	anim_player.play("Idle")
	
func random_gender() -> String:
	return "M" if randf() < 0.5 else "F"
