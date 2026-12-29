# BikeMeshes - D-223: the meshes of one motorcycle, part name -> ArrayMesh (assets/bikes/<id>.res, made by tools/vehicles/bake_bikes.tscn).
# Parts: body, steer, lower (sliders of the fork), swing, fwheel, rwheel, stand, lever_l, lever_r, needle_a, needle_b, body_glass, steer_glass; mid and far = the
# whole bike in one simpler mesh. Depends on: nothing.
class_name BikeMeshes
extends Resource

@export var parts: Dictionary = {}
