class_name Hints
# Dicas mostradas depois do 2º erro numa batalha. Apontam a evidência do
# erro (o trecho do feitiço que a string não atende, ou as strings que a regex
# trata errado) sem entregar a resposta.

# ---------------------------------------------------------------
# Ataque: até onde a string atende o feitiço
# ---------------------------------------------------------------
static func attack_hint(pattern: String, answer: String) -> String:
	if answer.strip_edges() == "":
		return "Digite alguma string antes de atacar."
	var tokens := top_tokens(pattern)
	# Para cada posição da string, quantos trechos do feitiço casam a partir
	# dali (\G prende a tentativa na posição).
	var k_at: Array[int] = []
	for pos in answer.length():
		var best_here := 0
		for n in range(tokens.size(), 0, -1):
			var rx := RegEx.new()
			if rx.compile("\\G(?:" + "".join(tokens.slice(0, n)) + ")") == OK and rx.search(answer, pos) != null:
				best_here = n
				break
		k_at.append(best_here)
	# Prefere o começo da string (onde a aluna costuma pensar o padrão); só usa
	# outra posição se ali o feitiço avança claramente mais.
	var k: int = k_at[0] if not k_at.is_empty() else 0
	var top: int = k_at.max() if not k_at.is_empty() else 0
	if k == 0 and top > 1:
		k = top
	var failing: String = tokens[k]
	if k == 0:
		return _t("O começo da sua string não atende o primeiro trecho, %s: %s.") % [failing, explain(failing)]
	return _t("Sua string casa com %s, mas falha em %s: %s.") % ["".join(tokens.slice(0, k)), failing, explain(failing)]

# ---------------------------------------------------------------
# Defesa: quais strings a regex trata errado
# ---------------------------------------------------------------
static func defense_hint(player_regex: String, accepted: Array, rejected: Array, mode: String) -> String:
	if player_regex.strip_edges() == "":
		return "Escreva uma regex antes de defender."
	var rx := RegEx.new()
	var pattern := player_regex if mode == "search" else "^(?:" + player_regex + ")$"
	if rx.compile(pattern) != OK:
		return "Sua regex tem erro de sintaxe: confira se [ ], { } e ( ) estão fechados."
	var parts: Array[String] = []
	for s in accepted:
		if rx.search(s) == null:
			parts.append(_t("deveria aceitar '%s', mas rejeitou") % s)
			break
	for s in rejected:
		if rx.search(s) != null:
			parts.append(_t("deveria rejeitar '%s', mas aceitou") % s)
			break
	if parts.is_empty():
		return "Confira as duas listas do quadro."
	var text := _t("Sua regex %s.") % _t(" e ").join(parts)
	if mode == "full":
		text += " " + _t("Ela precisa casar a string inteira.")
	return text

# ---------------------------------------------------------------
# Trechos de primeiro nível: átomo + quantificador
# ---------------------------------------------------------------
static func top_tokens(p: String) -> Array[String]:
	var out: Array[String] = []
	var i := 0
	while i < p.length():
		var start := i
		var c := p[i]
		if c == "[":
			var end := p.find("]", i + 2)
			i = (end if end != -1 else p.length() - 1) + 1
		elif c == "\\":
			i += 2
		elif c == "(":
			var depth := 0
			while i < p.length():
				if p[i] == "\\":
					i += 2
					continue
				if p[i] == "(":
					depth += 1
				elif p[i] == ")":
					depth -= 1
					if depth == 0:
						break
				i += 1
			i += 1
		else:
			i += 1
		if i < p.length() and p[i] in ["?", "*", "+"]:
			i += 1
		elif i < p.length() and p[i] == "{":
			var e2 := p.find("}", i)
			i = (e2 if e2 != -1 else p.length() - 1) + 1
		out.append(p.substr(start, i - start))
	return out

static func explain(token: String) -> String:
	var atom := token
	var quant := ""
	for q in ["?", "*", "+"]:
		if token.length() > 1 and token.ends_with(q) and not token.ends_with("\\" + q):
			atom = token.left(token.length() - 1)
			quant = q
	if token.ends_with("}") and token.contains("{"):
		var at := token.rfind("{")
		atom = token.left(at)
		quant = token.substr(at)

	var what := ""
	if atom == ".":
		what = _t("qualquer caractere")
	elif atom.begins_with("[^"):
		what = _t("um caractere que NÃO esteja em [%s]") % atom.substr(2, atom.length() - 3)
	elif atom.begins_with("["):
		what = _t("um caractere de [%s]") % atom.substr(1, atom.length() - 2)
	elif atom == "^":
		what = _t("o início da string")
	elif atom == "$":
		what = _t("o fim da string")
	elif atom == "\\b":
		what = _t("uma borda de palavra")
	elif atom.begins_with("\\"):
		what = _t("o caractere '%s' literal") % atom.substr(1)
	elif atom.begins_with("("):
		what = _t("o grupo %s") % atom
	else:
		what = _t("o caractere '%s'") % atom

	match quant:
		"?":
			return what + _t(", zero ou uma vez")
		"*":
			return what + _t(", zero ou mais vezes")
		"+":
			return what + _t(", uma ou mais vezes")
		"":
			return what
	var nums := quant.substr(1, quant.length() - 2).split(",")
	if nums.size() == 1:
		return what + _t(", exatamente %s vezes") % nums[0]
	if nums[1] == "":
		return what + _t(", %s ou mais vezes") % nums[0]
	return what + _t(", de %s a %s vezes") % [nums[0], nums[1]]

# Tradução sem depender do autoload I18n (Hints também roda em testes sem a árvore pronta).
static func _t(text: String) -> String:
	return String(TranslationServer.translate(text))
