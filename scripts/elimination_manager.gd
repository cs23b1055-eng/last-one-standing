extends RefCounted

# Evaluates actual world-space movement during RED LIGHT and reports violations.
# Idle animations and visual bobbing do not count because only horizontal
# CharacterBody3D displacement is measured.

const DEFAULT_THRESHOLD: float = 0.035

static func check_contestants(contestants: Array, threshold: float, on_violation: Callable) -> int:
	var violations := 0
	for contestant in contestants:
		if contestant == null or not is_instance_valid(contestant):
			continue
		if bool(contestant.get("is_eliminated")) or bool(contestant.get("is_finished")):
			continue
		if not contestant.has_method("get_movement_delta"):
			continue
		var moved: float = float(contestant.get_movement_delta())
		if moved > threshold:
			violations += 1
			on_violation.call(contestant)
	return violations

static func is_moving(contestant: Node, threshold: float = DEFAULT_THRESHOLD) -> bool:
	if contestant == null or not is_instance_valid(contestant):
		return false
	if bool(contestant.get("is_eliminated")) or bool(contestant.get("is_finished")):
		return false
	if not contestant.has_method("get_movement_delta"):
		return false
	return float(contestant.get_movement_delta()) > threshold
