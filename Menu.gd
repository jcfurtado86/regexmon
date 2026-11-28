extends CanvasLayer
# Menu do overworld (ENTER): Grimório, Missão, Salvar, Tela inicial, Sair.

const RegexmonPartyScreen = preload("res://RegexmonPartyScreen.tscn")

const OPTIONS := ["GRIMÓRIO", "MISSÃO", "SALVAR", "TELA INICIAL", "SAIR"]

@onready var select_arrow = $Control/NinePatchRect/TextureRect
@onready var menu = $Control
@onready var labels: Array = $Control/NinePatchRect/VBoxContainer.get_children()

enum ScreenLoaded {NOTHING, JUST_MENU, PARTY_SCREEN}
var screen_loaded = ScreenLoaded.NOTHING
var selected_option: int = 0
var confirm_new_game := false

func move_arrow():
	select_arrow.position.y = 6 + selected_option * 15

func _ready():
	menu.visible = false
	for i in labels.size():
		labels[i].visible = i < OPTIONS.size()
		if i < OPTIONS.size():
			labels[i].text = OPTIONS[i]
	move_arrow()

func load_party_screen():
	menu.visible = false
	screen_loaded = ScreenLoaded.PARTY_SCREEN
	var party_screen = RegexmonPartyScreen.instantiate()
	add_child(party_screen)

func unload_party_screen():
	menu.visible = true
	screen_loaded = ScreenLoaded.JUST_MENU
	remove_child($RegexmonPartyScreen)

func _close(player) -> void:
	menu.visible = false
	screen_loaded = ScreenLoaded.NOTHING
	_reset_new_game_label()
	if player:
		player.set_physics_process(true)

func _reset_new_game_label() -> void:
	confirm_new_game = false
	labels[3].text = OPTIONS[3]

func _unhandled_input(event):
	var player = get_tree().get_first_node_in_group("player")

	if player == null or DialogueBox.active or Story.busy:
		return

	match screen_loaded:
		ScreenLoaded.NOTHING:
			if event.is_action_pressed("menu") and player.is_physics_processing() and not player.is_moving:
				player.set_physics_process(false)
				menu.visible = true
				screen_loaded = ScreenLoaded.JUST_MENU
				get_viewport().set_input_as_handled()

		ScreenLoaded.JUST_MENU:
			get_viewport().set_input_as_handled()
			if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
				_close(player)
			elif event.is_action_pressed("ui_down"):
				selected_option = (selected_option + 1) % OPTIONS.size()
				_reset_new_game_label()
				move_arrow()
			elif event.is_action_pressed("ui_up"):
				selected_option = (selected_option - 1 + OPTIONS.size()) % OPTIONS.size()
				_reset_new_game_label()
				move_arrow()
			elif event.is_action_pressed("z"):
				_choose(player)

		ScreenLoaded.PARTY_SCREEN:
			if event.is_action_pressed("menu"):
				if get_parent().has_method("transition_exit_party_screen"):
					get_parent().transition_exit_party_screen()

func _choose(player) -> void:
	match selected_option:
		0:
			_close(player)
			Story.show_grimorio()
		1:
			_close(player)
			Story.show_objective()
		2:
			GameState.save_game()
			_close(player)
			DialogueBox.toast("Jogo salvo!")
		3:
			# Salva e volta à tela inicial (de lá dá para continuar ou começar de novo).
			GameState.save_game()
			_close(player)
			get_parent().show_title()
		4:
			_close(player)
