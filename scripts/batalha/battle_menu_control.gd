extends Control

signal back_to_selector

@export var max_chars: int = 60      # tamanho máximo da resposta digitada
@export var visible_chars: int = 28  # quantos caracteres cabem na linha de digitação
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

# A caixa de digitação fica numa camada sem a escala da cena (1,333 x 1,125),
# com a mesma fonte e tamanho do quadro do desafio, em cima. Coordenadas da tela (320x180).
const BOX := Rect2(0, 126, 320, 54)
const POS_INPUT  = Vector2(8, 161)
const POS_ATACAR = POS_INPUT   # sem botões: ENTER lança, ESC volta
const POS_VOLTAR = POS_INPUT
const FONT := preload("res://assets/UI/pkmnfl.ttf")
const TEXT_COLOR := Color(0.24, 0.24, 0.24)

enum Option { INPUT, ATACAR, VOLTAR }
var selected: Option = Option.INPUT
var typing_mode: bool = false
var blink_tween: Tween = null
var input_blocked: bool = false
var _phase_started_ms := 0
# Erros em cada turno, para saber se o acerto foi "de primeira" (vale mais XP de domínio).
var _phase_mistakes := {"attack_1": 0, "defense": 0}


func _ready() -> void:
	_build_box()
	arrow.visible = false
	_box.visible = false
	$right_menu.visible = false

	text_input.visible = false
	text_input.editable = false
	text_input.max_length = max_chars
	# Textos longos são cortados com reticências; o quadro à direita mostra tudo.
	for l in [label]:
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

var _box: NinePatchRect
var _line3: Label

func _build_box() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_box = $left_menu
	var box := _box
	box.reparent(layer, false)
	arrow.reparent(layer, false)
	box.position = BOX.position
	box.size = BOX.size
	# 3 linhas do desafio (feitiço, ou ACEITE e REJEITE) e a linha de digitação,
	# com as teclas à direita.
	for l in [label, label2, label3, label4]:
		l.add_theme_font_override("font", FONT)
		l.add_theme_color_override("font_color", TEXT_COLOR)
	_line3 = Label.new()
	box.add_child(_line3)
	_line3.add_theme_font_override("font", FONT)
	_line3.add_theme_color_override("font_color", TEXT_COLOR)
	for i in 2:
		var l: Label = [label, label3][i]
		l.clip_text = false
		l.position = Vector2(10, 7 + i * 12)
		l.size = Vector2(300, 14)
		l.custom_minimum_size.y = 14
		l.add_theme_font_size_override("font_size", 10)
		l.visible = true
	_line3.visible = false
	label4.position = Vector2(18, 33)
	label4.size = Vector2(178, 16)
	label4.add_theme_font_size_override("font_size", 12)
	label2.position = Vector2(196, 35)
	label2.size = Vector2(116, 13)
	label2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label2.add_theme_font_size_override("font_size", 10)
	text_input.position = label4.position
	text_input.size = label4.size
	text_input.modulate.a = 0.0   # recebe as teclas; o texto aparece no label4
	$right_menu.visible = false

func _keys_hint() -> void:
	label2.text = "ENTER lança · ESC sai" if typing_mode else "ENTER escreve · ESC volta"

func open_battle_menu() -> void:
	selected = Option.INPUT
	typing_mode = false
	arrow.visible = true
	_box.visible = true
	
	input_blocked = true
	_phase_started_ms = Time.get_ticks_msec()
	if get_parent().has_method("show_panel"):
		get_parent().show_panel(true)

	# Textos antes da pausa: senão o menu aparecia 0,2 s com o texto antigo.
	if current_mode == "attack_1":
		label.text = I18n.t("ATAQUE · escreva um texto que case com") + "   " + str(enemy.attack_intro_line1)
		label3.text = I18n.t(str(enemy.attack_intro_line2))
		_update_underline("")

	elif current_mode == "defense":
		var acc: Array = enemy.data.get("defense_accepted", [])
		var rej: Array = enemy.data.get("defense_rejected", [])
		label.text = I18n.t("DEFESA · regex que ACEITE:") + "   " + "   ".join(acc)
		label3.text = I18n.t("e que REJEITE:") + "   " + "   ".join(rej)
		_update_underline("")

	_keys_hint()
	update_arrow()
	await get_tree().create_timer(0.2).timeout
	input_blocked = false


func close_battle_menu() -> void:
	if get_parent().has_method("show_panel"):
		get_parent().show_panel(false)
	arrow.visible = false
	_box.visible = false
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
	_keys_hint()
	_start_arrow_blink()


func stop_typing() -> void:
	typing_mode = false
	text_input.editable = false
	text_input.visible = false
	text_input.release_focus()

	_update_underline(text_input.text)
	_stop_arrow_blink()
	_keys_hint()

	arrow.visible = true
	selected = Option.INPUT
	update_arrow()


# ENTER na digitação já lança (sem passar pelo botão ATACAR).
func _on_line_entered(_text: String) -> void:
	stop_typing()
	try_attack()

func try_attack() -> void:
	Audio.sfx("lancar")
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
				Audio.sfx_after("acerto")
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
				Audio.sfx_after("defesa")
				var up2 := _award_mastery()
				dialog_control.show_dialog(
					I18n.t("%s recua!") % str(enemy.data.get("name", "Regexmon")),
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
		get_parent().set_hint(hint)   # o som da dica toca quando o quadro aparece
	return "Veja a dica no quadro!"

# Soma XP de domínio no grupo do desafio. Retorna a frase de "subiu de nível", se houver.
func _award_mastery() -> String:
	var group: String = enemy.data.get("group", "")
	var first_try: bool = _phase_mistakes.get(current_mode, 0) == 0
	var new_level := GameState.add_mastery(group, current_mode, first_try)
	if new_level > 0:
		Audio.sfx_after("nivel", 0.6, true)   # depois do acerto ou da defesa
		if get_parent().has_method("refresh_player_level"):
			get_parent().refresh_player_level()
		return I18n.t("%s subiu para Lv %d!") % [I18n.t(GameState.GROUP_NAMES[group]), new_level]
	return ""

func player_take_damage() -> bool:
	current_errors += 1
	# Logo depois do "zap" de lançar: o erro, ou só a derrota no último erro.
	if current_errors >= max_errors:
		Audio.sfx_after("derrota", 0.2, true)
	else:
		Audio.sfx_after("erro")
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
			get_viewport().set_input_as_handled()
			stop_typing()
		return

	if not arrow.visible:
		return

	match selected:
		Option.INPUT:
			if event.is_action_pressed("z"):
				start_typing()
			elif event.is_action_pressed("ui_cancel"):
				emit_signal("back_to_selector")

		Option.ATACAR:
			if event.is_action_pressed("z"):
				try_attack()
			elif event.is_action_pressed("ui_cancel"):
				emit_signal("back_to_selector")

		Option.VOLTAR:
			if event.is_action_pressed("z"):
				emit_signal("back_to_selector")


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
	Audio.sfx("digitar", randf_range(0.95, 1.08), -6.0)
	_update_underline(new_text)
