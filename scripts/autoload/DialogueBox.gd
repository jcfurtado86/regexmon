extends CanvasLayer
# Caixa de diálogo do overworld (autoload).
# Uso:  await DialogueBox.say("Vô Chico", "Texto longo...")
# Quebra o texto em páginas de 3 linhas; ENTER (ação "z") avança. Congela a jogadora enquanto aberta.

signal _confirmed
signal _chosen(index: int)

const FONT := preload("res://assets/UI/pkmnfl.ttf")
const BOX_TEX := preload("res://assets/UI/menu_box_1.png")
const FONT_SIZE := 12
const TEXT_WIDTH := 296.0
const LINES_PER_PAGE := 3
const TEXT_COLOR := Color(0.24, 0.24, 0.24)
# A fonte pixel declara altura menor que a das letras; sem espaço extra as linhas se sobrepõem.
const LINE_SPACING := 6

var active := false
var _accept_input := false
var _box: NinePatchRect
var _name_box: NinePatchRect
var _name_label: Label
var _text_label: Label
var _arrow: Label
var _arrow_tween: Tween
var _choice_box: NinePatchRect
var _choice_label: Label
var _choice_options: Array = []
var _choice_index := 0
var _choosing := false

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box = _panel(Rect2(4, 122, 312, 54))
	_text_label = _label(Vector2(12, 128), Vector2(296, 44))
	_box.add_child(_text_label)
	_text_label.position = Vector2(8, 5)
	_arrow = _label(Vector2(296, 40), Vector2(10, 10))
	_arrow.text = "v"
	_box.add_child(_arrow)
	_arrow.position = Vector2(298, 38)
	# Caixa do nome alta o bastante para o texto ficar centrado na área branca
	# (com 18 px ele encostava na borda de cima). A base continua em y = 124.
	_name_box = _panel(Rect2(4, 100, 100, 24))
	_name_label = _label(Vector2.ZERO, Vector2(92, 12))
	_name_box.add_child(_name_label)
	_name_label.position = Vector2(7, 7)   # centrado na vertical da área branca
	_toast_box = _panel(Rect2(60, 50, 200, 24))  # abaixo da faixa de objetivo e da bússola do HUD
	_toast_label = _label(Vector2.ZERO, Vector2(188, 12))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_box.add_child(_toast_label)
	_toast_label.position = Vector2(6, 7)   # centrado na vertical da área branca
	_toast_box.visible = false
	_choice_box = _panel(Rect2(0, 0, 60, 20))
	_choice_label = _label(Vector2(8, 4), Vector2(10, 10))
	_choice_box.add_child(_choice_label)
	_choice_label.position = Vector2(8, 4)
	_choice_box.visible = false
	_set_visible(false)

var _toast_box: NinePatchRect
var _toast_label: Label
var _toast_id := 0

# Aviso curto no topo da tela, sem bloquear o jogo (ex.: nome do prédio).
func toast(text: String, seconds := 2.5) -> void:
	_toast_id += 1
	var my_id := _toast_id
	# Texto antes do tamanho: um Label não encolhe abaixo da largura do texto
	# anterior, e um nome curto depois de um longo ficava fora da caixa.
	_toast_label.text = I18n.t(text)
	_toast_label.size = Vector2.ZERO
	var w: float = _toast_label.get_combined_minimum_size().x + 20
	_toast_box.size.x = w
	_toast_box.position.x = (320 - w) / 2.0
	_toast_label.size.x = w - 12
	_toast_box.visible = true
	await get_tree().create_timer(seconds).timeout
	if my_id == _toast_id:
		_toast_box.visible = false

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

func _label(pos: Vector2, size: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", FONT_SIZE)
	l.add_theme_color_override("font_color", TEXT_COLOR)
	l.add_theme_constant_override("line_spacing", LINE_SPACING)
	return l

func _set_visible(v: bool) -> void:
	_box.visible = v
	_name_box.visible = v and _name_label.text != ""

# Mostra uma fala (pode ter várias páginas). Retorna quando a jogadora fecha.
func say(speaker: String, text: String) -> void:
	active = true
	_freeze_player(true)
	_set_speaker(speaker)
	for page in _paginate(I18n.t(text)):
		_text_label.text = page
		_blip(speaker)
		_set_visible(true)
		_blink_arrow()
		await _wait_confirm()
	_set_visible(false)
	active = false
	_freeze_player(false)

# Blip de fala, uma vez por página, com tom próprio de cada personagem.
const VOICE_PITCH := {"Vô Chico": 0.75, "Vó Rita": 1.15, "Rival": 1.35, "Treinador": 0.85,
	"Vilão": 0.6, "Guardião": 0.7, "Bibliotecária": 1.2, "Mini me": 1.25}

func _blip(speaker: String) -> void:
	Audio.sfx("fala", VOICE_PITCH.get(speaker, 1.0 if speaker != "" else 0.95))

func _set_speaker(speaker: String) -> void:
	_name_label.text = I18n.t(speaker)
	if speaker != "":
		_name_label.size = Vector2.ZERO
		_name_box.size.x = _name_label.get_combined_minimum_size().x + 14

# Pergunta com opções: o texto na caixa e as opções num painel acima, à direita.
# Setas escolhem, ENTER confirma, ESC cancela. Retorna o índice escolhido ou -1.
func choose(speaker: String, text: String, options: Array) -> int:
	active = true
	_freeze_player(true)
	_set_speaker(speaker)
	var pages := _paginate(I18n.t(text))
	for i in pages.size() - 1:
		_text_label.text = pages[i]
		_set_visible(true)
		_blink_arrow()
		await _wait_confirm()
	_text_label.text = pages.back()
	_set_visible(true)
	_arrow.modulate.a = 0.0
	if _arrow_tween:
		_arrow_tween.kill()
	_choice_options = options
	_choice_index = 0
	_render_choice()
	_choice_box.visible = true
	_choosing = true
	_accept_input = false
	await get_tree().create_timer(0.2).timeout
	_accept_input = true
	var index: int = await _chosen
	_choosing = false
	_choice_box.visible = false
	_set_visible(false)
	active = false
	_freeze_player(false)
	return index

func _render_choice() -> void:
	var lines: Array[String] = []
	var widest := 0.0
	for i in _choice_options.size():
		var line: String = ("> " if i == _choice_index else "   ") + I18n.t(str(_choice_options[i]))
		lines.append(line)
		widest = maxf(widest, FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
	_choice_label.text = "\n".join(lines)
	_choice_label.size = Vector2.ZERO
	# A fonte declara altura menor que a das letras (ver LINE_SPACING): sobra embaixo.
	var h: float = _choice_label.get_combined_minimum_size().y + 14
	_choice_box.size = Vector2(widest + 20, h)
	_choice_box.position = Vector2(316 - _choice_box.size.x, 122 - h)

func _wait_confirm() -> void:
	_accept_input = false
	await get_tree().create_timer(0.2).timeout
	_accept_input = true
	await _confirmed

# _input (e não _unhandled_input) para ter prioridade sobre o jogador e o menu.
func _input(event: InputEvent) -> void:
	if active and _choosing:
		if event is InputEventKey:
			get_viewport().set_input_as_handled()
		if not _accept_input:
			return
		var n := _choice_options.size()
		if event.is_action_pressed("ui_up"):
			Audio.sfx("cursor")
			_choice_index = (_choice_index + n - 1) % n
			_render_choice()
		elif event.is_action_pressed("ui_down"):
			Audio.sfx("cursor")
			_choice_index = (_choice_index + 1) % n
			_render_choice()
		elif event.is_action_pressed("z"):
			Audio.sfx("confirmar")
			_accept_input = false
			_chosen.emit(_choice_index)
		elif event.is_action_pressed("ui_cancel"):
			Audio.sfx("voltar")
			_accept_input = false
			_chosen.emit(-1)
		return
	if active and _accept_input and event.is_action_pressed("z"):
		get_viewport().set_input_as_handled()
		_accept_input = false
		_confirmed.emit()
	elif active and event is InputEventKey:
		# Enquanto a caixa está aberta, nenhuma outra tela recebe teclas.
		get_viewport().set_input_as_handled()

func _blink_arrow() -> void:
	if _arrow_tween:
		_arrow_tween.kill()
	_arrow.modulate.a = 1.0
	_arrow_tween = create_tween().set_loops()
	_arrow_tween.tween_property(_arrow, "modulate:a", 0.2, 0.35)
	_arrow_tween.tween_property(_arrow, "modulate:a", 1.0, 0.35)

func _paginate(text: String) -> Array[String]:
	var lines: Array[String] = []
	for paragraph in text.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			var candidate := word if line == "" else line + " " + word
			if FONT.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x > TEXT_WIDTH and line != "":
				lines.append(line)
				line = word
			else:
				line = candidate
		lines.append(line)
	var pages: Array[String] = []
	for i in range(0, lines.size(), LINES_PER_PAGE):
		pages.append("\n".join(lines.slice(i, i + LINES_PER_PAGE)))
	return pages

func _freeze_player(frozen: bool) -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if frozen:
		player.freeze()
	else:
		player.unfreeze()
