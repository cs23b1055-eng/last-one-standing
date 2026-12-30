extends RefCounted

# Portrait-friendly third-person elevated follow camera framing.

static func compute_follow(current_pos: Vector3, player_pos: Vector3, finish_z: float, start_z: float, delta: float, alive_fraction: float = 1.0) -> Dictionary:
	var widen: float = lerpf(1.6, 0.0, clampf(alive_fraction, 0.0, 1.0))
	var target := Vector3(player_pos.x * 0.4, player_pos.y + 7.5 + widen * 0.5, player_pos.z + 8.0 + widen)
	target.x = clampf(target.x, -4.0, 4.0)
	target.z = clampf(target.z, finish_z - 5.0, start_z + 12.0)
	var new_pos: Vector3 = target if delta >= 1.0 else current_pos.lerp(target, clampf(delta * 3.0, 0.0, 1.0))

	var look_at := Vector3(player_pos.x * 0.3, 1.0, player_pos.z - 6.0)
	look_at.x = clampf(look_at.x, -3.0, 3.0)
	# Keep the framing slightly biased toward the doll / finish line when many are eliminated
	return {"position": new_pos, "look_at": look_at}
