extends Node
# Gera o desafio do turno de defesa: uma regex-solução oculta, strings que ela
# aceita e strings que ela rejeita.
#
# Modos de validação (iguais ao RegexValidator):
#   "full"   - a regex precisa casar a string inteira (representantes e quantificadores);
#   "search" - basta casar em algum ponto (âncoras): aí ^, $ e \b fazem diferença.
#
# As rejeitadas são "quase acertos": cada uma quebra um único construto da
# solução (troca o caractere de uma lista, estoura um quantificador, põe um
# caractere antes de um ^...), para exigir atenção ao que o nível ensina.

const ACCEPTED_COUNT: int = 3
const REJECTED_COUNT: int = 3
const MAX_ATTEMPTS: int = 200

# Só minúsculas e dígitos: maiúsculas sorteadas confundiam mais do que ensinavam.
const ANY_POOL := "abcdefghijklmnopqrstuvwxyz0123456789"

var _p: String = ""
var _i: int = 0

func generate_defense_challenge(league_id: int, mode := "full", difficulty := 1) -> Dictionary:
	# Tenta alguns padrões até obter um desafio com pelo menos 2 aceitas e 2 rejeitadas.
	var best := {}
	for i in 10:
		var c := _generate_once(league_id, mode, difficulty)
		if best.is_empty() or c.accepted.size() + c.rejected.size() > best.accepted.size() + best.rejected.size():
			best = c
		if c.accepted.size() >= 2 and c.rejected.size() >= 2:
			return c
	return best

func _generate_once(league_id: int, mode: String, difficulty: int) -> Dictionary:
	var solution_regex: String = RegexGenerator.generate_regex(league_id, difficulty)
	var rx := compile_for(solution_regex, mode)

	var accepted: Array[String] = []
	var attempts := 0
	while accepted.size() < ACCEPTED_COUNT and attempts < MAX_ATTEMPTS:
		attempts += 1
		var s := _sample(solution_regex)
		if s != "" and not accepted.has(s) and rx.search(s) != null:
			accepted.append(s)

	var rejected: Array[String] = near_misses(solution_regex, rx, accepted, REJECTED_COUNT)
	return {
		"solution_regex": solution_regex,
		"accepted": accepted,
		"rejected": rejected,
		"mode": mode,
	}

static func compile_for(pattern: String, mode: String) -> RegEx:
	var rx := RegEx.new()
	rx.compile(pattern if mode == "search" else "^(?:" + pattern + ")$")
	return rx

# ----------------------------------------------------
# Rejeitadas por "quase acerto"
# ----------------------------------------------------

func near_misses(pattern: String, rx: RegEx, accepted: Array[String], count: int) -> Array[String]:
	var results: Array[String] = []
	var tokens := _tokenize(pattern)
	var variants: Array[String] = []
	for i in tokens.size():
		for v in _break_token(tokens, i):
			variants.append(v)
	variants.shuffle()

	# Uma rejeitada por construto quebrado, variando os construtos.
	for v in variants:
		if results.size() >= count:
			break
		for k in 6:
			var cand := _sample(v)
			if _valid_rejected(cand, rx, accepted, results):
				results.append(cand)
				break

	# Complemento com mutações simples, se faltar.
	var attempts := 0
	while results.size() < count and attempts < MAX_ATTEMPTS and not accepted.is_empty():
		attempts += 1
		var cand := _mutate_string(accepted.pick_random())
		if _valid_rejected(cand, rx, accepted, results):
			results.append(cand)
	return results

func _valid_rejected(s: String, rx: RegEx, accepted: Array[String], results: Array[String]) -> bool:
	return s != "" and not accepted.has(s) and not results.has(s) and rx.search(s) == null

# Divide um padrão plano (sem grupos) em átomos com seus quantificadores.
func _tokenize(p: String) -> Array:
	var out := []
	var i := 0
	while i < p.length():
		var atom := ""
		var c := p[i]
		if c == "[":
			var end := p.find("]", i + 2)
			atom = p.substr(i, end - i + 1)
			i = end + 1
		elif c == "\\":
			atom = p.substr(i, 2)
			i += 2
		else:
			atom = c
			i += 1
		var quant := ""
		if i < p.length() and p[i] in ["?", "*", "+"]:
			quant = p[i]
			i += 1
		elif i < p.length() and p[i] == "{":
			var end2 := p.find("}", i)
			quant = p.substr(i, end2 - i + 1)
			i = end2 + 1
		out.append({"atom": atom, "quant": quant})
	return out

func _join(tokens: Array) -> String:
	var s := ""
	for t in tokens:
		s += t.atom + t.quant
	return s

# Variações do padrão que quebram só o token i.
func _break_token(tokens: Array, i: int) -> Array[String]:
	var out: Array[String] = []
	var t: Dictionary = tokens[i]
	var a: String = t.atom
	var q: String = t.quant

	var with_atom := func(new_atom: String, new_quant: String) -> String:
		var copy := tokens.duplicate(true)
		copy[i] = {"atom": new_atom, "quant": new_quant}
		return _join(copy)

	# Âncoras: algo antes do ^, depois do $, colado no \b.
	if a == "^":
		var copy := tokens.duplicate(true)
		copy[i] = {"atom": "", "quant": ""}
		out.append("[a-z0-9]" + _join(copy))
		return out
	if a == "$":
		var copy2 := tokens.duplicate(true)
		copy2[i] = {"atom": "", "quant": ""}
		out.append(_join(copy2) + "[a-z0-9]")
		return out
	if a == "\\b":
		out.append(with_atom.call("[a-z0-9]", ""))
		return out

	# Quantificadores: uma repetição além do limite, ou nenhuma quando é obrigatória.
	if q.begins_with("{"):
		var nums := q.substr(1, q.length() - 2).split(",")
		var hi := int(nums[-1]) if nums[-1] != "" else int(nums[0])
		out.append(with_atom.call(a, "{%d}" % (hi + 1)))
		if int(nums[0]) > 0:
			out.append(with_atom.call(a, "{%d}" % (int(nums[0]) - 1)))
	elif q == "?":
		out.append(with_atom.call(a, "{2}"))
	elif q == "+":
		out.append(with_atom.call(a, "{0}"))

	# Representantes: um caractere fora do que o átomo aceita.
	if a.begins_with("[^"):
		out.append(with_atom.call("[" + a.substr(2), q))
	elif a.begins_with("["):
		out.append(with_atom.call("[^" + a.substr(1), q))
	elif a == ".":
		out.append(with_atom.call("", ""))
	elif a.length() == 1:
		out.append(with_atom.call("[^" + a + "]", q))
	return out

# ----------------------------------------------------
# Amostrador: gera uma string que casa com o padrão.
# Suporta literais, ., [..], [^..], escapes, grupos (..|..),
# âncoras (^ $ \b) e quantificadores (* + ? {n} {n,} {n,m}).
# ----------------------------------------------------

func _sample(pattern: String) -> String:
	_p = pattern
	_i = 0
	return _sample_alternation()

func _sample_alternation() -> String:
	var options: Array[String] = [_sample_sequence()]
	while _i < _p.length() and _p[_i] == "|":
		_i += 1
		options.append(_sample_sequence())
	return options.pick_random()

func _sample_sequence() -> String:
	var out := ""
	while _i < _p.length() and _p[_i] != "|" and _p[_i] != ")":
		var atom_start := _i
		# Amostra o átomo uma vez para descobrir onde ele termina; cada
		# repetição extra do quantificador volta ao início e reamostra.
		var first := _sample_atom()
		var count := _read_quantifier()
		var after_quant := _i
		for k in range(count):
			if k == 0:
				out += first
			else:
				_i = atom_start
				out += _sample_atom()
		_i = after_quant
	return out

func _sample_atom() -> String:
	var c := _p[_i]
	match c:
		"(":
			_i += 1
			if _p.substr(_i, 2) == "?:":
				_i += 2
			var inner := _sample_alternation()
			if _i < _p.length() and _p[_i] == ")":
				_i += 1
			return inner
		"[":
			var end := _p.find("]", _i + 2)
			if end == -1:
				_i = _p.length()
				return ""
			var content := _p.substr(_i + 1, end - _i - 1)
			_i = end + 1
			return _sample_class(content)
		"\\":
			var token := _p.substr(_i, 2)
			_i += 2
			return _sample_escape(token)
		"^", "$":
			_i += 1
			return ""
		".":
			_i += 1
			return ANY_POOL[randi() % ANY_POOL.length()]
	_i += 1
	return c

func _read_quantifier() -> int:
	if _i >= _p.length():
		return 1
	match _p[_i]:
		"*":
			_i += 1
			return randi_range(0, 3)
		"+":
			_i += 1
			return randi_range(1, 3)
		"?":
			_i += 1
			return randi_range(0, 1)
		"{":
			var end := _p.find("}", _i)
			if end == -1:
				return 1
			var parts := _p.substr(_i + 1, end - _i - 1).split(",")
			_i = end + 1
			var lo := int(parts[0])
			if parts.size() == 1:
				return lo
			var hi := lo + 3 if parts[1].strip_edges() == "" else int(parts[1])
			return randi_range(lo, hi)
	return 1

func _sample_class(content: String) -> String:
	var negated := content.begins_with("^")
	if negated:
		content = content.substr(1)
	var chars := _expand_class(content)
	if not negated:
		return chars.pick_random() if not chars.is_empty() else "a"
	var allowed: Array[String] = []
	for ch in ANY_POOL:
		if not chars.has(ch):
			allowed.append(ch)
	return allowed.pick_random() if not allowed.is_empty() else "#"

func _expand_class(content: String) -> Array[String]:
	var chars: Array[String] = []
	var i: int = 0
	while i < content.length():
		if i + 2 < content.length() and content[i + 1] == "-":
			for code in range(content.unicode_at(i), content.unicode_at(i + 2) + 1):
				chars.append(char(code))
			i += 3
		else:
			chars.append(content[i])
			i += 1
	return chars

func _sample_escape(token: String) -> String:
	match token:
		"\\d":
			return str(randi_range(0, 9))
		"\\w":
			return ["a", "b", "c", "x", "y", "1", "2"].pick_random()
		"\\s":
			return " "
		"\\D":
			return ["a", "b", "c", "x"].pick_random()
		"\\W":
			return ["#", "!", "@"].pick_random()
		"\\S":
			return ["a", "1", "z"].pick_random()
		"\\b", "\\B":
			return ""
	return token.substr(1)

func _mutate_string(s: String) -> String:
	if s.is_empty():
		return "#"
	match randi() % 4:
		0:
			return s.substr(0, s.length() - 1)
		1:
			var idx: int = randi() % s.length()
			return s.substr(0, idx) + s.substr(idx + 1)
		2:
			return s + s[-1]
		3:
			return s[0] + s
	return s + "#"
