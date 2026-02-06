extends Control

signal back_to_selector

@export var max_chars: int = 13
@export var correct_answer: Array = []
@export var max_errors: int = 3
var current_errors: int = 0

var current_mode: String = "attack_1"   # attack_1, defense

# Recebido do BattleScene
var enemy: Node = null

@onready var arrow = $select_arrow

@onready var label  = $left_menu/Label
@onready var label2 = $left_menu/Label2
@onready var label3 = $left_menu/Label3
@onready var label4 = $left_menu/Label4

@onready var text_input: LineEdit = $left_menu/LineEdit
@onready var dialog_control = $"../dialog_control"

@onready var player_greenbar  = $"../Player/HealthBar/greenbar"
@onready var player_yellowbar = $"../Player/HealthBar/yellowbar"
@onready var player_redbar    = $"../Player/HealthBar/redbar"

var health_tween: Tween

const POS_INPUT  = Vector2(85, 140)
const POS_ATACAR = Vector2(188, 124)
const POS_VOLTAR = Vector2(188, 139)

enum Option { INPUT, ATACAR, VOLTAR }
var selected: Option = Option.INPUT
var typing_mode: bool = false
var blink_tween: Tween = null
var input_blocked: bool = false


func _ready() -> void:
	arrow.visible = false
	$left_menu.visible = false
	$right_menu.visible = false

	text_input.visible = false
	text_input.editable = false
	text_input.max_length = max_chars

	_update_underline("")
	_update_player_hp_bar()

	text_input.text_changed.connect(_on_typing)
	text_input.text_submitted.connect(_on_line_entered)

func open_battle_menu() -> void:
	selected = Option.INPUT
	typing_mode = false
	arrow.visible = true
	$left_menu.visible = true
	$right_menu.visible = true
	
	input_blocked = true
	await get_tree().create_timer(0.2).timeout
	input_blocked = false

	if current_mode == "attack_1":
		var enemy_name := str(enemy.data.get("name", "Regexmon"))
		label.text  = enemy_name + " utilizou:"
		label2.text = enemy.attack_intro_line1
		label3.text = "Digite o Regex:"
		label4.text = "_".repeat(max_chars)

	elif current_mode == "defense":
		var accepted: Array[String] = enemy.data.get("defense_accepted", [])
		var rejected: Array[String] = enemy.data.get("defense_rejected", [])

		label.text  = "Aceita: " + ", ".join(accepted)
		label2.text = "Rejeita: " + ", ".join(rejected)
		label3.text = "Digite o Regex:"
		label4.text = "_".repeat(max_chars)

	update_arrow()


func close_battle_menu() -> void:
	arrow.visible = false
	$left_menu.visible = false
	$right_menu.visible = false
	text_input.visible = false
	typing_mode = false
	selected = Option.INPUT


func start_typing() -> void:
	typing_mode = true
	text_input.visible = true
	text_input.editable = true
	text_input.text = ""

	text_input.grab_focus()
	_update_underline("")
	_start_arrow_blink()


func stop_typing() -> void:
	typing_mode = false
	text_input.editable = false
	text_input.visible = false
	text_input.release_focus()

	_update_underline(text_input.text)
	_stop_arrow_blink()

	arrow.visible = true
	selected = Option.ATACAR
	update_arrow()


func _on_line_entered(_text: String) -> void:
	stop_typing()

func try_attack() -> void:
	var answer: String = text_input.text.strip_edges()
	var success := false

	match current_mode:
		"attack_1":
			success = RegexValidator.validate_answer(
				enemy.attack_intro_line1,
				answer
			)

			if success:
				dialog_control.show_dialog(
					enemy.attack_success_line1,
					enemy.attack_success_line2,
					"attack_success_round1"
				)
			else:
				if player_take_damage():
					return

				dialog_control.show_dialog(
					enemy.attack_fail_line1,
					enemy.attack_fail_line2,
					"attack_fail_round1"
				)

		"defense":
			var accepted: Array[String] = enemy.data.get("defense_accepted", [])
			var rejected: Array[String] = enemy.data.get("defense_rejected", [])

			success = RegexValidator.validate_defense_answer(
				answer,
				accepted,
				rejected
			)

			if success:
				dialog_control.show_dialog(
					str(enemy.data.get("name", "Regexmon")) + enemy.defense_success_line1,
					enemy.defense_success_line2,
					"defense_end"
				)
			else:
				if player_take_damage():
					return

				dialog_control.show_dialog(
					enemy.defense_fail_line1,
					enemy.defense_fail_line2,
					"defense_fail"
				)

	close_battle_menu()


func player_take_damage() -> bool:
	current_errors += 1
	_animate_player_hp_bar()

	if current_errors >= max_errors:
		_player_defeated()
		return true

	return false


func _player_defeated() -> void:
	dialog_control.show_dialog(
		"Você falhou vezes demais!",
		"Seu Regex não resistiu ao combate...",
		"player_defeated"
	)

func _animate_player_hp_bar() -> void:
	var pct : float = clamp(
		float(max_errors - current_errors) / float(max_errors),
		0.0,
		1.0
	)

	if health_tween:
		health_tween.kill()

	health_tween = create_tween()
	health_tween.tween_property(
		_get_active_bar(),
		"scale:x",
		pct,
		0.4
	).finished.connect(_update_player_hp_bar)

func _update_player_hp_bar() -> void:
	var pct := float(max_errors - current_errors) / float(max_errors)

	player_greenbar.visible  = pct > 0.5
	player_yellowbar.visible = pct <= 0.5 and pct > 0.25
	player_redbar.visible    = pct <= 0.25

	if player_greenbar.visible:
		player_greenbar.scale.x = pct
	elif player_yellowbar.visible:
		player_yellowbar.scale.x = pct
	else:
		player_redbar.scale.x = pct

func _get_active_bar() -> CanvasItem:
	if player_greenbar.visible:
		return player_greenbar
	if player_yellowbar.visible:
		return player_yellowbar
	return player_redbar

func _unhandled_input(event: InputEvent) -> void:
	if input_blocked:
		return
	
	if typing_mode:
		if event.is_action_pressed("ui_cancel"): 
			stop_typing()
		return

	if not arrow.visible:
		return

	match selected:
		Option.INPUT:
			if event.is_action_pressed("z"):
				start_typing()
			elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
				selected = Option.ATACAR
				update_arrow()

		Option.ATACAR:
			if event.is_action_pressed("z"):
				try_attack()
			elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
				selected = Option.INPUT
				update_arrow()
			elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
				selected = Option.VOLTAR
				update_arrow()

		Option.VOLTAR:
			if event.is_action_pressed("z"):
				emit_signal("back_to_selector")
			elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
				selected = Option.INPUT
				update_arrow()
			elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
				selected = Option.ATACAR
				update_arrow()


func update_arrow() -> void:
	match selected:
		Option.INPUT: arrow.position = POS_INPUT
		Option.ATACAR: arrow.position = POS_ATACAR
		Option.VOLTAR: arrow.position = POS_VOLTAR


func _start_arrow_blink() -> void:
	if blink_tween:
		blink_tween.kill()

	blink_tween = create_tween().set_loops()
	blink_tween.tween_property(arrow, "modulate:a", 0.2, 0.3)
	blink_tween.tween_property(arrow, "modulate:a", 1.0, 0.3)


func _stop_arrow_blink() -> void:
	if blink_tween:
		blink_tween.kill()
		blink_tween = null
	arrow.modulate.a = 1.0


func _update_underline(text: String) -> void:
	label4.text = text + "_".repeat(max_chars - text.length())


func _on_typing() -> void:
	_update_underline(text_input.text)
