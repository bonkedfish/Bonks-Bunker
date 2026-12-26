# BuildBonkHome - D-218: builds what turns Bonk's hand-made house and bunker (world/landmarks/bonk_house.tscn, bonk_bunker.tscn: boxes, collision, loot, spawns, all untouched)
# into lived-in places: world/landmarks/bonk_house_dress.scn and bonk_bunker_dress.scn. StaticMeshMerger adds them at load. Looks only, no collision, so the
# navmesh stays. Run this scene; no cells to rebuild. Materials: data/landmarks/bonk_home.json. Depends on: LandmarkKit, bonk_home/*.gd.
extends Node

const House := preload("res://tools/landmarks/bonk_home/house_rooms.gd")
const Outside := preload("res://tools/landmarks/bonk_home/house_outside.gd")
const Bunker := preload("res://tools/landmarks/bonk_home/bunker_rooms.gd")


func _ready() -> void:
	var d := DataLoader.load_json("res://data/landmarks/bonk_home.json")
	var k := LandmarkKit.new("BonkHouseDress", d.materials)
	k.floors = [0.06]

	WornDress.openings = []
	Outside.build(k)
	House.build(k, d)
	k.root.set_meta("replaces", ["Glass", "KitchenIsland", "Counter", "Couch", "Workbench", "Vanity", "Tub", "OldCar", "Column", "ColumnBase", "GarageDoorDouble", "GarageDoorSingle", "GarageDoorWindows", "FrontDoor"])
	_bare(k)
	print(k.save("res://world/landmarks/bonk_house_dress.scn"))
	k = LandmarkKit.new("BonkBunkerDress", d.materials)
	k.floors = [-4.0, 0.0]
	Bunker.build(k, d)
	k.root.set_meta("replaces", ["HatchDoor"])
	_bare(k)
	print(k.save("res://world/landmarks/bonk_bunker_dress.scn"))
	get_tree().quit()


# Drops every collision shape: the scenes have their own.
func _bare(k: LandmarkKit) -> void:
	for c in k.body.get_children():
		k.body.remove_child(c)
		c.free()
