extends Node2D

var ENEMY_POOLS = [
	{
		"max_hp": 30,
	},
	{
		"max_hp": 28,
	}
]
@export var battle_scene_path: String = "res://battle_scene.tscn"

@onready var anim_player = $AnimationPlayer

const grass_overlay_texture = preload("res://Assets/Grass/stepped_tall_grass.png")
const GrassStepEffect = preload("res://GrassStepEffect.tscn")

var grass_overlay: TextureRect = null
var grass_step = null
var player_inside: bool = false
var encounter_chance := 20.00 #0.08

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
		
		if randf() < encounter_chance:
			var base_enemy = ENEMY_POOLS.pick_random()
			var enemy_data: Dictionary = base_enemy.duplicate(true)
			

			var level = random_level()
			enemy_data["level"] = level
			enemy_data["name"] = RegexGenerator.generate_regex(1)+ "mon"
			enemy_data["sprite"] = get_random_regexmon_sprite()
			enemy_data["gender"] = random_gender()
			enemy_data["hp"] = enemy_data["max_hp"]
			
			enemy_data["attack_regex"] = RegexGenerator.generate_regex(level)
			var defenseRegex = DefenseGenerator.generate_defense_challenge(level)
			enemy_data["defense_solution"] = defenseRegex.solution_regex
			enemy_data["defense_accepted"] = defenseRegex.accepted
			enemy_data["defense_rejected"] = defenseRegex.rejected

			get_node("/root/SceneManager").transition_to_battle(
				battle_scene_path,
				enemy_data
			)

func _on_area_2d_body_entered(_body):
	player_inside = true
	anim_player.play("Stepped")
	
func _on_area_2d_body_exited(_body):
	player_inside = false
	anim_player.play("Idle")
	
func random_gender() -> String:
	return "M" if randf() < 0.5 else "F"

func random_level() -> int:
	return randi_range(1, 6)

func get_random_regexmon_sprite() -> String:
	var path := "res://Assets/Regexmon"
	var dir := DirAccess.open(path)

	var sprites: Array[String] = []

	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			if file_name.ends_with(".png") or file_name.ends_with(".webp"):
				sprites.append(path + "/" + file_name)
		file_name = dir.get_next()
	dir.list_dir_end()

	return sprites.pick_random()
