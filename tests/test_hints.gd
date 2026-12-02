extends SceneTree
# Testa as dicas do 2º erro. Uso: godot --headless --path . -s res://tests/test_hints.gd

var failures := 0

func check(ok: bool, msg: String) -> void:
	print(("  ok   " if ok else "  FALHA ") + msg)
	if not ok:
		failures += 1

func _initialize():
	TranslationServer.set_locale("pt_BR")   # as checagens usam o texto em português
	var h := Hints.attack_hint("^[a-z]{2,4}(-[a-z]{2,}){2,4}$", "mago")
	print(h)
	check(h.contains("(-[a-z]{2,}){2,4}") and h.contains("de 2 a 4 vezes"), "ataque: aponta o grupo que faltou")
	h = Hints.attack_hint("[^abc]7[^xyz]", "a7k")
	print(h)
	check(h.contains("[^abc]") and h.contains("NÃO"), "ataque: aponta a lista negada")
	h = Hints.attack_hint("^pro[a-z]*", "xprojeto")
	print(h)
	check(h.contains("p"), "ataque: aponta o que vem depois do ^")
	h = Hints.defense_hint("a.c", ["abc", "a1c"], ["ac", "abbc"], "full")
	check(h == "Confira as duas listas do quadro.", "defesa: resposta certa não gera dica de erro")
	h = Hints.defense_hint("a.*c", ["abc", "a1c"], ["ac", "abbc"], "full")
	print(h)
	check(h.contains("deveria rejeitar 'ac'"), "defesa: aponta a rejeitada aceita")
	h = Hints.defense_hint("ab", ["abc"], ["x"], "full")
	print(h)
	check(h.contains("deveria aceitar 'abc'"), "defesa: aponta a aceita rejeitada")
	h = Hints.defense_hint("a[bc", ["abc"], ["x"], "full")
	check(h.contains("sintaxe"), "defesa: erro de sintaxe")
	h = Hints.defense_hint("[0-9]+fim", ["123fim"], ["a1fim"], "search")
	print(h)
	check(h.contains("deveria rejeitar 'a1fim'"), "defesa (busca): âncora faltando")
	print("\n%d falha(s)." % failures)
	quit(1 if failures > 0 else 0)
