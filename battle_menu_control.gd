extends Control

signal back_to_selector

@export var max_chars: int = 60      # tamanho máximo da resposta digitada
@export var visible_chars: int = 13  # quantos caracteres cabem na linha do menu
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
var _phase_started_ms := 0
# Erros em cada turno, para saber se o acerto foi "de primeira" (vale mais XP de domínio).
var _phase_mistakes := {"attack_1": 0, "defense": 0}


func _ready() -> void:
	arrow.visible = false
	$left_menu.visible = false
	$right_menu.visible = false

	text_input.visible = false
	text_input.editable = false
	text_input.max_length = max_chars
	# Textos longos são cortados com reticências; o quadro à direita mostra tudo.
	for l in [label, label2]:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		# Com clip_text o recorte é a caixa do Label (9 px na cena), que cortava
		# a perna do g, j, p, q, y ("ing" virava "ina"). 13 px cabem a perna e
		# ainda não encostam na linha de baixo.
		l.custom_minimum_size.y = 13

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
	_phase_started_ms = Time.get_ticks_msec()
	if get_parent().has_method("show_panel"):
		get_parent().show_panel(true)

	# Textos antes da pausa: senão o menu aparecia 0,2 s com o texto antigo.
	if current_mode == "attack_1":
		var enemy_name := str(enemy.data.get("name", "Regexmon"))
		label.text  = enemy_name + " utilizou:"
		label2.text = enemy.attack_intro_line1
		label3.text = "Digite a string:"
		_update_underline("")

	elif current_mode == "defense":
		var accepted: Array[String] = enemy.data.get("defense_accepted", [])
		var rejected: Array[String] = enemy.data.get("defense_rejected", [])

		label.text  = "Aceita: " + ", ".join(accepted)
		label2.text = "Rejeita: " + ", ".join(rejected)
		label3.text = "Digite o Regex:"
		_update_underline("")

	update_arrow()
	await get_tree().create_timer(0.2).timeout
	input_blocked = false


func close_battle_menu() -> void:
	if get_parent().has_method("show_panel"):
		get_parent().show_panel(false)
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
	var seconds := (Time.get_ticks_msec() - _phase_started_ms) / 1000.0

	match current_mode:
		"attack_1":
			success = answer != "" and RegexValidator.validate_answer(
				enemy.attack_intro_line1,
				answer
			)
			Telemetry.log_attempt(enemy.data, current_mode, answer, success, seconds)

			if success:
				var up := _award_mastery()
				dialog_control.show_dialog(
					enemy.attack_success_line1,
					up if up != "" else enemy.attack_success_line2,
					"attack_success_round1"
				)
			else:
				_phase_mistakes[current_mode] += 1
				if player_take_damage():
					return

				dialog_control.show_dialog(
					enemy.attack_fail_line1,
					_maybe_hint(Hints.attack_hint(enemy.attack_intro_line1, answer), enemy.attack_fail_line2),
					"attack_fail_round1"
				)

		"defense":
			var accepted: Array[String] = enemy.data.get("defense_accepted", [])
			var rejected: Array[String] = enemy.data.get("defense_rejected", [])

			success = RegexValidator.validate_defense_answer(
				answer,
				accepted,
				rejected,
				enemy.data.get("defense_mode", "full")
			)
			Telemetry.log_attempt(enemy.data, current_mode, answer, success, seconds)

			if success:
				var up2 := _award_mastery()
				dialog_control.show_dialog(
					str(enemy.data.get("name", "Regexmon")) + enemy.defense_success_line1,
					up2 if up2 != "" else enemy.defense_success_line2,
					"defense_end"
				)
			else:
				_phase_mistakes[current_mode] += 1
				if player_take_damage():
					return

				dialog_control.show_dialog(
					enemy.defense_fail_line1,
					_maybe_hint(Hints.defense_hint(answer, accepted, rejected, enemy.data.get("defense_mode", "full")), enemy.defense_fail_line2),
					"defense_fail"
				)

	close_battle_menu()


# A partir do 2º erro da batalha, a dica aparece no quadro do topo.
const HINT_FROM_ERROR := 2

func _maybe_hint(hint: String, default_line: String) -> String:
	if current_errors < HINT_FROM_ERROR:
		return default_line
	if get_parent().has_method("set_hint"):
		get_parent().set_hint(hint)
	return "Veja a dica no quadro!"

# Soma XP de domínio no grupo do desafio. Retorna a frase de "subiu de nível", se houver.
func _award_mastery() -> String:
	var group: String = enemy.data.get("group", "")
	var first_try: bool = _phase_mistakes.get(current_mode, 0) == 0
	var new_level := GameState.add_mastery(group, current_mode, first_try)
	if new_level > 0:
		if get_parent().has_method("refresh_player_level"):
			get_parent().refresh_player_level()
		return "%s subiu para Lv %d!" % [GameState.GROUP_NAMES[group], new_level]
	return ""

func player_take_damage() -> bool:
	current_errors += 1
	_animate_player_hp_bar()
	if get_parent().has_method("update_player_tries"):
		get_parent().update_player_tries(max(0, max_errors - current_errors), max_errors)

	if current_errors >= max_errors:
		_player_defeated()
		return true

	return false


func _player_defeated() -> void:
	close_battle_menu()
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

	# Atalho de teste (F10, só em builds de debug): preenche uma resposta correta.
	if OS.is_debug_build() and arrow.visible and not typing_mode and event is InputEventKey \
			and event.pressed and not event.echo and event.keycode == KEY_F10:
		text_input.text = _debug_answer()
		_update_underline(text_input.text)
		selected = Option.ATACAR
		update_arrow()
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


func _debug_answer() -> String:
	if current_mode == "defense":
		return str(enemy.data.get("defense_solution", ""))
	for i in 20:
		var s := DefenseGenerator._sample(enemy.attack_intro_line1)
		if s != "" and RegexValidator.validate_answer(enemy.attack_intro_line1, s):
			return s
	return ""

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
	# Respostas longas mostram só o final, para caber na linha do menu.
	if text.length() > visible_chars:
		label4.text = "…" + text.right(visible_chars - 1)
	else:
		label4.text = text + "_".repeat(visible_chars - text.length())


func _on_typing(new_text: String) -> void:
	_update_underline(new_text)
