extends SceneTree

# Dados no idioma do teste (REGEXMON_LANG; padrão: português). Scripts -s não têm autoloads.
const I18N := preload("res://scripts/autoload/I18n.gd")
var LANG := OS.get_environment("REGEXMON_LANG") if OS.get_environment("REGEXMON_LANG") != "" else "pt_BR"
# Validação interna dos desafios roteirizados (seção 4.3 do TCC).
# Uso: godot --headless --path . -s res://tests/validate_challenges.gd
#
# Para cada desafio verifica:
#  1. o padrão de ataque compila, aceita os exemplos e não casa com a string vazia
#     (senão qualquer resposta venceria o turno);
#  2. a solução da defesa aceita todas as strings aceitas e rejeita as rejeitadas,
#     no mesmo modo do jogo (completo em rep/quant, busca em anchor/final);
#  2b. no grupo das âncoras, a solução sem ^, $ e \b falha: as âncoras são necessárias;
#  3. ataque e solução só usam construtos liberados até aquela etapa;
#  4. a solução cabe no campo de digitação.

const MAX_CHARS := 60

const ALLOWED := {
	"rep": [],
	"quant": ["quant"],
	"anchor": ["quant", "anchor"],
	"final": ["quant", "anchor", "group", "alt", "escape"],
}

var failures := 0

func _initialize():
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(I18N.data_path("challenges.json", LANG)))
	var count := 0
	for id in data.keys():
		if id.begins_with("_"):
			continue
		count += 1
		_check(id, data[id])
	print("\n%d desafios verificados, %d falha(s)." % [count, failures])
	quit(1 if failures > 0 else 0)

func _fail(id: String, msg: String) -> void:
	failures += 1
	print("FALHA [%s] %s" % [id, msg])

func _check(id: String, c: Dictionary) -> void:
	var atk := RegEx.new()
	if atk.compile(c.attack_regex) != OK:
		_fail(id, "ataque não compila: " + c.attack_regex)
		return
	if atk.search("") != null:
		_fail(id, "ataque casa com string vazia (qualquer resposta venceria): " + c.attack_regex)
	for ex in c.attack_examples:
		if atk.search(ex) == null:
			_fail(id, "exemplo de ataque não casa: %s ~ %s" % [ex, c.attack_regex])

	var mode := "search" if c.group in ["anchor", "final"] else "full"
	var sol := RegEx.new()
	if sol.compile(c.solution if mode == "search" else "^(?:" + c.solution + ")$") != OK:
		_fail(id, "solução não compila: " + c.solution)
		return
	for s in c.accepted:
		if sol.search(s) == null:
			_fail(id, "solução %s não aceita '%s'" % [c.solution, s])
	for s in c.rejected:
		if s == "":
			_fail(id, "string rejeitada vazia não aparece na tela")
		if sol.search(s) != null:
			_fail(id, "solução %s aceita a rejeitada '%s'" % [c.solution, s])
	if c.group == "anchor":
		# Remove só as âncoras (o ^ de uma lista negada [^...] continua).
		var bare: String = c.solution.replace("\\b", "").trim_prefix("^").trim_suffix("$")
		var b := RegEx.new()
		b.compile(bare)
		var still_ok := true
		for s2 in c.accepted:
			if b.search(s2) == null: still_ok = false
		for s2 in c.rejected:
			if b.search(s2) != null: still_ok = false
		if still_ok:
			_fail(id, "as âncoras não fazem diferença: '%s' também resolve" % bare)
	if c.solution.length() > MAX_CHARS:
		_fail(id, "solução maior que o campo (%d)" % c.solution.length())

	var allowed: Array = ALLOWED[c.group]
	for pat in [c.attack_regex, c.solution]:
		for feat in features(pat):
			if not allowed.has(feat):
				_fail(id, "usa '%s' fora da etapa '%s': %s" % [feat, c.group, pat])

# Lista os grupos de construtos usados fora de listas [...].
static func features(p: String) -> Array:
	var out := []
	var i := 0
	while i < p.length():
		var ch := p[i]
		if ch == "[":
			var end := p.find("]", i + 2)
			i = end + 1
			continue
		if ch == "\\":
			var nx := p[i + 1] if i + 1 < p.length() else ""
			out.append("anchor" if nx in ["b", "B"] else "escape")
			i += 2
			continue
		match ch:
			"?", "*", "+", "{":
				out.append("quant")
			"^", "$":
				out.append("anchor")
			"(", ")":
				out.append("group")
			"|":
				out.append("alt")
		if ch == "{":
			i = p.find("}", i)
		i += 1
	return out
