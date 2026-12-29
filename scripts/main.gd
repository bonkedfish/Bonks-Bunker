# Main — boots the level, runs the start screen (StartMenu: singleplayer offline / host / join, D-063), and (host only) spawns and
# removes player bodies as peers connect and leave; has CompanionDirector ("Companions", D-217) spawn the companions once per session (NpcSpawner), so clients only ever
# have the host's. MultiplayerSpawners replicate them to clients.
# Hosting opens the world picked in the menu through the Saves node (D-037).
# Also makes "Bikes" (BikeDirector, D-083: the parked motorcycles), "Weather" (WeatherDirector, D-099) and
# "SafeZones" (D-101: where hostiles stay away), "SuitWatcher" (D-104: the man in the suit) and the world-event
# nodes "DayNight", "Bed", "Encounters", "Oddities", "Collectibles" and "RareEvents" (D-105..D-110) on every peer,
# plus "Dread" and "ZombieVoices" (D-114: heartbeat, muffling, shake, grab overlay; zombie groans) and "Grass"
# (D-115: 3D grass around the camera) and "GunFx" (D-122: pooled muzzle flashes + ejected casings).
# D-221: started by scenes/boot.tscn (a loading bar while this scene is read); map cells and landmarks load behind the start menu (_when_loaded).
# "Vendors" (D-222: the six stands and all trade) and the ShopUI window; "PlaceNotes" and the NoteReader sheet (D-226).
# Any failed, timed-out or ended session reloads Main with a fresh lobby client (Net.leave_to_menu, D-091) and the
# start screen shows why (Net.menu_message).
# Depends on: Net autoload, scenes/player.tscn, SaveDirector ("Saves"), WorldPicker, PlayerIdentity, PauseMenu,
# CharacterCreator, AppearanceRules (a new body starts with a random look, D-096), BikeDirector, WeatherDirector,
# SafeZones, SuitWatcher, DayNight, BunkerBed, EncounterDirector, WorldOddities, CollectibleManager, RareEventDirector,
# Dread, ZombieVoices, GrassField, GunFx, MenuCinematic + LoadingScreen (D-195: landmark tour behind the start menu,
# Fallout 4 style loading screen until the map around the local player has loaded; both skipped when run with user args, i.e. tests).
extends Node3D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const CharacterCreator := preload("res://scripts/ui/character_creator.gd")
const ShopUI := preload("res://scripts/ui/shop_ui.gd")  # D-222
const NoteReader := preload("res://scripts/ui/note_reader.gd")  # D-226

@onready var players: Node3D = $Players
@onready var spawn_points: Node3D = $SpawnPoints
@onready var menu: Control = $UI/Menu
@onready var lobby_label: Label = $UI/LobbyLabel
@onready var saves: Node = $Saves

var code_field: LineEdit:
	get:
		return menu.code_field
var status_label: Label:
	get:
		return menu.status_label
var world_picker: VBoxContainer:
	get:
		return menu.world_picker

const START_WAIT_S := 300.0  # a landmark or cell that never comes must not keep anybody out

var _cinematic: MenuCinematic
var _loading: LoadingScreen


# D-221: in the real game (not in a test, a tool or --check-models) the map and the landmarks come in the background, so the start menu
# is there at once; whoever presses Play waits for the rest behind the loading screen.
func _enter_tree() -> void:
	var now := get_tree().current_scene
	if (now == null or now == self) and OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless":
		$World.background = true
		$Landmarks.background = true
		$Zombies.background = true
		$Lairs.background = true


func _exit_tree() -> void:
	CharacterAnimator.release_caches()  # D-198: before the engine shuts down (release builds crashed at quit)


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--check-models"):  # release.gd: are the real models in this build? (D-112)
		var problems := ModelCheck.check(self)
		print("MODELS: " + ("OK" if problems.is_empty() else "MISSING\n" + "\n".join(problems)))
		get_tree().quit(0 if problems.is_empty() else 3)
		return
	Keybinds.apply_saved()  # D-208 the player's own key bindings
	var shop := ShopUI.new()
	shop.name = "ShopUI"
	$UI.add_child(shop)
	var reader := NoteReader.new()
	reader.name = "NoteReader"
	$UI.add_child(reader)
	var pause := PauseMenu.new()
	pause.name = "Pause"
	$UI.add_child(pause)
	var creator := CharacterCreator.new()
	creator.name = "Creator"
	$UI.add_child(creator)  # after Pause: it sees Esc first and keeps the pause menu shut while open
	var bikes := BikeDirector.new()
	bikes.name = "Bikes"
	add_child(bikes)
	var weather := WeatherDirector.new()
	weather.name = "Weather"
	add_child(weather)
	var safe := SafeZones.new()
	safe.name = "SafeZones"
	add_child(safe)
	var watcher := SuitWatcher.new()
	watcher.name = "SuitWatcher"
	add_child(watcher)
	for pair: Array in [[DayNight.new(), "DayNight"], [BunkerBed.new(), "Bed"],
			[EncounterDirector.new(), "Encounters"], [WorldOddities.new(), "Oddities"],
			[CollectibleManager.new(), "Collectibles"], [RareEventDirector.new(), "RareEvents"],
			[Dread.new(), "Dread"], [ZombieVoices.new(), "ZombieVoices"], [GrassField.new(), "Grass"], [PlantReactor.new(), "PlantReactor"], [CropRows.new(), "CropRows"],
			[GunFx.new(), "GunFx"], [AnimalDirector.new(), "Animals"],
			[PhysPropDirector.new(), "PhysProps"], [FxDirector.new(), "Fx"], [HordeMotion.new(), "HordeMotion"],
			[SeasonDirector.new(), "Season"], [Discoveries.new(), "Discoveries"], [CompanionDirector.new(), "Companions"], [QuestSites.new(), "QuestSites"], [QuestWaves.new(), "QuestWaves"], [DetentionFight.new(), "DetentionFight"], [GearWobble.new(), "GearWobble"], [StreetLightDirector.new(), "StreetLights"], [VendorDirector.new(), "Vendors"], [PlaceDoors.new(), "PlaceDoors"], [PlaceNotes.new(), "PlaceNotes"]]:
		var node: Node = pair[0]
		node.name = str(pair[1])  # fixed names: their RPCs need the same path on every peer
		add_child(node)
	if $World.background:  # D-221 the companions' bodies, ready before a session puts them down (on a guest: while he is joining)
		CharacterAnimator.warm_clips(CompanionRules.IDS.map(func(id: String) -> String: return str(CompanionRules.get_def(id).get("model", ""))), true)
	menu.play_offline.connect(_on_singleplayer_pressed)
	menu.host.connect(_on_host_pressed)
	menu.join.connect(_on_join_pressed)
	Net.session_started.connect(_on_session_started)
	Net.session_failed.connect(_on_session_failed)
	Net.session_ended.connect(_on_session_ended)
	Net.lobby_code_changed.connect(_on_lobby_code_changed)
	multiplayer.peer_connected.connect(_spawn_player)
	multiplayer.peer_disconnected.connect(_remove_player)
	if OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless":
		_cinematic = MenuCinematic.new()
		_cinematic.name = "MenuCinematic"
		add_child(_cinematic)
	if FirstStart.needed():
		_show_loading(_menu_ready)
	if Net.menu_message != "":
		status_label.text = Net.menu_message
		Net.menu_message = ""


func _unhandled_input(event: InputEvent) -> void:
	if menu.visible or $UI/InventoryUI.visible or $UI/LootUI.visible or $UI/CraftingUI.visible or $UI/WorldMapUI.visible or $UI/QuestBookUI.visible or $UI/Subtitles.choosing \
			or $UI/Settings.visible or $UI/Pause.visible or $UI/Creator.visible or $UI/ShopUI.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_host_pressed() -> void:
	if not saves.host_open_world(world_picker.selected_slug(), world_picker.new_world_name()):
		status_label.text = "That save can't be read (see the output log)"
		return
	status_label.text = "Creating lobby..."
	_when_loaded(Net.host)


# Singleplayer (D-063): the same host flow on Godot's offline peer - no lobby, no internet.
func _on_singleplayer_pressed() -> void:
	if not saves.host_open_world(world_picker.selected_slug(), world_picker.new_world_name()):
		status_label.text = "That save can't be read (see the output log)"
		return
	_when_loaded(Net.start_offline)


func _on_join_pressed() -> void:
	status_label.text = "Connecting..."
	var code := code_field.text
	_when_loaded(func() -> void: Net.join(code))


func _on_lobby_code_changed(code: String) -> void:
	lobby_label.text = "Lobby code: %s" % code
	lobby_label.visible = not code.is_empty()


# D-221: go() once every landmark is in the tree and the map round the start is loaded: a host's or guest's RPCs then always find their nodes, and
# nobody drops into nothing. At once in tests (all of it was loaded in _ready).
func _when_loaded(go: Callable) -> void:
	_show_loading()
	if not $Landmarks.background:
		go.call()
		return
	if _cinematic:
		_cinematic.stop()  # its camera flight also decides which part of the map is loaded
		_cinematic = null
	for id: String in CompanionRules.IDS:
		CharacterAnimator.warm_next(str(CompanionRules.get_def(id).get("model", "")))
	var t := Time.get_ticks_msec()
	while is_inside_tree() and Time.get_ticks_msec() - t < START_WAIT_S * 1000.0 and not ($Landmarks.is_settled() and $Zombies.is_settled() and $Lairs.is_settled() and $World.settled_at($World.spawn_hint) \
			and CompanionRules.IDS.all(func(id: String) -> bool: return CharacterAnimator.is_warm(str(CompanionRules.get_def(id).get("model", ""))))):
		await get_tree().process_frame
	if is_inside_tree():
		go.call()


# How far the loading screen's bar is, and what it says.
func _load_progress() -> Array:
	var p := players.get_node_or_null(str(multiplayer.get_unique_id())) as Node3D
	if not $Landmarks.is_settled():
		return [$Landmarks.progress() * 0.5, "Setting up the town"]
	if p == null and not ($Zombies.is_settled() and $Lairs.is_settled()) and $World.settled_at($World.spawn_hint):
		return [0.8, "Waking the dead"]
	if p == null:
		return [0.5 + 0.3 * $World.progress_at($World.spawn_hint), "Loading the map" if not $World.settled_at($World.spawn_hint) else "Connecting"]
	return [0.8 + 0.2 * $World.progress_at(p.global_position), "Loading the map around you"]


# D-195: up from the moment Play / Host / Join is pressed until the local player stands in loaded map (a failed session
# reloads Main, which frees it).
func _show_loading(until := _local_ready) -> void:
	if is_instance_valid(_loading) and not _loading.fading:
		_loading.show_until(until)
		return
	if not ($Landmarks.background or _cinematic):  # a test run: no loading screen either
		return
	_loading = LoadingScreen.new()
	_loading.name = "Loading"
	_loading.progress = _load_progress
	add_child(_loading)
	_loading.show_until(until)


func _local_ready() -> bool:
	var p := players.get_node_or_null(str(multiplayer.get_unique_id())) as Node3D
	var w := get_tree().get_first_node_in_group("world_streamer")
	var cr := $UI/Creator  # 12-19: its bodies and fits are prepared behind the loading screen, not in the creator
	var ok: bool = p != null and (w == null or w.settled_at(p.global_position)) and $Landmarks.looks.settled_at(p.global_position) \
		and (not cr.visible or cr.prepared) and (not FirstStart.needed() or FirstStart.calm())
	if ok:
		FirstStart.done()
	return ok


# D-221 first start: the menu comes when its picture stands and no more shaders are being made.
func _menu_ready() -> bool:
	return $Landmarks.is_settled() and $World.settled_at($World.spawn_hint) and FirstStart.calm()


func _on_session_started() -> void:
	menu.hide()
	if _cinematic:
		_cinematic.stop()
		_cinematic = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if multiplayer.is_server():
		$Companions.host_spawn($NPCs)
		saves.host_start()
		_spawn_player(1)
	else:
		# D-213 Tube can say "joined" a moment before Godot's own peer is up; the RPC sent then was lost: no creator, no
		# name, and that player's character was never saved.
		while is_inside_tree() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING:
			await get_tree().process_frame
		if is_inside_tree() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			saves.register_player.rpc_id(1, PlayerIdentity.uid())


func _on_session_failed(reason: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Net.leave_to_menu.call_deferred(self, reason)


func _on_session_ended() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Net.leave_to_menu.call_deferred(self, "Lost the connection to the host (they quit, or the network dropped).")


func _spawn_player(id: int) -> void:
	if not multiplayer.is_server() or players.has_node(str(id)):
		return
	# Prefer a landmark's spawn markers (group "player_spawns", e.g. inside Bonk's bunker).
	var holder := get_tree().get_first_node_in_group("player_spawns")
	var points := (holder if holder else spawn_points).get_children()
	var spot: Vector3 = points[players.get_child_count() % points.size()].global_position
	var used := []
	for other in players.get_children():
		used.append(int(other.net_color))
	var p := PLAYER_SCENE.instantiate()
	p.name = str(id)
	p.net_color = PlayerColors.pick(used)  # D-092
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	p.net_look = AppearanceRules.random_look(rng)  # D-096: a saved character's own look replaces it
	p.position = spot
	p.net_position = spot
	players.add_child(p, true)
	saves.host_player_spawned(p)


func _remove_player(id: int) -> void:
	if multiplayer.is_server() and players.has_node(str(id)):
		players.get_node(str(id)).queue_free()
