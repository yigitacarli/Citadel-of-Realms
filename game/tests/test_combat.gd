extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_test_element_cycle()
	_test_damage_formula()
	print("Combat tests finished: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]: expected %s, got %s" % [label, str(expected), str(actual)])


func _test_element_cycle() -> void:
	_assert_eq(Combat.element_multiplier("wind", "earth"), 1.5, "wind > earth")
	_assert_eq(Combat.element_multiplier("earth", "water"), 1.5, "earth > water")
	_assert_eq(Combat.element_multiplier("water", "fire"), 1.5, "water > fire")
	_assert_eq(Combat.element_multiplier("fire", "wind"), 1.5, "fire > wind")

	_assert_eq(Combat.element_multiplier("earth", "wind"), 0.75, "earth < wind")
	_assert_eq(Combat.element_multiplier("water", "earth"), 0.75, "water < earth")
	_assert_eq(Combat.element_multiplier("fire", "water"), 0.75, "fire < water")
	_assert_eq(Combat.element_multiplier("wind", "fire"), 0.75, "wind < fire")

	_assert_eq(Combat.element_multiplier("none", "fire"), 1.0, "none neutral")
	_assert_eq(Combat.element_multiplier("fire", "fire"), 1.0, "same element neutral")


func _test_damage_formula() -> void:
	_assert_eq(Combat.calculate_damage(20.0, "none", "none", 0.0, 0.0, false), 20, "plain hit")
	_assert_eq(Combat.calculate_damage(20.0, "wind", "earth", 0.0, 0.0, false), 30, "strong element")
	_assert_eq(Combat.calculate_damage(20.0, "earth", "wind", 0.0, 0.0, false), 15, "weak element")
	_assert_eq(Combat.calculate_damage(20.0, "fire", "none", 0.5, 0.0, false), 10, "50% resist")
	_assert_eq(Combat.calculate_damage(20.0, "none", "none", 0.0, 6.0, false), 14, "defense reduction")
	_assert_eq(Combat.calculate_damage(20.0, "none", "none", 0.0, 6.0, true), 28, "crit doubles post-def base")
	_assert_eq(Combat.calculate_damage(5.0, "none", "none", 0.0, 999.0, false), 1, "minimum 1 damage")
	_assert_eq(Combat.calculate_damage(100.0, "fire", "none", 2.0, 0.0, false), 5, "resist clamped to 0.95")
