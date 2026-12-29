# BikeSurface - D-223: what the ground under a motorcycle does to it: grip, drag, roughness, less in the wet, and how much of the loss a bike made for loose ground gets back.
# The ground is known by the name of its collision body ("surface_of" in data/vehicles/bikes.json), the same on the host and on every client. Pure, no nodes.
# Used by: BikeRider (host and prediction), tests. Depends on: BikeRules (data).
class_name BikeSurface
extends RefCounted


static func of_body(body_name: String, t: Dictionary) -> String:
	var by: Dictionary = t.surface_of
	return str(by.get(body_name, by.get("", "road")))


# Sets the state's mu, drag and rough. wet = 0..1 (the weather's wetness).
static func apply(s: Dictionary, b: Dictionary, t: Dictionary, surface: String, wet: float) -> void:
	var u: Dictionary = (t.surfaces as Dictionary).get(surface, {})
	if u.is_empty():
		return
	var off := float(b.offroad)
	var loose := surface == "dirt" or surface == "grass"
	var grip := float(u.grip)
	if loose:
		grip = lerpf(grip, 1.0, off * 0.65)
	s.mu = grip * lerpf(1.0, float(u.wet), clampf(wet, 0.0, 1.0))
	s.drag = float(u.drag) * (1.0 - off * 0.6)
	s.rough = float(u.rough)
