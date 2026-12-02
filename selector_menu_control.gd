extends Control

@onready var menu_selector = $menu_selector
@onready var options := $menu_selector/VBoxContainer.get_children()
@onready var select_arrow = $menu_selector/select_arrow
@onready var prompt_label: Label = $Label

@onready var battle_menu_control = $"../battle_menu_control"
@onready var dialog_control = $"../dialog_control"
@onready var SceneManager = get_node("/root/SceneManager")
@onready var BattleScene = get_parent()

enum ScreenLoaded { MENU, DIALOG, BATTLE}
var screen_loaded: ScreenLoaded = ScreenLoaded.MENU

var input_blocked := false
var selected_option := 0

func _ready() -> void:
	update_selection()

	dialog_control.connect("dialog_finished", Callable(self, "_on_dialog_finished"))

func reset_selector() -> void:
	_set_prompt("menu")
	visible = true
	screen_loaded = ScreenLoaded.MENU
	_disable_input() 
	selected_option = 0
	update_selection()

func _on_dialog_finished(dialog_type: String) -> void:
	match dialog_type:
		"battle_intro","attack_success_round1","attack_fail_round1","defense_fail":
			_set_prompt(dialog_type)
			visible = true
			screen_loaded = ScreenLoaded.MENU
			_disable_input()
			# Sempre abre em LUTAR: setas apertadas durante a fala não contam.
			selected_option = 0
			update_selection()

		"initial_attack","defense_intro":
			battle_menu_control.open_battle_menu()
			screen_loaded = ScreenLoaded.BATTLE

		"defense_end", "battle_end", "player_defeated":
			SceneManager.transition_exit_battle(
				SceneManager.last_overworld,
				SceneManager.player_location,
				SceneManager.player_direction
			)

func _disable_input() -> void:
	input_blocked = true
	await get_tree().create_timer(0.15).timeout
	input_blocked = false

func _unhandled_input(event: InputEvent) -> void:
	if input_blocked or screen_loaded != ScreenLoaded.MENU:
		return
	# Enquanto houver fala na tela, o seletor ignora as teclas.
	if dialog_control.visible:
		return

	if event.is_action_pressed("ui_down"):
		Audio.sfx("cursor")
		selected_option = (selected_option + 1) % options.size()
		update_selection()

	elif event.is_action_pressed("ui_up"):
		Audio.sfx("cursor")
		selected_option = (selected_option - 1 + options.size()) % options.size()
		update_selection()

	elif event.is_action_pressed("z"):
		Audio.sfx("confirmar")
		_confirm_option()

func _confirm_option() -> void:
	match selected_option:
		0:
			visible = false
			screen_loaded = ScreenLoaded.DIALOG
			if BattleScene.battle_phase <= 1:
				BattleScene.setup_phase_1()
			elif BattleScene.battle_phase == 2:
				BattleScene.setup_phase_2()
		1:
			BattleScene.report_result(false)  # fugiu
			SceneManager.transition_exit_battle(
				SceneManager.last_overworld,
				SceneManager.player_location,
				SceneManager.player_direction
			)

func update_selection() -> void:
	var selected_label: Control = options[selected_option]

	select_arrow.global_position = Vector2(
		selected_label.global_position.x - 16,
		selected_label.global_position.y + selected_label.size.y / 2 - 6
	)

# Fala do seletor conforme o momento da batalha (antes era sempre a mesma).
func _set_prompt(moment: String) -> void:
	var enemy_name := "O Regexmon"
	if BattleScene.enemy != null:
		enemy_name = str(BattleScene.enemy.data.get("name", enemy_name))
	match moment:
		"battle_intro":
			prompt_label.text = I18n.t("%s quer lutar!\nO que você vai fazer?") % enemy_name
		"attack_success_round1":
			prompt_label.text = I18n.t("Agora %s ataca!\nPrepare a defesa.") % enemy_name
		"attack_fail_round1":
			prompt_label.text = I18n.t("%s resistiu.\nTente o ataque de novo.") % enemy_name
		"defense_fail":
			prompt_label.text = "A defesa falhou.\nTente de novo!"
		_:
			prompt_label.text = "O que você vai fazer?"
