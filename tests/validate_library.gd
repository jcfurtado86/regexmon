extends SceneTree

# Dados no idioma do teste (REGEXMON_LANG; padrão: português). Scripts -s não têm autoloads.
const I18N := preload("res://scripts/autoload/I18n.gd")
var LANG := OS.get_environment("REGEXMON_LANG") if OS.get_environment("REGEXMON_LANG") != "" else "pt_BR"
# Validação dos livros da biblioteca (data/biblioteca.json) e dos exercícios da
# Trilha dos Laboratórios e das missões (data/missoes.json).
# Uso: godot --headless --path . -s res://tests/validate_library.gd
#
# Para cada estante: o livro tem páginas e há exercícios. Em cada exercício,
# exatamente uma opção é correta, e é a marcada em "answer":
#  - "string": a opção casa com "pattern" (no modo do exercício);
#  - "regex":  a opção aceita todas as "accepted" e rejeita todas as "rejected";
#  - "plain":  pergunta livre; só confere que a resposta existe.

var failures := 0

func _initialize():
	var data = JSON.parse_string(FileAccess.get_file_as_string(I18N.data_path("biblioteca.json", LANG)))
	var shelves: Array = data.estantes
	var count := 0
	for s in shelves:
		if (s.pages as Array).is_empty():
			_fail(s.id, "livro sem páginas")
		if (s.get("exercises", []) as Array).is_empty():
			_fail(s.id, "estante sem exercícios")
		for i in s.exercises.size():
			count += 1
			_check("%s #%d" % [s.id, i + 1], s.exercises[i])
	# Trilha dos Laboratórios e missões opcionais (data/missoes.json), mesmo formato.
	var mis = JSON.parse_string(FileAccess.get_file_as_string(I18N.data_path("missoes.json", LANG)))
	var items: Array = mis.labs + mis.missions
	for it in items:
		if (it.get("exercises", []) as Array).is_empty():
			_fail(it.id, "sem exercícios")
		for i in it.exercises.size():
			count += 1
			_check("%s #%d" % [it.id, i + 1], it.exercises[i])
	print("\n%d estantes, %d itens da trilha e missões, %d exercícios verificados, %d falha(s)." % [shelves.size(), items.size(), count, failures])
	quit(1 if failures > 0 else 0)

func _fail(id: String, msg: String) -> void:
	failures += 1
	print("FALHA [%s] %s" % [id, msg])

func _compile(pattern: String, mode: String) -> RegEx:
	var re := RegEx.new()
	var full: String = pattern if mode == "search" else "^(?:" + pattern + ")$"
	return re if re.compile(full) == OK else null

func _check(id: String, ex: Dictionary) -> void:
	var answer := int(ex.answer)
	if answer < 0 or answer >= ex.options.size():
		_fail(id, "resposta fora das opções")
		return
	if ex.kind == "plain":
		print("ok [%s] (pergunta livre)" % id)
		return
	var hits := []
	for i in ex.options.size():
		var ok := false
		if ex.kind == "string":
			var re := _compile(ex.pattern, ex.mode)
			if re == null:
				_fail(id, "padrão não compila: " + ex.pattern)
				return
			ok = re.search(ex.options[i]) != null
		else:
			var re := _compile(ex.options[i], ex.mode)
			if re != null:
				ok = true
				for a in ex.accepted:
					ok = ok and re.search(a) != null
				for r in ex.rejected:
					ok = ok and re.search(r) == null
		if ok:
			hits.append(i)
	if hits != [answer]:
		_fail(id, "opções corretas: %s (marcada: %d)" % [hits, answer])
	else:
		print("ok [%s]" % id)
