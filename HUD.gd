extends CanvasLayer
# HUD do overworld: faixa com o objetivo atual (curto) e bússola que aponta
# para onde ir, com a distância em passos. Some na tela inicial e nas batalhas.
#
# Para onde a bússola aponta:
#   - objetivo no Town: o ponto do objetivo (porta do prédio, luz, rival);
#   - objetivo dentro de um prédio: a porta dele; já lá dentro, o NPC;
#   - dentro de outro prédio: a saída;
#   - treino exigido pelo ginásio: a grama alta mais próxima.

const FONT := preload("res://Assets/UI/pkmnfl.ttf")
const BOX_TEX := preload("res://Assets/UI/menu_box_1.png")
const TEXT_COLOR := Color(0.24, 0.24, 0.24)
const INTERIOR_EXIT := Vector2(80, 208)
const COMPASS_SIZE := 24.0

# Etapa -> [prédio (ou ""), NPC dentro dele, ponto no Town, ginásio cujos requisitos valem]
const PLAN := {
	0: ["cc", "vo_chico", Vector2.ZERO, ""],
	1: ["", "", Vector2(2680, 1352), ""],
	2: ["depla", "vo_rita", Vector2.ZERO, ""],
	3: ["", "", Vector2(984, 1448), "quadra"],
	4: ["ru", "rival_ru", Vector2.ZERO, "ru"],
	5: ["predio", "rival_predio", Vector2.ZERO, "predio"],
	6: ["medicina", "vilao", Vector2.ZERO, "medicina"],
}

var _banner: NinePatchRect
var _banner_label: Label
var _compass: Control
var _target = null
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
	_banner.size = Vector2(200, 18)
	add_child(_banner)
	_banner_label = _label(10)
	_banner_label.position = Vector2(7, 3)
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

# ---------------------------------------------------------------
# Objetivo e alvo da bússola
# ---------------------------------------------------------------
func _refresh(sm: Node, player: Node) -> void:
	var step: int = GameState.step
	var in_town: bool = sm.current_map_path() == GameState.MAP_TOWN
	var here: String = "" if in_town else GameState.current_interior
	var text := ""
	_target = null

	if step >= GameState.Step.FINISHED or not PLAN.has(step):
		text = "Jornada concluída! Treine na grama alta"
		_set_banner(text)
		return

	var plan: Array = PLAN[step]
	var building: String = plan[0]
	var gym: String = plan[3]
	var missing: Array = GameState.missing_for(gym) if gym != "" else []
	missing = missing.filter(func(m): return not m.begins_with("vencer o ginásio"))

	if not missing.is_empty():
		text = "Treine na grama: " + _short_missing(missing[0])
		_target = INTERIOR_EXIT if not in_town else _nearest_grass(sm, player)
	elif building != "":
		var bname: String = _building_name(building)
		if here == building:
			text = "Fale com " + _npc_name(plan[1])
			var npcs: Dictionary = Story.INTERIOR_NPCS.get(building, {})
			if npcs.has(plan[1]):
				_target = npcs[plan[1]][0]
		elif in_town:
			text = "Vá ao " + bname
			_target = GameState.INTERIORS[building].door
		else:
			text = "Saia e vá ao " + bname
			_target = INTERIOR_EXIT
	else:
		text = "Pegue a luz no campo de futebol" if step == GameState.Step.MET_CHICO else "Desafie o rival na Quadra"
		_target = plan[2] if in_town else INTERIOR_EXIT
	_set_banner(text)

func _set_banner(text: String) -> void:
	_banner_label.text = "> " + text
	_banner_label.size = Vector2.ZERO
	_banner.size.x = minf(_banner_label.get_combined_minimum_size().x + 14, 256)

func _short_missing(m: String) -> String:
	# "Quantificadores Lv 2 (agora Lv 1)" -> "Quantificadores Lv 2"
	var cut := m.find(" (")
	if cut != -1:
		m = m.left(cut)
	if m.begins_with("vencer o Regexmon novo"):
		return "1 Regexmon novo"
	if m.begins_with("vencer os "):
		return m.trim_prefix("vencer os ").trim_suffix(" da grama")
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
			if n.scene_file_path == "res://TallGrass.tscn":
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
	var to: Vector2 = (_target as Vector2) + Vector2(8, 8) - (player.global_position + Vector2(8, 8))
	if to.length() < 8.0:
		_compass.draw_circle(c, r * 0.4, Color(0.45, 0.95, 0.5))   # chegou
		return
	# Agulha: ponta vermelha para o alvo, cauda cinza para trás.
	var dir := to.normalized()
	var side := Vector2(-dir.y, dir.x) * (r * 0.32)
	_compass.draw_colored_polygon(PackedVector2Array([c + dir * (r - 2.0), c + side, c - side]), Color(0.95, 0.25, 0.25))
	_compass.draw_colored_polygon(PackedVector2Array([c - dir * (r - 3.0), c + side, c - side]), Color(0.7, 0.7, 0.75))
