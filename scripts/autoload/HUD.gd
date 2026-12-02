extends CanvasLayer
# HUD do overworld: faixa com o objetivo atual (curto) e bússola que aponta
# para onde ir, com a distância em passos. Some na tela inicial e nas batalhas.
#
# Para onde a bússola aponta:
#   - objetivo no Town: o ponto do objetivo (porta do prédio, luz, rival);
#   - objetivo dentro de um prédio: a porta dele; já lá dentro, o NPC;
#   - dentro de outro prédio: a saída;
#   - treino exigido pelo ginásio: a grama alta mais próxima.

const FONT := preload("res://assets/UI/pkmnfl.ttf")
const BOX_TEX := preload("res://assets/UI/menu_box_1.png")
const TEXT_COLOR := Color(0.24, 0.24, 0.24)
const INTERIOR_EXIT := Vector2(80, 208)
const COMPASS_SIZE := 24.0

# Etapa -> [prédio (ou ""), NPC dentro dele, ponto no Town, ginásio cujos requisitos valem]
const PLAN := {
	0: ["cc", "vo_chico", Vector2.ZERO, ""],
	1: ["", "", Vector2(3528, 2248), ""],
	2: ["depla", "vo_rita", Vector2.ZERO, ""],
	3: ["", "", Vector2(2312, 2296), "quadra"],
	4: ["ru", "rival_ru", Vector2.ZERO, "ru"],
	5: ["predio", "rival_predio", Vector2.ZERO, "predio"],
	6: ["medicina", "vilao", Vector2.ZERO, "medicina"],
}

# Bússola no mapa por telas: se o alvo está em outra tela, aponta para a saída
# da tela atual que começa o caminho a pé mais curto até ele (pelas ruas que
# ligam as telas, dados do plano do mapa em MapaTelas.gd); na mesma tela,
# aponta direto para o alvo.
const MAPA := preload("res://scripts/mapa/MapaTelas.gd")

var _banner: NinePatchRect
var _banner_label: Label
var _compass: Control
var _target = null
var _side := ""   # saída da tela atual rumo ao objetivo ("" = objetivo nesta tela)
var _grass: Array = []
var _grass_map: Node = null
var _refresh_timer := 0.0
var _last_map: Node = null

func _ready() -> void:
	layer = 15
	_banner = NinePatchRect.new()
	_banner.texture = BOX_TEX
	for m in ["patch_margin_left", "patch_margin_top", "patch_margin_right", "patch_margin_bottom"]:
		_banner.set(m, 6)
	_banner.position = Vector2(4, 4)
	_banner.size = Vector2(200, 22)   # alta o bastante para o texto não encostar na borda
	add_child(_banner)
	_banner_label = _label(10)
	_banner_label.position = Vector2(7, 8)   # centrado na vertical da área branca
	_banner.add_child(_banner_label)

	# Bússola pequena, sem contagem de passos; só no mapa aberto (Town).
	_compass = Control.new()
	_compass.position = Vector2(292, 4)
	_compass.size = Vector2(COMPASS_SIZE, COMPASS_SIZE)
	_compass.draw.connect(_draw_compass)
	add_child(_compass)
	visible = false

func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", TEXT_COLOR)
	return l

func _process(delta: float) -> void:
	var sm = get_node_or_null("/root/SceneManager")
	var player = get_tree().get_first_node_in_group("player")
	var on_title: bool = sm != null and sm.get("_title") != null and sm._title.visible
	visible = sm != null and player != null and player.is_inside_tree() and not on_title \
		and sm.current_map().name != "BattleScene"
	if not visible:
		return
	# Recalcula na hora quando o mapa troca (antes o alvo antigo ficava ~1 s na tela).
	var map: Node = sm.current_map()
	_refresh_timer -= delta
	if _refresh_timer <= 0.0 or map != _last_map:
		_last_map = map
		_refresh_timer = 0.4
		_refresh(sm, player)
	_compass.visible = sm.current_map_path() == GameState.MAP_TOWN
	_compass.queue_redraw()
	# Personagem embaixo da faixa (o Vô Chico no final ficava escondido): a
	# faixa fica quase transparente enquanto alguém estiver atrás dela.
	var covered := _covers_someone(player)
	_banner.modulate.a = move_toward(_banner.modulate.a, 0.25 if covered else 1.0, delta * 6.0)

# Algum personagem visível (jogadora ou NPC) aparece na tela sob a faixa?
func _covers_someone(player: Node2D) -> bool:
	var area := Rect2(_banner.position, _banner.size)
	var people: Array = [player]
	for npc in Story._npcs.values():
		if is_instance_valid(npc) and npc.is_visible_in_tree():
			people.append(npc)
	for n in people:
		# Corpo de 16 px de largura com a cabeça até 16 px acima do tile.
		var r: Rect2 = n.get_global_transform_with_canvas() * Rect2(0, -16, 16, 32)
		if area.intersects(r):
			return true
	return false

# ---------------------------------------------------------------
# Objetivo e alvo da bússola
# ---------------------------------------------------------------
func _refresh(sm: Node, player: Node) -> void:
	var step: int = GameState.step
	var in_town: bool = sm.current_map_path() == GameState.MAP_TOWN
	var here: String = "" if in_town else GameState.current_interior
	var text := ""
	_target = null
	_side = ""

	if step >= GameState.Step.FINISHED or not PLAN.has(step):
		text = "Jornada concluída! Treine na grama alta"
		_set_banner(text)
		return

	# Depois do ginásio 3: o próximo passo da trilha antes da Medicina.
	var goal: Array = GameState.trail_goal()
	if not goal.is_empty() and in_town:
		_target = goal[1]
		_set_banner(goal[2])
		_side = compass_side(player.global_position, _target)
		return
	elif not goal.is_empty():
		_target = INTERIOR_EXIT
		_set_banner(goal[2])
		return

	var plan: Array = PLAN[step]
	var building: String = plan[0]
	var gym: String = plan[3]
	var missing: Array = GameState.missing_for(gym) if gym != "" else []
	missing = missing.filter(func(m): return m != I18n.t("vencer o ginásio anterior"))

	if not missing.is_empty():
		text = I18n.t("Treine na grama: %s") % _short_missing(missing[0])
		_target = INTERIOR_EXIT if not in_town else _nearest_grass(sm, player)
	elif building != "":
		var bname: String = _building_name(building)
		if here == building:
			text = I18n.t("Fale com %s") % I18n.t(_npc_name(plan[1]))
			var npcs: Dictionary = Story.INTERIOR_NPCS.get(building, {})
			if npcs.has(plan[1]):
				_target = npcs[plan[1]][0]
		elif in_town:
			text = I18n.t("Vá ao %s") % I18n.t(bname)
			_target = GameState.INTERIORS[building].door
		else:
			text = I18n.t("Saia e vá ao %s") % I18n.t(bname)
			_target = INTERIOR_EXIT
	else:
		text = "Pegue a luz no campo de futebol" if step == GameState.Step.MET_CHICO else "Desafie o rival na Quadra"
		_target = plan[2] if in_town else INTERIOR_EXIT
	if in_town and _target != null:
		_side = compass_side(player.global_position, _target)
	_set_banner(text)

# Lado da tela atual (N, S, E, W) por onde seguir até o objetivo; "" se o
# objetivo está nesta tela. A bússola não gira dentro da tela: só aponta a saída.
static func compass_side(from: Vector2, target: Vector2) -> String:
	var a: String = MAPA.code_of(from)
	var b: String = MAPA.code_of(target)
	if a == b or not MAPA.SCREENS.has(a) or not MAPA.SCREENS.has(b):
		return ""
	# Parte do centro da tela, para a seta não trocar de lado enquanto se anda nela.
	return _best_side(a, MAPA.origin_of(a) + MAPA.SCREEN / 2, b, target)

# Ponto para onde a seta leva: a passagem da saída apontada, ou o próprio alvo.
static func compass_point(from: Vector2, target: Vector2) -> Vector2:
	var side := compass_side(from, target)
	return MAPA.exit_point(MAPA.code_of(from), side) if side != "" else target

# Menor caminho a pé (aproximado) entre telas: os nós são os pontos de passagem
# nas bordas; dentro de uma tela, o custo é a distância (em L) entre a entrada e
# a saída. Devolve a saída da tela atual que começa esse caminho.
static func _best_side(a: String, from: Vector2, b: String, target: Vector2) -> String:
	var dist := {}
	var first := {}
	var open_list: Array = []
	for side in MAPA.SCREENS[a].exits:
		var n: String = MAPA.neighbor(a, side)
		if not MAPA.SCREENS.has(n):
			continue
		var p: Vector2 = MAPA.exit_point(a, side)
		var key: String = n + ":" + side
		dist[key] = _l1(from, p) + 16.0
		first[key] = side
		open_list.append(key)
	var best := INF
	var best_side := ""
	while not open_list.is_empty():
		open_list.sort_custom(func(x, y): return dist[x] < dist[y])
		var key: String = open_list.pop_front()
		var code := key.split(":")[0]
		var came: String = key.split(":")[1]
		var entry: Vector2 = MAPA.exit_point(code, {"N": "S", "S": "N", "E": "W", "W": "E"}[came])
		if dist[key] >= best:
			continue
		if code == b:
			var total: float = dist[key] + _l1(entry, target)
			if total < best:
				best = total
				best_side = first[key]
			continue
		for side in MAPA.SCREENS[code].exits:
			var n: String = MAPA.neighbor(code, side)
			if not MAPA.SCREENS.has(n):
				continue
			var nk: String = n + ":" + side
			var d: float = dist[key] + _l1(entry, MAPA.exit_point(code, side)) + 16.0
			if d < dist.get(nk, INF):
				dist[nk] = d
				first[nk] = first[key]
				if not open_list.has(nk):
					open_list.append(nk)
	return best_side

static func _l1(p: Vector2, q: Vector2) -> float:
	return absf(p.x - q.x) + absf(p.y - q.y)

func _set_banner(text: String) -> void:
	_banner_label.text = "> " + I18n.t(text)
	_banner_label.size = Vector2.ZERO
	_banner.size.x = minf(_banner_label.get_combined_minimum_size().x + 14, 256)

func _short_missing(m: String) -> String:
	# "Quantificadores Lv 2 (agora Lv 1)" -> "Quantificadores Lv 2"
	var cut := m.find(" (")
	if cut != -1:
		m = m.left(cut)
	# Os textos já vêm traduzidos de GameState.missing_for: compara com as frases do idioma atual.
	if m == I18n.t("vencer o Regexmon novo da grama"):
		return I18n.t("1 Regexmon novo")
	for n in range(2, 10):
		if m == I18n.t("vencer os %d Regexmons novos da grama") % n:
			return I18n.t("%d Regexmons novos") % n
	return m

func _building_name(b: String) -> String:
	match b:
		"cc": return "Bloco de CC"
		"depla": return "Bloco de Artes"
		"ru": return "RU"
		"predio": return "prédio de Engenharia"
		"medicina": return "Bloco de Medicina"
	return b

func _npc_name(id: String) -> String:
	match id:
		"vo_chico": return "o Vô Chico"
		"vo_rita": return "a Vó Rita"
		"vilao": return "o vilão"
	return "o rival"

func _nearest_grass(sm: Node, player: Node) -> Variant:
	var map: Node = sm.current_map()
	if map != _grass_map:
		_grass_map = map
		_grass = []
		for n in map.find_children("*", "", true, false):
			if n.scene_file_path == "res://scenes/mapa/TallGrass.tscn":
				_grass.append(n.global_position)
	var best = null
	var best_d := INF
	var pos: Vector2 = player.global_position
	for g in _grass:
		var d := pos.distance_squared_to(g)
		if d < best_d:
			best_d = d
			best = g
	return best

# ---------------------------------------------------------------
# Desenho da bússola
# ---------------------------------------------------------------
func _draw_compass() -> void:
	var r := COMPASS_SIZE / 2.0
	var c := Vector2(r, r)
	_compass.draw_circle(c, r - 0.5, Color(0.15, 0.15, 0.22, 0.85))
	_compass.draw_arc(c, r - 0.5, 0.0, TAU, 24, Color(0.95, 0.85, 0.45), 1.0)
	var player = get_tree().get_first_node_in_group("player")
	if _target == null or player == null:
		_compass.draw_circle(c, 1.5, Color(0.8, 0.8, 0.8))
		return
	# Objetivo nesta tela: só o pontinho, sem seta.
	if _side == "":
		_compass.draw_circle(c, 1.5, Color(0.8, 0.8, 0.8))
		return
	var dir: Vector2 = {"N": Vector2.UP, "S": Vector2.DOWN, "E": Vector2.RIGHT, "W": Vector2.LEFT}[_side]
	# Agulha: ponta vermelha para a saída da tela, cauda cinza para trás.
	var side := Vector2(-dir.y, dir.x) * (r * 0.32)
	_compass.draw_colored_polygon(PackedVector2Array([c + dir * (r - 2.0), c + side, c - side]), Color(0.95, 0.25, 0.25))
	_compass.draw_colored_polygon(PackedVector2Array([c - dir * (r - 3.0), c + side, c - side]), Color(0.7, 0.7, 0.75))
