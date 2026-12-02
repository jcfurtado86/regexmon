extends Node

# Turno de ataque: a string digitada precisa casar com o padrão em algum ponto.
func validate_answer(pattern: String, input: String) -> bool:
	var regex := RegEx.new()

	var err := regex.compile(pattern)
	if err != OK:
		push_error("Regex inválida: " + pattern)
		return false

	var result := regex.search(input)
	return result != null


###############################

# Turno de defesa: a regex da jogadora precisa aceitar todas as strings de
# `accepted` e rejeitar todas as de `rejected`.
#   mode "full"   - casamento da string inteira (representantes e quantificadores);
#   mode "search" - casamento em qualquer ponto, como numa busca de texto
#                   (a partir das âncoras, para que ^, $ e \b façam diferença).
func validate_defense_answer(
	player_regex: String,
	accepted: Array[String],
	rejected: Array[String],
	mode := "full"
) -> bool:
	if player_regex.is_empty():
		return false

	var regex := RegEx.new()
	# No modo "full", agrupa a resposta para que alternâncias (a|b) fiquem dentro das âncoras.
	var pattern := player_regex if mode == "search" else "^(?:" + player_regex + ")$"
	if regex.compile(pattern) != OK:
		return false

	for word in accepted:
		if not regex.search(word):
			return false

	for word in rejected:
		if regex.search(word):
			return false

	return true
