extends Node2D

var next_scene = null
var last_overworld
var player_location = Vector2(0,0)
var player_direction = Vector2(0,0)

enum TransitionType {NEW_SCENE, PARTY_SCREEN, MENU_ONLY, BATTLE, RETURN_FROM_BATTLE}
var transition_type = TransitionType.NEW_SCENE
var current_enemy_data: Dictionary = {}

func transition_to_battle(battle_scene_path: String, enemy_data: Dictionary):
	var player = get_tree().get_first_node_in_group("player")
	player.freeze()
	
	last_overworld = get_tree().current_scene.scene_file_path
	player_location = player.global_position 
	player_direction = player.input_direction
	
	next_scene = battle_scene_path
	current_enemy_data = enemy_data
	transition_type = TransitionType.BATTLE
	$ScreenTransition/AnimationPlayer.play("FadeToBlack")

func transition_exit_battle(overworld_path, spawn_location, spawn_direction):
	next_scene = overworld_path
	player_location = spawn_location
	player_direction = spawn_direction
	transition_type = TransitionType.RETURN_FROM_BATTLE
	$ScreenTransition/AnimationPlayer.play("FadeToBlack")

func transition_to_party_screen():
	$ScreenTransition/AnimationPlayer.play("FadeToBlack")
	transition_type = TransitionType.PARTY_SCREEN

func transition_exit_party_screen():
	$ScreenTransition/AnimationPlayer.play("FadeToBlack")
	transition_type = TransitionType.MENU_ONLY

func transition_to_scene(new_scene : String, spawn_location, spawn_direction):
	next_scene = new_scene
	player_location = spawn_location
	player_direction = spawn_direction
	transition_type = TransitionType.NEW_SCENE
	$ScreenTransition/AnimationPlayer.play("FadeToBlack")
	
func finished_fading():
	match transition_type:
		TransitionType.NEW_SCENE:
			change_scene_and_spawn_player(next_scene, player_location, player_direction)
		TransitionType.PARTY_SCREEN:
			$Menu.load_party_screen()
		TransitionType.MENU_ONLY:
			$Menu.unload_party_screen()
		TransitionType.BATTLE:
			var new_battle_scene = load(next_scene).instantiate()
			if new_battle_scene.has_method("setup_enemy"):
				new_battle_scene.setup_enemy(current_enemy_data) 
			$CurrentScene.get_child(0).queue_free()
			$CurrentScene.add_child(new_battle_scene)
			current_enemy_data = {}
		TransitionType.RETURN_FROM_BATTLE:
			change_scene_and_spawn_player(next_scene, player_location, player_direction)

	$ScreenTransition/AnimationPlayer.play("FadeToNormal")

func change_scene_and_spawn_player(scene_path, spawn_location, spawn_direction):
	var new_scene = load(scene_path).instantiate()
	$CurrentScene.get_child(0).queue_free()
	$CurrentScene.add_child(new_scene)

	var player = get_tree().get_first_node_in_group("player")
	player.player_spawn(spawn_location,spawn_direction)
	player.unfreeze()
