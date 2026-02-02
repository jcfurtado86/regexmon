extends Node

var rng := RandomNumberGenerator.new()

const LEAGUE_RULES := {
	1: {
		"segments": {"min": 1, "max": 3},
		"allowed_literals": ["lowercase", "uppercase"]
	},

	2: {
		"segments": {"min": 2, "max": 4},
		"allowed_literals": ["lowercase", "uppercase"],
		"allowed_class_types": ["lower_range", "upper_range", "digit_range", "negated"]
	},

	3: {
		"segments": {"min": 1, "max": 3},
		"allowed_literals": ["lowercase", "uppercase"],
		"allowed_class_types": ["lower_range", "upper_range", "digit_range"],
		"allowed_quantifiers": ["*", "+", "?", "{2}", "{1,3}"]
	},

	4: {
		"segments": {"min": 1, "max": 3},
		"allowed_literals": ["lowercase", "uppercase"],
		"allowed_class_types": ["lower_range", "upper_range", "digit_range"],
		"allowed_quantifiers": ["*", "+", "?"],
		"allowed_anchors": ["^", "$", "\\b"]
	},

	5: {
		"segments": {"min": 1, "max": 3},
		"allowed_literals": ["lowercase", "uppercase"],
		"allowed_class_types": ["lower_range", "upper_range"],
		"allowed_quantifiers": ["+", "{2}"],
		"allowed_groups": true,
		"allowed_alternation": true,
		"allowed_anchors": ["^", "$"]
	},

	6: {
		"segments": {"min": 2, "max": 4},
		"allowed_literals": ["lowercase", "uppercase"],
		"allowed_class_types": ["lower_range", "upper_range", "digit_range", "negated"],
		"allowed_quantifiers": ["*", "+", "{1,3}"],
		"allowed_groups": true,
		"allowed_alternation": true,
		"allowed_anchors": ["^", "$"],
		"allowed_escape": [".", "\\d", "\\w", "\\s", "\\D", "\\W", "\\S"]
	}
}

func _ready():
	rng.randomize()

func generate_regex(league_id: int) -> String:
	var rules = LEAGUE_RULES[league_id]
	var parts: Array[String] = []

	if rules.has("allowed_anchors") and "^" in rules["allowed_anchors"] and rng.randf() < 0.4:
		parts.append("^")

	var count = rng.randi_range(
		rules["segments"]["min"],
		rules["segments"]["max"]
	)

	for i in count:
		parts.append(_generate_segment(rules))

	if rules.has("allowed_anchors") and "$" in rules["allowed_anchors"] and rng.randf() < 0.4:
		parts.append("$")

	return "".join(parts)

func _generate_segment(rules: Dictionary) -> String:
	var base := ""
	var choices := []

	if rules.has("allowed_escape"):
		choices.append("escape")
	if rules.has("allowed_class_types"):
		choices.append("class")
	if rules.has("allowed_literals"):
		choices.append("literal")

	var chosen = choices.pick_random()

	match chosen:
		"escape":
			base = rules["allowed_escape"].pick_random()
		"class":
			base = _generate_class(rules)
		"literal":
			base = _generate_literal(rules["allowed_literals"])

	if rules.get("allowed_groups", false) and rules.get("allowed_alternation", false) and rng.randf() < 0.3:
		var alt := _generate_alternation(rules)
		if alt != base:
			base = "(" + base + "|" + alt + ")"

	if rules.has("allowed_quantifiers") and rng.randf() < 0.4:
		base += rules["allowed_quantifiers"].pick_random()

	return base

func _generate_literal(types: Array) -> String:
	var length = rng.randi_range(1, 3)
	var result := ""

	for i in length:
		if types.has("lowercase") and types.has("uppercase"):
			result += _rand_lower() if rng.randf() < 0.5 else _rand_upper()
		elif types.has("lowercase"):
			result += _rand_lower()
		else:
			result += _rand_upper()

	return result

func _generate_class(rules: Dictionary) -> String:
	var type = rules["allowed_class_types"].pick_random()

	match type:
		"lower_range":
			var start := rng.randi_range(97, 120) # a–x
			var end := rng.randi_range(start + 1, 122)
			return "[" + char(start) + "-" + char(end) + "]"

		"upper_range":
			var start := rng.randi_range(65, 88) # A–X
			var end := rng.randi_range(start + 1, 90)
			return "[" + char(start) + "-" + char(end) + "]"

		"digit_range":
			var start := rng.randi_range(0, 7)
			var end := rng.randi_range(start + 1, 9)
			return "[" + str(start) + "-" + str(end) + "]"

		"negated":
			var pool := ["a","e","i","o","u","0","1","2"]
			var count := rng.randi_range(2, 4)
			var picked := []

			while picked.size() < count:
				var p = pool.pick_random()
				if not picked.has(p):
					picked.append(p)

			return "[^" + "".join(picked) + "]"

	return "[a-z]"

func _generate_alternation(rules: Dictionary) -> String:
	if rules.has("allowed_class_types") and rng.randf() < 0.6:
		return _generate_class(rules)
	return _generate_literal(rules["allowed_literals"])

func _rand_lower() -> String:
	return char(rng.randi_range(97, 122))

func _rand_upper() -> String:
	return char(rng.randi_range(65, 90))
