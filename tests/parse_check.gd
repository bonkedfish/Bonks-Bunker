# ParseCheck — loads the given scripts and prints whether each compiled (parse errors print above). Dev helper.
# Also walks scripts/, tools/ and tests/ for every other .gd, so new files are checked without editing PATHS.
extends Node

const PATHS := ["res://scripts/rules/bike_rules.gd", "res://scripts/vehicles/bike_rider.gd", "res://scripts/vehicles/bike_sound.gd", "res://scripts/vehicles/bike_mesh.gd", "res://tests/bike_test.gd", "res://tests/coop_test.gd", "res://scripts/visual/gun_pose.gd", "res://scripts/visual/arm_ik.gd", "res://scripts/visual/character_animator.gd", "res://tests/weapon_anim_test.gd", "res://scripts/rules/gun_feel_rules.gd", "res://scripts/fx/gun_fx.gd", "res://scripts/combat/weapon_holder.gd", "res://scripts/combat/combat_world.gd", "res://scripts/player/player.gd", "res://scripts/player/viewmodel.gd", "res://scripts/ui/hud.gd", "res://scripts/main.gd", "res://scripts/data/weapon_db.gd", "res://tests/gun_feel_test.gd", "res://tools/map_import/house_details.gd", "res://tools/map_import/building_looks.gd", "res://tests/house_look.gd", "res://tests/car_lineup.gd", "res://tools/map_import/vegetation_builder.gd", "res://tools/map_import/build_cells.gd",
	"res://scripts/world/grass_field.gd", "res://tools/map_import/build_grass_masks.gd",
	"res://tools/map_import/refresh_street_materials.gd", "res://tools/map_import/street_looks.gd", "res://tests/ground_look.gd",
	"res://tools/release/release.gd", "res://scripts/rules/scare_rules.gd", "res://scripts/ai/zombie_scare.gd", "res://scripts/visual/twitch.gd",
	"res://scripts/visual/eye_shine.gd", "res://scripts/fx/dread.gd", "res://scripts/audio/zombie_voices.gd",
	"res://tests/scare_test.gd", "res://scripts/combat/health.gd", "res://scripts/visual/model_check.gd", "res://tests/model_check_test.gd", "res://scripts/main.gd",
	"res://scripts/visual/mixamo_retarget.gd", "res://scripts/visual/character_animator.gd",
	"res://tests/mixamo_lineup.gd", "res://tests/export_safety_test.gd", "res://scripts/world/car_mesh.gd",
	"res://scripts/rules/day_night_rules.gd", "res://scripts/world/day_night.gd",
	"res://scripts/world/bunker_bed.gd", "res://scripts/world/atmosphere.gd", "res://scripts/ai/zombie_director.gd",
	"res://scripts/rules/zombie_type_rules.gd", "res://tests/day_night_test.gd",
	"res://scripts/rules/encounter_rules.gd", "res://scripts/world/prop_kits.gd",
	"res://scripts/world/encounter_site.gd", "res://scripts/world/encounter_director.gd",
	"res://scripts/world/world_oddities.gd", "res://scripts/world/collectibles.gd",
	"res://scripts/world/rare_event_director.gd", "res://scripts/ui/encounter_debug.gd",
	"res://scripts/quests/quest_director.gd", "res://scripts/dialogue/dialogue_director.gd",
	"res://tests/encounter_test.gd",
	"res://scripts/rules/safe_zone_rules.gd", "res://scripts/world/safe_zones.gd", "res://scripts/world/suit_watcher.gd",
	"res://scripts/ai/lair_director.gd", "res://scripts/main.gd", "res://scripts/data/dialogue_db.gd", "res://tests/act_story_test.gd",
	"res://tools/landmarks/landmark_parts.gd", "res://tools/landmarks/collection_point.gd", "res://tools/landmarks/build_collection_point.gd",
	"res://tools/landmarks/coop_elevator.gd", "res://tools/landmarks/build_coop_elevator.gd", "res://tools/map_import/fetch_elevators.gd",
	"res://scripts/rules/zombie_type_rules.gd", "res://scripts/ai/zombie.gd", "res://scripts/ai/zombie_director.gd",
	"res://scripts/combat/combat_world.gd", "res://scripts/data/enemy_db.gd", "res://tests/zombie_types_test.gd",
	"res://scripts/rules/weather_rules.gd", "res://scripts/world/weather_director.gd",
	"res://scripts/audio/weather_sound.gd", "res://scripts/world/atmosphere.gd", "res://scripts/golf/ball_trails.gd",
	"res://scripts/world/ground_props.gd", "res://tools/map_import/tree_mesh.gd", "res://tools/map_import/plant_mesh.gd",
	"res://tools/map_import/vegetation_builder.gd", "res://tools/map_import/water_builder.gd",
	"res://tools/map_import/build_cells.gd", "res://tests/weather_test.gd", "res://scripts/rules/appearance_rules.gd", "res://scripts/ui/character_creator.gd",
	"res://tests/creator_test.gd", "res://scripts/rules/swing_meter.gd", "res://scripts/rules/course_lie_rules.gd",
	"res://scripts/golf/course_shot.gd", "res://scripts/golf/course_golf.gd", "res://scripts/ui/course_golf_hud.gd",
	"res://scripts/ui/swing_meter_draw.gd", "res://scripts/player/golf_view.gd", "res://tests/golf_test.gd", "res://tests/pickleball_test.gd",
	"res://tests/gear_test.gd", "res://scripts/rules/gear_rules.gd", "res://scripts/rules/inventory.gd",
	"res://scripts/inventory/inventory_holder.gd", "res://scripts/combat/weapon_holder.gd", "res://scripts/combat/combat_world.gd",
	"res://scripts/combat/health.gd", "res://scripts/data/weapon_db.gd", "res://scripts/data/item_db.gd",
	"res://scripts/ui/inventory_ui.gd", "res://scripts/ui/crafting_ui.gd", "res://scripts/inventory/workbench.gd",
	"res://scripts/inventory/world_drops.gd", "res://scripts/save/save_director.gd", "res://scripts/save/save_format.gd",
	"res://scripts/audio/sfx.gd", "res://scripts/visual/character_animator.gd", "res://scripts/player/viewmodel.gd",
	"res://scripts/vehicles/bike_rider.gd", "res://scripts/rules/player_colors.gd", "res://scripts/net/net.gd",
	"res://scripts/main.gd", "res://scripts/ui/world_map_ui.gd", "res://scripts/ui/pause_menu.gd",
	"res://scripts/rules/disc_flight_rules.gd", "res://scripts/rules/disc_golf_rules.gd",
	"res://scripts/discgolf/disc_course.gd", "res://scripts/discgolf/disc_golf_director.gd",
	"res://scripts/player/disc_thrower.gd", "res://scripts/ui/disc_golf_hud.gd", "res://scripts/player/player.gd",
	"res://scripts/ui/hud.gd", "res://scripts/ui/minimap.gd", "res://scripts/ui/controls_list.gd",
	"res://scripts/ai/zombie_director.gd", "res://tests/disc_golf_test.gd",
	"res://scripts/rules/golf_ball_rules.gd", "res://scripts/rules/pickleball_rules.gd", "res://scripts/dropzone/ball_playback.gd",
	"res://scripts/dropzone/drop_zone.gd", "res://scripts/dropzone/dz_range.gd", "res://scripts/dropzone/dz_putting.gd",
	"res://scripts/dropzone/dz_court.gd", "res://scripts/player/sport_input.gd", "res://scripts/ui/drop_zone_hud.gd",
	"res://scripts/player/item_use.gd", "res://tools/map_import/street_signs.gd", "res://tools/map_import/build_cells.gd",
	"res://tools/map_import/build_world_map.gd", "res://tools/map_import/water_builder.gd", "res://tools/landmarks/build_dropzone.gd",
	"res://scripts/ui/disc_golf_hud.gd", "res://scripts/discgolf/disc_tracer.gd", "res://scripts/discgolf/ace_replay.gd",
	"res://scripts/ai/zombie.gd", "res://scripts/combat/health.gd",
	"res://scripts/audio/sfx.gd", "res://scripts/audio/ambience.gd", "res://scripts/combat/weapon_holder.gd",
	"res://scripts/combat/combat_world.gd", "res://scripts/data/weapon_db.gd", "res://scripts/ui/settings_menu.gd",
	"res://tools/landmarks/kenwood.gd", "res://tools/landmarks/kenwood_rooms.gd", "res://tools/landmarks/centennial_pool.gd",
	"res://tools/landmarks/landmark_parts.gd", "res://tools/landmarks/big_apple.gd", "res://tools/landmarks/merryman.gd",
	"res://tools/landmarks/cope_stadium.gd", "res://tools/landmarks/rv_park.gd", "res://tools/landmarks/country_club.gd",
	"res://scripts/world/ground_props.gd", "res://tools/map_import/ground_paint.gd",
	"res://scripts/rules/name_rules.gd", "res://scripts/player/name_tag.gd", "res://scripts/ui/name_prompt.gd",
	"res://scripts/main.gd", "res://scripts/save/save_director.gd", "res://scripts/save/save_format.gd",
	"res://scripts/rules/effect_rules.gd", "res://scripts/player/active_effects.gd", "res://scripts/rules/disc_records_rules.gd",
	"res://scripts/discgolf/vendor_camp.gd", "res://scripts/world/meepo_dock.gd", "res://scripts/player/meepo_rider.gd",
	"res://scripts/visual/character_animator.gd", "res://scripts/discgolf/disc_course.gd", "res://scripts/discgolf/disc_golf_director.gd",
	"res://scripts/ui/disc_golf_hud.gd", "res://scripts/rules/disc_golf_rules.gd", "res://scripts/rules/disc_flight_rules.gd",
	"res://scripts/rules/survival_rules.gd", "res://scripts/player/item_use.gd", "res://scripts/data/item_db.gd",
	"res://scripts/data/dialogue_db.gd", "res://scripts/ui/inventory_ui.gd", "res://scripts/ui/hud_icons.gd",
	"res://scripts/player/player.gd", "res://tests/big_update_test.gd", "res://tests/menu_test.gd", "res://tests/meepo_test.gd",
	"res://scripts/rules/bike_rules.gd", "res://scripts/vehicles/bike_mesh.gd", "res://scripts/vehicles/parked_bike.gd",
	"res://scripts/vehicles/bike_director.gd", "res://scripts/vehicles/bike_rider.gd", "res://scripts/vehicles/bike_sound.gd",
	"res://scripts/ui/bike_hud.gd", "res://tests/bike_test.gd", "res://tests/door_walk_test.gd",
	"res://scripts/rules/pool_rules.gd", "res://scripts/pool/pool_table.gd", "res://scripts/ui/pool_hud.gd",
	"res://scripts/player/sport_input.gd", "res://tools/landmarks/big_apple.gd", "res://tests/pool_test.gd",
	"res://scripts/visual/throw_pose.gd", "res://scripts/visual/arm_ik.gd", "res://scripts/discgolf/disc_mesh.gd", "res://scripts/discgolf/basket_mesh.gd", "res://scripts/discgolf/tee_box.gd", "res://tests/disc_look.gd"]


func _ready() -> void:
	var lines := PackedStringArray()
	var all: Array = PATHS.duplicate()
	for root: String in ["res://scripts", "res://tools", "res://tests"]:
		_walk(root, all)
	var seen := {}
	for p: String in all:
		if seen.has(p):
			continue
		seen[p] = true
		var s := load(p) as Script
		lines.append("%s %s" % ["OK  " if s != null and s.can_instantiate() else "FAIL", p])
		print("PARSE: " + lines[-1])
	var f := FileAccess.open("res://tests/_look/parse_check.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()


func _walk(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with("_") and not d.begins_with("."):
			_walk(dir + "/" + d, out)
