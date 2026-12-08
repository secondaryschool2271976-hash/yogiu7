extends RefCounted
## Numbers that came back through JSON, in one place so the next probe does not rediscover this.
##
## Both of these were live defects in this folder, found on 2026-12-09, and both were green:
##
## 1. JSON.parse_string hands every number back as a float. A walk gated on `is int` collects
##    nothing from a parsed snapshot, so a leak check built on that collection passes without
##    looking at a single number. That is a check that cannot fail, which is worse than no check.
## 2. GDScript compares numbers by value (3.0 == 3 is true) but compares Arrays and Dictionaries
##    by type: [2749.0] == [2749] is false, and so is {"a": 3.0} == {"a": 3}. A parsed snapshot
##    therefore never equals the int literal it was written from.
##
## A bare `a == b` on two Variants also raises a script error when the types are incompatible
## (Array against int), which reads as a broken test rather than as a finding. same() reports a
## mismatch instead of crashing.
##
## Usage:
##   const JsonNumbers := preload("res://tests/duel_harness/json_numbers.gd")
##   var found: Array = []
##   JsonNumbers.collect_numbers(parsed, found)
##   if JsonNumbers.same(got, want): ...


## Whole floats become ints, recursively. Anything else is returned as it is.
static func norm(value: Variant) -> Variant:
	if value is float and absf(float(value)) < 1e15 and float(value) == floor(float(value)):
		return int(value)
	if value is Dictionary:
		var out := {}
		for k in (value as Dictionary).keys():
			out[k] = norm(value[k])
		return out
	if value is Array:
		var arr := []
		for v in (value as Array):
			arr.append(norm(v))
		return arr
	return value


## Equal after normalising, without ever comparing two incompatible types directly.
static func same(a: Variant, b: Variant) -> bool:
	var x: Variant = norm(a)
	var y: Variant = norm(b)
	if x is Array and y is Array:
		return (x as Array) == (y as Array)
	if x is Dictionary and y is Dictionary:
		return (x as Dictionary) == (y as Dictionary)
	if (x is int or x is float) and (y is int or y is float):
		return absf(float(x) - float(y)) < 0.000001
	if typeof(x) != typeof(y):
		return false
	return x == y


## Every number in `value`, as an int, in document order. Strings that look like numbers are not
## collected: a card id that arrives as text is a different bug, and folding it in here would hide
## it behind a passing leak check.
static func collect_numbers(value: Variant, into: Array) -> void:
	if value is int:
		into.append(int(value))
	elif value is float:
		if float(value) == floor(float(value)):
			into.append(int(value))
	elif value is Dictionary:
		for k in (value as Dictionary).keys():
			collect_numbers(value[k], into)
	elif value is Array:
		for v in (value as Array):
			collect_numbers(v, into)
