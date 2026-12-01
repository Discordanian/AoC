class_name D01 extends RefCounted


func _count_ids(data: String) -> Counter:
	var counter: Counter = Counter.new()
	for line: String in AOCUtil.string_to_lines(data):
		var trimmed: String = line.strip_edges()
		if trimmed.is_valid_int():
			counter.add(trimmed.to_int())
	return counter


func _product_of_ids(entries: Array) -> String:
	if entries.size() < 3:
		return "0"

	var product: int = 1
	for entry: Array in entries:
		var id: int = entry[0]
		product *= id
	return str(product)


func part1(data: String) -> String:
	var counter: Counter = _count_ids(data)
	return _product_of_ids(counter.most_common(3))


func part2(data: String) -> String:
	var counter: Counter = _count_ids(data)
	var ranked: Array = counter.most_common()
	if ranked.size() < 3:
		return "0"
	return _product_of_ids(ranked.slice(ranked.size() - 3))
