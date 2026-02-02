extends Node

func validate_answer(pattern: String, input: String) -> bool:
	var regex := RegEx.new()

	var err := regex.compile(pattern)
	if err != OK:
		push_error("Regex inválida: " + pattern)
		return false

	var result := regex.search(input)
	return result != null


###############################

func validate_defense_answer(
	player_regex: String,
	accepted: Array[String],
	rejected: Array[String]
) -> bool:
	var regex := RegEx.new()

	if regex.compile("^" + player_regex + "$") != OK:
		return false

	for word in accepted:
		if not regex.search(word):
			return false

	for word in rejected:
		if regex.search(word):
			return false

	return true
