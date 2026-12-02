extends Node
# Estado de progresso do jogo: etapa da história, grupos de metacaracteres
# liberados, desafios concluídos, encontros roteirizados pendentes na grama
# e save/load em user://save.json.

signal changed
signal battle_finished(battle_id: String, won: bool)

enum Step { START, MET_CHICO, GOT_REP, TRAINED, GYM1, GYM2, GYM3, FINISHED }

const SAVE_PATH := "user://save.json"
const MAP_TOWN := "res://scenes/mapa/Town.tscn"   # o campus, em telas (ver MapaTelas.gd)
# Cada prédio tem a sua sala (uma tela): res://scenes/interiores/<id>.tscn.
const INTERIOR_DIR := "res://scenes/interiores/"
# Onde a jogadora aparece ao entrar (logo acima da porta, igual em todas as salas).
const INTERIOR_SPAWN := Vector2(144, 144)

static func interior_scene(iid: String) -> String:
	return INTERIOR_DIR + iid + ".tscn"

static func is_interior(path: String) -> bool:
	return path.begins_with(INTERIOR_DIR)
const SPRITE_DIR := "res://assets/Regexmon/"

# Coordenadas globais. A raiz do Town fica em (184, 152), então a grade de
# movimento da jogadora cai em 16k + 8 (e não em múltiplos de 16).
# Ponto de partida: em frente ao Bloco de Ciência da Computação.
const START_POS := Vector2(3528, 2056)

# Portas dos prédios no Town, na grade da jogadora (bordas dos tiles em 16k + 8).
#   doors: áreas que levam para dentro: a porta desenhada inteira (as duas
#          folhas, nas duplas), na última fileira do prédio. A jogadora entra
#          andando para cima a partir de qualquer tile logo abaixo dela.
#          Só a porta principal de cada prédio tem uso; a Medicina tem duas.
#   door:  canto do tile de referência da porta (alvo da bússola).
#   exit:  tile onde a jogadora reaparece ao sair (logo abaixo da porta).
const INTERIORS := {
	"cc": {"name": "Bloco de Ciência da Computação", "doors": [Rect2(3528, 2008, 32, 16)],
		"door": Vector2(3544, 2008), "exit": Vector2(3544, 2024)},
	"depla": {"name": "DEPLA - Bloco de Artes", "doors": [Rect2(2760, 2008, 32, 16)],
		"door": Vector2(2776, 2008), "exit": Vector2(2776, 2024)},
	"ru": {"name": "RU - Ginásio dos Quantificadores", "doors": [Rect2(984, 2008, 16, 16)],
		"door": Vector2(984, 2008), "exit": Vector2(984, 2024)},
	"predio": {"name": "Prédio de Engenharia - Ginásio das Âncoras", "doors": [Rect2(3592, 1304, 32, 16)],
		"door": Vector2(3592, 1304), "exit": Vector2(3592, 1320)},
	# Medicina: as portas ficam numa calçada alta; sobe-se pelas escadas laterais.
	"medicina": {"name": "Bloco de Medicina", "doors": [Rect2(1544, 248, 48, 16), Rect2(1640, 248, 48, 16)],
		"door": Vector2(1560, 248), "exit": Vector2(1560, 264)},
	# Sala de estudos: prédio amarelo ao lado da Reitoria, sempre aberto.
	"biblioteca": {"name": "Biblioteca Central - Sala de Estudos", "doors": [Rect2(1448, 1928, 16, 16)],
		"door": Vector2(1448, 1928), "exit": Vector2(1448, 1944)},
	# Trilha dos Laboratórios (depois do ginásio 3), de leste para oeste.
	"lab_escape": {"name": "Laboratório do Escape", "doors": [Rect2(1592, 1304, 32, 16)],
		"door": Vector2(1608, 1304), "exit": Vector2(1608, 1320)},
	"lab_ou": {"name": "Laboratório do Ou", "doors": [Rect2(920, 1304, 32, 16)],
		"door": Vector2(936, 1304), "exit": Vector2(936, 1320)},
	"lab_grupo": {"name": "Laboratório dos Grupos", "doors": [Rect2(472, 1304, 32, 16)],
		"door": Vector2(488, 1304), "exit": Vector2(488, 1320)},
}

const GROUP_LEVEL := {"rep": 1, "quant": 2, "anchor": 3}

# A defesa vira busca (casamento parcial) a partir das âncoras: com casamento
# completo, ^, $ e \b não fariam diferença justamente quando são ensinados.
static func defense_mode(group: String) -> String:
	return "search" if group in ["anchor", "final"] else "full"

var step: int = Step.START
var unlocked: Array = []
var pending_grass: Array = []
var completed: Dictionary = {}
# Regexmons da história já encontrados (vencidos ou não), para o Grimório.
var seen: Dictionary = {}
# Telas do campus já visitadas (o MAPA cobre as outras). As do começo já vêm abertas.
const START_SCREENS := ["F6", "G6", "F5"]
var visited: Dictionary = {}

func visit(code: String) -> void:
	if code != "" and not visited.has(code):
		visited[code] = true
var flags: Dictionary = {}
var wins := 0
# Código do participante (tela inicial), gravado na telemetria.
var participant := ""
var current_interior := ""
var map_path := MAP_TOWN
var player_pos := START_POS
var challenges: Dictionary = {}

func _ready() -> void:
	_load_challenges()
	I18n.changed.connect(_load_challenges)

# Desafios no idioma atual (recarregados quando o idioma muda).
func _load_challenges() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(I18n.data_path("challenges.json")))
	if parsed is Dictionary:
		challenges = parsed
	else:
		push_error("Não foi possível ler data/challenges.json")

# ---------------------------------------------------------------
# Progresso
# ---------------------------------------------------------------

func advance_to(new_step: int) -> void:
	if new_step > step:
		step = new_step
	save_game()
	changed.emit()

func unlock(group: String, grass_ids: Array) -> void:
	if not unlocked.has(group):
		unlocked.append(group)
		Audio.jingle("simbolos")
	for id in grass_ids:
		if not completed.has(id) and not pending_grass.has(id):
			pending_grass.append(id)
	save_game()
	changed.emit()

func report_battle(data: Dictionary, won: bool) -> void:
	var id: String = data.get("battle_id", "")
	if challenges.has(id):
		seen[id] = true
	if won:
		wins += 1
	if won and id != "" and challenges.has(id):
		completed[id] = true
		pending_grass.erase(id)
	save_game()
	battle_finished.emit(id, won)
	changed.emit()

# ---------------------------------------------------------------
# Maestria por grupo de metacaracteres
# ---------------------------------------------------------------
# Cada acerto soma XP no grupo do desafio: ataque de primeira +1, defesa de
# primeira +2, defesa depois de errar +1. O domínio sobe de nível (1 a 5)
# conforme LEVEL_XP, com cada nível mais caro que o anterior. O domínio:
#   - deixa os Regexmons da grama daquele grupo mais complexos;
#   - faz a grama sortear mais o grupo em que a jogadora está mais fraca;
#   - é exigido pelo rival para abrir o ginásio (GYM_MASTERY).
# O Lv da jogadora é a soma dos domínios dos grupos liberados.

const GROUPS := ["rep", "quant", "anchor"]
const GROUP_NAMES := {"rep": "Representantes", "quant": "Quantificadores", "anchor": "Âncoras"}
# XP total para chegar a cada nível (Lv 1 a 5): cada nível custa mais que o
# anterior (+6, +10, +14, +18).
const LEVEL_XP := [0, 6, 16, 30, 48]
const MAX_MASTERY := 5
const GYM_MASTERY := 3

# Requisitos de cada ginásio: ginásio anterior vencido e domínio mínimo.
# Os encontros roteirizados da grama levam perto do Lv 2; o Lv 3 pede treino
# extra no campus (grama, missões opcionais), para as atividades fazerem parte
# do caminho.
const GYM_REQUIREMENTS := {
	"quadra": {"step": Step.TRAINED, "mastery": {"rep": GYM_MASTERY}},
	"ru": {"step": Step.GYM1, "mastery": {"quant": GYM_MASTERY}},
	"predio": {"step": Step.GYM2, "mastery": {"anchor": GYM_MASTERY}},
	"medicina": {"step": Step.GYM3, "mastery": {"rep": GYM_MASTERY, "quant": GYM_MASTERY, "anchor": GYM_MASTERY}},
}
const GYM_TITLES := {"quadra": "o ginásio da Quadra", "ru": "o ginásio do RU", "predio": "o ginásio do Prédio", "medicina": "a batalha final"}

# Lista do que falta para o ginásio (vazia = liberado).
func missing_for(gym: String) -> Array[String]:
	var req: Dictionary = GYM_REQUIREMENTS[gym]
	var out: Array[String] = []
	if step < req.step:
		out.append(I18n.t("vencer o ginásio anterior"))
	if not pending_grass.is_empty() and step == req.step:
		var n := pending_grass.size()
		out.append(I18n.t("vencer o Regexmon novo da grama") if n == 1 else I18n.t("vencer os %d Regexmons novos da grama") % n)
	for g in req.mastery:
		if mastery_level(g) < req.mastery[g]:
			out.append(I18n.t("%s Lv %d (agora Lv %d)") % [I18n.t(GROUP_NAMES[g]), req.mastery[g], mastery_level(g)])
	if gym == "medicina" and step == Step.GYM3 and not trail_done():
		out.append(I18n.t("passar pela Trilha dos Laboratórios e vencer os guardiões da estrada"))
	return out

func missing_text(gym: String) -> String:
	var m := missing_for(gym)
	if m.is_empty():
		return ""
	return I18n.t("Para enfrentar %s, falta: %s.") % [I18n.t(GYM_TITLES[gym]), ", ".join(m)]

var mastery := {"rep": 0, "quant": 0, "anchor": 0}

func mastery_level(group: String) -> int:
	var xp := int(mastery.get(group, 0))
	var lv := 1
	while lv < MAX_MASTERY and xp >= LEVEL_XP[lv]:
		lv += 1
	return lv

# XP que falta para o próximo nível (0 no nível máximo).
func xp_to_next(group: String) -> int:
	if mastery_level(group) >= MAX_MASTERY:
		return 0
	return LEVEL_XP[mastery_level(group)] - int(mastery.get(group, 0))

# Registra um acerto. Retorna o novo nível se o domínio subiu, senão 0.
func add_mastery(group: String, phase: String, first_try: bool) -> int:
	if not GROUPS.has(group):
		return 0
	var attack := phase.begins_with("attack")
	var gain := (1 if attack else 2) if first_try else (0 if attack else 1)
	var before := mastery_level(group)
	mastery[group] = int(mastery.get(group, 0)) + gain
	var after := mastery_level(group)
	return after if after > before else 0

func player_level() -> int:
	var total := 0
	for g in GROUPS:
		if unlocked.has(g):
			total += mastery_level(g)
	return maxi(1, total)

func mastery_bar(group: String) -> String:
	var lv := mastery_level(group)
	return "#".repeat(lv) + "-".repeat(MAX_MASTERY - lv)

func flag(name: String) -> bool:
	return flags.get(name, false)

func set_flag(name: String) -> void:
	flags[name] = true
	save_game()

func can_enter(interior_id: String) -> String:
	match interior_id:
		"cc":
			return ""
		"depla":
			return "" if step >= Step.GOT_REP else "A porta do Bloco de Artes está trancada. Talvez o Vô Chico saiba de algo."
		"ru", "predio":
			# Depois de vencido, o ginásio continua aberto para visitas.
			var done_step: int = Step.GYM2 if interior_id == "ru" else Step.GYM3
			if step >= done_step:
				return ""
			var miss := missing_text(interior_id)
			return "" if miss == "" else I18n.t("A porta está trancada.") + " " + miss
		"medicina":
			if step >= Step.FINISHED:
				return ""
			var miss2 := missing_text("medicina")
			return "" if miss2 == "" else I18n.t("Uma energia sombria bloqueia a entrada...") + " " + miss2
		"lab_escape", "lab_ou", "lab_grupo":
			return "" if step >= Step.GYM3 else "O laboratório está fechado para pesquisa. Volte depois de vencer os três ginásios!"
	return ""

func objective() -> String:
	match step:
		Step.START:
			return "Entre no Bloco de Ciência da Computação, aqui em frente."
		Step.MET_CHICO:
			return "Pegue a luz brilhante no campo de futebol, ao lado do Bloco de CC."
		Step.GOT_REP:
			return "Uma luz brilha no Bloco de Artes (DEPLA). Vá até lá."
		Step.TRAINED:
			return _train_or("quadra", "Desafie o rival na Quadra Poliesportiva.")
		Step.GYM1:
			return _train_or("ru", "Vá ao RU, o ginásio dos quantificadores.")
		Step.GYM2:
			return _train_or("predio", "Vá ao prédio de Engenharia (telhado azul), o ginásio das âncoras.")
		Step.GYM3:
			var goal := trail_goal()
			if not goal.is_empty():
				return goal[0]
			return _train_or("medicina", "Vá ao Bloco de Medicina para a batalha final.")
	return "Jornada concluída! O campus está protegido."

func _train_or(gym: String, text: String) -> String:
	var m := missing_for(gym)
	if m.is_empty():
		return text
	return I18n.t("Treine na grama alta. Falta: %s. Depois: %s\nDica: na Biblioteca Central (prédio amarelo ao lado da Reitoria) há livros e exercícios de cada símbolo.") % [", ".join(m), I18n.t(text)]

func objective_target() -> Vector2:
	match step:
		Step.START:
			return INTERIORS.cc.exit
		Step.MET_CHICO:
			return Vector2(3528, 2264)
		Step.GOT_REP:
			return INTERIORS.depla.exit
		Step.TRAINED:
			return Vector2(2312, 2312)
		Step.GYM1:
			return INTERIORS.ru.exit
		Step.GYM2:
			return INTERIORS.predio.exit
		Step.GYM3:
			var goal := trail_goal()
			return goal[1] if not goal.is_empty() else INTERIORS.medicina.exit
	return START_POS

# ---------------------------------------------------------------
# Depois do ginásio 3: Trilha dos Laboratórios, rival da estrada oeste e
# guardiões da estrada norte, nessa ordem, antes da Medicina.
# ---------------------------------------------------------------

const LABS := [["escape", "prof_escape", "o escape \\"], ["ou", "prof_ou", "o ou |"], ["grupo", "prof_grupo", "o grupo ( )"]]

func labs_done() -> bool:
	for lab in LABS:
		if not flag("lab_" + lab[0]):
			return false
	return true

func trail_done() -> bool:
	return labs_done() and flag("rival_estrada") and flag("guardiao_1") and flag("guardiao_2") and flag("guardiao_3")

# Próximo passo da trilha: [texto da Missão, alvo, texto curto da faixa], ou vazio.
func trail_goal() -> Array:
	if step != Step.GYM3:
		return []
	var npcs: Dictionary = Story.TOWN_NPCS
	for lab in LABS:
		if not flag("lab_" + lab[0]):
			return [I18n.t("Trilha dos Laboratórios: entre no laboratório e aprenda %s.") % I18n.t(lab[2]),
				INTERIORS["lab_" + lab[0]].door, I18n.t("Trilha: aprenda %s") % I18n.t(lab[2])]
	if not flag("rival_estrada"):
		return ["Siga pela estrada oeste. Alguém está esperando por você.", npcs.rival_estrada[0] + Vector2(0, 16), "Siga pela estrada oeste"]
	for n in [1, 2, 3]:
		if not flag("guardiao_%d" % n):
			return [I18n.t("Vença os guardiões da estrada norte (%d de 3).") % n, npcs["guardiao_%d" % n][0] + Vector2(0, 16),
				I18n.t("Guardião %d de 3 na estrada norte") % n]
	return []

# ---------------------------------------------------------------
# Grama
# ---------------------------------------------------------------

func grass_enabled() -> bool:
	return step >= Step.TRAINED

func next_grass_enemy() -> Dictionary:
	if not pending_grass.is_empty():
		return enemy_data_for(pending_grass[0])
	# Sorteia o grupo com peso maior para os de menor domínio (pratica o ponto fraco).
	var options: Array = []
	var weights: Array = []
	for g in GROUPS:
		if unlocked.has(g):
			options.append(g)
			weights.append(MAX_MASTERY + 1 - mastery_level(g))
	if options.is_empty():
		options = ["rep"]
		weights = [1]
	var total := 0
	for w in weights:
		total += w
	var roll := randi_range(1, total)
	var group: String = options[-1]
	for i in options.size():
		roll -= weights[i]
		if roll <= 0:
			group = options[i]
			break
	return procedural_enemy(GROUP_LEVEL[group], mastery_level(group))

# ---------------------------------------------------------------
# Dados de inimigo para a cena de batalha
# ---------------------------------------------------------------

func enemy_data_for(id: String) -> Dictionary:
	var c: Dictionary = challenges[id]
	var accepted: Array[String] = []
	accepted.assign(c.accepted)
	var rejected: Array[String] = []
	rejected.assign(c.rejected)
	return {
		"battle_id": id,
		"kind": "roteiro",
		"group": c.group,
		"max_hp": 30, "hp": 30,
		"level": int(c.get("level", 1)),
		"name": c.name,
		"gender": "M" if hash(id) % 2 == 0 else "F",
		"sprite": SPRITE_DIR + c.sprite,
		"intro_line1": c.intro[0],
		"intro_line2": c.intro[1],
		"attack_regex": c.attack_regex,
		"attack_intro_line2": c.attack_hint,
		"defense_solution": c.solution,
		"defense_accepted": accepted,
		"defense_rejected": rejected,
		"defense_mode": defense_mode(c.group),
	}

func procedural_enemy(level: int, difficulty := 1) -> Dictionary:
	var groups := ["rep", "quant", "anchor"]
	var mode := defense_mode(groups[level - 1])
	var defense := DefenseGenerator.generate_defense_challenge(level, mode, difficulty)
	return {
		"battle_id": "grama_nivel_%d" % level,
		"kind": "grama",
		"group": groups[level - 1],
		"max_hp": 30, "hp": 30,
		"level": difficulty,
		"name": RegexGenerator.short_name(),
		"gender": "M" if randf() < 0.5 else "F",
		"sprite": _random_sprite(),
		"attack_regex": RegexGenerator.generate_attack(level, difficulty),
		"attack_intro_line2": "Digite uma string que case com o padrão.",
		"defense_solution": defense.solution_regex,
		"defense_accepted": defense.accepted,
		"defense_rejected": defense.rejected,
		"defense_mode": mode,
	}

func _random_sprite() -> String:
	var files: Array[String] = []
	var dir := DirAccess.open(SPRITE_DIR)
	if dir:
		for f in dir.get_files():
			# No export, as imagens aparecem como .png.import / .png.remap.
			var name := f.trim_suffix(".import").trim_suffix(".remap")
			if name.ends_with(".png") and not files.has(name):
				files.append(name)
	return SPRITE_DIR + (files.pick_random() if not files.is_empty() else "a35pzdl5e5-1.png")

# ---------------------------------------------------------------
# Save / load
# ---------------------------------------------------------------

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func new_game() -> void:
	step = Step.START
	unlocked = []
	pending_grass = []
	completed = {}
	seen = {}
	visited = {}
	for code in START_SCREENS:
		visited[code] = true
	flags = {}
	wins = 0
	participant = ""
	mastery = {"rep": 0, "quant": 0, "anchor": 0}
	current_interior = ""
	map_path = MAP_TOWN
	player_pos = START_POS
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	changed.emit()

func record_position(path: String, pos: Vector2) -> void:
	map_path = path
	player_pos = pos

func save_game() -> void:
	var player = get_tree().get_first_node_in_group("player")
	var sm = get_node_or_null("/root/SceneManager")
	if player and sm and sm.has_method("current_map_path"):
		record_position(sm.current_map_path(), player.global_position)
	var data := {
		"step": step,
		"unlocked": unlocked,
		"pending_grass": pending_grass,
		"completed": completed.keys(),
		"seen": seen.keys(),
		"visited": visited.keys(),
		"flags": flags,
		"wins": wins,
		"participant": participant,
		"mastery": mastery,
		"current_interior": current_interior,
		"map_path": map_path,
		"player_pos": [player_pos.x, player_pos.y],
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func load_game() -> bool:
	if not has_save():
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary:
		return false
	step = int(data.get("step", 0))
	unlocked = data.get("unlocked", [])
	pending_grass = data.get("pending_grass", [])
	completed = {}
	for id in data.get("completed", []):
		completed[id] = true
	seen = {}
	for id in data.get("seen", data.get("completed", [])):
		seen[id] = true
	# Saves de antes do mapa encoberto: tudo revelado.
	visited = {}
	var vis = data.get("visited", null)
	var MAPA := preload("res://scripts/mapa/MapaTelas.gd")
	for code in (vis if vis is Array else MAPA.SCREENS.keys()):
		visited[code] = true
	flags = data.get("flags", {})
	wins = int(data.get("wins", 0))
	participant = str(data.get("participant", ""))
	var m = data.get("mastery", {})
	mastery = {"rep": int(m.get("rep", 0)), "quant": int(m.get("quant", 0)), "anchor": int(m.get("anchor", 0))}
	current_interior = data.get("current_interior", "")
	map_path = data.get("map_path", MAP_TOWN)
	# Saves de antes das salas por prédio (uma cena só para todos os interiores).
	if map_path != MAP_TOWN and not is_interior(map_path):
		map_path = interior_scene(current_interior) if INTERIORS.has(current_interior) else MAP_TOWN
		if map_path == MAP_TOWN:
			current_interior = ""
			data["player_pos"] = [START_POS.x, START_POS.y]
		else:
			data["player_pos"] = [INTERIOR_SPAWN.x, INTERIOR_SPAWN.y]
	var p = data.get("player_pos", [START_POS.x, START_POS.y])
	player_pos = Vector2(p[0], p[1])
	changed.emit()
	return true
