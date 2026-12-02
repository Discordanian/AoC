class_name D02 extends RefCounted

const COLORS: String = "roygbv"


func part1(data: String) -> String:
	var current: int = 0
	var distance: int = 0
	var count: int = COLORS.length()

	for i: int in range(data.length()):
		var target: int = COLORS.find(data[i])
		if target == -1:
			continue
		var step: int = posmod(target - current, count)
		if step == 0:
			step = count
		distance += step
		current = target

	return str(distance)

func part2(data: String) -> String:
	var counter: Counter = Counter.new()
	for i: int in range(data.length()):
		var target: int = COLORS.find(data[i])
		if target != -1:
			counter.add(target)

	var current: int = 0
	var distance: int = 0
	var count: int = COLORS.length()

	while counter.total() > 0:
		var same_count: int = counter.get_count(current)
		if same_count > 0:
			distance += same_count * count
			counter.remove(current, same_count)
			continue

		for step: int in range(count - 1, 0, -1):
			var next_color: int = posmod(current + step, count)
			if counter.has(next_color):
				distance += step
				counter.remove(next_color)
				current = next_color
				break

	return str(distance)
