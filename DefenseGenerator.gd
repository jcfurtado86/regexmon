extends Node

const ACCEPTED_COUNT: int = 3
const REJECTED_COUNT: int = 3

func generate_defense_challenge(league_id: int) -> Dictionary:
	var solution_regex: String = RegexGenerator.generate_regex(league_id)

	var accepted: Array[String] = []
	for i in range(ACCEPTED_COUNT):
		accepted.append(_build_valid_string(solution_regex))

	var rejected: Array[String] = _generate_non_matching_words(
		solution_regex,
		accepted,
		REJECTED_COUNT
	)

	return {
		"solution_regex": solution_regex,
		"accepted": accepted,
		"rejected": rejected
	}

# ----------------------------------------------------

func _build_valid_string(pattern: String) -> String:
	var result: String = ""

	pattern = pattern.replace("^", "").replace("$", "")

	var i: int = 0
	while i < pattern.length():
		var c: String = pattern[i]

		if c == "[":
			var end: int = pattern.find("]", i)
			var class_content: String = pattern.substr(i + 1, end - i - 1)
			var chars: Array[String] = _expand_class(class_content)
			i = end + 1

			var count: int = _read_quantifier(pattern, i)
			i += _quantifier_length(pattern, i)

			for j in range(count):
				result += chars.pick_random()
			continue

		if c == "\\":
			var token: String = pattern.substr(i, 2)
			var chars: Array[String] = _expand_escape(token)
			i += 2

			var count: int = _read_quantifier(pattern, i)
			i += _quantifier_length(pattern, i)

			for j in range(count):
				result += chars.pick_random()
			continue

		if c.is_valid_identifier():
			i += 1
			var count: int = _read_quantifier(pattern, i)
			i += _quantifier_length(pattern, i)

			for j in range(count):
				result += c
			continue

		i += 1

	return result

# ----------------------------------------------------

func _read_quantifier(pattern: String, index: int) -> int:
	if index >= pattern.length():
		return 1

	match pattern[index]:
		"*":
			return randi_range(0, 3)
		"+":
			return randi_range(1, 3)
		"?":
			return randi_range(0, 1)
		"{":
			var end: int = pattern.find("}", index)
			var parts := pattern.substr(index + 1, end - index - 1).split(",")
			if parts.size() == 1:
				return int(parts[0])
			return randi_range(int(parts[0]), int(parts[1]))

	return 1

func _quantifier_length(pattern: String, index: int) -> int:
	if index >= pattern.length():
		return 0

	if pattern[index] in ["*", "+", "?"]:
		return 1

	if pattern[index] == "{":
		return pattern.find("}", index) - index + 1

	return 0

# ----------------------------------------------------

func _expand_class(content: String) -> Array[String]:
	var chars: Array[String] = []
	var i: int = 0

	while i < content.length():
		if i + 2 < content.length() and content[i + 1] == "-":
			for code in range(
				content.unicode_at(i),
				content.unicode_at(i + 2) + 1
			):
				chars.append(char(code))
			i += 3
		else:
			chars.append(content[i])
			i += 1

	return chars

func _expand_escape(token: String) -> Array[String]:
	match token:
		"\\d":
			return ["0","1","2","3","4","5","6","7","8","9"]
		"\\w":
			return ["a","b","c","A","B","C","0","1"]
		"\\s":
			return [" "]
		"\\D":
			return ["a","b","c"]
		"\\W":
			return ["#","!","@"]
		"\\S":
			return ["a","1"]

	return [token.replace("\\", "")]

# ----------------------------------------------------

func _generate_non_matching_words(
	pattern: String,
	accepted: Array[String],
	count: int
) -> Array[String]:
	var regex := RegEx.new()
	regex.compile("^" + pattern + "$")

	var results: Array[String] = []

	while results.size() < count:
		var base: String = accepted.pick_random()
		var candidate: String = _mutate_string(base)

		if not regex.search(candidate) and not results.has(candidate):
			results.append(candidate)

	return results

func _mutate_string(s: String) -> String:
	match randi() % 4:
		0:
			return s.substr(0, max(0, s.length() - 1))
		1:
			return s + "#"
		2:
			var idx: int = randi() % s.length()
			return s.substr(0, idx) + "9" + s.substr(idx + 1)
		3:
			return s + s

	return s
