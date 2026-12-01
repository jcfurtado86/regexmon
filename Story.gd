extends Node
# Diretor da narrativa (Apêndice B do TCC).
# - Cria portas e NPCs quando um mapa é carregado (sem editar Town.tscn).
# - Executa os roteiros de conversa, batalhas roteirizadas e desbloqueios.

const DOOR_SCENE := preload("res://Door.tscn")
const NPC_SCRIPT := preload("res://NPC.gd")
const SHELF_TEX := preload("res://Assets/Extras/Estante_Interiors_free_16x16.png")

const TEX := {
	"chico": preload("res://Assets/NPC/Bob_idle_16x16.png"),
	"rita": preload("res://Assets/NPC/Amelia_idle_16x16.png"),
	"rival": preload("res://Assets/NPC/Alex_idle_16x16.png"),
	"treinador": preload("res://Assets/NPC/Adam_idle_16x16.png"),
	"vilao": preload("res://Assets/NPC/Bob_idle_16x16.png"),
	"bibliotecaria": preload("res://Assets/NPC/Amelia_idle_16x16.png"),
}
const TINT := {
	"chico": Color(0.9, 0.9, 0.95),
	"rita": Color(1.0, 0.93, 0.96),
	"rival": Color.WHITE,
	"treinador": Color.WHITE,
	"vilao": Color(0.5, 0.3, 0.6),
	"bibliotecaria": Color(0.8, 0.95, 0.85),
}

const INTERIOR_SPAWN := Vector2(80, 192)

# Os interiores reaproveitam o mesmo cenário; um tom por prédio ajuda a distinguir.
const INTERIOR_TINT := {
	"cc": Color(0.9, 0.94, 1.0),
	"depla": Color(1.0, 0.9, 0.95),
	"ru": Color(1.0, 0.95, 0.82),
	"predio": Color(0.85, 0.95, 1.0),
	"medicina": Color(0.88, 1.0, 0.9),
	"biblioteca": Color(1.0, 0.96, 0.86),
}

# NPCs do Town: id -> [posição, sprite]
const TOWN_NPCS := {
	"faisca": [Vector2(2680, 1352), "faisca"],
	"rival_quadra": [Vector2(984, 1448), "rival"],
	"treinador_quadra": [Vector2(1016, 1448), "treinador"],
}
# NPCs de cada interior
const INTERIOR_NPCS := {
	"cc": {"vo_chico": [Vector2(96, 112), "chico"]},
	"depla": {"vo_rita": [Vector2(96, 112), "rita"]},
	"ru": {"rival_ru": [Vector2(96, 112), "rival"], "treinador_ru": [Vector2(128, 112), "treinador"]},
	"predio": {"rival_predio": [Vector2(96, 112), "rival"], "treinador_predio": [Vector2(128, 112), "treinador"]},
	"medicina": {
		"vilao": [Vector2(96, 112), "vilao"],
		"avo_chico_fim": [Vector2(64, 112), "chico"],
		"avo_rita_fim": [Vector2(128, 112), "rita"],
	},
	"biblioteca": {"bibliotecaria": [Vector2(96, 80), "bibliotecaria"]},
}

# Estantes da biblioteca (canto superior esquerdo, 2 tiles de largura), na ordem
# de data/biblioteca.json. Duas fileiras com passagens entre as estantes; a coluna
# da porta (x = 80) fica livre na fileira de baixo.
# A fileira de cima fica em y = 112 para a de baixo não cobrir quem lê a de cima,
# e a última estante dela, em x = 176, para não encostar na mesa.
const SHELF_POS := [
	Vector2(16, 112), Vector2(64, 112), Vector2(112, 112), Vector2(176, 112),
	Vector2(16, 176), Vector2(112, 176), Vector2(144, 176), Vector2(176, 176),
]

var busy := false
var _npcs: Dictionary = {}
var _shelves: Array = []   # [Rect2 global, dados da estante]
var _library: Array = []
var _blocked_until := 0
var _faisca_tex: Texture2D

func _ready() -> void:
	GameState.changed.connect(_refresh_npcs)
	GameState.battle_finished.connect(_on_battle_finished)
	_faisca_tex = _make_sparkle()
	var lib = JSON.parse_string(FileAccess.get_file_as_string("res://data/biblioteca.json"))
	if lib is Dictionary:
		_library = lib.get("estantes", [])
	else:
		push_error("Não foi possível ler data/biblioteca.json")

func sm() -> Node:
	return get_node("/root/SceneManager")

# ---------------------------------------------------------------
# Montagem dos mapas
# ---------------------------------------------------------------

func on_map_loaded(map: Node, entered_by_door := false) -> void:
	_npcs.clear()
	_shelves.clear()
	var holder := map.get_node_or_null("Node2D")
	if holder == null:
		return
	if map.scene_file_path == GameState.MAP_TOWN:
		GameState.current_interior = ""
		_add_town_doors(holder)
		for id in TOWN_NPCS:
			_add_npc(holder, id, TOWN_NPCS[id][0], TOWN_NPCS[id][1])
	elif map.scene_file_path == GameState.MAP_INTERIOR:
		var iid := GameState.current_interior
		var cfg: Dictionary = GameState.INTERIORS.get(iid, GameState.INTERIORS.cc)
		for door in holder.get_children():
			if door.has_method("door_closed"):
				door.next_scene_path = GameState.MAP_TOWN
				door.spawn_location = cfg.exit
				door.spawn_direction = Vector2(0, 1)
		var floor_tex := map.get_node_or_null("TextureRect")
		if floor_tex:
			floor_tex.modulate = INTERIOR_TINT.get(iid, Color.WHITE)
		var list: Dictionary = INTERIOR_NPCS.get(iid, {})
		for id in list:
			_add_npc(holder, id, list[id][0], list[id][1])
		if iid == "biblioteca":
			_add_shelves(holder)
		if entered_by_door:
			DialogueBox.toast(cfg.name)
			_on_enter_interior.call_deferred(iid)
	_refresh_npcs()

# O RU (montado com peças de sprite) não tinha colisão: a jogadora atravessava
# o prédio. Paredes em volta, com a porta livre.
const RU_WALLS := [
	Rect2(-1672, 670, 272, 122),   # bloco do telhado até a linha da porta
	Rect2(-1672, 792, 128, 16),    # fachada à esquerda da porta
	Rect2(-1528, 792, 128, 16),    # fachada à direita da porta
]

# Bordas abertas do mapa: a estrada do pórtico (e dois outros trechos) levava
# para fora do mapa, no vazio sem colisão. Barreiras invisíveis do lado de fora.
const GATE_WALLS := [
	Rect2(-232, 2216, 336, 32),    # fim do mapa, abaixo do pórtico
	Rect2(-107, 2160, 26, 56),     # pilar esquerdo
	Rect2(-47, 2160, 26, 56),      # pilar direito
	# Outras bordas do mapa sem árvores nem colisão (achadas pela busca de caminhos):
	Rect2(3624, 920, 32, 384),     # fim da estrada a leste, perto do campo
	Rect2(-24, -1256, 32, 192),    # trecho da borda norte
]

func _add_walls(holder: Node, rects: Array, wall_name := "Paredes") -> void:
	var body := StaticBody2D.new()
	body.name = wall_name
	body.collision_layer = 2
	body.collision_mask = 0
	for r in rects:
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = r.size
		cs.shape = shape
		cs.position = r.position + r.size / 2.0
		body.add_child(cs)
	holder.add_child(body)
	body.global_position = Vector2.ZERO

func _add_town_doors(holder: Node) -> void:
	_add_walls(holder, RU_WALLS, "ParedesRU")
	_add_walls(holder, GATE_WALLS, "ParedesPortico")
	for iid in GameState.INTERIORS:
		var rects: Array = GameState.INTERIORS[iid].doors
		for i in rects.size():
			var r: Rect2 = rects[i]
			var door = DOOR_SCENE.instantiate()
			door.name = "Porta_%s_%d" % [iid, i]
			door.interior_id = iid
			door.is_invisible = true
			door.next_scene_path = GameState.MAP_INTERIOR
			door.spawn_location = INTERIOR_SPAWN
			door.spawn_direction = Vector2(0, -1)
			holder.add_child(door)
			# A área cobre a porta desenhada inteira (forma própria por porta).
			var cs: CollisionShape2D = door.get_node("CollisionShape2D")
			var shape := RectangleShape2D.new()
			shape.size = r.size
			cs.shape = shape
			cs.position = r.size / 2
			# Coordenadas globais: o Node2D do Town tem deslocamento próprio.
			door.global_position = r.position

func _add_shelves(holder: Node) -> void:
	for i in mini(SHELF_POS.size(), _library.size()):
		var pos: Vector2 = SHELF_POS[i]
		var body := StaticBody2D.new()
		body.name = "Estante_" + str(_library[i].id)
		body.collision_layer = 2
		body.collision_mask = 0
		var sprite := Sprite2D.new()
		sprite.texture = SHELF_TEX
		sprite.centered = false
		# Base da estante alinhada com o fim do tile; o resto sobe como um móvel alto.
		sprite.offset = Vector2(-1, 16 - SHELF_TEX.get_height())
		body.add_child(sprite)
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(32, 16)
		cs.shape = rect
		cs.position = Vector2(16, 8)
		body.add_child(cs)
		holder.add_child(body)
		body.global_position = pos
		_shelves.append([Rect2(pos, Vector2(32, 16)), _library[i]])

func _add_npc(holder: Node, id: String, pos: Vector2, kind: String) -> void:
	var npc := Node2D.new()
	npc.set_script(NPC_SCRIPT)
	if kind == "faisca":
		npc.setup(id, _faisca_tex, Color.WHITE, 1)
		var tw := npc.create_tween().set_loops()
		tw.tween_property(npc, "modulate:a", 0.35, 0.5)
		tw.tween_property(npc, "modulate:a", 1.0, 0.5)
	else:
		npc.setup(id, TEX[kind], TINT[kind])
	holder.add_child(npc)
	npc.global_position = pos
	_npcs[id] = npc

func _npc_visible(id: String) -> bool:
	var s := GameState.step
	match id:
		"faisca":
			return s == GameState.Step.MET_CHICO
		"rival_quadra", "treinador_quadra":
			return s >= GameState.Step.TRAINED
		"vilao":
			return s < GameState.Step.FINISHED
		"avo_chico_fim", "avo_rita_fim":
			return s >= GameState.Step.FINISHED
	return true

func _refresh_npcs() -> void:
	for id in _npcs:
		var npc = _npcs[id]
		if is_instance_valid(npc):
			npc.set_active(_npc_visible(id))

func _make_sparkle() -> Texture2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var gold := Color(1.0, 0.92, 0.3)
	var white := Color(1, 1, 0.9)
	for i in range(2, 14):
		img.set_pixel(i, 8, gold)
		img.set_pixel(8, i, gold)
	for i in range(5, 12):
		img.set_pixel(i, i, gold)
		img.set_pixel(i, 16 - i, gold)
	for x in range(6, 11):
		for y in range(6, 11):
			img.set_pixel(x, y, white)
	return ImageTexture.create_from_image(img)

# ---------------------------------------------------------------
# Interação
# ---------------------------------------------------------------

func can_interact() -> bool:
	return not busy and not DialogueBox.active and Time.get_ticks_msec() > _blocked_until

func interact_from(player: Node) -> void:
	if not can_interact():
		return
	var target: Vector2 = player.global_position + player.facing_vector() * 16
	for id in _npcs:
		var npc = _npcs[id]
		if is_instance_valid(npc) and npc.visible and npc.global_position.distance_to(target) < 4:
			npc.face(-player.facing_vector())
			_run(id)
			return
	for shelf in _shelves:
		if shelf[0].has_point(target + Vector2(8, 8)):
			_study(shelf[1])
			return

func door_locked(interior_id: String) -> void:
	if not can_interact():
		return
	busy = true
	await DialogueBox.say("", GameState.can_enter(interior_id))
	_finish()
	# Pausa maior: se a seta continuar pressionada, não repete a mensagem em seguida.
	_blocked_until = Time.get_ticks_msec() + 1200

# ---------------------------------------------------------------
# Biblioteca: para a jogadora não deixar de descobrir a sala de estudos.
#   - depois da primeira derrota, uma dica aponta a biblioteca;
#   - na primeira vez que passa em frente ao prédio, um aviso na tela.
# (A Vó Rita também fala dela no treino, e a Missão lembra quando falta treino.)
# ---------------------------------------------------------------
const LIBRARY_TIP := "Perdeu? Sem problema! Na Biblioteca Central, o prédio amarelo ao lado da Reitoria, há livros e exercícios sobre cada símbolo. Estude lá e volte mais forte."

func _on_battle_finished(_id: String, won: bool) -> void:
	if won or GameState.flag("dica_biblioteca") or GameState.step < GameState.Step.TRAINED:
		return
	GameState.set_flag("dica_biblioteca")
	await sm().overworld_ready
	# Espera o roteiro (se a derrota foi num desafio da história) terminar.
	for i in 100:
		if not busy and not DialogueBox.active:
			break
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(0.4).timeout
	await _run_text("Dica", LIBRARY_TIP)

func _physics_process(_delta: float) -> void:
	if GameState.flag("viu_biblioteca") or GameState.current_interior != "":
		return
	var player = get_tree().get_first_node_in_group("player")
	if player == null or not player.is_inside_tree():
		return
	var manager := get_node_or_null("/root/SceneManager")
	if manager == null or not manager.has_method("current_map_path"):
		return
	var door: Vector2 = GameState.INTERIORS.biblioteca.exit
	if player.global_position.distance_to(door) <= 48 and manager.current_map_path() == GameState.MAP_TOWN:
		GameState.set_flag("viu_biblioteca")
		DialogueBox.toast("Biblioteca Central: sala de estudos aberta", 3.5)

func _run_text(speaker: String, text: String) -> void:
	busy = true
	await DialogueBox.say(speaker, text)
	_finish()

func _finish() -> void:
	busy = false
	_blocked_until = Time.get_ticks_msec() + 350

func _run(id: String) -> void:
	busy = true
	match id:
		"vo_chico":
			await _vo_chico()
		"faisca":
			await _faisca()
		"vo_rita":
			await _vo_rita()
		"rival_quadra":
			await _gym_quadra()
		"treinador_quadra":
			await _treinador(GameState.Step.TRAINED, "Este é o desafio dos Representantes. Fale com o rival quando estiver pronta.")
		"rival_ru":
			await _gym_ru()
		"treinador_ru":
			await _treinador(GameState.Step.GYM1, "Bem-vinda ao ginásio dos Quantificadores. Fale com o rival para começar.")
		"rival_predio":
			await _gym_predio()
		"treinador_predio":
			await _treinador(GameState.Step.GYM2, "Bem-vinda ao ginásio das Âncoras. Fale com o rival para começar.")
		"vilao":
			await _final()
		"avo_chico_fim", "avo_rita_fim":
			await _say(_name_of(id), "Estamos muito orgulhosos de você, minha filha. O campus está seguro!")
		"bibliotecaria":
			await _say("Bibliotecária", "Bem-vinda à Biblioteca Central! Cada estante ensina um conteúdo de regex.")
			await _say("Bibliotecária", "Cada estante guarda um livro. Fique de frente para ela e aperte ENTER para ler. Comece pela primeira, aqui à esquerda: O que é uma regex.")
			await _say("Bibliotecária", "Depois de ler, você pode fazer os exercícios do livro. Eles não valem pontos: são para você conferir o que aprendeu.")
	_finish()

func _on_enter_interior(iid: String) -> void:
	if busy:
		return
	if iid == "cc" and GameState.step == GameState.Step.START:
		busy = true
		await _vo_chico()
		_finish()
	elif iid == "medicina" and GameState.step == GameState.Step.GYM3:
		busy = true
		await _final()
		_finish()

func _name_of(id: String) -> String:
	if id.begins_with("avo_chico") or id == "vo_chico":
		return "Vô Chico"
	if id.begins_with("avo_rita") or id == "vo_rita":
		return "Vó Rita"
	return ""

func _say(speaker: String, text: String) -> void:
	await DialogueBox.say(speaker, text)

# Estante da biblioteca: um livro (leitura em tela cheia) e, depois, exercícios
# de múltipla escolha, registrados na telemetria com o tipo "estudo".
func _study(shelf: Dictionary) -> void:
	busy = true
	var title: String = shelf.title
	await BookReader.read(title, shelf.pages)
	var exercises: Array = shelf.get("exercises", [])
	while true:
		var options := ["Fazer os %d exercícios" % exercises.size(), "Ler de novo", "Sair"]
		var pick := await DialogueBox.choose(title, "E agora? Que tal testar o que você leu?", options)
		if pick == 0:
			await _exercises(shelf, exercises)
		elif pick == 1:
			await BookReader.read(title, shelf.pages)
		else:
			break
	_finish()

func _exercises(shelf: Dictionary, exercises: Array) -> void:
	var right := 0
	for i in exercises.size():
		var ex: Dictionary = exercises[i]
		var started := Time.get_ticks_msec()
		var pick := await DialogueBox.choose("Exercício %d de %d" % [i + 1, exercises.size()], _question(ex), ex.options)
		if pick < 0:
			return
		var ok: bool = pick == int(ex.answer)
		if ok:
			right += 1
		_log_study(shelf, i, ex, str(ex.options[pick]), ok, (Time.get_ticks_msec() - started) / 1000.0)
		var head: String = "Isso mesmo! " if ok else "Ainda não: a resposta é %s. " % ex.options[int(ex.answer)]
		await _say("Exercício %d de %d" % [i + 1, exercises.size()], head + ex.why)
	var end := "Você acertou %d de %d." % [right, exercises.size()]
	if right == exercises.size():
		end += " Excelente, este conteúdo está dominado!"
	else:
		end += " Releia o livro e tente de novo quando quiser."
	await _say(shelf.title, end)

func _question(ex: Dictionary) -> String:
	if ex.has("question"):
		return ex.question
	var whole: bool = ex.mode == "full"
	if ex.kind == "regex":
		return "Qual regex aceita %s e rejeita %s?%s" % [
			", ".join(ex.accepted), ", ".join(ex.rejected),
			" (texto inteiro)" if whole else " (busca na linha)"]
	if whole:
		return "Qual texto casa por inteiro com  %s ?" % ex.pattern
	return "Em qual linha a busca por  %s  encontra algo?" % ex.pattern

func _log_study(shelf: Dictionary, i: int, ex: Dictionary, answer: String, ok: bool, seconds: float) -> void:
	var data := {
		"battle_id": "biblioteca_%s_%d" % [shelf.id, i + 1],
		"kind": "estudo",
		"group": shelf.group,
		"level": "",
	}
	if ex.kind == "regex":
		var acc: Array[String] = []
		acc.assign(ex.accepted)
		var rej: Array[String] = []
		rej.assign(ex.rejected)
		data["defense_solution"] = ex.options[int(ex.answer)]
		data["defense_accepted"] = acc
		data["defense_rejected"] = rej
		Telemetry.log_attempt(data, "defense", answer, ok, seconds)
	else:
		data["attack_regex"] = ex.get("pattern", ex.get("question", ""))
		Telemetry.log_attempt(data, "attack", answer, ok, seconds)

# Batalha roteirizada. Retorna true se a jogadora venceu.
func _battle(id: String) -> bool:
	if GameState.completed.has(id):
		return true
	sm().transition_to_battle("res://battle_scene.tscn", GameState.enemy_data_for(id))
	var result = await GameState.battle_finished
	await sm().overworld_ready
	await get_tree().create_timer(0.4).timeout
	return result[1]

func _battles(ids: Array) -> bool:
	for id in ids:
		if not await _battle(id):
			return false
	return true

# ---------------------------------------------------------------
# Roteiros
# ---------------------------------------------------------------

func intro() -> void:
	busy = true
	await get_tree().create_timer(0.6).timeout
	await _say("Mini me", "QUÊ? Que lugar é esse?? Como eu vim parar aqui??? TEM ALGUÉM AÍ??")
	await _say("Mini me", "Calma... acho que conheço esse lugar. É o Bloco de Ciência da Computação da UNIFAP!")
	await _say("", "Setas: andar.  ENTER: conversar e confirmar.  ESC: menu (Grimório, Missão, Salvar).")
	_finish()

func _vo_chico() -> void:
	var S := GameState.Step
	if GameState.step == S.START:
		await _say("Mini me", "Oi, tudo bem? Você pode me ajudar? Sou nova aqui e estou um pouco... quer dizer, muito perdida.")
		await _say("Mini me", "VÔ CHICO??? Como o senhor está aqui? Como eu vim parar aqui???")
		await _say("Vô Chico", "Oi, minha filha! Se acalme, vou explicar tudo pra você. Sente-se aqui.")
		await _say("Vô Chico", "Era uma vez, em um mundo onde ciência e magia caminhavam lado a lado, dois magos estudiosos, também conhecidos como neurologistas, fascinados pela comunicação quase mágica dos neurônios.")
		await _say("Vô Chico", "Eles descobriram que os impulsos dos neurônios obedeciam a um raciocínio encantado, muito parecido com a lógica proposicional: feitiços com respostas verdadeiras ou falsas.")
		await _say("Vô Chico", "Registraram tudo em um pergaminho encantado. Séculos depois, um professor de Matemágica o encontrou e passou a observar criaturas curiosas: os Regexmons, seres que habitam padrões de linguagem.")
		await _say("Vô Chico", "Ele percebeu que podia prever o comportamento dos Regexmons com aquela lógica. Assim nasceram os conjuntos regulares, a base das expressões regulares: as regex!")
		await _say("Mini me", "Isso é surreal, vô! É encantador também... mas por que eu estou aqui?")
		await _say("Vô Chico", "Eu e sua avó fomos grandes mestres de Regex e guardiões desta Universidade. Com o tempo enfraquecemos, e os Regexmons passaram a usar essa magia para o mal.")
		await _say("Vô Chico", "Escolhemos você para continuar o nosso legado. Você aceita essa missão?")
		await _say("Mini me", "Que honra mais maluca e admirável, vô! Aceito carregar o legado de vocês e vou me tornar a maior mestre de Regex!")
		await _say("Vô Chico", "Expressão regular é um método formal de especificar um padrão de texto. Ela junta símbolos e caracteres em uma regra, e a regra diz se um texto casa com ela.")
		await _say("Vô Chico", "Os símbolos se dividem em grupos: representantes, quantificadores, âncoras e outros. Por enquanto vou falar só dos Representantes, que representam um caractere:")
		await _say("Vô Chico", ". (ponto): casa qualquer caractere.\n[...] (lista): casa um dos caracteres listados.\n[^...] (lista negada): casa qualquer um, menos os listados.")
		await _say("Vô Chico", "Vá ao campo de futebol, aqui ao lado, e pegue a luz brilhante. Ela vai lhe dar seus primeiros símbolos. Boa sorte, minha filha, contamos com você!")
		GameState.advance_to(S.MET_CHICO)
	elif GameState.step == S.MET_CHICO:
		await _say("Vô Chico", "A luz brilhante está no campo de futebol, aqui do lado do bloco!")
	else:
		await _say("Vô Chico", "Estou orgulhoso, minha filha. " + GameState.objective())

func _faisca() -> void:
	await _say("", "Você encontrou a luz brilhante!")
	GameState.unlock("rep", [])
	await _say("", "Você obteve os símbolos dos REPRESENTANTES:   .   [ ]   [^ ]\nConsulte no menu: ESC > Grimório.")
	GameState.advance_to(GameState.Step.GOT_REP)
	await _say("", "Ao longe, uma luz pisca no Bloco de Artes (DEPLA)...")

func _vo_rita() -> void:
	var S := GameState.Step
	if GameState.step == S.GOT_REP:
		if not GameState.flag("rita_aula"):
			await _say("Mini me", "Vó Rita?? A senhora também está aqui? Tinha uma luz brilhando aqui, a senhora viu?")
			await _say("Vó Rita", "Era eu tentando chamar sua atenção com uma lanterna! Vi que você pegou os símbolos no campo de futebol.")
			await _say("Mini me", "O vô Chico explicou os símbolos, mas como vou lutar contra os Regexmons assim?")
			await _say("Vó Rita", "Vamos por partes. Primeiro você precisa aprender a ler uma regex. Pense nela como uma dança...")
			await _say("Vó Rita", "Primeiro os limites: âncoras como ^ (começo) e $ (fim) dizem onde o feitiço começa e termina.")
			await _say("Vó Rita", "Depois, quem participa da dança: ponto, listas e listas negadas mostram quais caracteres podem aparecer.")
			await _say("Vó Rita", "Em seguida, o ritmo: quantificadores como *, + e {n,m} dizem quantas vezes algo se repete. Por fim, os pares: ( ) cria grupos e | oferece caminhos alternativos.")
			await _say("Vó Rita", "Cada batalha tem dois turnos. No ATAQUE, digite uma string que case com o feitiço do Regexmon. Na DEFESA, escreva uma regex que aceite as strings de 'Aceita' e rejeite as de 'Rejeita'.")
			await _say("Vó Rita", "Você pode errar 3 vezes por batalha. Vamos para a sua primeira batalha!")
			GameState.set_flag("rita_aula")
		else:
			await _say("Vó Rita", "Vamos tentar de novo? Leia o feitiço com calma.")
		if not await _battle("treino"):
			await _say("Vó Rita", "Não desanime! Fale comigo de novo para tentar outra vez.")
			return
		await _say("Vó Rita", "Muito bem, minha filha! Agora treine na grama alta do campus. Os Regexmons de lá vão testar suas listas.")
		GameState.unlock("rep", ["grama_lista", "grama_lista_negada"])
		await _say("Vó Rita", "Quando estiver pronta, desafie o rival na Quadra Poliesportiva.")
		await _say("Vó Rita", "E se quiser estudar com calma, a Biblioteca Central fica no prédio amarelo ao lado da Reitoria. Cada estante ensina um conteúdo.")
		GameState.advance_to(S.TRAINED)
	else:
		await _say("Vó Rita", GameState.objective())

func _treinador(min_step: int, text: String) -> void:
	if GameState.step > min_step:
		await _say("Treinador", "Você já venceu este ginásio. " + GameState.objective())
	else:
		await _say("Treinador", text)

# O rival só aceita o desafio com os requisitos do ginásio cumpridos
# (encontros roteirizados da grama e domínio mínimo, ver GameState.GYM_REQUIREMENTS).
func _need_grass(speaker: String, gym: String) -> bool:
	var miss := GameState.missing_for(gym)
	if miss.is_empty():
		return false
	await _say(speaker, "Ainda está verde! Treine na grama alta. Falta: %s. Acertar de primeira dá mais experiência." % ", ".join(miss))
	return true

func _gym_quadra() -> void:
	var S := GameState.Step
	if GameState.step > S.TRAINED:
		await _say("Rival", "Ok, você venceu... mas não vai ser sempre!")
		return
	if await _need_grass("Rival", "quadra"):
		return
	await _say("Rival", "Veremos se você sabe mesmo usar os representantes. Prepare-se!")
	if not await _battles(["ginasio1_1", "ginasio1_2"]):
		await _say("Rival", "HA! Volte quando estiver pronta.")
		return
	await _say("Rival", "Eu acreditava que minha lista era inquebrável... mas você a decifrou com facilidade. Parabéns pela vitória.")
	await _say("Treinador", "Excelente trabalho, Mini me! Você dominou o poder dos representantes. Como reconhecimento, receba os símbolos dos QUANTIFICADORES:   ?   *   +   {n,m}")
	GameState.unlock("quant", ["grama_opcional", "grama_asterisco", "grama_mais", "grama_chaves"])
	await _say("Treinador", "Treine os quantificadores na grama alta. O próximo ginásio fica no RU.")
	GameState.advance_to(S.GYM1)

func _gym_ru() -> void:
	var S := GameState.Step
	if GameState.step > S.GYM1:
		await _say("Rival", "Ok, você venceu dessa vez... mas não vai ser sempre!")
		return
	if await _need_grass("Rival", "ru"):
		return
	await _say("Rival", "Parabéns por chegar até aqui, mas daqui você não passa: meus padrões podem se repetir infinitamente!")
	if not await _battles(["ginasio2_1", "ginasio2_2", "ginasio2_3"]):
		await _say("Rival", "Repetição é comigo! Volte quando estiver pronta.")
		return
	await _say("Rival", "Ok, você venceu dessa vez... mas não vai ser sempre!")
	await _say("Treinador", "Parabéns, Mini me! Você controla repetições com maestria. Agora desbloqueia os símbolos das ÂNCORAS:   ^   $   \\b")
	GameState.unlock("anchor", ["grama_circunflexo", "grama_cifrao", "grama_borda"])
	await _say("Treinador", "Os próximos desafios exigem marcar com precisão o início e o fim de cada padrão. O ginásio das âncoras fica no prédio de Engenharia, de telhado azul.")
	GameState.advance_to(S.GYM2)

func _gym_predio() -> void:
	var S := GameState.Step
	if GameState.step > S.GYM2:
		await _say("Rival", "Minhas âncoras... ainda não acredito.")
		return
	if await _need_grass("Rival", "predio"):
		return
	await _say("Rival", "Ah... você chegou até aqui, Mini me. Mas eu controlo o início e o fim de tudo: nada começa sem minha aprovação e nada termina sem minha marca! Prepare-se!")
	if not await _battles(["ginasio3_1", "ginasio3_2", "ginasio3_3"]):
		await _say("Rival", "O começo e o fim decidiram seu destino! Volte quando estiver pronta.")
		return
	await _say("Rival", "Naaaão, minhas âncoras... foram arrancadas pelo seu poder! Você é muito esperta. Infelizmente tenho que dizer: parabéns!")
	await _say("Treinador", "Parabéns, Mini me! Você conquistou todos os ginásios. A batalha final reunirá todo o poder dos padrões que você enfrentou. Dê o seu melhor!")
	await _say("", "Ao caminhar para a saída, seus avós aparecem...")
	await _say("Vô Chico", "Parabéns, minha filha, você já tem nos dado muito orgulho! Nosso legado está vivo em você!")
	await _say("Vó Rita", "Para a batalha final, leve também os últimos símbolos: \\ (escape), | (ou) e ( ) (grupo). Veja no Grimório.")
	GameState.unlock("outros", [])
	await _say("Vó Rita", "Agora vá ao Bloco de Medicina e vença sua batalha final. Acreditamos em você!")
	GameState.advance_to(S.GYM3)

func _final() -> void:
	if GameState.step >= GameState.Step.FINISHED:
		return
	if not GameState.flag("vilao_intro"):
		await _say("Vilão", "Então você finalmente chegou... Todos os ginásios foram só um aquecimento. Agora enfrentará meu verdadeiro poder!")
		await _say("Vilão", "Eu domino cada padrão, cada repetição... Seus queridos avós falharam. Pelo visto seu legado é esse: falhar! Vamos acabar logo com isso!")
		GameState.set_flag("vilao_intro")
	else:
		await _say("Vilão", "Voltou para falhar de novo?")
	if not await _battles(["final_1", "final_2", "final_3"]):
		await _say("Vilão", "HAHAHA! Fale comigo quando tiver coragem de novo.")
		return
	await _say("Vilão", "Nãaaao... como você conseguiu me derrotar? Eu dominava cada padrão, cada linha, cada repetição! Você pode ter ganhado hoje, mas quem sabe no futuro...")
	await _say("", "O vilão desaparece.")
	GameState.advance_to(GameState.Step.FINISHED)
	await _say("Vô Chico", "Minha filha! Você conseguiu!")
	await _say("Vó Rita", "Sabíamos que você era capaz. Venha cá, nos dê um abraço!")
	await _say("", "E assim, Mini me alcança o fim de sua jornada no mundo do Regex, carregando com bravura o legado da sua família.")
	await _say("", "Com garra, determinação e coragem, ela protegeu o campus e mostrou que o esforço de seus avós nunca será esquecido. Agora, em paz, eles podem descansar tranquilos.")
	await _say("", "FIM\nObrigado por jogar RegexMon! Você pode continuar treinando na grama alta.")

# ---------------------------------------------------------------
# Menu
# ---------------------------------------------------------------

func show_grimorio() -> void:
	busy = true
	await Grimorio.open()
	_finish()

func show_objective() -> void:
	_run_text("Missão", GameState.objective())

# Atalho de teste (F9, só em builds de debug): leva a jogadora ao próximo objetivo.
func debug_teleport() -> void:
	if not can_interact():
		return
	var target := GameState.objective_target()
	var player = get_tree().get_first_node_in_group("player")
	if sm().current_map_path() == GameState.MAP_TOWN and player:
		player.player_spawn(target, Vector2(0, -1))
	else:
		sm().transition_to_scene(GameState.MAP_TOWN, target, Vector2(0, -1))
	DialogueBox.toast("[teste] " + GameState.objective().left(40))
