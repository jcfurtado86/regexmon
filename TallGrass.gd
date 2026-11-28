extends Node2D

@export var battle_scene_path: String = "res://battle_scene.tscn"

@onready var anim_player = $AnimationPlayer

const grass_overlay_texture = preload("res://Assets/Grass/stepped_tall_grass.png")
const GrassStepEffect = preload("res://GrassStepEffect.tscn")

var grass_overlay: TextureRect = null
var grass_step = null
var player_inside: bool = false
# Probabilidade (0 a 1) de encontro a cada passo na grama.
# Use 1.0 para forçar batalhas durante testes.
@export var encounter_chance := 0.08

func _ready():
	var player = get_parent().get_parent().get_node("Player")
	player.player_moving_signal.connect(player_exiting_grass)
	player.player_stopped_signal.connect(player_in_grass)
	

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
	anim_player.play("Stepped")
	
func _on_area_2d_body_exited(_body):
	player_inside = false
	anim_player.play("Idle")
	
func random_gender() -> String:
	return "M" if randf() < 0.5 else "F"
