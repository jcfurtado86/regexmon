extends Node2D

# Emitido quando um mapa (Town ou interior) termina de carregar com a jogadora posicionada.
signal overworld_ready

var next_scene = null
var last_overworld
var player_location = Vector2(0,0)
var player_direction = Vector2(0,0)

enum TransitionType {NEW_SCENE, PARTY_SCREEN, MENU_ONLY, BATTLE, RETURN_FROM_BATTLE}
var transition_type = TransitionType.NEW_SCENE
var current_enemy_data: Dictionary = {}
var battle_transition_pending := false

const TITLE_SCRIPT := preload("res://TitleScreen.gd")
# Onde a câmera passeia atrás da tela de título (frente do Bloco de CC).
const TITLE_VIEW := Vector2(3144, 936)

var _title: CanvasLayer
var _title_tween: Tween

func _ready() -> void:
	show_title.call_deferred()

func show_title() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if current_map_path() != GameState.MAP_TOWN:
		change_scene_and_spawn_player(GameState.MAP_TOWN, TITLE_VIEW, Vector2(0, 1))
		player = get_tree().get_first_node_in_group("player")
	else:
		player.player_spawn(TITLE_VIEW, Vector2(0, 1))
	player.freeze()
	player.visible = false
	var cam: Camera2D = player.get_node("Camera2D")
	if _title_tween:
		_title_tween.kill()
	_title_tween = create_tween().set_loops()
	_title_tween.tween_property(cam, "offset:x", 180.0, 8.0).set_trans(Tween.TRANS_SINE)
	_title_tween.tween_property(cam, "offset:x", -220.0, 10.0).set_trans(Tween.TRANS_SINE)
	if _title == null:
		_title = CanvasLayer.new()
		_title.set_script(TITLE_SCRIPT)
		add_child(_title)
	else:
		_title.visible = true
		_title._show_menu()

func _leave_title() -> void:
	if _title:
		_title.visible = false
	if _title_tween:
		_title_tween.kill()
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.get_node("Camera2D").offset = Vector2.ZERO
		player.visible = true
		player.unfreeze()

func continue_game() -> void:
	_leave_title()
	if not GameState.load_game():
		start_new_game("")
		return
	if GameState.map_path == current_map_path():
		_spawn_in_current(GameState.player_pos, Vector2(0, 1))
	else:
		change_scene_and_spawn_player(GameState.map_path, GameState.player_pos, Vector2(0, 1))
	DialogueBox.toast("Jogo carregado")

func start_new_game(participant := "") -> void:
	_leave_title()
	GameState.new_game()
	GameState.participant = participant
	if current_map_path() == GameState.MAP_TOWN:
		_spawn_in_current(GameState.START_POS, Vector2(0, -1))
	else:
		change_scene_and_spawn_player(GameState.MAP_TOWN, GameState.START_POS, Vector2(0, -1))
	GameState.save_game()
	Story.intro()

func _spawn_in_current(pos: Vector2, dir: Vector2) -> void:
	var player = get_tree().get_first_node_in_group("player")
	player.player_spawn(pos, dir)
	Story.on_map_loaded(current_map())
	overworld_ready.emit()

func current_map() -> Node:
	return $CurrentScene.get_child($CurrentScene.get_child_count() - 1)

func current_map_path() -> String:
	return current_map().scene_file_path

func transition_to_battle(battle_scene_path: String, enemy_data: Dictionary):
	# Evita duas batalhas no mesmo passo (tiles de grama sobrepostos).
	if battle_transition_pending:
		return
	battle_transition_pending = true

	var player = get_tree().get_first_node_in_group("player")
	# Guarda a direção antes do freeze(), que zera input_direction.
	player_direction = player.input_direction
	player.freeze()

	# O mapa atual é o filho de CurrentScene; current_scene é o próprio
	# SceneManager, e recarregá-lo aninhava um SceneManager dentro do outro.
	last_overworld = current_map_path()
	player_location = player.global_position
	GameState.record_position(last_overworld, player_location)

	next_scene = battle_scene_path
	current_enemy_data = enemy_data
	transition_type = TransitionType.BATTLE
	$ScreenTransition/AnimationPlayer.play("FadeToBlack")

func transition_exit_battle(overworld_path, spawn_location, spawn_direction):
	if transition_type == TransitionType.RETURN_FROM_BATTLE and $ScreenTransition/AnimationPlayer.is_playing():
		return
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
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.freeze()
	$ScreenTransition/AnimationPlayer.play("FadeToBlack")

func finished_fading():
	match transition_type:
		TransitionType.NEW_SCENE:
			change_scene_and_spawn_player(next_scene, player_location, player_direction, true)
		TransitionType.PARTY_SCREEN:
			$Menu.load_party_screen()
		TransitionType.MENU_ONLY:
			$Menu.unload_party_screen()
		TransitionType.BATTLE:
			var new_battle_scene = load(next_scene).instantiate()
			if new_battle_scene.has_method("setup_enemy"):
				new_battle_scene.setup_enemy(current_enemy_data)
			_replace_current(new_battle_scene)
			current_enemy_data = {}
			battle_transition_pending = false
		TransitionType.RETURN_FROM_BATTLE:
			change_scene_and_spawn_player(next_scene, player_location, player_direction)

	$ScreenTransition/AnimationPlayer.play("FadeToNormal")

# Remove a cena antiga da árvore na hora. Com só queue_free(), o Player antigo
# continuava no grupo "player" até o fim do quadro e recebia o spawn no lugar do novo.
func _replace_current(new_scene: Node) -> void:
	for old in $CurrentScene.get_children():
		$CurrentScene.remove_child(old)
		old.queue_free()
	$CurrentScene.add_child(new_scene)

func change_scene_and_spawn_player(scene_path, spawn_location, spawn_direction, entered_by_door := false):
	var new_scene = load(scene_path).instantiate()
	_replace_current(new_scene)

	var player = get_tree().get_first_node_in_group("player")
	player.player_spawn(spawn_location,spawn_direction)
	player.unfreeze()
	Story.on_map_loaded(new_scene, entered_by_door)
	overworld_ready.emit()
