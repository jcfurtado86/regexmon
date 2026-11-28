extends Node
# Gerador procedural de padrões para os encontros na grama.
# Os níveis seguem a progressão pedagógica do TCC:
#   1 = representantes (literais, ., [lista], [^lista negada], [a-f])
#   2 = + quantificadores (? * + {n} {n,m})
#   3 = + âncoras (^ $ \b)
# Grupos, alternância e escapes ficam fora: são o 4º grupo ("outros"),
# previsto como trabalho futuro.

const MAX_LEVEL := 3

var rng := RandomNumberGenerator.new()

func _ready():
	rng.randomize()

# Padrão para o turno de ataque: nunca casa com a string vazia,
# senão qualquer resposta venceria (a validação do ataque é por busca).
func generate_attack(level: int, difficulty := 1) -> String:
	for i in 50:
		var p := generate_regex(level, difficulty)
		var r := RegEx.new()
		if r.compile(p) == OK and r.search("") == null:
			return p
	return "[a-z]"

# difficulty = domínio da jogadora no grupo (1 a 5): mais peças e mais
# quantificadores conforme ela evolui.
func generate_regex(level: int, difficulty := 1) -> String:
	level = clampi(level, 1, MAX_LEVEL)
	difficulty = clampi(difficulty, 1, 5)
	var segments: Array[String] = []
	var max_pieces := 2 + (1 if difficulty >= 2 else 0) + (1 if difficulty >= 4 else 0)
	var count := rng.randi_range(2, max_pieces)
	var quant_chance := 0.3 + 0.1 * difficulty
	for i in count:
		var seg := _representative()
		if level >= 2 and rng.randf() < quant_chance:
			seg += _quantifier(difficulty)
		segments.append(seg)
	# Garante ao menos um quantificador quando o nível é dos quantificadores ou acima.
	if level >= 2 and not "".join(segments).contains("?") and not "".join(segments).contains("*") \
			and not "".join(segments).contains("+") and not "".join(segments).contains("{"):
		segments[rng.randi_range(0, segments.size() - 1)] += _quantifier(difficulty)

	var body := "".join(segments)
	if level >= 3:
		match rng.randi_range(0, 3):
			0:
				body = "^" + body
			1:
				body = body + "$"
			2:
				body = "^" + body + "$"
			3:
				body = "\\b" + body + "\\b"
	return body

# Nome do Regexmon selvagem: um único representante + "mon" (cabe na caixa de nome).
func short_name() -> String:
	var piece := _representative()
	if piece.length() > 6:
		piece = _literal()
	return piece + "mon"

func _representative() -> String:
	match rng.randi_range(0, 5):
		0, 1:
			return _literal()
		2:
			return "."
		3:
			return _list()
		4:
			return _range()
		_:
			return _negated()

func _literal() -> String:
	var s := ""
	for i in rng.randi_range(1, 2):
		s += char(rng.randi_range(97, 122))
	return s

func _list() -> String:
	var pool := "abcdeilmnorstu0123456789"
	var picked := ""
	while picked.length() < rng.randi_range(2, 3):
		var c := pool[rng.randi_range(0, pool.length() - 1)]
		if not picked.contains(c):
			picked += c
	return "[" + picked + "]"

func _range() -> String:
	if rng.randf() < 0.5:
		var a := rng.randi_range(0, 6)
		return "[%d-%d]" % [a, rng.randi_range(a + 1, 9)]
	var start := rng.randi_range(97, 115)
	return "[" + char(start) + "-" + char(rng.randi_range(start + 2, mini(start + 8, 122))) + "]"

func _negated() -> String:
	var pool := ["a", "e", "i", "o", "u", "0", "1", "2"]
	pool.shuffle()
	return "[^" + "".join(pool.slice(0, rng.randi_range(2, 4))) + "]"

func _quantifier(difficulty := 1) -> String:
	# Nos primeiros níveis, só os quantificadores mais simples.
	var top := 2 if difficulty <= 1 else 4
	match rng.randi_range(0, top):
		0:
			return "?"
		1:
			return "*"
		2:
			return "+"
		3:
			return "{%d}" % rng.randi_range(2, 3)
		_:
			var lo := rng.randi_range(1, 2)
			return "{%d,%d}" % [lo, lo + rng.randi_range(1, 2)]
