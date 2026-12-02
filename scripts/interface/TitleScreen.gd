extends CanvasLayer
# Tela inicial: CONTINUAR / NOVO JOGO / COMO JOGAR / CRÉDITOS / IDIOMA / SAIR.
# No NOVO JOGO, pede um código de participante (opcional) que vai para a
# telemetria, para cruzar com pré/pós-teste e o questionário IAQJEd.

signal finished

const FONT := preload("res://assets/UI/pkmnfl.ttf")
const BOX_TEX := preload("res://assets/UI/menu_box_1.png")
const TEXT_COLOR := Color(0.24, 0.24, 0.24)

const HOW_TO := [
	"Você é Mini me, herdeira de dois mestres de regex. Proteja o campus da UNIFAP dos Regexmons!\n\nSetas: andar\nENTER: conversar e confirmar\nESC: menu",
	"Cada batalha tem dois turnos.\n\nATAQUE: digite uma string que case com o feitiço do Regexmon.\n\nDEFESA: escreva uma regex que aceite as strings de ACEITE e rejeite as de REJEITE.",
	"Você pode errar 3 vezes por batalha. A partir do 2º erro, uma dica aparece no quadro.\n\nAcertar de primeira aumenta seu domínio em cada grupo de símbolos. Os ginásios pedem um domínio mínimo.",
	"No menu (ESC):\nGrimório: símbolos aprendidos e seu domínio.\nMapa: o campus, você e o objetivo.\nMissão: o que fazer agora.\n\nO jogo salva sozinho a cada avanço.",
]
const CREDITS := [
	"RegexMon: um jogo de apoio ao ensino-aprendizagem de Expressões Regulares.\n\nTCC de Lorena Roberta Nunes Guimarães\nCiência da Computação - UNIFAP, 2026\n\nOrientação: Prof. Dr. Julio Cezar Costa Furtado",
	"Desenvolvimento:\n\nLorena Roberta Nunes Guimarães\nJulio Cezar Costa Furtado",
	"Desenvolvimento adicional:\n\nAnderson dos Santos Guerra\nGabriel Enrique Almeida Gonçalves\nJosé Olimpio de Freitas Dias Júnior",
	"Feito em Godot 4.\n\nCenário e personagens: Modern Exteriors e Modern Interiors (LimeZu).",
]

enum Mode { MENU, PAGES, CONFIRM, CODE }

var mode := Mode.MENU
var options: Array[String] = []
var selected := 0
var pages: Array = []
var page := 0
var _labels: Array[Label] = []
var _menu_box: NinePatchRect
var _info_box: NinePatchRect
var _info_label: Label
var _code_box: NinePatchRect
var _code_edit: LineEdit
var _accept_after := 0

func _ready() -> void:
	layer = 30
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.05, 0.12, 0.45)
	shade.size = Vector2(320, 180)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var title := _label("REGEXMON", 32, Color(1, 0.92, 0.45))
	title.position = Vector2(0, 14)
	title.size = Vector2(320, 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_shadow_color", Color(0.2, 0.1, 0.3))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 2)
	add_child(title)

	_menu_box = _panel(Rect2(88, 70, 144, 76))
	_info_box = _panel(Rect2(10, 66, 300, 108))
	_info_label = _label("", 10, TEXT_COLOR)
	_info_label.position = Vector2(8, 6)
	_info_label.size = Vector2(284, 96)
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.add_theme_constant_override("line_spacing", 4)
	_info_box.add_child(_info_label)

	_code_box = _panel(Rect2(30, 78, 260, 82))
	var ask := _label("Código do participante (opcional):", 10, TEXT_COLOR)
	ask.position = Vector2(8, 6)
	_code_box.add_child(ask)
	_code_edit = LineEdit.new()
	_code_edit.position = Vector2(8, 22)
	_code_edit.size = Vector2(244, 20)
	_code_edit.custom_minimum_size = Vector2(244, 20)
	_code_edit.max_length = 16
	_code_edit.add_theme_font_override("font", FONT)
	_code_edit.add_theme_font_size_override("font_size", 12)
	_code_edit.add_theme_color_override("font_color", TEXT_COLOR)
	_code_edit.add_theme_color_override("caret_color", TEXT_COLOR)
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(0.9, 0.9, 0.95)
	_code_edit.add_theme_stylebox_override("normal", flat)
	_code_edit.add_theme_stylebox_override("focus", flat)
	_code_edit.text_submitted.connect(func(_t): _start_new())
	_code_box.add_child(_code_edit)
	var hint := _label("ENTER: começar   ESC: voltar", 10, TEXT_COLOR)
	hint.position = Vector2(8, 60)
	_code_box.add_child(hint)

	_show_menu()

func _panel(r: Rect2) -> NinePatchRect:
	var p := NinePatchRect.new()
	p.texture = BOX_TEX
	p.patch_margin_left = 6
	p.patch_margin_top = 6
	p.patch_margin_right = 6
	p.patch_margin_bottom = 6
	p.position = r.position
	p.size = r.size
	add_child(p)
	return p

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _show_menu() -> void:
	mode = Mode.MENU
	options = []
	if GameState.has_save():
		options.append("CONTINUAR")
	options.append_array(["NOVO JOGO", "COMO JOGAR", "CREDITOS", "IDIOMA", "SAIR"])
	for l in _labels:
		l.queue_free()
	_labels.clear()
	for i in options.size():
		var l := _label("", 12, TEXT_COLOR)
		l.position = Vector2(12, 7 + i * 16)
		_menu_box.add_child(l)
		_labels.append(l)
	_menu_box.size.y = 14 + options.size() * 16
	_menu_box.position.y = minf(70.0, 176.0 - _menu_box.size.y)   # cabe na tela com 6 opções
	selected = 0
	_menu_box.visible = true
	_info_box.visible = false
	_code_box.visible = false
	_refresh_menu()
	_debounce()

func _refresh_menu() -> void:
	for i in options.size():
		var text: String = I18n.t(options[i])
		if options[i] == "IDIOMA":
			text = "%s: %s" % [I18n.t("IDIOMA"), I18n.NAMES[I18n.lang]]

		_labels[i].text = ("> " if i == selected else "  ") + text

func _show_pages(list: Array) -> void:
	mode = Mode.PAGES
	pages = list
	page = 0
	_menu_box.visible = false
	_info_box.visible = true
	_render_page()

func _render_page() -> void:
	var footer := I18n.t("(ENTER: próxima   ESC: voltar)") if page < pages.size() - 1 else I18n.t("(ENTER / ESC: voltar)")
	_info_label.text = I18n.t(pages[page]) + "\n\n" + footer
	_debounce()

func _debounce() -> void:
	_accept_after = Time.get_ticks_msec() + 200

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if mode == Mode.CODE:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_show_menu()
		return  # o resto vai para o campo de texto
	if not (event is InputEventKey or event is InputEventAction):
		return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() < _accept_after or not event.is_pressed() or event.is_echo():
		return
	match mode:
		Mode.MENU:
			if event.is_action_pressed("ui_down"):
				Audio.sfx("cursor")
				selected = (selected + 1) % options.size()
				_refresh_menu()
			elif event.is_action_pressed("ui_up"):
				Audio.sfx("cursor")
				selected = (selected - 1 + options.size()) % options.size()
				_refresh_menu()
			elif event.is_action_pressed("z") or event.is_action_pressed("ui_accept"):
				Audio.sfx("confirmar")
				_choose(options[selected])
		Mode.PAGES:
			if event.is_action_pressed("ui_cancel"):
				Audio.sfx("voltar")
				_show_menu()
			elif event.is_action_pressed("z") or event.is_action_pressed("ui_accept"):
				if page < pages.size() - 1:
					page += 1
					_render_page()
				else:
					_show_menu()
		Mode.CONFIRM:
			if event.is_action_pressed("z") or event.is_action_pressed("ui_accept"):
				_ask_code()
			elif event.is_action_pressed("ui_cancel"):
				_show_menu()

func _choose(option: String) -> void:
	match option:
		"CONTINUAR":
			_close()
			get_parent().continue_game()
		"NOVO JOGO":
			if GameState.has_save():
				mode = Mode.CONFIRM
				_menu_box.visible = false
				_info_box.visible = true
				_info_label.text = "Já existe um jogo salvo. Começar de novo apaga o progresso.\n\nENTER: confirmar   ESC: voltar"
				_debounce()
			else:
				_ask_code()
		"COMO JOGAR":
			_show_pages(HOW_TO)
		"CREDITOS":
			_show_pages(CREDITS)
		"SAIR":
			get_tree().quit()
		"IDIOMA":
			# Troca na hora; a tela inicial e o resto do jogo passam a usar o novo idioma.
			I18n.next_language()
			_refresh_menu()

func _ask_code() -> void:
	mode = Mode.CODE
	_menu_box.visible = false
	_info_box.visible = false
	_code_box.visible = true
	_code_edit.text = ""
	_code_edit.grab_focus.call_deferred()

func _start_new() -> void:
	var code := _code_edit.text.strip_edges().to_upper()
	_code_edit.release_focus()
	_close()
	get_parent().start_new_game(code)

func _close() -> void:
	visible = false
	finished.emit()
