# CountryClub - the golf course of the Kearney Country Club as a landmark (D-079, 2800 19th Ave): the CourseProps node that stands hole flags, tee signs and course furniture on the real
# ground (GroundProps, D-080 / D-098) and the "Golf" node that makes it playable (CourseGolf, D-086, data/golf/country_club_course.json). Local frame = map axes, origin at the clubhouse.
# D-227: clubhouse, pool, courts, gate and sheds are places now (tools/places/club, tools/landmarks/places/club_*.gd). The course's surfaces are painted by build_cells.
# Depends on: LandmarkKit, scripts/world/ground_props.gd, scripts/golf/course_golf.gd.
extends RefCounted

const GroundProps := preload("res://scripts/world/ground_props.gd")
const CourseGolfScript := preload("res://scripts/golf/course_golf.gd")


static func build(k: LandmarkKit, d: Dictionary) -> void:
	var props := Node3D.new()
	props.name = "CourseProps"
	props.set_script(GroundProps)
	var flags := PackedVector2Array()
	for f: Array in d.course.flags:
		flags.append(Vector2(f[0], f[1]))
	props.set("flags", flags)
	props.set("signs", d.course.tee_signs)  # [x, z, yaw_deg, text] per hole, from the OSM hole lines
	props.set("bits", d.course.get("bits", []))  # course furniture (D-098)
	k.root.add_child(props)
	var golf := Node3D.new()
	golf.name = "Golf"
	golf.set_script(CourseGolfScript)
	k.root.add_child(golf)
