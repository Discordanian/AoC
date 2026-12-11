class_name D08 extends RefCounted


func _parse_input(data: String) -> Dictionary:
	var seed_str: String = ""
	var start_pos: int = 0
	var pw_len: int = 0

	for line: String in AOCUtil.string_to_lines(data):
		var trimmed: String = line.strip_edges()
		if trimmed.is_empty():
			continue
		var parts: PackedStringArray = trimmed.split(":", true, 1)
		if parts.size() != 2:
			continue
		var key: String = parts[0].strip_edges()
		var val: String = parts[1].strip_edges()
		if key == "Seed":
			seed_str = val
		elif key == "Password start":
			start_pos = val.to_int()
		elif key == "Password length":
			pw_len = val.to_int()

	return {
		"seed": seed_str,
		"start": start_pos,
		"length": pw_len,
	}


func _step_for_offset(d: int) -> int:
	var n: int = maxi(1, int(sqrt(2.0 * float(d))))
	while ((n * (n + 1)) >> 1) <= d:
		n += 1
	while ((n * (n - 1)) >> 1) > d:
		n -= 1
	return n


func _char_at(seed_str: String, idx: int) -> String:
	var seed_len: int = seed_str.length()
	var i: int = idx
	while i >= seed_len:
		var d: int = i - seed_len
		var n: int = _step_for_offset(d)
		var block_start: int = seed_len + ((n * (n - 1)) >> 1)
		var offset: int = i - block_start
		i = (2 * n - 2) - offset
	return seed_str[i]


func _password(data: String, start_offset: int) -> String:
	var parsed: Dictionary = _parse_input(data)
	var seed_str: String = str(parsed["seed"])
	var start_pos: int = int(parsed["start"]) + start_offset
	var pw_len: int = int(parsed["length"])
	if seed_str.is_empty() or start_pos <= 0 or pw_len <= 0:
		return ""

	var result: String = ""
	var base_idx: int = start_pos - 1
	for k: int in range(pw_len):
		result += _char_at(seed_str, base_idx + k)
	return result


func part1(data: String) -> String:
	return _password(data, 0)


func part2(data: String) -> String:
	return _password(data, 100_000_000_000_000)
