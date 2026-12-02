extends Control

signal dialog_finished(dialog_type: String)

@onready var label: RichTextLabel = $RichTextLabel

var input_blocked: bool = false
var current_type: String = "initial"

func show_dialog(line1: String, line2: String, dialog_type: String = "initial") -> void:
	current_type = dialog_type

	line1 = I18n.t(str(line1))
	line2 = I18n.t(str(line2))

	label.text = line1 + "\n" + line2

	label.visible = true
	visible = true

	_disable_temporarily()

func _disable_temporarily() -> void:
	input_blocked = true
	await get_tree().create_timer(0.15).timeout
	input_blocked = false

func _unhandled_input(event: InputEvent) -> void:
	if input_blocked:
		return

	if not visible:
		return

	if event.is_action_pressed("z"):
		_close_dialog()

func _close_dialog() -> void:
	var final_dialogs = ["defense_end" , "player_defeated"]

	if current_type in final_dialogs:
		# Diálogo final fica na tela durante o fade; bloqueia novas
		# confirmações para não sair da batalha nem dar dano duas vezes.
		set_process_unhandled_input(false)
	else:
		visible = false

	emit_signal("dialog_finished", current_type)
