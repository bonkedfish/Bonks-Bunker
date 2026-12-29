class_name NavStep
# NavStep - D-214: the way to the next corner of a body's navmesh path, flat. A corner counts as reached within
# path_desired_distance in 3D, but the navmesh was baked on the bare terrain and lies up to 1.5 m off the solid ground:
# a body right over / under its corner never got there and stood still for good. There the path is moved to the feet's height.
# Depends on: nothing. nav: a NavigationAgent3D or a NavWalk. Used by Zombie, Bonk, ground_nav_test.

const AT_CORNER := 0.35  # m along the ground
const MIN_OFF := 0.2  # m of height that starts to matter
const MAX_OFF := 1.9  # m; more is another floor


static func to_next(nav: Object, at: Vector3) -> Vector3:
	var to: Vector3 = nav.get_next_path_position() - at
	var off: float = to.y
	to.y = 0.0
	if to.length_squared() < AT_CORNER * AT_CORNER and absf(off) > MIN_OFF and absf(off) < MAX_OFF:
		nav.path_height_offset += off
	return to
