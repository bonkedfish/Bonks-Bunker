# PropLod — 12-12: on a placed furniture / decor model (LandmarkKit._furnish, InteriorLook scatter): at _ready sets a
# visibility range on every mesh under it and turns its shadows on or off, so hundreds of real models in a building
# cost nothing beyond a short distance. Nothing per frame. Depends on: nothing.
extends Node3D

@export var visible_m := 40.0
@export var shadows := false


func _ready() -> void:
	for g: Node in find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		gi.visibility_range_end = visible_m
		gi.visibility_range_end_margin = 4.0
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
