extends CanvasLayer
# Leitor de livro em tela cheia (autoload), usado pelas estantes da biblioteca.
# Uso:  await BookReader.read("Título", ["página 1", "página 2", ...])
# Setas esquerda e direita viram as páginas, ENTER avança (na última, fecha), ESC fecha.
# Uma página que não cabe continua sozinha na seguinte.

const FONT := preload("res://Assets/UI/pkmnfl.ttf")
const BOX_TEX := preload("res://Assets/UI/menu_box_1.png")
const FONT_SIZE := 12
const LINE_SPACING := 4
const TEXT_COLOR := Color(0.24, 0.24, 0.24)
const TITLE_COLOR := Color(0.45, 0.2, 0.15)
const HINT_COLOR := Color(0.5, 0.5, 0.55)
const PANEL := Rect2(6, 4, 308, 172)
const TEXT_POS := Vector2(12, 24)
const TEXT_WIDTH := 284.0
const TEXT_HEIGHT := 122.0

signal _closed

var active := false
var _pages: Array[String] = []
var _page := 0
var _accept_input := false
var _panel: NinePatchRect
var _title: Label
var _body: Label
var _footer: Label
var _hint: Label

func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = NinePatchRect.new()
	_panel.texture = BOX_TEX
	for m in ["patch_margin_left", "patch_margin_top", "patch_margin_right", "patch_margin_bottom"]:
		_panel.set(m, 6)
	_panel.position = PANEL.position
	_panel.size = PANEL.size
	add_child(_panel)
	_title = _label(Vector2(12, 7), TITLE_COLOR)
	var rule := ColorRect.new()
	rule.color = Color(0.45, 0.2, 0.15, 0.5)
	rule.position = Vector2(12, 21)
	rule.size = Vector2(PANEL.size.x - 24, 1)
	_panel.add_child(rule)
	_body = _label(TEXT_POS, TEXT_COLOR)
	_footer = _label(Vector2(12, PANEL.size.y - 18), HINT_COLOR)
	_hint = _label(Vector2(0, PANEL.size.y - 18), HINT_COLOR)
	_hint.text = "ENTER: avançar   ESC: fechar"
	_hint.size = Vector2.ZERO
	_hint.position.x = PANEL.size.x - 12 - _hint.get_combined_minimum_size().x
	visible = false

func _label(pos: Vector2, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", FONT_SIZE)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", LINE_SPACING)
	_panel.add_child(l)
	return l

func read(title: String, pages: Array) -> void:
	_pages = []
	for p in pages:
		_pages.append_array(_layout(I18n.t(str(p))))
	if _pages.is_empty():
		return
	_title.text = title
	_page = 0
	_show_page()
	active = true
	visible = true
	_freeze_player(true)
	_accept_input = false
	await get_tree().create_timer(0.2).timeout
	_accept_input = true
	await _closed
	visible = false
	active = false
	_freeze_player(false)

func _show_page() -> void:
	_body.text = _pages[_page]
	_footer.text = "<  %d / %d  >" % [_page + 1, _pages.size()]

func _close() -> void:
	_accept_input = false
	_closed.emit()

# _input para ter prioridade sobre o jogador, o menu e a caixa de diálogo.
func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
	if not _accept_input:
		return
	if event.is_action_pressed("ui_right") or event.is_action_pressed("z"):
		if _page < _pages.size() - 1:
			_page += 1
			Audio.sfx("pagina")
			_show_page()
		elif event.is_action_pressed("z"):
			_close()
	elif event.is_action_pressed("ui_left") and _page > 0:
		Audio.sfx("pagina")
		_page -= 1
		_show_page()
	elif event.is_action_pressed("ui_cancel"):
		_close()

# Quebra o texto em linhas na largura da página e divide em páginas pela altura.
func _layout(text: String) -> Array[String]:
	var line_h: float = FONT.get_height(FONT_SIZE) + LINE_SPACING
	var max_lines: int = maxi(1, int((TEXT_HEIGHT + LINE_SPACING) / line_h))
	var lines: Array[String] = []
	for paragraph in text.split("\n"):
		if paragraph.strip_edges() == "":
			lines.append("")
			continue
		var line := ""
		for word in paragraph.split(" ", false):
			var candidate := word if line == "" else line + " " + word
			if FONT.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x > TEXT_WIDTH and line != "":
				lines.append(line)
				line = word
			else:
				line = candidate
		lines.append(line)
	var out: Array[String] = []
	var i := 0
	while i < lines.size():
		var chunk := lines.slice(i, i + max_lines)
		# Não começa uma página com linha em branco.
		while not chunk.is_empty() and chunk[0] == "":
			chunk.remove_at(0)
			i += 1
			chunk = lines.slice(i, i + max_lines)
		if chunk.is_empty():
			break
		out.append("\n".join(chunk))
		i += max_lines
	return out

func _freeze_player(frozen: bool) -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if frozen:
		player.freeze()
	else:
		player.unfreeze()
