extends CanvasLayer
# Grimório em tela cheia (autoload): uma enciclopédia com duas abas.
#   SÍMBOLOS:  cada símbolo de regex, com explicação, exemplo e o domínio do
#              grupo; os ainda não aprendidos aparecem como ???.
#   REGEXMONS: as criaturas da história, com sprite, feitiço e situação
#              (vencido, visto ou ???).
# Lista numerada à esquerda, ficha à direita. Setas ↑↓ escolhem, ←→ trocam de
# aba, ESC fecha.
# Uso:  await Grimorio.open()
#
# Aparência: páginas claras sobre um vidro fosco (o jogo desfocado atrás).

const FONT := preload("res://Assets/UI/pkmnfl.ttf")
const GLASS := preload("res://Assets/UI/vidro_fosco.tres")
const ROWS := 8
const ROW_H := 16

var style := "livro"

const STYLES := {
	"livro": {
		"frame": Color(0.40, 0.11, 0.15), "frame_border": Color(0.85, 0.66, 0.28),
		"page": Color(0.96, 0.92, 0.80), "page_border": Color(0.62, 0.46, 0.26),
		"title": Color(0.95, 0.80, 0.40), "text": Color(0.24, 0.18, 0.14),
		"muted": Color(0.55, 0.47, 0.38), "select": Color(0.85, 0.66, 0.28, 0.45),
		"tab_on": Color(0.95, 0.80, 0.40), "tab_off": Color(0.75, 0.75, 0.80),
		"hint": Color(0.92, 0.78, 0.50), "accent": Color(0.55, 0.12, 0.16),
	},
}

const GROUP_TITLES := {"rep": "Representantes", "quant": "Quantificadores", "anchor": "Âncoras",
	"outros": "Outros símbolos", "final": "Batalha final"}

# [símbolo, nome, grupo, explicação, padrão do exemplo, textos que casam]
const SYMBOLS := [
	[".", "Ponto", "rep", "Qualquer caractere, um só.", "c.u", "céu, cru"],
	["[abc]", "Lista", "rep", "Um dos caracteres listados.", "[gr]ato", "gato, rato"],
	["[^abc]", "Lista negada", "rep", "Qualquer um, menos os listados.", "[^0-9]", "a, #, ?"],
	["[a-z]", "Intervalo", "rep", "Um caractere da faixa, dentro da lista.", "[0-9][0-9]", "42, 07"],
	["?", "Opcional", "quant", "A peça anterior zero ou uma vez.", "cores?", "core, cores"],
	["*", "Asterisco", "quant", "A peça anterior zero ou mais vezes.", "ba*", "b, ba, baaa"],
	["+", "Mais", "quant", "A peça anterior uma ou mais vezes.", "[0-9]+", "7, 2026"],
	["{n,m}", "Chaves", "quant", "A peça anterior de n até m vezes.", "[0-9]{5}", "68903"],
	["^", "Circunflexo", "anchor", "Início da linha (fora da lista).", "^Oi", "Oi, tudo?"],
	["$", "Cifrão", "anchor", "Fim da linha.", "!$", "Venci!"],
	["\\b", "Borda", "anchor", "Início ou fim de palavra.", "\\bsol", "sol, solar"],
	["\\", "Escape", "outros", "Torna literal o símbolo seguinte.", "R\\$", "R$"],
	["|", "Ou", "outros", "Uma alternativa ou outra.", "gato|rato", "gato, rato"],
	["( )", "Grupo", "outros", "Junta um bloco para repetir.", "(ab)+", "ab, abab"],
]

const LAB_FLAG := {"\\": "lab_escape", "|": "lab_ou", "( )": "lab_grupo"}

signal _closed

var active := false
var _tab := 0                 # 0 = símbolos, 1 = regexmons
var _sel := [0, 0]
var _top := [0, 0]
var _monsters: Array = []     # [id, dados do desafio]
var _accept := false

var _root: Control
var _rows: Array[Label] = []
var _row_bg: ColorRect
var _tab_labels: Array[Label] = []
var _detail: Control
var _sprite: TextureRect
var _big: Label
var _lines: Array[Label] = []
var _hint: Label
var _title: Label
var _scroll: Label
var _line_w := 0.0

func _ready() -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

func _label(parent: Node, pos: Vector2, size := 12, w := 0.0) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("line_spacing", 2)
	if w > 0:
		l.size = Vector2(w, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func _panel(parent: Node, r: Rect2, fill: Color, border: Color, bw := 1) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(bw)
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	return p

# Monta a tela no estilo atual (refeita a cada abertura, para trocar o estilo).
func _build() -> void:
	if _root:
		_root.queue_free()
	_rows.clear()
	_tab_labels.clear()
	_lines.clear()
	var c: Dictionary = STYLES[style]
	_root = Control.new()
	_root.size = Vector2(320, 180)
	add_child(_root)
	# Fundo de vidro fosco: o jogo aparece atrás, desfocado.
	var glass := ColorRect.new()
	glass.size = Vector2(320, 180)
	glass.material = GLASS
	_root.add_child(glass)
	var frame := Control.new()
	frame.size = Vector2(320, 180)
	_root.add_child(frame)
	var left_x := 8.0
	var title_x := 12.0
	_title = _label(frame, Vector2(title_x, 4))
	_title.text = "GRIMÓRIO"
	_title.add_theme_color_override("font_color", c.title)
	for i in 2:
		var t := _label(frame, Vector2(176 + i * 70, 4))
		t.text = ["SÍMBOLOS", "REGEXMONS"][i]
		_tab_labels.append(t)
	var page_l := Rect2(left_x, 22, 149, 144)
	var page_r := Rect2(163, 22, 149, 144)
	var pl := _panel(frame, page_l, c.page, c.page_border)
	var pr := _panel(frame, page_r, c.page, c.page_border)
	_row_bg = ColorRect.new()
	_row_bg.color = c.select
	_row_bg.size = Vector2(page_l.size.x - 6, ROW_H)
	pl.add_child(_row_bg)
	for i in ROWS:
		var l := _label(pl, Vector2(6, 6 + i * ROW_H))
		_rows.append(l)
	_scroll = _label(pl, Vector2(page_l.size.x - 14, page_l.size.y - 16))
	_scroll.add_theme_color_override("font_color", c.muted)
	_detail = pr
	_sprite = TextureRect.new()
	_sprite.position = Vector2(page_r.size.x - 54, 8)
	_sprite.size = Vector2(48, 48)
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pr.add_child(_sprite)
	_big = _label(pr, Vector2(8, 7), 24)   # afastado da borda de cima da página
	_big.add_theme_color_override("font_color", c.accent)
	var w := page_r.size.x - 14
	_line_w = w
	for i in 7:
		var l := _label(pr, Vector2(8, 0), 12, w)
		l.add_theme_color_override("font_color", c.text)
		_lines.append(l)
	_hint = _label(frame, Vector2(left_x + 2, 166))
	_hint.text = "Setas: escolher e trocar de aba.  ESC: fechar"
	_hint.add_theme_color_override("font_color", c.hint)

func open() -> void:
	Audio.sfx("menu_abrir")
	_monsters.clear()
	for id in GameState.challenges:
		if GameState.challenges[id] is Dictionary:   # pula a entrada "_doc"
			_monsters.append([id, GameState.challenges[id]])
	_build()
	_refresh()
	active = true
	visible = true
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.freeze()
	_accept = false
	await get_tree().create_timer(0.2).timeout
	_accept = true
	await _closed
	visible = false
	active = false
	if player and is_instance_valid(player):
		player.unfreeze()

func _count() -> int:
	return SYMBOLS.size() if _tab == 0 else _monsters.size()

func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey or event is InputEventAction:
		get_viewport().set_input_as_handled()
	if not _accept:
		return
	if event.is_action_pressed("ui_down"):
		Audio.sfx("cursor")
		_sel[_tab] = mini(_sel[_tab] + 1, _count() - 1)
	elif event.is_action_pressed("ui_up"):
		Audio.sfx("cursor")
		_sel[_tab] = maxi(_sel[_tab] - 1, 0)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left"):
		Audio.sfx("pagina")
		_tab = 1 - _tab
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		Audio.sfx("voltar")
		_accept = false
		_closed.emit()
		return
	else:
		return
	_refresh()

func _refresh() -> void:
	var c: Dictionary = STYLES[style]
	for i in 2:
		_tab_labels[i].add_theme_color_override("font_color", c.tab_on if i == _tab else c.tab_off)
		_tab_labels[i].text = ("> " if i == _tab else "") + ["SÍMBOLOS", "REGEXMONS"][i]
	var n := _count()
	var sel: int = _sel[_tab]
	if sel < _top[_tab]:
		_top[_tab] = sel
	elif sel >= _top[_tab] + ROWS:
		_top[_tab] = sel - ROWS + 1
	for i in ROWS:
		var idx: int = _top[_tab] + i
		var l := _rows[i]
		l.visible = idx < n
		if idx >= n:
			continue
		var known := _known(idx)
		var name: String = _entry_name(idx) if known else "???"
		l.text = "%03d  %s" % [idx + 1, name]
		l.add_theme_color_override("font_color", c.text if known else c.muted)
	_row_bg.position = Vector2(3, 5 + (sel - _top[_tab]) * ROW_H)
	_scroll.text = ("v" if _top[_tab] + ROWS < n else "") if n > ROWS else ""
	if _tab == 0:
		_show_symbol(sel)
	else:
		_show_monster(sel)

func _known(idx: int) -> bool:
	if _tab == 0:
		# Os símbolos "outros" chegam um a um, na Trilha dos Laboratórios.
		if SYMBOLS[idx][2] == "outros" and LAB_FLAG.has(SYMBOLS[idx][0]):
			return GameState.flag(LAB_FLAG[SYMBOLS[idx][0]]) or GameState.unlocked.has("outros")
		return GameState.unlocked.has(SYMBOLS[idx][2])
	var id: String = _monsters[idx][0]
	return GameState.seen.has(id) or GameState.completed.has(id)

func _entry_name(idx: int) -> String:
	if _tab == 0:
		return "%s  %s" % [SYMBOLS[idx][0], I18n.t(SYMBOLS[idx][1])]
	return str(_monsters[idx][1].name)

# Escreve as linhas da ficha de cima para baixo, cada uma logo abaixo da anterior.
func _write(y0: float, texts: Array, colors: Array) -> void:
	var y := y0
	for i in _lines.size():
		var l := _lines[i]
		l.visible = i < texts.size()
		if i >= texts.size():
			continue
		l.text = texts[i]
		l.add_theme_color_override("font_color", colors[i])
		l.position.y = y
		l.size = Vector2(_line_w, 0)   # mantém a largura; a altura segue o texto
		y += l.get_combined_minimum_size().y + 3

func _show_symbol(idx: int) -> void:
	var c: Dictionary = STYLES[style]
	var s: Array = SYMBOLS[idx]
	_sprite.visible = false
	if not _known(idx):
		_big.text = "???"
		_write(40, ["Símbolo ainda não aprendido.", "Continue a jornada para descobri-lo."], [c.muted, c.muted])
		return
	_big.text = s[0]
	var group: String = s[2]
	var dom: String = I18n.t(GROUP_TITLES[group])
	if GameState.GROUPS.has(group):
		dom += "  Lv %d" % GameState.mastery_level(group)
	_write(40, [s[1], dom, s[3], I18n.t("Exemplo:  %s") % s[4], I18n.t("casa:  %s") % s[5]],
		[c.accent, c.muted, c.text, c.text, c.text])

func _show_monster(idx: int) -> void:
	var c: Dictionary = STYLES[style]
	var id: String = _monsters[idx][0]
	var m: Dictionary = _monsters[idx][1]
	_big.text = "%03d" % (idx + 1)
	_sprite.visible = true
	# As imagens têm 300x300 com marcas no rodapé; mostra só a criatura, no centro.
	var atlas := AtlasTexture.new()
	atlas.atlas = load(GameState.SPRITE_DIR + str(m.sprite))
	atlas.region = Rect2(50, 60, 200, 175)
	_sprite.texture = atlas
	if not _known(idx):
		_sprite.modulate = Color(0, 0, 0, 0.55)   # silhueta
		_write(60, ["???", "Ainda não encontrado."], [c.muted, c.muted])
		return
	_sprite.modulate = Color.WHITE
	var won := GameState.completed.has(id)
	_write(60, [str(m.name), "%s  Lv %d" % [I18n.t(GROUP_TITLES.get(m.group, m.group)), int(m.get("level", 1))],
		"Feitiço:", str(m.attack_regex), "Vencido!" if won else "Visto, ainda não vencido."],
		[c.accent, c.muted, c.text, c.text, c.accent if won else c.muted])
