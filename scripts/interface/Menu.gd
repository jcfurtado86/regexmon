extends CanvasLayer
# Menu do overworld (ESC): Grimório, Mapa, Missão, Salvar, Tela inicial, Sair.

const OPTIONS := ["GRIMÓRIO", "MAPA", "MISSÃO", "SALVAR", "TELA INICIAL", "SAIR"]
const TITLE_OPTION := 4   # "TELA INICIAL" (pede confirmação)

@onready var select_arrow = $Control/NinePatchRect/TextureRect
@onready var menu = $Control
@onready var labels: Array = $Control/NinePatchRect/VBoxContainer.get_children()

enum ScreenLoaded {NOTHING, JUST_MENU}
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

func _close(player) -> void:
	menu.visible = false
	screen_loaded = ScreenLoaded.NOTHING
	_reset_new_game_label()
	if player:
		player.set_physics_process(true)

func _reset_new_game_label() -> void:
	confirm_new_game = false
	labels[TITLE_OPTION].text = OPTIONS[TITLE_OPTION]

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
				Audio.sfx("voltar")
				_close(player)
			elif event.is_action_pressed("ui_down"):
				Audio.sfx("cursor")
				selected_option = (selected_option + 1) % OPTIONS.size()
				_reset_new_game_label()
				move_arrow()
			elif event.is_action_pressed("ui_up"):
				Audio.sfx("cursor")
				selected_option = (selected_option - 1 + OPTIONS.size()) % OPTIONS.size()
				_reset_new_game_label()
				move_arrow()
			elif event.is_action_pressed("z"):
				if selected_option > 1:   # Grimório e Mapa já tocam o som de abrir
					Audio.sfx("confirmar")
				_choose(player)

func _choose(player) -> void:
	match selected_option:
		0:
			_close(player)
			Story.show_grimorio()
		1:
			_close(player)
			Story.show_map()
		2:
			_close(player)
			Story.show_objective()
		3:
			GameState.save_game()
			_close(player)
			DialogueBox.toast("Jogo salvo!")
		4:
			# Salva e volta à tela inicial (de lá dá para continuar ou começar de novo).
			GameState.save_game()
			_close(player)
			get_parent().show_title()
		5:
			_close(player)
