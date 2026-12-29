# DECISIONS

Locked unless flagged. Each entry: decision — reason.

- **D-001** Godot 4.7.2, Forward+, Jolt physics (project defaults). — Already set up; Jolt is the stable 3D physics in 4.4+.
- **D-002** Host-authoritative: clients send intents only; host simulates movement and owns all state. — Project spec; stops client cheating, one source of truth.
- **D-003** Owning client predicts its own movement; host acks intent seq; client shifts by error vs its history at that seq. Other players interpolated 100 ms behind. Snapshots 20 Hz, intents 60 Hz. — Movement feels instant at any ping; cheap (no re-simulation).
- **D-004** WebRTC transport now (chosen over "ENet until combat works", 2026-11-08). Godot `WebRTCMultiplayerPeer` in server/client mode = star topology, host <-> each client. Godot maps reliable RPCs/spawns to a reliable channel and unreliable(_ordered) RPCs + synchronizers to unreliable channels. Needs the webrtc-native GDExtension in `addons/webrtc`. — Project spec; avoids a later rewrite of connection handling.
- **D-009** (2026-11-08, replaces D-007) Use the **Tube** addon (koopmyers/tube, MIT) for signaling: public WebTorrent trackers + STUN, host shares a session ID, no server to host and no port forwarding. Tube is star topology (host = server peer), so D-002/D-003 are unchanged. — Your call: zero hosting. Known risks: public trackers can be flaky (use several), Tube tested on Godot 4.5 (we're on 4.7.2), a forum report of tracker 403/TLS errors on 4.6.2, and no TURN so players behind symmetric NATs can fail until a TURN server is added to the TubeContext.
- **D-010** (2026-11-08) Hit detection is lag-compensated: clients send the host tick they are viewing with every intent; host rewinds target hit capsules (≤ max_rewind_seconds) and tests the shot in pure math, with a world raycast for walls. — Your call: "if it's on your crosshair, it hits" without trusting client hit claims.
- **D-011** (2026-11-08) Friendly fire ON, reduced (multiplier in `data/tuning/combat.json`, starts 0.25). — Your call.
- **D-012** (2026-11-08) Ammo: magazine + reload (R) + limited reserve per weapon, from data. — Your call; matches survival ammo scarcity.
- **D-013** (2026-11-08) Melee: arc swing with wind-up, hits every target in a cone in front. — Your call.
- ~~**D-014**~~ (superseded by D-015) Placeholder: respawn at spawn point after `respawn_seconds`.
- **D-015** (2026-11-08) Downed + revive: at 0 HP you're DOWNED (can't move/attack/be targeted), bleed out over `bleed_out_seconds` (30). A living teammate within `revive_range` (2 m) holds E for `revive_seconds` (3) to revive you at `revive_health` (30); bleed-out pauses while being revived. Bleeding out = DEAD, then respawn at spawn point after `respawn_seconds`. All numbers in `data/tuning/combat.json`. — Your call ("yes add that" to recommended option A); fits co-op.
- **D-016** (2026-11-08) First zombie: slow shambler (walks slower than players, dangerous in groups). — Your call.
- **D-017** (2026-11-08) Zombie awareness: sight (cone + line of sight, checked 5x/sec) + sound (weapon `noise_radius`; pistol loud, bat near-silent). They wander → investigate noise → chase what they see → give up after `lose_interest_seconds`. Downed players are ignored. — Your call.
- **D-018** (2026-11-08) Zombie attack: telegraphed swipe (arms raise during wind-up, hit lands only if you're still in reach and in front). — Your call.
- **D-019** (2026-11-08) Spawning: pooled zombies; host keeps up to `cell_cap` active, spawning at points ≥ `min_spawn_distance` from every player and either out of every player's line of sight or ≥ `far_spawn_distance` away (fog). The test yard counts as one cell until the streamed map exists. — Your call (cap) + my call on the far-distance exception, since the open yard has few hidden spots.
- **D-020** (2026-11-08) Zombie movement: runtime-baked navmesh (from group "navmesh_source") + NavigationAgent3D. — Technical; the map pipeline will bake per cell later.
- **D-021** (2026-11-08) Overweight: above `carry_capacity` you can't sprint and move at `overweight_speed_multiplier`; at `stuck_ratio` × capacity you barely move (`stuck_speed_multiplier`). Numbers in `data/tuning/inventory.json`. — Your call.
- **D-022** (2026-11-08) Inventory screen: sorted list with category tabs, weight and value per row (Tab or I). — Your call.
- **D-023** (2026-11-08) Containers are shared: one set of loot per container, host decides who gets each item (first come). — Your call.
- **D-024** (2026-11-08) Ammo is weightless (enforced in CarryRules for category "ammo"). — Your call.
- **D-025** (2026-11-08, my call, veto-able) Gun reserve ammo = that ammo item in your inventory; reload pulls from it. Weapons in the loadout are also inventory items (they have weight). — Makes looted ammo matter.
- **D-026** (2026-11-08, my call, veto-able) Containers roll loot from their loot table the first time anyone opens them; remaining contents are kept per `container_id` (what a save will store). — Saves stay small; no loot rolled for unvisited places.
- **D-027** (2026-11-08, my call, veto-able) Respawning after bleed-out keeps your inventory and magazine as they were (no free ammo, nothing lost). — Simplest; a death penalty can come later.
- **D-028** (2026-11-08) Map: OSM import pipeline (not hand blockout) for the Alpha neighborhood, ~200 m around 810 17th Ave = one cell. Steps run inside Godot on your PC (the build sandbox can't reach OSM): `tools/map_import/fetch_osm.tscn` downloads raw data → `build_cell.tscn` generates the cell. — Your call; same pipeline will do the whole city.
- **D-029** (2026-11-08) Bonk's house: generic 1-story layout for now, to be matched to the real house later. Bunker: medium multi-room (main room, bunks, storage, generator) under the backyard. Both are hand-built landmark layers placed by `data/map/landmarks.json`; the generator skips OSM buildings they replace, so re-imports never overwrite them. — Your call.
- **D-030** (2026-11-08, updates D-029) Bonk's house = OSM way 1056927162, west side of 17th Ave — confirmed by your street photo of 810 17th Ave (garage-forward L outline matches). Exterior rebuilt to match the photo (3-car garage, stone, porch columns, gables, beige siding, white fence, driveway). Interior still a guessed ranch layout until you describe the rooms. Porch made flush with the floor (no steps) so players can walk onto it. Bunker moved back so its hatch is in the fenced yard. — Your info + my layout call.
- **D-031** (2026-11-08) Bonk fights alongside the group: host-run AI follows the nearest player, shoots zombies he sees (pistol, infinite reserve ammo, some spread, reaction delay), bats them up close. His shots and swings never hit teammates. Teleports to the group if left > `teleport_distance` behind. — Your call.
- **D-032** (2026-11-08) Bonk is essential: at 0 HP he's downed; he gets himself up after `self_revive_seconds` (20) or sooner if a player holds E. Never dies. Zombies target him like a player; players' friendly fire hurts him at 25%. — Your call.
- **D-033** (2026-11-08) Dialogue = own JSON system: `data/dialogue/bonk.json` holds barks (context → lines) and trees (nodes with speaker, text, choices → next, end), validated by DialogueDB. — Your call; fits data-driven rule.
- **D-034** (2026-11-08) Co-op talk: one player talks to Bonk at a time (E); they pick replies with the mouse; everyone within `subtitle_range` sees Bonk's lines and the chosen reply as subtitles. — Your call.
- **D-035** (2026-11-08) Players and Bonk stay solid to each other; when a player walks into Bonk (within `dodge_trigger_distance`, moving toward him) he sidesteps away from their path, or the other side, or backs out ahead of them (stairwells). Spots must be on the navmesh with a clear knee-height ray. Tuning in bonk.json. — Your call (B over pass-through / leave as is).
- **D-036** (2026-11-08) Caption style like Fallout 4: speaker name over the line, centred low, white text with dark outline, no box; one speaker at a time (player's reply first, then Bonk); reply options as plain outlined text, amber on hover. — Your call (reference screenshot).
- **D-037** (2026-11-09) Saves: host-only, one JSON file per named world in `user://saves/` (menu lists worlds + "New world"). Autosave every `autosave_seconds` (300) + F5 quicksave + on window close; a leaving player's character is captured when they disconnect. The host's save holds every player's character, matched by a per-install random ID (`user://player_id.txt`) the client sends on join; characters resume where they saved (new ones get the starting kit in the bunker). Stored: version, containers opened (what's left), each character's position/health/items/magazines, Bonk's position/health. Not stored: zombies (respawn). Downed/dead saved at revive health. Writes are temp-file + rename with a `.bak` of the previous save. — Your calls: autosave+quicksave, host keeps everyone, several worlds, resume where saved.
- **D-038** (2026-11-09) Quality tiers Low/Medium/High in `data/tuning/graphics.json` (render scale + FSR, shadows on/distance/atlas, MSAA, FXAA, SSAO on High only, view distance, FPS cap). First launch auto-picks from the GPU (integrated → Low, RTX/RX 6000+/Arc → High, other discrete → Medium); Esc settings menu has Auto/Low/Medium/High, saved per PC in user://settings.cfg. Perf report: budgets (frame 16.7 ms, 2000 draw calls, 3M primitives, 2 GB RAM, 3 GB VRAM) turn F3 values red; the host logs a CSV sample per second to user://perf (newest 10 kept). — Your calls: standard set, auto + menu, budgets + log.
- **D-039** (2026-11-09) Streaming map: ~2 km square around the house (8×8 cells of 256 m), real USGS 3DEP elevation (map-center height = y 0), full-detail cells within 1 ring of a player (3×3), low-detail shells (one mesh/draw call per cell) out to the view distance. Pipeline (re-runnable): fetch_osm (bbox) → fetch_elevation (USGS) → build_cells (terrain, buildings, roads, spawns, prebaked per-cell navmesh, far shell, index.json). — Your calls: 2 km, 256 m, USGS now, shells.
- **D-040** (2026-11-09) Missing buildings come from Microsoft Global ML Building Footprints (CDLA Permissive 2.0, aerial-imagery footprints + height estimates): pipeline step fetch_buildings downloads the level-9 quadkey tile(s) for the map square; build_cells adds every footprint that doesn't overlap an OSM building (OSM wins) or a landmark. Credit in CREDITS.md. — Your call (over Overture / procedural).
- **D-041** (2026-11-09) Art direction: realistic, built from free CC0 assets (Poly Haven-style photo textures + CC0 models), procedural roofs/facades on generated buildings, instanced trees/cars/debris. Every asset download is listed (file, source, size) and approved first. — Your call (over stylized low-poly / paid assets).
- **D-047** (2026-11-09) Yanney Park + water. Build Yanney Park (Gottschalk Tower, Yanney Park Lake + the west pond,
  amphitheater, Environment Resource Center/marina, Splashground, The Gardens at Yanney Park with the 7 themed gardens,
  courtyard and Yanney Pavilion), the Tailrace canal behind Bonk's house and the Platte north channel, in the same
  style as the rest of the town (photo textures + low-poly props). WATER: swim — shallows wade, deep water = slow
  swim, no shooting/sprinting, zombies don't path into it. TOWER: climbable switchback stairs to the top deck.
  CONDITION: overgrown but recognizable (wild beds, dead grass, cracked paths, faded/rusty tower, some broken windows,
  abandoned boats). Sources: OSM (lake, canal, Platte, park, paths, tower, buildings; fetch_osm now also pulls
  water/waterway/leisure/grass), satellite view (gardens + pavilion in the NW corner off W 11th St, west pond), the
  user's photos (tower, gardens aerial, amphitheater/lake view), cityofkearney.org (tower 80 ft, gardens 12.6 acres).
  — User choices (recommended options). Survival stage 2/3 (drops, workbench) paused until this is done.
- **D-046** (2026-11-09) Survival + items. Hunger/thirst MEDIUM: meters drain over ~1 h of play (thirst faster); low =
  slower healing + sprint, empty = slow health loss that can down you; food/water can be shared. Item use is TIMED
  (quick-use keys + inventory Use button; bandage ~2 s, eat/drink ~1.5 s; moving or being hit cancels; host checks
  you own it and applies the effect). DROPPED items land in the world as pickups anyone can take, saved with the
  world, per-cell loose-loot cap (oldest removed). CRAFTING only at a workbench in Bonk's bunker, recipes in data.
  — User choices (all recommended options).
- **D-045** (2026-11-09) Phase 4 characters: Quaternius CC0 models + animations (Zombie Apocalypse Kit: survivors,
  zombie types, dogs; Universal Animation Library if more clips are needed), stylized low-poly to match the generated
  trees/cars. Animation is presentation only, driven by the host-replicated movement/state (net model unchanged).
  First person: animated arms holding the weapon; other players see the full body. Order: zombies, other players'
  bodies + FP arms, Bonk. — User choice: lightest option, no license strings, consistent style.
- **D-044** (2026-11-09) Realism phase 3 (clutter + atmosphere): 13 Poly Haven CC0 models approved (130.7 MB:
  covered_car, modular_electricity_poles, street_lamp_01, fire_hydrant, metal_trash_can, concrete_road_barrier,
  modular_chainlink_fence, old_tyre, rusted_wheel_rim_01, utility_box_01, trashbag, cardboard_box_01, Barrel_01),
  placed by the map pipeline from the street layout. Cars: MIX of generated low-poly wrecks (sedan/pickup/SUV, rust,
  faded paint, some burned) + the tarp car. Atmosphere: keep the dusty brown haze, tuned (sky gradient, warmer sun,
  softer shadows, distance haze), no download, no day/night. — User choices: variety over all-photo-real cars;
  cheapest atmosphere that keeps the established look.
- **D-043** (2026-11-09) Realism phase 2 (ground): roads and sidewalks are real meshes built by the map pipeline from
  OSM ways (strips with curbs and lane lines) on grass ground, not painted into the terrain. Trees: MIX — generated low-poly
  leafy street/yard trees + Poly Haven CC0 shrubs and dead trunks (instanced, LODs). Ground textures approved: road_damaged,
  concrete_floor_damaged_01, withered_grass, gravel_road, grey_roof_01 (44.4 MB). — User choice: sharp edges and curbs
  worth 2-4 extra draws per cell. User first picked Poly Haven trees, then switched to the mix once the listing showed
  Poly Haven has no Midwest deciduous trees and its pines/firs are 487-937 MB. Shrub/trunk model list still needs approval.
- **D-042** (2026-11-09) Building looks phase 1 (inside D-041): 5 Poly Haven CC0 textures at 2K (user approved list,
  34 MB, `tools/assets/fetch_textures.tscn` + `data/art/textures.json`, md5-checked). Looks/classes/roofs/windows in
  `data/art/building_looks.json`: shed <40 m² planks + 20° gable, house <400 m² siding 75% / brick 25% + 30° gable
  (if footprint ≥85% of its oriented rectangle, walls then follow that rectangle), large = brick/concrete + flat roof.
  Windows are drawn by `shaders/building_wall.gdshader` from UVs (no geometry); 25% boarded, 20% broken. Picks are
  hashed from the footprint centre so a re-import gives the same street. — Biggest visual jump for the cost: ≤5 extra
  draw calls per cell, no new meshes to author.
- ~~**D-007**~~ (superseded by D-009) Signaling server written in GDScript inside this project (`server/`), started with user arg `--signaling-server` (headless for hosting). Lobby = 5-char code; host is peer 1; clients may only signal the host; server forwards only whitelisted fields. — No extra runtime to install; same code locally and when hosted.
- **D-008** ICE servers + signaling URL/port live in `data/net/network.json`. STUN = Google public servers. TURN not configured yet (open: provider choice). — Data-driven so hosting changes don't touch code.
- **D-005** Movement tuning in `data/tuning/player_movement.json`, validated by `DataLoader` against `MovementRules.SCHEMA`. — Project spec: tuning by data.
- **D-006** Gray box built with CSGBox3D + use_collision. — Fast to edit in editor; throwaway, replaced by the import pipeline.
- **D-048** (2026-11-09) Bigger map = "landmarks box" 7.68 x 5.12 km (30 x 20 cells of 256 m), x -1280..+6400 m,
  z -2816..+2304 m from 810 17th Ave: Bonk's house, Yanney Park, UNK, downtown, the Platte channels and the Archway
  (40.669747 N, 99.038342 W = x +5511, z +1412). Origin stays at the house so landmark/save coordinates don't move.
  ~600 cells, ~2 GB in the project folder, ~8 min rebuild. Player map: full-screen map on M drawn from the real
  roads/buildings/water, landmark labels, markers for you, teammates and Bonk, zoom + pan; no minimap/compass;
  no fog of war (whole map shown). — User choices (all recommended options).
- **D-049** (2026-11-09) The Archway landmark + Evan "Jerkin'" Jenkins. Build the Great Platte River Road Archway
  over I-80 (its real spot, x +5511 z +1412) in the generated-landmark style: towers, timber facade, roof, stairs up
  into a walkable museum deck (exhibit rooms, Evan's camp) with LOTS of loot containers. Evan is an unhinged but
  friendly hermit living in the Archway: rambling, paranoid dialogue with hidden hints, gives/trades loot, never
  fights. He's based on a real friend who's in on the joke: keep the crazy affectionate/inside-joke, no real-life
  personal details. — User choices (recommended options).
- **D-050** (2026-11-09) Bonk is spawned by the host at session start through an NpcSpawner (MultiplayerSpawner,
  main.tscn "NPCs") instead of being a static node in main.tscn, so a client can never have its own local Bonk
  (alpha testers saw two Bonks). — Bug fix after the first real alpha session.
- **D-051** (2026-11-09) Evan is a crazy TRADER with deep lore, not a tutorial NPC: survival tips removed.
  Lore: ex-government insider ("Maintenance, Level Two") who fixed the escalator and "the machine under it" - a
  government listening/relay station hidden in the Archway (antennas in the tower eagles). It sent "ACKNOWLEDGED"
  four days before the strike; "the Suits" (he never names the government faction) went underground on a Tuesday;
  S.O.U.P. (the soup running gag) is their program that steers the glowing nuclear storms to keep the land sick
  and people small; the machine still hums nightly at 3:12; an eagle keycard is a hook he'd buy. Trades stay
  dialogue swaps (repeatable): tape->15 ammo, 3 scrap->painkillers, 2 beans->3 jerky, wrench->10 ammo,
  car battery->9mm pistol. — User: "Ex-government insider", "Dialogue trades". Names/terms are placeholders in
  data/dialogue/evan.json; the keycard is a lore hook only, no quest built.
- **D-052** (2026-11-09) Chems = timed buffs with side effects (Fallout-chem style), no addiction. Items with a use
  block "effect" start an effect from data/effects/effects.json (pure EffectRules, host ActiveEffects on the player,
  net_effects replicated). Mods multiply: damage_taken (Health.damage_mult), move_speed (owning client predicts),
  hunger/thirst drain (Needs.drain_mult); heal_per_second; local screen tint (pulsing hue) + FOV change. Effects
  chain into comedowns via "after". Not saved. Items (new "chem" category / Chems tab): Meekachu's Kush (Baked),
  Magic Mushrooms (Tripping), Acid Tab (Tripping -> Fried), Molly (Rolling -> Comedown), Black Tar (Nodding ->
  Dope Sick). All numbers are placeholders in data. — User: "Timed buffs + side effects".
- **D-053** (2026-11-09) Chillers HQ = the Nebraskan Student Union at UNK (replaces OSM way 193151052, flat pad):
  walkable ground floor (lounge, dining corner, grow room in the old ballroom, Meekachu's throne room), upper storey
  exterior only, campus camp on the south lawn. Leader "Meekachu" (nameplate) - permanently stoned, intense
  dialogue, sells chems by repeatable barter (beans->Kush, water->shrooms, painkillers->acid, bandages->molly,
  20 ammo->black tar, car battery->kush+molly; a free sample). Chillers Bongo, Skyler, Patches (shared short tree).
  Lore (placeholders in data/dialogue/meekachu.json): Chillers survived finals week in the union basement (311 in,
  42 out); the Suits visit twice a year and take one person each time, wanting people immune to the storms;
  Dr. Halvorsen (storm notebook, immune) went west along the river; janitor Gus followed Suit trucks south to where
  the tracks stop; Meekachu connects Evan's story; Bonk owes him a lighter. Real friend, in on it. — User choices:
  "One HQ + campus camp", name "Meekachu", "he's in on it".
- **D-054** (2026-11-09) Main quest + quest system. Party-shared quest flags (host-owned QuestDirector, synced,
  saved as world.quests); pure QuestRules; quests in data/quests/quests.json (file order = story order); objectives
  complete by dialogue node flags, reach_m, have, boss deaths (boss_<id>_dead) and kill counters (kills_<id>);
  rewards go to every player. Dialogue gets node "flag(s)", choice "requires", tree "starts"; NPCs get
  show_requires / hide_requires. Quest book on J (track a quest), HUD tracker top right with distance, toasts,
  yellow diamond on the M map, boss bar. Act 1 playable: Five Years of Static (Bonk -> Archway -> Evan),
  The Collector (Evan -> Meekachu: the Suits' collector), Detention (Kearney High: free Wren, kill Hunter Conner,
  take the eagle keycard), Acknowledged (keycard to Evan, printout to Meekachu, Gus). Side quests: Before the World
  Ended (Bonk's lighter), Forty Jerky and an Apology, Lab Supplies (Patches), Skyler's Sister (Wren), Hall Pass,
  Faculty Meeting. Acts 2-4 (South of the River / S.O.U.P. / Clean Shirts: Site Granary, storm relays, the Director)
  are outline only (locked_note). All text/names placeholders in data. — User request; built after an interrupted run
  (designs taken from that run, recommended defaults).
- **D-055** (2026-11-09) Kearney High School POI (OSM way 1024257250, map ~(-1500,-90), west of Yanney/Bonk's house):
  generated full interior (north classroom wing + detention/holding cells, science lab, library, front office,
  lobby, cafeteria, auditorium, gym, weight room, locker rooms) via LandmarkKit; LairDirector spawns placed enemies at
  landmark markers (wake within 42 m, sleep beyond 95 m, mobs respawn after 15 min, bosses never once killed).
  New mobs: Hall Monitor (fast, fragile), Linebacker (tank), Lunch Lady (ranged slop). Bosses: The Bearcat
  (auditorium, enrages), Big Darlene (cafeteria, ranged), Hunter Conner (gym; the Suits' collector, armed ranged boss,
  talks first then fights, enrages at 50%, drops the eagle keycard). Hunter is based on a real friend: keep it
  affectionate. Import area widened west to x -1792 (32 x 20 cells) to include the school.
- **D-056** (2026-11-09) Filler looting between landmarks: lootable spots across the generated neighborhoods
  (cars, mailboxes, porches, garages, dumpsters) placed by the import pipeline with stable IDs and per-cell caps,
  plus ~10-15 small walk-in POIs (gas stations, corner stores, pharmacy) at real OSM shop/fuel spots. — User:
  "Loot spots + small POIs".
- **D-057** (2026-11-09) The Meepo electric longboard is an explicit exception to "everything on foot": found in
  Bonk's bunker; a hotkey hops on/off; ~2.5x run speed; battery drains while riding and recharges at the bunker;
  no shooting while riding; big hits knock you off. — User: "Ride, no shooting".
- **D-058** (2026-11-09) More characters/animations: Quaternius Universal Animation Library [Standard] (13 MB) +
  Universal Base Characters [Standard] (122 MB), CC0, downloaded from quaternius.itch.io with the user's OK; base
  bodies dressed with tinted clothing materials. — User: "Quaternius", "Yes, download both".
- **D-059** (2026-11-10) Downtown bars as hand-built landmarks with full interiors on two levels: Copperfields
  (13 E 21st, NE corner of 21st & Central; ground + basement), Brix (across 21st from Copperfields; ground +
  upstairs), The Other Side (15 E 24th, north side east of MONA; ground + basement), Gillie's (1822 Central, west
  side; ground + upstairs). Positions estimated from the address numbering (odd = north / east side) and the
  Microsoft footprints; each landmark also rebuilds the rest of its merged downtown block as closed storefronts.
  One data file + one generic bar builder. — User: "Ground + basement/upstairs".
- **D-060** (2026-11-10) Raiders: a second hostile faction on the existing enemy body (enemy "faction"; bodies of
  different factions see and fight each other, ranged shots never hit their own side). Mixed gunners (ranged,
  armed) and brutes (bat melee); they guard their bases and also fight zombies that wander in. — User: "Mixed guns
  + melee".
- **D-061** (2026-11-10) Raider looks: our Quaternius base bodies with raider outfit colours plus primitive gear
  props built in code (masks, bandanas, shoulder pads, spikes, mohawks) attached to bones. No download. — User:
  "Dress our Quaternius bodies".
- **D-062** (2026-11-10) Raider district: barricades and lookouts close the Central Ave bar blocks, raider camps in
  all four bars, boss "Copperhead" in the Copperfields basement, and a side quest "Last Call" (scout the barricade,
  kill raiders, kill Copperhead) that is open from the start. — User: "Same, plus a side quest".
- **D-063** (2026-11-10) Start screen "Bonk's Bunker": Singleplayer (offline: OfflineMultiplayerPeer, no lobby,
  no internet; friends can't join), Multiplayer (the existing host/join with a lobby code), Settings, Controls
  (keybind list), and saved worlds with Delete. — User: "Offline, no lobby".
- **D-064** (2026-11-10) Quest tracking: tick/untick any number of active quests in the quest book; HUD lists up to 3
  tracked objectives, the map shows a diamond for each; newly started main quests auto-track. Per player, local only.
  — User: "Several at once".
- **D-065** (2026-11-10) Meepo tuning: ~30 minutes of riding per charge, instant recharge at the dock, a bit faster;
  no weapon bob while riding. Loot window: Take 1 / Take stack / Take all. Downtown bars on the world map. — User.
- **D-066** (2026-11-10) HUD icons drawn in code (flat vector shapes, no download): health, food, water, Meepo
  battery, and one per active chem effect. — User: "Draw them myself in code".
- **D-067** (2026-11-10) Minimap top left, rotates with the player (facing up): teammates, Bonk, tracked-quest
  diamonds, POI/landmark markers; the F3 perf overlay moves to the right. — User: "Rotates with you".
- **D-068** (2026-11-10) Pause menu on Esc: Resume, Settings, Controls, Save & Quit (to the start screen), Quit to
  desktop. Singleplayer freezes the game; co-op keeps running. Meepo cruise 15 m/s, Shift boosts to 20 m/s at 3x
  battery drain. — User: "Pause freezes solo only + boost".
- **D-069** (2026-11-12) Disc golf minigame: Centennial Park DGC (Kearney; UDisc "centennial-park-6iCA": 9 holes,
  all par 3: 193, 178, 189, 195, 214, 218, 208, 167, 283 ft; hole 1 by the south entrance; hole 6 has a long and a
  short pad; Mach II baskets). Tee/basket positions from the user's UDisc screenshots (not on the website).
  Throw: hold left click to charge power, aim with the camera, tilt hyzer/anhyzer, backhand/forehand toggle; flight
  from real speed/glide/turn/fade numbers. Three discs: driver, mid-range, putter. Played in the world with the
  party (course box at hole 1, shared scorecard, best scores saved, zombies kept out of the park during a round);
  host-authoritative flights. Small loot reward by score (par or better more, ace = rare). — User.
  Build notes (inside the approved design): tilt is Z / X or the mouse wheel, not Q / E (E is Use); F swaps
  backhand / forehand, 3 takes out / cycles discs, Q holds the scorecard (Tab is the inventory). Each player plays
  their own disc, no turn order; max 8 strokes a hole then pick up; leaving the park (60 m out) drops you out.
  The host simulates the whole flight at once on the fixed 60 Hz step at throw time and sends the path to everyone
  (no per-tick disc traffic). Course trees traced from the UDisc satellite screenshot into
  data/discgolf/centennial_trees.json (planted by build_cells through the landmark's plants_file); tree crowns
  knock discs down. Disc golf items: Wasteland Driver 12/5/-1/3, Prairie Midrange 5/5/0/1, Bunker Putter 2/3/0/1,
  Golden Ace Disc (ace trophy). Hole 6 uses the long pad only.
- **D-070** (2026-11-12) Street signs at every street intersection on the whole map (OSM names, built into cells by
  the import pipeline) and street names on the minimap. — User (whole map, as accurate as possible).
- **D-071** (2026-11-12) Disc golf scorecard is hidden once you leave the course area after a round. — User.
- **D-072** (2026-11-12) Map expanded 2 km west (8 more cell columns) to take in Hwy 30 and Cottonmill Park;
  re-download OSM (Overpass), USGS 3DEP elevation and Microsoft building footprints for the wider box. — User.
- **D-073** (2026-11-12) Cottonmill DGC added as a second disc golf course, holes traced from the user's UDisc
  screenshot (the layout drawn there, incl. the hidden "9 1/2"). — User.
- **D-074** (2026-11-12) Drop Zone (101 11th Ave by Kea Lake; 32 bays on 2 levels) at its real spot: Topgolf-style
  range target game, the 18-hole outdoor putting course and the 4 pickleball courts all playable. Swing = hold to
  power, aim with the camera, club (driver / 7-iron / wedge) sets distance and loft. Layout from the user's
  overhead screenshot (pending). — User.
- **D-075** (2026-11-12) Project + GitHub repo live in C:/1Bonks_Bunker (copied out of OneDrive; old folder kept as
  backup). Releases are built on the user's PC by tools/release/release.tscn (option A of A/B/C — not GitHub Actions)
  and published as ONE GitHub prerelease with Windows + Mac together. Version = highest alphaX.Y tag on GitHub + 0.1,
  starting at alpha2.1 ("new release" -> run the tool). Mac build is universal, ad-hoc signed, not notarized.
  world/generated/cells/ (2.4 GB) and builds are gitignored; cells are rebuilt by build_cells.tscn. Files over
  1.9 GB are split into .001/.002 parts (GitHub caps release files at 2 GiB). Repo default: Bonks-Bunker, private
  (data/release/release.json). — User picked A.
- **D-076** (2026-11-13) Disc golf group play, replaces the D-069 build note "each player plays their own disc, no
  turn order". One thrower at a time, shown to every player. Tee order = best score on the previous hole first,
  ties random (hole 1 random). Mid-hole: the player furthest from the basket throws next ("away", the real rule).
  All tee shots go before any second shot. The group moves to the next tee when everyone has holed out or picked up.
  White see-through tracer behind each thrown disc, kept until its thrower walks up to the disc. Basket: on-screen
  marker (arrow + feet, shows through trees, pinned to the screen edge) and a glowing band. The minimap shows the
  tee pad as well as the basket. Ace = kill-cam replay on every screen: all players locked and invulnerable,
  zombies frozen for the replay, then play resumes. Wind: 0-15 mph, shifts about every 30 s during a round, small
  effect on flight, speed and direction on the HUD. — User (options: freeze everyone / away from basket /
  breezier shifting wind / on-screen marker).
- **D-077** (2026-11-13) Sound. Recorded CC0 sound files (option B of A synthesize / B CC0 pack - the user downloads
  them; nothing is synthesized), played by an `Sfx` autoload from data (event ID -> folder of variant files, tuning
  in data/audio/sounds.json) with pooled 3D voices (option A of A autoload+data / B per-scene players). Ambience =
  looping wind bed + random distant one-shots every 15-60 s, 40-120 m away (option A of A / B single loop). SFX and
  Ambience volume sliders in Settings (yes). Scope asked: eerie open ambience, all weapon sounds, consuming items,
  jumping, taking damage, disc hitting the chains. - User.
  Build notes (inside the approved design): a landing thud goes with jump; the disc clanking off the tray/pole is a
  second basket sound; jump/land/reload/dry click are heard by that player only; shots, melee hits, hurt, item use
  and basket hits are heard by everyone nearby. No hurt sound for hunger/thirst damage.
- **D-078** (2026-11-13) Kenwood Elementary + Centennial Park pool. Kenwood (915 16th Ave, ~200 m east of Bonk's
  house) = loot + light zombies (option A of A loot+light zombies / B lair + boss / C survivor shelter): full
  interior, school loot, a handful of plain shamblers on lair markers, no boss. Layout = best guess fitted to the real
  footprint (option B of A user describes rooms / B best guess): OSM way 1056847663 + Microsoft footprint + Esri
  imagery show the CURRENT modern single-storey flat-roof school (the 1935 PWA building was elsewhere): north
  classroom wing, central block, tall NE hall (gym, longest roof shadow), tall south hall (cafeteria / multipurpose),
  kitchen + mechanical east of it, office + secure entry at the south tip by the parking lot, angled Pre-K wing west.
  Centennial pool = DRAINED (option B of A filled + swim / B drained / C murky): not in OSM; from Esri imagery: 24.5 x
  29.5 m basin, zero-depth beach curving across the SW corner, big mushroom spray, concrete deck, bathhouse +
  concessions on the south side (matches the Microsoft footprint), 6 ft max depth (city site). Leaves, debris,
  deflated floaties, a couple of shamblers in the deep end. Fence kept clear of disc golf holes 2 and 3. - User.

- **D-079** (2026-11-13) Five more landmarks with exterior + interior + loot, on their real footprints: Big Apple Fun
  Center (500 W 4th St), Kearney RV Park & Campground (1140 E 1st St), Kearney Country Club (2800 19th Ave; the golf
  course is scenery only - ground, greens, bunkers, ponds, cart paths, tee signs, flags - NO golf gameplay code yet),
  Cope Stadium at Foster Field (UNK), Merryman Performing Arts Center (225 W 22nd St). Dressing VARIED per place:
  Merryman nearly intact, stadium + country club looted, Big Apple partly burned, RV park lived-in as a camp. Enemies:
  light shamblers at Big Apple, Country Club, stadium and Merryman; the RV park is a raider camp (D-060 raiders).
  Loot Kenwood-level (about 12-20 containers each), existing tables plus a few new themed tables. No unique items for
  now. - User (options given: looted-like-Kenwood / varied / heavily ruined; shamblers+RV raiders / shamblers
  everywhere / mostly quiet; Kenwood-level / rich at two / sparse; no uniques / one per place / stadium only).
- **D-080** (2026-11-13) Country club course surfaces (greens, tees, fairways, bunkers, cart paths) are PAINTED onto
  the terrain by build_cells from landmark "ground_paint" polygons (OSM golf features, way ids kept): overlay triangles
  clipped to each terrain triangle at ground + a few cm, one mesh per paint material per cell, streamed with the
  cells. Flags and tee signs drop onto the ground with a ray when their cell loads (like the disc golf baskets).
  Ponds stay the existing OSM water. Still no golf gameplay (D-079). - User (options: paint onto terrain / separate
  draped mesh / flatten the whole course with a pad).
- **D-081** (2026-11-13) Player names: each character is named PER WORLD - the first time you enter a world (host or
  join, singleplayer too) a "Name your survivor" prompt opens; the name is kept on that character in the world save
  (players.<key>.name) and comes back on later visits, no prompt. Other players see it on a name tag over your head:
  fully visible to 30 m, fades out by 40 m, hidden behind walls (no health bar, not through walls). Host cleans names
  (printable, spaces collapsed, max 20 chars). - User (options: main menu field / per world character / ask every
  time; name fading with range / name + health bar / always through walls).
- **D-082** (2026-11-14) Big update — User.
  * Hunger/thirst drain 3x slower: ~3 h to empty hunger, ~2 h thirst (CHANGES D-046's "~1 h", at the user's ask).
  * Chems compound (CHANGES D-052's "using it again restarts the timer"): each dose adds its time up to a cap and
    raises strength up to max doses; effects fade out at the end; the comedown is scaled by how high you got (weak,
    slow). Stronger and longer than before. Options were: stack to a cap + comedown / no limit / overdose risk.
  * Alcohol: beers, seltzers, shots and mixed drinks give a "Drunk" level (1 per drink, ~40 s each, ~5 min max).
    BRUTAL at 8+ drinks (user pick over heavy / light): screen sway, view drift, stumbling, double vision, blurred
    edges, camera lurches, vomiting (lose food + water, stop for a moment).
  * Being drunk or high wobbles gun aim (the view drifts) AND disc throws, visibly: the power bar jitters and the
    host adds power / angle error by how impaired you are (user pick over gun-only / mild).
  * John Pork's tent at the start of both disc golf courses: vendor selling water, food, chems and booze cheap
    (barter, like Evan), a Meepo charging dock, and a course records board.
  * Records board: this world, per player — best round, best per hole, aces (user pick over all-worlds / rounds only).
  * Meepo dock is usable: E puts your board in the dock (charged instantly — D-065 kept, user pick) and E takes it
    back; you can't ride while it's docked. Standing near a dock still charges as before.
  * Throw animation other players see (wind-up + release with the disc in hand).
  * Disc in water: it stops at the surface, +1 stroke, next throw from the spot where it crossed onto the water
    (real disc golf OB rule) — the old code let it fall through the lake bed and travel on under the land.
- **D-083** (2026-11-14) Motorcycles — User. A second exception to on-foot travel (after the Meepo, D-057).
  * Five bikes, fictional makes, built in code (no download): dirt 250, supermoto 450, cafe racer 500, sport 600,
    cruiser 1200. Stock colour schemes only, one picked at random when a bike spawns (user pick over a paint
    station / both).
  * Mayhem-style handling (user pick over arcade cruising / stunt-heavy): A/D lean-steer, W throttle, S brakes,
    Space leans back (throttle wheelies, air pitch), Ctrl leans forward (brake stoppies, air pitch), jumps off
    slopes; a bad landing, looping a wheelie, an endo or a hard hit throws you off and hurts.
  * Manual gearbox WITH clutch (user pick over no clutch / manual + auto): hold Shift for the clutch, E / Q shift
    up / down, N + 5-6 gears, rev limiter per gear, the wrong gear bogs, letting the clutch out at too few revs
    stalls (B restarts, clutch in or neutral).
  * Found + fuel (user pick over a bunker garage / starter + found): parked on streets, at most one per map cell,
    the same bikes for the same world; runs on gas, gas cans from loot (gas stations, garages, car trunks,
    junk piles), R refuels while stopped. Where a moved bike was left is world state in the save.
  * No shooting and no weapon in hand while riding (user).
  * My calls: third-person chase camera while riding (V switches to first person), F gets off (only when slow),
    the host simulates the bike from the rider's intents and the rider's client predicts it.
- **D-084** (2026-11-14) Pool (billiards) at the Big Apple — User.
  * Both bar-room tables become real 7-ft tables (the decoration props are replaced), placed by the Big Apple
    generator as PoolTable nodes so a re-import keeps them.
  * Simple 8-ball (user pick over free play / 8-ball + 9-ball): solids vs stripes decided by the first ball
    pocketed after the break, sink the 8 last, a foul (scratch, hitting nothing, hitting the wrong group first)
    gives the other player ball in hand, potting your own ball keeps your turn, the 8 early or on a foul loses,
    the 8 on the break is re-spotted.
  * First person at the table (user pick over a top-down 247-style view / top-down + 3D replay): walk around the
    table, aim where you look from the cue ball (aim line + ghost ball while it's your shot), hold left click for
    power, release to shoot; ball in hand = click the felt to put the cue ball down.
  * Players + solo practice (user pick over players only / + Bonk AI): E at a table takes a seat (two seats);
    alone you practise on a full rack, a second player starts a match; others watch. E again or walking away
    leaves. Games aren't saved.
  * Host-authoritative like the other sports: the shooter sends only power + aim, the host runs the shot (pure
    PoolRules) and sends every peer the ball paths to play back.
- **D-085** (2026-11-14) alpha2.5 tweaks — User.
  * Bikes turn sharper: new tuning `turn_grip` (2.0) multiplies the turn rate a lean gives at speed, so the
    radius is half what the lean physics alone would give (11.8 m at 56 km/h on full lean, was ~24 m).
    Kept as one tuning number rather than per-bike, so lean_deg still makes the cruiser the widest.
  * Booze lasts 3x: drunk `seconds` 30 -> 90 per drink, `hold_seconds` 120 -> 360. Chems unchanged.
  * The bottom-right performance readout can be turned off: Settings > "Show performance stats (F3)", saved per
    PC in user://settings.cfg [ui] debug_overlay. F3 still toggles it and writes the same setting.
  * The riding controls are listed in the bottom-right corner above the bike gauges while on a bike; the
    performance readout hides itself while a BikeHud is up, since they share that corner.
  * Settings now opens over the pause menu (it used to draw underneath it).
- **D-086** (2026-11-14) Golf plays like a golf game, not a throw — User.
  * Swing meter (user pick over a PGA-2K mouse swing / arcade hold-and-release): camera behind the ball, pick a
    club, aim arrow + predicted shot arc, then a 3-click meter (start, power, accuracy) like Hot Shots / Mario Golf.
    Putting gets a putt line and the green's slope.
  * Replaces the throw-the-ball controls at the Drop Zone range and putting green (D-074).
  * The Kearney Country Club course (scenery only since D-079) becomes playable with the same swing.
- **D-087** (2026-11-14) Armor + more weapons, full loot game — User (pick over slots + 8 weapons / light).
  * Armor slots: helmet, chest, legs, each with damage resistance; found as loot with a condition that wears down.
  * About 8 new weapons filling the missing roles (shotgun, hunting rifle, AR, SMG, revolver, sniper, machete,
    crowbar), with their own ammo.
  * Weapon mods (scopes, mags, suppressors, ...) and rarity rolls (worn to legendary) on guns and armor.
- **D-088** (2026-11-14) The Golden Ace disc is a throwable weapon — User (pick over golf perk / trophy + trade).
  Thrown at enemies like a disc: heavy damage, flies back to the thrower.
- **D-089** (2026-11-14) Pickleball rework: real rules + timed swings — User (pick over Wii-style timing only /
  light fix). Kitchen rule (no volleys near the net), swings have a wind-up and recovery so spam clicking whiffs,
  timing grades the shot (early / perfect / late), the AI lobs players camping the net. Feedback: ball shadow,
  landing marker, timing popups, rally counter, score callouts.
- **D-090** (2026-11-14) No road blocks: the concrete road barriers the clutter pass dropped on bigger roads are
  removed (barrier_chance 0, cells rebuilt). Also asked: a pause-menu "Respawn at bunker", unique player colours on
  the minimap, player names on the minimap and in minigames instead of P1 / P2. — User.
- **D-091** (2026-11-15) Bug-fix pass after alpha2.6 — User asked; the fixes inside it are mine:
  * Lobby recovery: every failed / timed-out / ended session reloads Main with a brand-new TubeClient (Net.
    leave_to_menu, reason shown on the start screen); host goes live on LAN after 8 s if no tracker answered;
    joining gives up after 30 s with a reason. Dead trackers btorrent.xyz + ghostchu swapped for webtorrent.dev +
    novage. TURN relay: waiting on the user (needs a free account; ExpressTURN recommended).
  * Disc golf tents (DiscCourse anchors, Camp, JohnPork, Dock) get fixed node names: auto names differ per peer,
    so a client's E on John Pork (and the camp Meepo dock RPCs) reached nobody on the host.
  * Fall rescue: falling for fall_rescue_seconds (8) puts the player back where they last stood; pause menu
    "Respawn at Bunker" (owner asks, host moves them to their spawn, off bike / Meepo).
  * Country club pool: the ground hole was bigger than the kidney, its corners dropped through the map - deck fill
    over the slabs' opening, plus a ramp out of the 1.6 m deep end (higher than a jump).
  * Colliders match models: tree trunk = a cylinder along the drawn trunk (TreeMesh "tree_shape" metadata);
    collide_radius props as tall as their model (stumps had a 3 m invisible column); discs hit the drawn branches
    (always) and leaf clumps (canopy_hits_per_m), not an ellipsoid around the crown.
- **D-092** (2026-11-15) Player colours + names (user): the host gives each player the first free of 6 colours
  (data/tuning/player_colors.json, Player.net_color replicated); minimap and M map draw teammates in their colour
  with their name, your own arrow in yours; disc golf toasts / scorecard use character names ("You" for yourself
  in toasts), scorecard rows in the player's colour.
- **D-093** (2026-11-15) Gear build notes (inside D-087 / D-088, mine): equip slots gun1 / gun2 / melee (melee and
  thrown) + head / chest / legs; every weapon or armor piece is a rolled instance {uid, id, rarity, cond, mods, perk,
  mag} (GearRules, Inventory.gear, saved with the player, old saves' weapon counts rolled on load). Keys 1 / 2 =
  guns, **4 = melee / thrown slot** (3 stays the disc key), right mouse = aim / scope. Machete and crowbar
  became a combat knife and a fire axe (those meshes exist in the character pack). Armor shows only as numbers (no
  armor on the character models yet). Workbench: attach / detach mods, repair with scrap.
- **D-094** (2026-11-15) Golf build notes (inside D-086, mine): 6 clubs + putter (driver 200 m ... wedge 90 m);
  3-click SwingMeter (early = hook, late = slice, missed = shank); camera behind and a little right of the ball with
  the full-power arc and a landing ring, putts get a ground line + slope ticks; Drop Zone putting holes got slopes.
  Country club: 18 holes from the tee signs / flags / OSM tee boxes (data/golf/country_club_course.json), lies
  from the painted course (green / fairway / tee / bunker / rough), real terrain heights and slopes,
  trees knock balls down, water and out of bounds = +1. You walk (or ride) to your ball; a marker with your name
  floats over it. Best round = quest flag kcc_best_round.
- **D-095** (2026-11-15) Pickleball build notes (inside D-089, mine): a click = windup 0.12 s, contact, recovery
  0.5 s (clicks during it do nothing); grade by the ball's time to its closest pass at contact (PERFECT within
  0.06 s, GOOD 0.15 s, else EARLY / LATE, out of reach = WHIFF). Two-bounce rule + kitchen volley faults for both
  sides; the CPU lobs a player within 3 m of the net and smashes LATE floaters, misses more against PERFECT shots.
- **D-096** (2026-11-15) Character creator (user: "Full creator", shown on every load-in). Built from the parts the
  project already has (Quaternius UBC male / female bodies, 6 hairstyles, beard, eyebrows; the outfit shader for
  skin / shirt / pants / shoes colours) plus hats and extras made as bone-attached shapes (gear pieces) - no new
  asset pack needed. Options live in data/art/appearance.json; a look is a small dict saved per character and synced
  as Player.net_look (Sync prop 28); the host sanitizes it (AppearanceRules). The creator replaces the name prompt
  and opens every load-in, filled in. New characters (and pre-3.0 saves) start with a random look. First-person arms
  stay the survivor arms. The boxy utility vest looked wrong on the female body, so it became a bandolier.
- **D-097** (2026-11-20) Golf fixes from playing (bugs, no design change): tee signs floated because GroundProps'
  ground ray hit the 50 m tall golf tee E-spot boxes (and tree collider cylinders) - it now only sees world + water
  bed and passes through vegetation; flags got a drawn cup + rim; a pin marker like the disc golf basket marker
  (arrow + yards / feet, pinned to the screen edge) on the course HUD; a shot tracer like the disc golf one
  (BallTrails, the same DiscTracer) on the course and the range.
- **D-098** (2026-11-20) Nature + course detail (user picked every recommended option): generated Kearney species
  - American elm, green ash, silver maple, cottonwood, spruce, ponderosa pine, eastern red cedar, plus honey locust
  and willow in mixes - and bushes (round, juniper, lilac); tall prairie grass, wildflowers, cattails/reeds
  (PlantMesh). Placement: street / yard mixes, patches per cell, reeds + cottonwoods / willows along every shore,
  the country club gets tree lines in the rough (kept 7 m off fairways, greens, tees, bunkers, cart paths). No
  OSM trees exist for Kearney, so species follow where they really grow. Course furniture: blue tee markers, a
  bench + ball washer at each tee, 150-yard posts, white OB stakes along the OSM course boundary.
- **D-099** (2026-11-20) Sky + weather (user picks): warm dusty sky with more blue and drifting procedural clouds
  (sky shader, incremental radiance) that darken with the weather. Weather states clear / fog / rain / storm on a
  host schedule ("balanced": a storm about once an hour, never the same state twice), host can force any state or
  Auto from the pause menu. Storms are dangerous: lightning warns a player standing outside (screen warning +
  ground glow) then strikes where they stood 1.6 s later (70 damage, falling off over 4.5 m); under a roof is
  safe, trees are not shelter. Rain and storms make zombies hear less; storms blow disc golf wind harder. Rain
  and thunder sounds are generated in code (no downloads). Not chosen: wind gusts, hail, tornado, day/night.
- **D-100** (2026-11-20) Open-world zombie types (user picks): Runner (fast, fragile, sprints at gunfire), Bloater
  (slow; bursts on death or when close, hurting players AND zombies nearby), Riot Cop (helmet + vest shrug off body
  shots; headshots or melee), Spitter (ranged acid lob, reuses the Lunch Lady's ranged attack). Spawning: harder
  farther from the bunker - mostly Shamblers near home, more special types the farther out. Cap: user picked "raise to 10"
  after I wrongly said the cap was 8; corrected (it was 4), user still chose 10 per cell. Pool 24 -> 40 bodies. Themed drops: Riot Cop armor piece or ammo, Bloater crafting chemicals,
  Runner nothing extra; Spitter not specified (treated like Bloater: chemicals). Not chosen: themed-by-area, night /
  storm only, specials on top of the cap, rare named items. TURN relay: user skipped for now.
- **D-101** (2026-11-21) Safe zones (user pick "always safe, 60 m"): Centennial + Cottonmill disc golf, the Country
  Club course and the Drop Zone range are always free of hostiles: no street spawns or lair wakes within 60 m of
  them, hostiles don't target or hear players inside a zone (chasers give up at the edge), and any hostile that ends
  up inside walks back out. The country club's placed shamblers therefore never wake. Not chosen: 150 m, only during
  a round, despawn inside.
- **D-102** (2026-11-21) Act 1 finale = "ambush the collection truck" (user pick): after Gus, the printout's next
  pickup is a real truck-dock lot; the party ambushes the Suits' collection truck and its escort, takes the
  manifest and route from the truck, and brings it to Gus; that closes Act 1 and opens Act 2. Note: "at night" from
  the option text is not possible - there is no day/night cycle (D-099 left it out). Not chosen: defend the
  Chillers camp, epilogue only.
- **D-103** (2026-11-21) Act 2 starts at a grain elevator by the real tracks (user pick), no map extension. User
  approved one Overpass lookup (data/map/source/kearney_elevators.osm.json, tools/map_import/fetch_elevators): OSM
  has NO grain elevator inside our map (only 2 small silos by the RV park), so the elevator is hand-built on the real
  OSM industrial lot beside the UP spurs east of downtown (way 314364584, map ~(3300,-1280)); Gus's "south of the
  river" becomes "south of the tracks". Not chosen: extend the map to the Platte, separate zone.
- **D-104** (2026-11-21) The Suit watcher (user pick "every 10-15 min, one player"): a man in a black suit appears to
  ONE player at a time, 60-120 m away, watching; only that player sees him (purely local presentation, no gameplay,
  never attacks, not hittable); he vanishes when that player gets within ~25 m (and repositions out of view now and
  then while he "follows").
- **D-105** (2026-11-21) Random encounters are a weighted table picked by the host on a timer, not scripted
  placements: `data/encounters/encounters.json` holds 25 definitions (rarity common/uncommon/rare/legendary ×
  weight, own cooldown, `once`, hour window, weather, distance from the bunker, quest `requires`, category), and
  `data/tuning/encounters.json` holds the global cooldown (240 s), max_active (3), the 70-190 m spawn band, keep
  (320 m) and min_apart (150 m). Chosen: a site opens on a REAL road marker from the streamer, out of sight of
  every player, on flat clear ground - never in front of somebody. Every peer builds the same site locally from
  (slot, id, position, yaw, seed), so nothing dynamic is replicated and dialogue paths match. Not chosen:
  MultiplayerSpawner replication, hand-placed encounters, spawning in the player's view.
- **D-106** (2026-11-21) The comedic world oddities are AUTHORED, not random: 18 scenes at real roadside points next
  to known Kearney landmarks (`data/encounters/oddities.json`), built when their cell loads and skipped if the spot
  has no ground or no room. One `use` each, fired once per world and saved. The mannequin shop re-rolls its
  mannequins on every rebuild, so they are never where you left them. Not chosen: random spawning, one-off scripted
  rooms.
- **D-107** (2026-11-21) Collectibles are 15 junk items on 105 hand-spread roadside spots (7 each, ≥120 m apart,
  `data/encounters/collectibles.json`). Picking one up is an E spot; the host adds the item and tells everyone.
  A rack outside the bunker shows one of each type the party owns and rebuilds itself as the collection grows.
  Open: the rack sits in the back yard (bunker landmark + [0,0,-3.2]); moving it into the bunker interior needs a
  local offset from the bunker scene.
- **D-108** (2026-11-21) Rare secret events are shown to ONE player and nothing else: the host rolls every 150 s
  (`chance` 0.3), picks an event whose conditions hold (in-game hour, distance from the bunker, weather, quest
  flags, own cooldown, max_times) and sends it to one peer, which places a figure, prop, sound or light and takes
  it away when that player gets close, looks away or its time runs out. Nothing fights, blocks or drops anything,
  so nobody can corroborate it. Deliberately quiet: no jumpscares, no stingers.
- **D-109** (2026-11-21) The in-game clock for "hours" conditions is derived from `world.play_seconds`
  (30 in-game minutes per real minute, day starts at 08:00) - it drives encounter and rare-event windows ONLY.
  There is still no day/night lighting cycle (D-099 left it out), so 3 AM is a number, not a dark sky. Flagged
  because the 3 AM watcher and the night events read differently without one.
- **D-110** (2026-11-21) Day/night cycle, night spawns and sleeping (all four user picks). One full day takes
  **48 real minutes** - the same clock the encounters already ran on (30 in-game minutes a real minute), so
  nothing had to be re-timed; sunrise 06:30, sunset 19:30, and the world clock (DayNight, saved and host-synced)
  now owns the hour that the encounters and rare events read. Night is **moonlit, not black**: after sunset the
  sun light is mirrored to the other side of the sky, recoloured blue and dimmed, so it is still a real light
  with soft shadows, and the sky goes deep blue with stars. No flashlight was added (not needed at this
  darkness). Night spawns: the per-cell zombie cap **doubles** (10 -> 20) and the type weights shift toward the
  specials (Runner x2.2, Riot Cop x2.0, Spitter and Bloater x1.8, plain Shambler x0.65), both faded in through
  dusk; pool_size 40 -> 48 is still the hard ceiling on how many can be awake at once. Sleeping: the bunks
  already in the bunker scene became usable; **one player sleeping skips the whole server to 07:00** and everyone
  wakes at full health, fed and watered. The bed refuses by day. Not chosen: 24 or 72 minute days, a dark night
  with a flashlight, 1.5x or 3x spawns, sleep that only skips time.
- **D-111** (2026-11-21) No building stands in a street. Microsoft's ML building footprints (used wherever OSM
  has none, D-040) are derived from imagery and some of them land on the carriageway; nothing checked for it,
  because the road corridors (`_clear_hash`) were only built AFTER the buildings were placed and were only ever
  used for vegetation. `_build_roads` now runs first, and a footprint is dropped if its centre is on a road
  surface (carriageway + curb, no extra padding, so buildings may still sit right against the kerb) - and a
  Microsoft one is also dropped when over half its corners are. The counts are printed in the build summary.
  Applies to OSM footprints too: a footprint centred on a road is bad data whatever produced it. Needs a full
  cell re-bake (~1 h) to take effect; the fix is in the importer, not in the already-generated cells.
- **D-112** (2026-11-21) Realistic zombies come from MIXAMO (user's pick over reusing the raider bodies, a paid
  pack, or free CC-BY models - the CC0/CC-BY realistic zombies that exist are low-poly mobile models or unrigged
  sculpts). Licence: free for any game, but "the only thing you can't do is distribute the raw character and
  animation files" (Adobe's Mixamo FAQ) - and the repo is public, so assets/characters/mixamo/ is GITIGNORED and
  only ever ships baked into the exported game. Every Mixamo model has a "fallback" to the old CC0 model, so a
  fresh clone of the repo still runs (with cartoon zombies) instead of failing to load. Animation: Mixamo saves one
  clip per FBX, keyed to whichever character was selected at download; MixamoRetarget copies rotations by bone name
  with the mixamorig/mixamorig5 prefix stripped, keeps only the hips' position (scaled by hip height, so a 2.2 m
  body doesn't sink on a 1.8 m body's walk) and pins locomotion clips in place. Mapping: Warzombie + Zombiegirl =
  shambler, Parasite = runner, Copzombie = riot cop, Zombiegirl = spitter, Warrok = bloater (provisional - it reads
  as a fantasy beast; user to decide). Cartoon tints dropped on these five (a coloured film over a real skin reads
  as paint). Kearney High bosses and the giant jackrabbit still use the CC0 models.
- **D-113** (2026-11-21) Every release ships the real zombies (user: "make the Mixamo files in the newest updates
  every time"). They always went into the export (all_resources; the folder isn't excluded) but nothing
  guaranteed it - a build made without them would fall back to cartoon zombies in silence. Now ModelCheck gates the
  release twice: in the editor before exporting, and inside the packaged Windows exe after (`-- --check-models`,
  answered by main.gd). Any missing model or clip stops the release before anything is published. The raw files
  still never go into the public repo (Mixamo licence). Also: Warrok STAYS the Bloater (user); Ch10 joins the
  shamblers; all Mixamo textures are VRAM-compressed (S3TC for Windows, ETC2 for Mac) and capped at 2048 - they had
  been imported lossless, which is what headless imports do (the editor's "used in 3D -> compress" switch never
  fires), and the 48-zombie crowd fell from 585 to 272 MB of video memory.
- **D-114** (2026-11-21) Zombie scare features, all four levers the user picked, for the five open-world zombie
  types only (data/tuning/scare.json `roles`; raiders, bosses and the jackrabbit untouched). Each activation rolls
  traits from one replicated int (`net_style`), so every peer agrees with no extra traffic: screamer, stumbler,
  crawler, feigner, lurker, stalker, flanker, twitchy, plus +/-18% speed. Host-only behaviour lives in ZombieScare
  (returns a speed multiplier to Zombie._host_step); `net_pose` (NORMAL / DOWN / RISE) replicates the feign.
  Feigning is in Health (`down_once`: first lethal hit leaves 1 HP and emits `downed`, not `died`), so kill credit,
  loot and corpses only ever happen on the real death. ADAPTATION: "wait inside buildings" - the generated town
  buildings are solid shells, not enterable, so lurkers wait pressed against the nearest wall or doorway within
  10 m (and inside the hand-built interiors, where walls are real) until you're within 7 m. Sounds made with no
  downloads (tools/audio/build_scare_sounds.py): heartbeat + breathing synthesized, groan / scream / snarl derived
  from the in-repo CC0 moans; each event is a folder, so better CC0 recordings can replace them by dropping files
  in. Heartbeat is on the Master bus so the muffling low-pass (SFX + Ambience) doesn't swallow it. Only the nearest
  4 zombies get voices, so a horde can't steal the 24 voices gunfire needs. Old tests that need plain zombies set
  `ZombieScare.roles_off`.
- **D-115** (2026-11-21) Realistic ground and roads (user picks: layered ground, roads five years abandoned, 3D grass
  near the player). Four CC0 Poly Haven sets added (grass_ground, dirt_floor, gravel_ground_01, asphalt_02; 2K,
  VRAM-compressed). Everything is SHADER + DATA, no re-bake: ground.gdshader blends a dirtier grass and bare dirt in
  noise patches and on steep slopes; street_surface.gdshader adds a second asphalt, dirt drifted in from the edges,
  a crack network with weeds, potholes and repaired patches (per surface in data/art/streets.json "decay").
  The baked cells turned out to carry their OWN copies of the ground/street materials (not the shared .tres), so
  WorldStreamer now points each near cell's Terrain/Mesh and Street_* meshes at the shared materials
  (streaming.json materials_dir) - any future look change is refresh_street_materials + restart, never a re-bake.
  3D grass: GrassField builds MultiMesh clumps (code-made tapered blades, no texture, no shadows) in 16 m chunks
  around the camera, placed from per-cell density masks (new pipeline step build_grass_masks, run after
  build_cells: roads 4% = weeds, road edges 43%, sidewalks 10%, buildings/water/greens 0) plus a ray onto the
  Terrain body. Tiers: low none, medium 0.8/m2 to 32 m, high 1.6/m2 to 45 m; blades shrink to nothing in the last
  30% so chunks never pop.
- **D-116** (2026-11-21) Realistic cars: 8 Sketchfab CC-BY 4.0 models picked by me, downloaded by the user (Sketchfab
  needs an account): two generic sedans, a crashed car, a rusty truck, a crashed truck (Rashad Ibrahimli), a blue
  pickup (Skeleton_games), a 1953 Cadillac (ROH3D) and a wrecked bus lying on its side (BytesCrafter). CC-BY allows
  redistribution, so the unpacked models ARE in the public repo (assets/models/vehicles/, textures cut to 2K) and
  credited in CREDITS.md; the original zips in assets/vehicles/ are gitignored. They are ordinary clutter props
  (VegetationBuilder merges each into one mesh, the new "fit" turns it along +Z / scales to a real length / stands it
  on the ground, and regenerates LODs), so they are baked into the cells: placement is a pipeline step, not hand
  work. Placement (user picks): abandoned traffic on motorway/trunk/primary/secondary (jams of 3-9 in one or both
  lanes, the front one often a crashed model, sometimes the bus), parking lots (stalls along the 189 OSM parking
  aisles, ~35% full) and driveways (35% of houses, some sunk on flat tyres). The curb cars and the lone street cars
  are OFF - the user did not tick "keep curbside", so the loot "Car Trunk" spots moved onto the new cars. Box
  colliders. Needs a full build_cells re-bake + build_grass_masks.
- **D-117** (2026-11-22) Realistic disc golf: new discs, baskets, tee boxes, throws and animations. User picks:
  (1) models BUILT IN CODE (real rim profiles, chain baskets with link chains, real tee pads; data-driven, no
  downloads) over downloaded CC0 / mix; (2) throw animations HAND-MADE IN CODE (reach-back, pull-through,
  follow-through per style, on every survivor model + first-person hand and disc) over Mixamo clips / first-person
  only; (3) ALL THROW STYLES - backhand, forehand (sidearm), putt, tomahawk (overhand) and roller - each flying
  differently, over backhand+forehand+putt / backhand+putt; (4) REAL COURSES, WEATHERED (Centennial + Cottonmill
  baskets, tee pads and signs matched to photos, then aged: rust, cracked pads, faded signs) over clean / generic.
  No real brand names or logos on discs/baskets (made-up stamps). Perf: Centennial was already 724 draw calls -
  new pieces must stay instanced / one mesh per material.
- **D-118** (2026-11-22) Realistic houses (numbered after D-117 disc golf from another chat). User picks: REAL 3D
  DETAIL (window frames + sills, front doors with steps, porches, garage doors, fascia + gutters, chimneys, parapets,
  weathering in the wall shader) over shader-only / imported house models; ABANDONED, MIXED (most grimy, some broken
  windows, some boarded up, a few caved-in roofs or burned) over lived-in / uniformly wrecked. Built by the importer
  (tools/map_import/house_details.gd, numbers in data/art/building_looks.json "details"), so a re-import regenerates
  it; condition is deterministic per footprint. Frames are placed with the same layout maths as the wall shader's
  windows so they line up; boarded windows are now 3D boards (the shader's painted boards are off). Detail draws to
  220 m (visibility range), the far shells are unchanged. Sheds get none. Driveway cars moved out to 5.4 m and porch
  packages to 2.9 m so they clear porches and steps. Needs a full build_cells re-bake + build_grass_masks.
- **D-119** (2026-11-22) Disc catalog at John Pork's. User picks: BIG CATALOG (10 made-up molds x base + premium
  plastic = 20 discs: Platte Comet, Long Haul, Sandhill Crane, Fence Post, Buffalo, Tumbleweed, Grain Elevator,
  Cornhusk, The Brick, Anvil - no real brands) over a 9-disc bag / 4-disc set; EXPENSIVE, 50-150 BOTTLE CAPS (base
  50-75, premium 90-140) over tiered 15-50 / cheap 5-10; 3 STILL CYCLES the discs you own (fastest first) over a
  bag wheel. Plastic matters: base slips more on release (aim 2.5 deg / tilt 5 deg, 1 sigma, host-rolled) and beats
  in 4x faster (0.012 per throw, +0.03 per tree hit; premium 0.7 deg, 0.003 / 0.01); a beaten-in disc flies with
  more turn (up to -1.5) and less fade (up to -50%). Wear is per player character per disc id (copies share it),
  host-owned, saved in the world as disc_wear. The course box now hands out only the three starters. Also: the
  user chose to LEAVE first-person throws as they are (the chibi survivor's swing happens below the camera; others
  see it in third person) over a disc-only FP swing or a dedicated FP arm.
- **D-120** (2026-11-22) Polish after alpha3.3. User picks: FIRST-PERSON DISC-ONLY SWING (reverses the D-119 "leave
  it") over a dedicated FP throwing arm - while a disc is in hand in first person the body is hidden and only the
  disc moves through the swing in front of the camera (throw_styles.json fp disc_anchor_m + hand offset x
  disc_swing_m). Also, inside approved work: the disc HUD panel moves up above NPC captions while one shows
  (SubtitleUI.caption_top); the ground shader fades into a 7x larger rotated copy of the grass past 20-90 m and
  adds broad 70 m brightness / dry-green patches to break up the distance (streets.json ground "far"; shared
  ground material, no re-bake - run refresh_street_materials after changing it).
- **D-121** (2026-11-22) Job 1, zombie health + gun damage (user: data only; my calls, logged per the user's
  "make the best call" instruction).
  * "Every zombie type" = the regular zombie enemies: the five open-world types (Shambler 80->200, Runner
    45->112.5, Bloater 120->300, Riot Cop 160->400, Spitter 70->175) and Kearney High's three zombie mobs (Hall
    Monitor 55->137.5, Linebacker 320->800, Lunch Lady 90->225). NOT changed: bosses (Bearcat, Big Darlene, Hunter
    Conner - hand-tuned scripted fights with enrage at 50%, and Hunter is human), the giant jackrabbit (animal),
    raiders and Suits (humans).
  * Pistol stays 25. "More damage than the pistol" is read per trigger pull, so the shotgun counts all 8 pellets
    (a single buckshot pellet out-hitting a 9mm round would be unrealistic and make it a one-shot cannon).
    Per shot / shots to drop a 200 HP Shambler (pistol: 8): revolver 55->70 (3), SMG 15->27 (8, but 12.5 rounds/s),
    shotgun 12->16 x8 = 128 (2), hunting rifle 70->110 (2), AR 28->38 (6), long rifle 120->200 (1). Rarity / wear
    multipliers on top are unchanged. Melee and the Golden Ace (thrown) untouched - not guns.
- **D-122** (2026-11-22) Job 2, weapon realism, arcade-plus (user spec; my calls inside it, per "make the best call"):
  * Recoil = a real view kick (the aim moves, so it matters), each gun's small repeating [pitch, yaw] pattern; the
    view only starts coming back 0.35 s (burst_reset_s) after the last shot, so a held burst climbs and a pause
    settles it (AR: ~1 deg/shot, recover 8 deg/s; shotgun 4.5; long rifle 5.5). Kick is local feedback on the
    shooter's own camera; the host still uses the aim the client sends, as before.
  * Spread bloom is HOST-side (never trust the client): WeaponHolder keeps a bloom per player, +per-shot up to a
    cap, recovering per second, and hands CombatWorld.host_fire the real cone; the owning client mirrors it only for
    its tracers. Aim down sights = new intent bit FLAG_AIM (256; ALL_FLAGS 255 -> 511), ads_spread x the cone
    (AR 0.5, long rifle 0.2, shotgun 0.75). Every gun now aims (ads_zoom 1.1-1.3 unless the gun / scope zooms more);
    the first-person gun slides to the middle (gun_feel.json ads_offset).
  * Reload timing: 3-5 sound cues per gun at data fractions of reload_time (mag out / in / slide, shells + pump,
    bolt, revolver open / shells / close) plus a progress bar under the ammo line. Pump and bolt guns play their
    cycle sound after each shot and eject their casing then; the revolver dumps its empties when the reload starts.
  * Muzzle flash: pooled billboard quads + small shadowless omni lights (8). Casings: a pool of 32 meshes flown by
    pure GunFeelRules.casing_step (no physics bodies), landing on the shooter's floor height, 2.5 s life, only within
    25 m of the camera. Raiders' generic gun gets a flash, spit and Bonk-less shots nothing extra.
  * Sounds: every gun gets its own shot built from the CC0 pistol recordings (tools/audio/build_gun_sounds.py:
    pitch + synthesized boom / supersonic crack / longer tail), plus synthesized mechanical cues and casing drops.
    No downloads needed. Pistol keeps its recordings.
  * Data: per gun in weapons.json (feel, reload_cues, eject, cycle); shared in data/weapons/gun_feel.json. Damage
    untouched. The first-person kick no longer uses a Tween (no allocation per shot).
  * Bloom recovers only once the trigger has been off for burst_reset_s (same rule as the view kick), on the host and
    the client mirror - recovering every tick outran the per-shot growth, so a held AR never bloomed.
  * Shots (tracers, muzzle flash, ejected casings) start at the front of the gun mesh actually in the first-person
    hand (CharacterAnimator.weapon_tip), not the old hidden box-pistol marker that sat off to the right.
- **D-123** (2026-11-23) Job 3, weapon animations hand-made in code (user spec; my calls inside it):
  * Same approach as the disc throw (D-117): GunPose clips in data/weapons/weapon_anims.json (keys: offset, rotation
    about the right-hand grip, how free the left hand is, torso twist), ArmIK for both arms (throw_rigs gain a "left"
    entry per rig). Presentation only, never gameplay.
  * Layered on the model's OWN gun-holding clip instead of replacing it: the kit mesh is drawn as a copy placed where
    the clip holds it, moved by the playing action clip (draw / holster / reload / swing) plus a kick clip, then the
    right hand is IK'd onto the grip and the left onto a support point given per weapon as fractions of the gun's box
    (rifles / shotgun at the fore-end, SMG under the barrel, pistols a cupped two-hand grip; bat and axe two hands on
    the handle; knife one-handed). Why: keeps walk / run / idle motion and both rigs working with no per-rig hold data,
    and a drawn copy lets the kit rig (whose "hand" is the end of the forearm bone) hold the gun with the wrist free.
  * The weapon's axes come from the clip's hold: barrel = its longest side, pointing away from the hand.
  * Clips are shared by family (short / long draw + holster, magazine / pistol / revolver / shell-by-shell / bolt
    reloads, light / heavy / pump / bolt kicks, bat / axe / knife swings); each weapon picks its clips and seconds.
    Reload runs over the weapon's reload_time; swings strike at the weapon's windup.
  * Switching weapons holsters the old one, then draws the new one (all peers). Other players: new replicated
    Weapons.net_weapon (held weapon id) and net_swings (a swing counter); reload from net_reloading; kick from the
    shot effects RPC. First person gets the same clips on its arms; its kick is halved (fp_kick_scale 0.5) because
    the view model already slides back on each shot (D-122).
  * Hold (after the first test): each weapon has a set hold, its grip at [x, y, z] arm lengths from the right shoulder
    plus a barrel pitch / yaw ("hold"; first person "fp_hold"), instead of the clip's own hold - the kit survivors'
    clips carry the gun in the LEFT hand (attached to Middle1.L) at a spot the other hand can't reach.
  * Kit weapon meshes are shared by both rigs, so their axes are data ("meshes": grip at the mesh origin, up = +Z);
    the barrel is the longest side toward the end farther from the grip.
  * If a grip would be out of an arm's reach (the kit guns are big for the chibi arms: AR 1.5 m long), the weapon is
    slid toward that shoulder until both hands reach - so the hands never leave the grips.
  * First person: the arms model is raised 0.1 m and moved 0.25 m forward while a weapon is held (fp_lift_m,
    fp_forward_m) and holds it high (fp_hold y +0.6-0.65 arm lengths), so gun and hands are in view; first-person kick
    scaled to 0.3. (0.45 m lift put the camera right on top of the hands - the gun filled the screen.)
- **D-124** (2026-11-23) Job 4, motorcycles simulation-lite (user spec; my calls inside it). Builds on D-083 / D-085
  without reopening them: manual clutch + gears, Mayhem-style lean-steer and turn_grip 2.0 all stay as they are.
  * Suspension: a spring-damper per end (front fork, rear shock) in pure BikeRules.chassis(), in fractions of each
    bike's travel (new per-bike travel_m: dirt / moto 0.28 m, cafe / sport 0.12, cruiser 0.10). Braking loads the fork
    (dive), drive squats the shock, a wheelie / stoppie unloads the lifted end, and the ground pushing up (landings,
    kerbs, slopes - the change in the bike's vertical speed on the ground) kicks both. Visual: the frame drops and
    pitches over the wheels; wheels stay on the ground.
  * Skids, forgiving: the rear steps out when you brake while steering at speed (a little even braking straight
    from high speed) or give it gas leaned over in 1st / 2nd (a power slide). The slide turns the bike a bit MORE
    (an assist, never a crash), brakes keep full strength, the skid fades when you let go. A screech loop plays with it.
  * Weight shift: the rider leans further into a turn than the bike (x1.3), hangs off the inside, slides back on
    the gas / wheelies and forward on the brakes (pure BikeRules.rider_shift). Rider pose: hands IK'd onto the bar
    grips, feet onto the pegs, torso tucked per bar type (wide 12 deg, clip-ons 30, ape -4) - ArmIK, both rigs.
  * Engine: still the D-083 rev-band loops pitched by rpm (so it rises with speed and drops on each upshift), plus
    louder on the gas than off it (load_db 5) and a touch deeper per higher gear (gear_pitch -1.5 %).
  * Better model: foot pegs, brake discs + calipers, chain + sprockets, fork lowers, shock spring, radiator
    (dirt / moto / sport), mirrors (street / cruiser), lever + grips; wheels get more spokes (cast 5-spoke on the
    street bikes).
  * Co-op: the host's chassis numbers are the truth; net_state grows 10 -> 15 floats (fork, shock, slide, skid,
    throttle) and other players' bikes ease toward them like lean and pitch already do. The owner predicts them with
    the same pure code.
- **D-125** (2026-11-29) User asks: (1) every game / test window I launch opens on the monitor his mouse is on -
  project.godot `display/window/size/initial_position_type.debug=4` ("Center of Screen With Mouse Pointer"; the
  `.debug` override leaves exported builds as they were; 3 would have been "Other Screen"). (2) First-person gun +
  hands took half the screen (D-123's fp_hold pulled the gun to the camera): first person goes back to the model's
  own gun-holding clip (no fp_hold), lifted 0.22 m and 0.04 m forward so the gun shows bottom-centre at about a
  fifth of the screen; the hands sit just below the frame. Third person / other players unchanged.
- **D-126** (2026-11-29, user pick) MakeHuman NPCs come in as FBX straight from MakeHuman ("Game engine" skeleton);
  I retarget the game's existing clips onto them in Godot (no Mixamo step). Trade-off accepted: hands / feet may
  need fixing per model. MakeHuman output is CC0, so these can live in the public repo (unlike Mixamo files).
- **D-127** (2026-11-29, user pick) Realistic weapons from a free CC0 / CC-BY pack: I find candidates, the user signs
  in and downloads (account + downloads are his), I wire them in at real sizes; CC-BY ones get a credits entry.
- **D-127 build** (2026-11-29) The 10 downloads (all CC BY 4.0, credited in CREDITS.md) are baked by
  tools/weapons/bake_real_weapons.py (settings tools/weapons/real_weapons.json; raw zips gitignored in
  assets/weapons/incoming/) into assets/weapons/real/<id>.glb: grip at the origin, muzzle -Z, up +Y, real length,
  1K textures. Mapping: Beretta 92FS = pistol_9mm, Colt Python = revolver_44, MP5 = smg_9mm, "Simple old shotgun"
  (pump) = shotgun_pump, wooden scoped bolt "Sniper Rifle" = rifle_hunting, AR-15 = rifle_ar, SVT-38 = rifle_sniper,
  nailed bat = bat_baseball, combat knife, fire axe. weapon_anims.json "model" per weapon; CharacterAnimator fits it
  onto the kit mesh's grip and axes (support points re-tuned for the real guns). First person: the cartoon arms
  dwarf real-size guns, so while a real weapon is held the arms are hidden and the gun sits by fp_hold (classic
  floating viewmodel, fp_lift_m 0.45). NPC guns (no animations) still show the kit meshes.
- **D-128** (2026-11-29, user pick) Friend NPCs come from MIXAMO characters (over Sketchfab people or staying with
  MakeHuman; D-126's MakeHuman .mhm files stay on his PC as a fallback). I pick the closest stock character per
  person; edits are only scale (height), recolours (clothes / hair / skin regions of the texture) and simple gear
  (e.g. glasses from D-061 primitives) - no face reshaping. Raw files gitignored as D-112. NPC names: Bonk, Micah,
  Hunter, "Evan Jerkin Jenkins", "John Pork". Shortlist offered: Bonk = Leonard, Micah = Lewis (alt Bryce),
  Hunter = Adam (grey hoodie + beard -> orange-red hoodie, jeans, ginger), Evan = Remy (blond, shorts),
  John Pork = Bryce (alt Josh).
- **D-128 build** (2026-11-29) CharacterAnimator: "recolor" {mesh: rgb} (shaders/recolor.gdshader keeps the texture's
  shading + cut-out alpha), "alpha_scissor" (a body texture with an alpha channel drew Micah see-through),
  "weapon_ids_by_slot" (set_weapon_slot holds that weapon ID like set_weapon), gear/props find bones by suffix
  (ArmIK.bone: Mixamo's mixamorig_ / mixamorig4_ / mixamorig9_ prefixes differ per character) and a Mixamo throw_rigs
  entry. Micah = Meekachu (assumed from the name; not confirmed by the user).
- **D-129** (2026-11-29, user picks from his Cottonmill photos) Cottonmill realism: fallen leaves = Poly Haven CC0
  "Leaves Forest Ground" ground texture (approved 13.1 MB, 2K) under the trees + a light scatter of 3D leaves around
  tees and baskets; also wooden single-post hole signs with small black boards, worn dirt paths down the fairways,
  and the tree mix swapped to mostly cedars / pines with bare cottonwoods (paths + trees need the Cottonmill cells
  re-baked).
- **D-129 paths** (2026-11-29, user ask "blend the pathways so they look natural") Cottonmill's dirt paths fade into
  the leaves across their width (GroundPaint soft paths: three bands, alpha from the centre line, edge_m 1.1), wander
  up to 0.45 m off the straight line, and vary 0.88-1.12x in width per hole (build_cottonmill_ground.py).
- **D-130** (2026-11-29, user pick "upgrade my code trees" over downloaded tree models / SpeedTree-style packs) Realistic
  trees keep the procedural TreeMesh shapes (colliders, disc hits, species data unchanged) but draw them with CC0 photo
  textures: Poly Haven bark_brown_02 (leafy) / pine_bark (conifers) on UV'd bark tubes, and alpha-scissor leaf cards -
  broadleaf twig clusters baked from ambientCG LeafSet024, needle sprigs from LeafSet019 (approved ~28 MB download;
  tools/assets/fetch_atlases.tscn, tools/trees/bake_tree_cards.py -> assets/textures/tree_cards/). Card textures are
  grey and tinted per species by vertex colour, so canopy_colors still decide the look. LOD: textured mesh to
  cards.near_m (160 m; visibility is measured from 64 m block centres), the old vertex-coloured mesh from there to visible_m, the far shell beyond (unchanged).
- **D-131** (2026-11-29, user pick "MakeHuman parts" over Mixamo-only presets / a paid creator asset) Realistic
  character creation: the user exports several MakeHuman (CC0 output) bodies - builds and skin tones - plus hair and
  clothes as separate meshes on one shared "Game engine" skeleton; the creator (D-096 AppearanceRules) lets players
  pick body, hair, clothes, colours and height. Files may go in the repo (CC0).
- **D-131 build** (2026-11-29) The creator now builds players from MakeHuman exports: 4 bodies (male / female x
  average / heavy) x 2 outfits each, every body + outfit one FBX (the outfit export, whose body already has the faces
  under the clothes removed), drawn by CharacterAnimator model "mh_human" with the path, skin texture (4: Light,
  Fair, Olive, Dark), height (1.55-1.95 m in 5 cm steps) and hair (6 styles from their own exports, copied onto the
  skeleton and recoloured with hair_recolor.gdshader) from AppearanceRules.dress. Looks are now {body, outfit, skin,
  height, hair, hair_color, hat, extra, accent}; beard and shirt / pants / shoe colours are gone (the MakeHuman
  clothes are one textured mesh each); hats / extras stay as bone gear (Head pieces 2.5 cm lower). Animations: the
  CC0 UAL clips already in the repo, put on the MakeHuman skeleton by HumanoidRetarget (bone names match ignoring
  case; rest-pose difference fixed per bone), so a fresh clone needs no Mixamo files. First-person arms unchanged.
- **D-132** (2026-11-29, user) This release is **beta1.0**; versions go on beta1.1, beta1.2 ... (tools/release:
  beta outranks alpha, release.json min_version beta1.0). Standing rule from now on: release notes give the exact,
  ready-to-paste commands with this release's real file names (PowerShell: join the parts, unzip, run; Terminal: cat
  the parts, unzip, xattr, open) - never "file1 file2".
- **D-133** (2026-11-29, user bug list after beta1.0) (1) Baskets: the contact check now walks each flight step in 4 cm
  pieces (fast discs jumped through the chains), the top band + lid are solid (band_low_m..top_m within
  rim_radius_m: bounce off the band; from above it slides off - new Basket.TOP). (2) Bikes: the slide (tail stepping
  out) only follows steering; straight braking / a little lean no longer swings the bike sideways. (3) Bonk revives:
  when he is up, a downed player within revive_search_m (15 m, bonk.json) comes first - he runs over on the navmesh
  and revives them like a player holding E (combat paused meanwhile). (4) Street clutter: nothing but cars (and
  checkpoint barriers, which are off anyway) may stand on a carriageway - build_cells put() checks a new
  carriageway-only hash; tools/map_import/fix_road_clutter.tscn takes the misplaced ones (and their colliders / loot
  spots) out of the built cells.

- **D-134** (2026-11-29, user: "the ground and grass is colliding with the road... make the road just the road")
  (1) The visible ground mesh drops streets.json terrain_sink.depth_m (0.3) under every road, curb, sidewalk and path
  plus pad_m (0.75) - the 4 m ground grid used to poke up through the thin draped road strips. The ground collider is
  NOT sunk (players, cars and bikes still stand on the real ground, within a few cm of the road surface). build_cells
  now builds roads before terrain so new builds do this; tools/map_import/fix_road_ground.tscn swaps the Terrain mesh
  in the built cells. (2) 3D grass: grass.json mask_values road / road_edge / sidewalk = 0 (were 10 / 110 / 25 -
  overgrown edges grew blades on the asphalt); re-run build_grass_masks. The road shader's painted weeds / cracks stay.
- **D-135** (2026-11-29, user: realism pass job 1 "lighting and sky"; my call, user said not to wait for approval)
  Tuned the existing D-110 cycle / D-099 sky, nothing replaced. (1) Shadows by tier (graphics.json): cascades
  1 / 2 / 4 (blended on high), soft filter hard / very_low / low. Fix: Atmosphere used to switch sun shadows back ON
  every frame in clear weather even on the low tier - it now only ever turns them off. (2) Soft morning fog:
  day_night.json morning_fog (04:30 -> peak 06:54 -> gone 09:36; +0.011 density, +0.09 height density, thinned by
  rain / night). (3) Golden low sun: sunlight warms to low_sun.color below 22 deg. (4) Light shafts at low sun,
  chosen over a screen-space god-ray pass (a post effect, ruled out) and over fake shaft cards (would not line up
  with real tree gaps): Godot volumetric fog on HIGH only, a small 64x64x48 volume, switched on only while
  low_sun > 0.02 (sun 0-16 deg, clear-ish sky, not night) so midday costs nothing; medium gets fog_sun_scatter
  +0.45 x the curve (a glow toward the sun, no shafts); low gets neither. (5) Night sky: a second faint star layer
  and warm..blue star tints; the moon is now its own bigger pale disc with maria, a darker rim and a blue halo
  (the sun's glow no longer shows round it). dusk_color warmed to [1.0, 0.48, 0.2] (STATE said dusk read pink).
- **D-136** (2026-11-29, realism job 2 "wet and dirty surfaces"; written while the PC was off - UNTESTED until
  tests/wet_look.tscn runs) Wetness is two global shader uniforms (project.godot [shader_globals]: wetness,
  puddles, wet_quality) so every road / ground / wall material reacts without a re-bake or per-material updates;
  WeatherDirector steps them with pure WeatherRules.wet_step (weather.json "wet": soaked after 75 s of full rain,
  dries in 9 min of daylight, slower at night x0.35; puddles start at 50% wet, fill in 4 min, last 18 min, keep
  surfaces damp) and only re-sends them when they move. Reflections are the sky radiance map only - no SSR (a post
  effect). Roads: darker (x0.58) and smooth when wet; puddles in noise low spots, potholes and toward the strip
  edges (crowned roads). Ground: darker, never glossy; bare dirt is mud (streets.json ground.mud: damp 0.25 dry,
  slick when wet) with muddy puddles. Walls (building_looks.json details.grime): cracks in patches (0.3), stains
  under each window sill (0.45), grime splash along the foot (0.5, 0.45 m), darker when wet. Low tier: wet_puddles
  false -> no puddle noise, darkening only. Saves don't keep wetness (a loaded world starts dry).
- **D-137** (2026-11-29, realism job 3 "foliage motion"; written while the PC was off - UNTESTED until
  tests/foliage_look.tscn runs) One shared vertex-shader include, shaders/wind.gdshaderinc, driven by global uniforms
  (wind_dir, wind_strength, wind_gust, foliage_detail) that WeatherDirector sets from the weather (weather.json
  "wind": strength / gust fog 0.08 / 0.1, clear 0.22 / 0.3, rain 0.55, storm 1.0; direction 200 deg +-35 over 5 min).
  Gusts are fronts rolling across the map downwind, so neighbouring trees move together, not in lockstep. Used by
  grass (wind_m 0.06 -> 0.12), the D-130 textured trees' leaf cards AND bark (bark moved from StandardMaterial3D to
  shaders/tree_bark.gdshader with the same sway, so the crown never parts from the trunk) and the PlantMesh plants
  (new shaders/plant_sway.gdshader replacing the shared vertex-colour material for plants only - cars, props and
  the far / mid tree LODs stay static: past 160 m the sway would not be visible). Pure displacement on the meshes
  that are already instanced: no new nodes, passes or draw calls. Low tier: foliage_flutter false = sway without
  leaf flutter. Bark / plant materials change in the vegetation assets, so they need the next build_cells re-bake
  (job 4 does one); leaves and grass sway as soon as the shaders land.
- **D-138** (2026-11-29, realism job 4 "decay"; written while the PC was off - UNTESTED until a build_cells re-bake
  + build_grass_masks + tests/decay_look.tscn) New data/art/decay.json, everything by string ID, run by the map
  import so a re-import regenerates it: tools/map_import/decay_builder.gd (DecayBuilder: places by rule) +
  decay_mesh.gd (DecayMesh: generates). Props: ivy_patch / vine_stub (vertex-coloured leaf + vine meshes on walls,
  swaying a little with D-137's wind), litter_paper / litter_heap (paper, cardboard, cans, bottles, bags lying flat).
  Rules: ivy on 32% of houses / large buildings (x1.8 on boarded, none on burned), corner vines, litter on
  sidewalks, grass strips, round trash cans and alley edges - NOT in the gutter: D-133 says only cars and bikes go on
  the road, so litter stays off every carriageway; crashed pile-ups in 7% of intersections (2-3 cars); abandoned
  cars with flat tyres on 5% of front lawns (x3 at boarded houses). Rust: baked into clutter props' vertex colour
  (cars, poles, lamps, hydrants, trash cans, boxes, fences, barrels, rims; more low down) with the material set to
  multiply by it - chosen over a rust overlay pass (an extra draw per prop) and over new rust textures (downloads).
  Boarded doors: planks + an X over the front door (85% of boarded houses, 60% of boarded large buildings, 5% of
  others) in the existing Boards mesh. Broken / boarded windows and crashed cars already existed (D-116, D-118) and
  are kept as they are. Landmarks untouched: only generated buildings and streets are used, and every prop goes
  through _plant (landmark no_plant rects, water). All instanced in the clutter MultiMeshes (64 m blocks; ivy drawn
  to 90 m, litter 45-60 m, no shadows). Needs: tools/refresh_classes (2 new class_names), full re-bake (~62 min).
- **D-139** (2026-11-29, realism job 5 "zombie look"; written while the PC was off - UNTESTED until
  tests/zombie_look_d139.tscn runs) Variety without more models or materials: every zombie-team body's surfaces
  become one shared shaders/zombie_skin.gdshader copy per source material (ZombieLook, cached), and each
  activation's look comes from instance uniforms rolled from the replicated net_style seed, so every peer sees the
  same zombie: clothes (saturated texels) hue-turned and washed out, skin paler-grey to darker, grime, crusted
  wounds (ranges in data/art/zombie_look.json), plus fresh blood that spreads +0.22 per hit. Raiders and other
  factions keep their looks. Shadows forced on. Splatter: BloodDecals, a fixed pool of Decal nodes made once (16 /
  32 / 64 by tier) with 4 splat textures generated in code (no downloads); hits splat the ground (70%) and the wall
  behind the zombie as seen from this peer's camera (60%, 2.5 m ray), death leaves a 1.3-1.9 m pool; at most 12 in a
  256 m cell (oldest reused), fade after 90 s over 30 s; drawn to 45 m. Purely local (no network traffic): each
  peer splats what it sees. Needs tools/refresh_classes (ZombieLook, BloodDecals are new class_names).
- **D-140** (2026-11-29, user: "zombies feel small" - size, movement, sound, presence; written while the PC was off -
  UNTESTED until tests/zombie_size_look.tscn runs) (1) SIZE: every zombie model's height_m +20% (mx_warzombie /
  mx_ch10 / kit zombies 1.8 -> 2.15, zombiegirl 1.68 -> 2.0, parasite 1.85 -> 2.2, copzombie 1.82 -> 2.18, chubby
  1.75 -> 2.1); mx_warrok only 2.2 -> 2.4 (+9%: it was already the big model, +20% would make the regular Bloater
  2.77 m). New types in enemies.json: Brute (scale 1.07 = 2.3 m - the user said "around 2.2", but regular zombies
  are now 2.15, so 2.2 would not read as bigger; 650 hp, 32 dmg, chase 1.6), Heavy Bloater (warrok x1.12 = 2.69 m,
  520 hp, 6 m / 70 burst, chase 1.1), Tall Runner (parasite x1.12 = 2.46 m, 150 hp, 13 dmg, chase 4.4 vs the
  Runner's 5.0); spawn weights in the 1200 m / 2500 m bands, night weights, scare roles. Hit capsule = model height
  x scale, radius 0.35 x size x hit_width - but the MOVEMENT collider stays 1.8 x 0.35: the navmesh is baked for a
  1.75 m / 0.5 m agent and doors are 2.1 m, so a taller collider would wedge in doorways; a 2.15 m+ zombie's head
  passes through the lintel visually for a moment, which is the trade for doorways that keep working. Proportions
  (if the rig has the bones; names matched at the end, case-insensitive): head x0.86, shoulders 1.3x wider (upper
  arm offset), elbows 1.1x and wrists 1.12x further out (longer arms without fatter arms), a 9 deg hunch on
  spine2 / neck - applied after every animation sample. Bosses using zombie models grow too. (2) MOVEMENT:
  CharacterAnimator.stride_mult = size, so walk / run play slower for bigger bodies at the same speed (heavier,
  slower cadence); ZombieGait on the Body: step phase from distance / (0.72 m x size), 4.5 deg sway, 5.5 deg lurch,
  4.5 cm dip per step (amplitudes x size^0.7), a lean into turns (7 deg per rad/s, max 12) and a forward pitch
  kick that springs back when it slows or stops; off for crawlers, downed and feigning bodies. Bigger types slower
  and harder hitting through their enemies.json numbers. All in data/tuning/zombie_body.json. (3) SOUND: heavy
  footfalls (new zombie_step, 8 variants) and a throat rumble under close groans (new zombie_rumble, 5 variants),
  both synthesized by tools/audio/build_zombie_sounds.py - no downloads, CC0 by construction; steps pitched
  (1/size)^1.2 and +6 dB per size unit, groans 0.86 x (1/size)^1.3 and +4 dB per size unit from head height,
  rumble within 9 m (70%); at most 10 footfalls a second across all zombies so a horde never steals the gunfire
  voices. Sfx.play_at gained optional pitch_mult / add_db. Attacks: a landed swipe shoves the player 2.2 m/s x size
  (fading at 9 m/s^2, ~0.3 m x size) and adds 0.3 x size camera trauma (Dread), through Player.host_shove (host)
  -> _shove RPC, applied as a displacement inside _simulate so it never builds up speed. (4) PRESENCE: zombie_skin
  darker (x0.72), rougher (+0.12, specular 0.3) so silhouettes read dark against dawn / dusk skies; torn clothes
  (ragged holes in the clothing colours with dark edges); layered shapes = 2-3 thin rag panels on hips / back /
  forearm as bone gear (extra_gear, "rag": true), solid shadows, drawn to 30 m only (draw-call budget).
- **D-135..D-140 testing changes** (2026-12-01): wall cracks made hairline (D-136: Voronoi at UV x1.6/1.2, 4-14 mm
  edges, -35%, broken up by noise - the first version drew thick black bolts); puddles darker (x0.28, roughness
  0.02) so they read; zombie rags (D-140) are a new CharacterAnimator gear shape "rag" (torn strips) instead of
  boxes; enemies.json schema gained hit_width. Everything else as written.
- **D-141 Surfaces and materials** (2026-12-01, realism round 2 job 1). What already existed is kept, not redone:
  street edge dirt / gravel drift, cracks with flat weeds, potholes (D-115), rain streaks under windows, stains under
  sills and dark eaves on walls (D-118 / D-136) - so no streak decals (the wall shader already draws them; a decal
  would double them and cost a draw per wall). Added: (1) DETAIL GRAIN - shaders/detail.gdshaderinc, two octaves of
  value noise (7 and 19 /m), albedo +-8 % and a small normal tilt, fading 6-14 m, on ground / streets / walls (walls
  x0.8, not on windows); global detail_quality from graphics tier "detail_grain" (off on low). ALU only, no textures,
  no draws. (2) WORN GROUND EDGE - build_cells writes each ground vertex's signed distance to the nearest paving
  (roads, curbs, sidewalks, paths; _clear_hash now padded 8 m so it is found) into COLOR.r = (d + 8) / 16; ground
  shader lays a gravel band (gravel_shoulder, 0.7 m x noise) then trampled dirt (0.9 m, muddy in rain like the D-136
  dirt) beside it. Old cells have no colour = 8 m = off. Numbers in streets.json ground.shoulder. Interpolating a
  signed distance over the 4 m quads keeps the band close to true (a clamped one would shift it a metre out).
  (3) WEEDS - DecayMesh.weeds (tufts of tapered blades + rosette leaves along a crack), decay.json prop crack_weeds
  + rule weeds_sidewalk_edges (every 4 m, 55 %, either edge of the sidewalk, along it), plant_sway material,
  MultiMesh-instanced like the other decay props, drawn to 45 m, no shadows. (4) MAP DECALS - data/art/decals.json
  by ID (tire_marks / oil_stain / scorch, textures made by tools/decals/bake_decals.py, CC0 by construction);
  DecalBuilder in the import: skids along lanes (45 m, 22 %) and at crossings (35 %), oil in lanes (16 m, 30 %) and
  alleys (9 m, 35 %), scorch in front of burned houses (85 %) and at 5 % of crossings; max 48 per cell; saved as
  Decal nodes in group map_decals; Graphics sets their fade distance per tier (map_decal_m: low 0 = hidden, medium
  35, high 60). Decals are clustered in Forward+ - no draw calls. (5) BULLET HOLES - BulletHoles pool (tier
  bullet_holes: 24 / 64 / 128), per_cell 40 per 32 m, holes stay until reused (no per-frame work); every peer marks
  holes where a drawn shot ends on the world (own shots in local_tracer, others' through _hole_at - a 0.2 m ray).
  Weeds / edge / decals need a full cell rebake (build_cells + grass masks).
- **Round 2 job 4 conflict flagged** (2026-12-01): "interiors" (dusty light, dark corners, clutter, probes) touches
  hand-built interiors, which the same request says stay untouched. Plan: the interior look is a runtime overlay
  added from data (lights, decals, probes placed by data next to the landmark, never edits to the .tscn / .scn), so
  removing the data restores the original. Logged now so job 4 doesn't silently edit landmark scenes.
- **D-142 Wet and dirty, round 2** (2026-12-01, job 2). D-136 already did wet shine, drying puddles, mud, cracks,
  stains and grime tied to the weather - kept as is (no reopen). Added the missing piece, rain rings: shared
  shaders/rain_rings.gdshaderinc (two staggered layers of 0.45 m cells, a ring per cell with chance = global
  `rain`, own phase, grows to 0.13 m, fades 10-26 m; ALU only) on the lake / river water and on the street and mud
  puddles. WeatherDirector sends `rain` = its rain level (only on change). Low tier: wet_quality 0 already removes
  the puddles, and the rings skip too.
- **D-143 Water, round 2** (2026-12-01, job 3). Foliage sway is D-137 (shader wind, no extra draws) - nothing to
  add. Water (shaders/water.gdshader): muddy - silt [0.36, 0.3, 0.2] mixed in at turbidity 0.55, most in the
  shallows; soft reflections = sky radiance at roughness 0.14 + the existing fresnel lift (SSR and a screen copy
  ruled out by the performance rules); a finer ripple layer within 12-30 m (fine_scale 0.025); edge foam - dirty
  froth where the water in front of the shore (or anything standing in it) is thinner than 0.35 m, read from the
  depth texture Forward+ already has for transparent passes (the mesh's own depth colour is one value per 4 m quad,
  so it can't find the shoreline); rain rings (D-142). Low tier (detail_quality 0): no fine ripples, no foam.
  Numbers in water.json "shader"; WaterBuilder.make_material builds the material from that dict (shared with
  refresh_street_materials, which now re-saves water.tres too, so no rebake for water tuning).
- **D-144 Interiors** (2026-12-01, job 4; see the conflict note above). A runtime overlay, never an edit to the
  landmark scenes: data/art/interiors.json lists the buildings (bonk_house, bonk_bunker to start); LandmarkLoader
  adds an InteriorLook child to each. Rooms come from the landmark's own Ceiling* nodes (floor by a ray down), so
  no hand-placed boxes. Per room: a ReflectionProbe updated ONCE at load with interior ambient (dark grey 0.7) -
  darker corners and local reflections without GI or ray tracing (tier interior_probes, off on low); up to 3 fake
  dusty sunbeams through openings found by horizontal rays (unshaded additive box, motes in the shader, aimed along
  the Sun light every 2 s, only lit when the sun shines in - no volumetrics); 5 peeling-paint decals on the walls
  (peel.png from bake_decals.py); the building's mess (litter, boxes, chairs on their backs, a table on its side,
  a toppled shelf, fallen ceiling slabs) as ONE merged vertex-coloured mesh (one draw per building, drawn to 60 m).
  Of the landmark's own lights 30 % go dead and 30 % flicker in bursts (seeded by the landmark id, so every peer
  matches). Soft ambient shadowing as a tier option: SSAO now on medium too at very_low / half size (graphics
  ssao_quality), medium quality on high, off on low.
- **D-145 Particles** (2026-12-01, job 5). AmbientParticles under WeatherDirector, data/art/particles.json. Each
  kind is one GPUParticles3D = one draw call: leaves (60) and insects (70, dusk and dry only) follow the camera in
  world space, so the amount is the hard cap round the player; smoke columns (48 puffs each) over 4 listed
  landmarks (by id), drawn only from 120 m to 1.8 km; breath puffs (10) from up to 6 players' mouths when it's cold
  (20:30-08:30, or rain / fog over 0.5). visible_m culls each. Amount x tier ambient_particles (0 / 0.5 / 1). Dust in
  sunbeams = the D-144 beam motes and the D-135 shafts (no second system). Smoke by landmark id rather than at
  burned houses: burned houses only exist inside the bake, and spotting them at runtime would mean scanning cells.
- **D-146 Characters and weapons** (2026-12-01, job 6). Zombie variety, wounds, grime and pooled per-cell blood are
  D-139 - kept. Added: a survivor kit on every player body (backpack + bedroll, plate carrier with mag pouches,
  thigh holster; data/art/player_gear.json "body", merged as CharacterAnimator extra_gear, for both rigs - a
  missing bone is skipped) and sleeve cuffs + wrist wraps on the first-person arms ("fp"). Armour pieces that
  change with what's equipped would need the equipped slots sent to every peer (only the owner has them), so the
  kit is the same for everyone - logged as a possible follow-up, not built. Weapon wear: an overlay pass on the
  held weapon (shaders/weapon_wear.gdshader, WeaponWear by weapon id from data/art/weapon_wear.json) - scratches,
  grime, tape bands and one mismatched part along the gun's length; one extra draw per held weapon.
- **D-144 addendum** (2026-12-01): the probes made the renderer allocate its default 64-slot reflection atlas
  (+~400 MB video memory, 2.45 GB in the interior). project.godot reflections/reflection_atlas/reflection_count = 16
  (plenty for the probes in a few key buildings) -> back to ~2.06 GB, no visible change.
- **D-141..D-146 testing changes** (2026-12-01): ground shoulder wider and greyer (0.9 m gravel tinted [0.72, 0.7,
  0.66], dirt 1.0 m at 0.9) - at 0.7 m it didn't read against the pale lawn; tire marks flat-topped and stronger,
  scorch larger and more opaque (textures only); water specular 0.4 / roughness 0.22 / turbidity 0.7 so the mud
  colour shows through the sky reflection; insects 2 cm (1.2 cm vanished); breath alpha 0.38; smoke columns draw
  from 0 m (visibility_range_begin hid them everywhere); weapon scratches thinner, rarer, dimmer. Everything else as
  written.
- **Street-detail round (D-147..D-156) process** (2026-12-02): ten jobs, each finished and tested before the next.
  Baked jobs (1-4) are tested on a partial re-bake (tools/map_import/rebuild_home_mid.tscn rows 9-12 x cols 13-21 =
  home street + mid-map, rebuild_downtown.tscn rows 3-5 x cols 21-23 = the block round Brix) - ~15 min instead of
  ~70 - and the whole map is re-baked once after job 4 so every cell matches. New perf spot "downtown" in LookBench.
- **D-147 Utility and street objects** (2026-12-02). Kept: the D-116 power poles (40 m, 85 %), street lamps on the
  bigger streets (55 m), hydrants, curbside trash cans, D-070 street-name signs - no reopen. Added (StreetFurniture
  in the import, data/art/street_furniture.json): POWER LINES - build_cells remembers each pole's wire point as it
  plants it; consecutive poles of one street get one stretched instance of a unit 3-wire span (one MultiMesh per
  cell, shaders/power_line.gdshader sags it 2.8 % of the span in the vertex shader so the wires stay 1 cm thick),
  near 0-90 m; far version = 1 wire, 4 segments, 90-260 m; no shadows. 3 % of spans are down: from the pole top
  across the road to the ground past the far curb. PROPS generated in code (StreetMesh, vertex colours, no
  downloads) as clutter kinds, MultiMesh-instanced per 64 m block, 2-3 variants each with their own colour, wear
  (grime + rust tint) and lean (0-12 deg; variant 0 near upright) plus +-8 deg yaw jitter: mailbox at the street
  edge of 60 % of houses; stop signs at 70 % of street corners, on the right of arriving traffic, facing it; bus
  benches every 260 m (60 %) on primary / secondary / tertiary sidewalks; parking meters every 7 m (75 %) at the curb
  only beside non-house buildings (downtown); newspaper boxes in clusters of 1-3 every 90 m (45 %) beside
  non-house buildings. Small cylinder colliders. Few variants on purpose: each kind x variant x block is a draw.
- **D-148 Roads, curbs and buildings** (2026-12-02). Kept from D-115 / D-118 / D-141: faded lane paint (line_wear),
  potholes, repaired asphalt patches, slab joints with weeds, sidewalk-edge weeds, gutters, chimneys. Added:
  ROADS - lane paint breaks along the road's cracks and 35 % is chipped off (street shader paint_chips, streets.json);
  crosswalks = Decals across the street 2 m before 55 % of corners of primary / secondary / tertiary streets, as wide
  as the street (decals.json "crosswalks", baked worn zebra texture; map decal cap per cell 48 -> 64); manhole
  covers in a lane every 85 m (60 %); storm drains (grate + kerb inlet) 3-6 m before 55 % of corners; curb ramps
  (concrete wedge + yellow warning pad) at 60 % of corners; extra weed tufts across the sidewalk every 6 m (30 %).
  Flush road pieces sit ON the carriageway - not a D-133 conflict: D-133 keeps standing props out of the road, these
  are part of its surface. BUILDINGS (house_details, building_looks.json details.street_life, built into the
  existing trim mesh = no extra draws): house numbers on a plate beside 85 % of front doors (7-segment digits, from
  the footprint), doormats (55 %), window AC units (3.5 % of house windows), satellite dishes high on the front wall
  (18 % of houses); storefront signs over big buildings' front doors - a board in the trim mesh + a Label3D name
  with 22 % of its letters missing, drawn to 70 m (a Label3D is one draw each, so they stop at 70 m). Names are
  generic shop words from data (no real businesses).
- **D-149 Yards and fences** (2026-12-02). Kept: D-116 alley chain-link runs, driveway cars (35 % of houses), D-138
  abandoned lawn cars. Added (YardBuilder in the import, data/art/yards.json): every generated house gets its own
  lot plan seeded from its footprint, in a frame from the footprint and the nearest street. 55 % get a fence - wood
  privacy (45 %) or chain-link (35 %) round the back yard 7-12 m deep, reaching 1.5-4 m past the sides, or a picket
  fence across the front yard (20 %); 7 % of panels missing, 30 % of panels pick a leaning variant (up to 9 / 12 / 7
  deg), and variants have missing / short boards or a sagging link; thin box colliders per panel. 1-4 yard things
  per lot from hose / bike / toy (ball or tipped trike) / kettle grill / lawn chair in the front or side yard, and a
  laundry line with clothes out back at 18 % of houses. All generated in code (YardMesh), MultiMesh per block.
  No parcel data in OSM here, so lots are inferred from the house footprint; fences that meet a neighbour's or a
  road are clipped panel by panel (road / building / water / landmark checks).
- **D-150 Abandoned stories** (2026-12-02). Data-built scenes in data/art/stories.json, placed by StoryBuilder in
  the import (so a re-import regenerates them): each cell gets 1-3, picked by weight and seeded by the cell. Scenes:
  car_doors_open (a traffic car in a lane, both doors torn off beside it, suitcases / duffel / clothes strewn behind),
  barricaded_house (sandbags + a chair at a house's front door, a paper note with one line from a list as a small
  Label3D read within 6 m), picnic (blanket, basket, plates and bottles, chair, toy), burned_camp (fire ring + scorch
  decal, sagging tent, sleeping bag, duffel), blood_trail (6-9 blood_drag decals from 11 m out to a non-house
  building's front door, a dropped bag at the start). Loot is rare: 10-15 % of scenes get a loot spot from new
  tables story_car / story_house / story_stash / story_camp (a few supplies, rarely a weapon). Pieces are data:
  prop / car context / decal / trail / note, at [x right, z forward] in the scene's frame with yaw and jitter, so a
  new scene is a copy-and-edit. Props are generated (StoryMesh) and instanced like all clutter; notes are one Label3D
  each, drawn to 6 m only. Why the car doors lie on the ground rather than open on the car: the cars are Sketchfab
  models with no separate doors.
- **D-151 Wind and weather motion** (2026-12-02). Reuses the D-137 weather wind globals (wind_dir / wind_strength /
  wind_gust, already blended from the weather by WeatherDirector), so strength follows the weather with no new
  plumbing. One shader (shaders/wind_motion.gdshader, modes) on the generated props, one shared material per mode
  (WindMaterial): hanging blade signs beside storefront signs swing on their arm (40 % of storefronts); flags on new
  flag poles near big buildings turn downwind, wave, and droop when calm; chain-link shivers; tarps tied on 8 % of
  upright chain-link panels billow; 12 % of intact house doors are left ajar (a door_ajar panel on the hinge, the
  doorway dark behind it) and creak open / shut a little; new single loose papers / bags along the sidewalks flutter
  and half of them slide a few metres downwind (shrinking in / out at the ends of the run - no physics, no sync).
  Vertex displacement only: no extra passes or draws for the motion itself (the new props are instanced clutter like
  the rest). Tiers: the rattle and the paper runs use the existing foliage_detail global (off on low), so low keeps
  only the cheap swings / waves - no new tier key. Pure decoration: never synced.
- **D-152 Animals** (2026-12-02). Decorative and local to every peer (never synced, no collision, no effect on
  play): crows and pigeons pecking on open ground and perched on the D-147 wires, stray dogs and cats, squirrels.
  AnimalDirector keeps a fixed pool (cap 16 on the ground + 10 on wires, x the new graphics tier key "animals":
  0.5 / 0.75 / 1.0) near the local camera, one MultiMesh per kind (5 draws max), and writes transforms / shader
  phase in place each frame (no per-frame allocation; one reused ray query, rays only at spawn and every 0.25 s per
  walker). Meshes are generated boxes (AnimalMesh) animated in shaders/animal.gdshader (wing flap / fold, leg
  swing, head peck, tail wag). Spooked by the local player within spook_m or a gunshot within 45 m (CombatWorld's
  shot effects call scare() on every peer, so everyone's birds bolt): birds fly up and away and vanish, the others
  run and vanish once far. Birds and squirrels by day only. Decisions in AnimalRules, numbers in
  data/tuning/animals.json. Why not physics bodies / NavigationAgents: decoration does not need them and they cost.
- **D-153 Physics props** (2026-12-02). Gameplay-affecting, so the host decides: start spots come from the map
  import (PhysSpotBuilder -> each cell's PhysSpots: cans / bottles along sidewalks, boxes and glass panes leaning on
  storefronts, lawn chairs and bikes in front of houses; at most 30 spots per cell), and only the host simulates
  them - RigidBody3D on their own layer (32, so players don't snag on a can), asleep until touched, only within
  40 m of some player, at most 10 per cell and 48 in all (across every player). Walking or running into one kicks it
  along the mover's motion (players and zombies alike, from their position change - no new input); shots push the
  first prop on the line and break glass (CombatWorld.host_fire -> host_shot); an impact over the kind's
  noise_speed calls ZombieDirector.host_noise (glass breaking is louder). Clients only draw them (one MeshInstance3D
  each, within 40 m) and move them from 10 Hz unreliable snapshots of the awake ones, interpolated; resting places
  and breaks go reliably, and to late joiners. Moved / broken state is per session, not saved: they are clutter.
  Sounds (glass_break / can_hit / prop_thud) are synthesized by tools/audio/build_prop_sounds.py.
  Why not physics on the baked clutter MultiMeshes: hundreds per cell, and instancing can't move one instance's
  collider; a small pooled set near the players is cheap and syncable.
- **D-154 Fire, steam and water** (2026-12-02). Pure presentation, local to every peer (fires don't burn anyone).
  Spots: a seeded 30 % of the existing barrel clutter burns, 25 % of manholes steam, and the import bakes FxSpots in
  the cells (house_details: a fire smouldering inside 30 % of burned houses, a dripping gutter at 30 % of intact
  houses, a leaking pipe on 25 % of big buildings). FxDirector hands only the nearest few to pooled GPUParticles3D
  emitters (one draw each, none past reach_m) with the counts per tier: fires 2 / 4 / 6, flickering OmniLights
  0 / 2 / 4 (no shadows, energy from summed sines - no allocation), smoke on medium / high only, steam 1 / 3 / 4,
  drips 0 / 4 / 8 (faster the wetter it is). One crackle loop rides the nearest fire, one hiss the nearest vent.
  Process: job 9's bake data (door spots on house fronts, store shelves in the props' spots) rode along in this
  bake to save a 15-minute rebake; job 8 is tested before any job 9 code is uploaded.
- **D-155 Zombie-driven motion** (2026-12-02). The game had no openable doors, so the doors a horde slams are the
  generated house front doors: the import records each intact one (FxSpots "door": hinge, yaw, size, colour, out).
  HordeMotion on the host checks 4x a second: 3+ zombies within 2.5 m of the point 0.8 m in front of a door slam
  it - a noise other zombies hear (30 m), a reliable event every peer plays back (a dark doorway over the closed
  door and the door panel swinging in with an elastic bang), and it stays open: saved as world.horde_doors (a
  SaveDirector sub-director, no save version bump - old saves simply have none). Shelves are a new physics prop
  (store shelving dragged out against storefronts, 20 %); 3+ zombies within 2.2 m of a physics prop push it from
  their middle: glass breaks, a shelf tips (impulse at its top), anything else is shoved - all through the D-153
  host simulation and sync. Decisions in HordeRules (pure). Why not interior shelves: generated buildings are
  hollow shells and the hand-built interiors stay untouched.
- **D-156 Bottle caps** (2026-12-02). Reused the existing `bottle_cap` item as the currency (already in encounters,
  side-quest rewards and John Pork's dialogue costs), made weightless (0.01 -> 0 kg: it's money). Loot: an optional
  "caps" {chance, min, max} per loot table, rolled by the host on top of the items (cash registers / box office /
  stashes most, drawers / trash least; numbers in the summary table); LootContainer gives the caps straight to the
  player who opened it (clients only send request_open) - the remainder is the container's saved state, so caps are
  never re-rolled. Quests: every quest has a "caps" field (main 50 -> 500 by act, side 25 -> 120; the 12 encounter
  side quests' old bottle_cap rewards moved into it unchanged), paid by the host to every player in the party (the
  party shares quests), shown in the completion toast ("+N caps") and the quest book's reward line. Saves: caps
  live in each player's saved items with the save's version; a save without them loads as 0. HUD shows "+N caps
  (total)" for 3 s on change with a synthesized clink; the inventory footer shows the count. Vendor trading is the
  same dialogue cost path. Found while doing this: quests.json mq3 names "Hunter" with a surname - flagged to the
  user, not changed (outside this task).
- **Process (visual realism round, 2026-12-02)**: same as the street-detail round - one job at a time, tested with
  before / after shots and perf at three spots, now street / country / mid (look_bench gained a "country" spot in
  farmland east of town, cell 33,14). Bake-affecting jobs are tested on a small rebuild of the home rows
  (rebuild_home_small: rows 10-11, cols 13-20) and the whole map is re-imported once at the end. Already done in
  earlier rounds and skipped, per job: listed in each decision.
- **D-157 Building damage states** (2026-12-02). Already there and kept as is: boarded windows / houses and burned
  houses (soot, black roof) and caved roofs (D-118), boarded front doors (D-138). Added in data
  (building_looks.json details.damage): wall holes on 8 % of unburned buildings (1-2 jagged dark holes on a side /
  back wall, broken bricks round the rim, rubble below), burned shells (half of burned buildings lose the whole roof:
  charred rafters + ridge on gabled ones, a charred debris heap inside), caved porches on 18 % of houses (one post
  gone, the porch roof fallen to the ground on that side). Each building's condition() now also names its state
  (shell > burned > caved > holed > boarded > intact). Collision / navmesh / doors: wall holes are trim-mesh only -
  the wall keeps its collision, because the generated buildings are hollow shells with no interiors to walk into
  (a walk-through hole would lead into an empty box); shells drop only the roof faces (nobody can climb in); the
  caved porch keeps its deck, steps and the door path clear (the fallen roof slab lies on the far side, no
  collision). Quests / landmarks: nothing within 20 m of a landmark's no_plant rect gets a new state
  (HouseDetails.spare); hand-built landmark buildings are not generated, so untouched.
  Holes sit on a pier between two windows (never over one; walls with fewer than 2 window bays get none), radius
  capped to the pier. Tested: shell has no roof (a ray from above reaches the floor), the wall behind a hole still
  collides, the door front of a caved-porch house is on the navmesh; perf change within noise (street +10 draw
  calls, +2 k primitives). House examples for tests now come only from saved (non-context) cells.
- **D-158 Graffiti, murals and weathering** (2026-12-02). Already there and kept as is: rising damp, window streaks,
  eave darkening, low moss per building (D-118), cracks, sill stains, foot grime, wetness (D-136), fine grain
  (D-141), ivy (D-138), peeling paint decals indoors (D-144), rust on clutter props (D-138 VegetationBuilder.rust).
  Added: WallArtBuilder (map import, data/art/wall_art.json, textures from tools/decals/bake_wall_art.py - every word
  and brand invented) puts Decals on generated buildings' walls: graffiti tags (18 % of buildings), survivor search
  marks beside house doors (12 %), spray-painted warnings (6 %), peeling old ads on side walls of non-houses (35 %),
  faded murals on windowless side walls >= 12 x 5 m (25 %), rust drips down from roof lines (12 %, every 7 m) and
  under window AC units (60 %). On walls with windows art sits on a pier between two windows (never over glass),
  one piece per pier. Max 96 per cell; group "wall_art" fades from the tier's wall_art_m (25 / 45 / 70 m).
  Wall shader: the side facing the game's sun is bleached (sun_bleach 0.6), the shady side gets moss up to 2.2 m
  (0.85) and dark run-off streaks from the top (0.55); "sun" = atmosphere.json sun_azimuth_deg (215, i.e. the
  sun sits in the north-west sky - noted, not changed), so the effect matches the lighting the player sees. Noise
  break-up only with detail_quality on (low tier: flat amounts). Local only (baked), nothing networked.
  Tested (wall_art_look, one bake, decals + shader terms off / on): every kind but murals placed in the test rows
  (no windowless wall big enough there - they appear on warehouses elsewhere); street +32 draw calls, GPU within
  noise (2.55-2.85 ms), 241 decals loaded at the street spot.
- **D-159 Landmark silhouettes** (2026-12-02). Already there and kept: the Gottschalk observation tower (Yanney Park
  landmark, D-047), the hand-built grain elevator (D-103), the Archway, the stadium lights - landmarks are resident
  and untouched (skyline pieces skip landmark footprints / exclusion circles). Added: SkylineBuilder (map import,
  data/art/skyline.json by rule id) on real OSM features of kearney_landmarks.osm.json: a steeple on each place of
  worship >= 200 m2 (square tower 3.2-4.6 m at the street end of the church's long axis, 5-8 m above its roof, dark
  belfry, 8-12 m pyramid spire), the carillon bell tower raised to 22 m with a belfry and cap, the two RV-park silos
  as 14 m cylinders with rust bands and cone roofs; water towers (36 m, tank on 6 legs) and lattice radio masts
  (80 m, red / white bands) are ready in the data but OSM in our source has none (they are mapped as points; the
  old fetch only pulled outlines) - tools/map_import/fetch_skyline is written to pull them and asks the user before
  it is run (a download). Near: a "Skyline" mesh per cell (roof material) + building collision; far: a low-sided
  "SkylineFar" in the far shell, so they show across town. +1 draw call in the few cells that have one.
  Tested (skyline_look): pieces hidden / shown on the same views; perf unchanged at the three spots.
- **D-160 Ground clutter and nature** (2026-12-02). Already there and kept: leaf litter (D-129), wildflower / tall
  grass patches, 10 species + bare trees (D-098), stumps and fallen trunks (D-043), bare dirt in the ground shader
  (D-118 / D-136), foliage and prop wind (D-137 / D-151). Added (map import, own seed per cell so nothing already
  placed moves; data/art/fields.json + vegetation.json): twigs (40 / cell), rocks (25), dead-grass patches (8 x 4-9);
  leaf litter under half the trees and a fallen branch under 15 %; 3D grass: 25 % of clumps dead / bleached
  (grass.json dead_share); species bur oak, hackberry, catalpa, russian olive, siberian elm in the mixes plus a
  'farm' windbreak mix; dead-tree variants 1 -> 3. Farmland: cells with <= 2 buildings split into 128 m squares,
  corn 45 / soy 35 / fallow 20 (weights), rows 1.5 m apart N-S or E-W per square, row strips (corn 1.9-2.5 m
  stalks with leaves and tassels, soy bushes) with their own sway height, drawn to 70 / 60 m and handed to cheap
  crossed far strips from 55 / 50 m out to 260 / 200 m (visibility_range_begin, new "visible_from_m"); weedy edges
  round every square; windbreak tree lines on 30 %; a center-pivot irrigation line (towers every 18 m, up to 58 m)
  on half the crop squares and an abandoned tractor on 12 % - simple geometry in the roof mesh + collision.
  Perf (country spot, high): +27 draw calls, +645 k primitives, GPU 2.96 -> 3.07 ms. Fields come from the
  "rural cell" rule because our OSM source has no farmland outlines (could be pulled with the same pending
  Overpass request).
- **D-161 Seasons** (2026-12-02). Nothing seasonal existed (breath puffs in the cold, D-145, kept). A world setting
  the host picks in the pause menu ("Season: Summer / Autumn / Winter"), saved with the world (SaveDirector
  sub-director "season") and sent to everyone; summer = default = the old look (every season value 0, checked in
  the test). Data data/art/seasons.json, shaders/season.gdshaderinc globals: autumn (leaves turn one of 3 colours per
  tree, grass / ground straw), leaf_drop (deciduous crowns thin in clumps, bare at 1; needles keep), snow (up-facing
  ground, streets - thicker at the edges -, evergreens, far shell, flat roofs; pitched roofs via a snow overlay
  next_pass set only while there is snow; grass pressed down), freeze (puddles to ice). Autumn 1 / drop 0.35;
  winter autumn 0.35 / drop 1 / snow 0.85 / freeze 1; changes blend over 3 s. Extra autumn leaf drifts are baked
  (autumn_litter) and drawn only in autumn. Footprints: a pooled decal trail behind every player while snow >= 0.3
  (graphics footprints 0 / 24 / 48). The plain vertex-colour materials (mid trees, far shell, roofs) became
  season_vc.gdshader (same look in summer). Presentation only; gameplay reads nothing from it.
  Tested (season_look): perf summer vs winter within noise at all three spots.
- **D-162 Storms and wet characters** (2026-12-02). Already there and kept: storm states, darkening sky, lightning
  that flashes the scene and strikes (D-099), rain streak particles, wet surfaces / puddles (D-136), rain rings
  (D-142), foliage wind by weather (D-137), breath / smoke particles (D-145). Added: clouds roll in a storm (extra
  drift accumulated by Atmosphere, storm_roll 4) with darker bellies; rain drops running down the screen outside
  in rain (ScreenRain, one full-screen pass, more when looking up, a burst with lightning; tier screen_rain off on
  low); a rare "dust" weather state (weight 0.5 of the schedule, 3-6 min: brown sky and fog, wind 0.85; zombies hear
  as in fog; host-forceable from the pause menu) and after one, 70 % of the time, a blood-red sunset for 25 min
  (host decides, sent to everyone and to joiners). People (players + Bonk, every peer from what it sees): soaked
  over 60 s of rain outside (no roof above), drying over 5 min; dusty outside in clear / dust weather with wind
  >= 0.4, rain washes it off; drawn by one shared overlay material with per-instance values (only while wet /
  dusty), hair drips (pooled emitter per body, tier fx_drips > 0). Numbers in weather.json / atmosphere.json.
  Tested (storm_look): rolling drift, screen rain outside, wet overlay on and off, red sunset event; perf in a storm
  at or under clear at all three spots.
- **D-163 Vehicles** (2026-12-02). Already there and kept: the 8 car models incl. crashed ones (D-116), flat tyres
  (cars sunk on one side, D-116 / D-138 lawn cars), baked rust (D-138), burned procedural cars. Added
  (data/art/clutter.json "vehicle_wear", VehicleWear in the map import): 3 worn copies of every car model mixed
  into the picks - sun-faded tops (0.45), road dirt low down and in splotches (0.5), 1-4 dents pushed into the side
  panels (0.25-0.6 m wide, 4-12 cm deep), smashed glass (half the glass surfaces lose ~45 % of their triangles in
  clusters); per placed car: vines climbing it (20 %, the D-138 vine_stub), an open trunk (12 %: the lid raised 65
  degrees at the back, in the roof mesh) with boxes / litter spilled behind it. Same placements as before (only
  the variant changes). Tested (vehicle_look): same cars before / after, perf within noise.
- **D-164 Character cloth and wear** (2026-12-02). Already there and kept: zombie rags (D-140), weapon wear (D-146),
  worn gear kit (D-146), blood decals on the ground (D-139). Added: GearWobble (Main child, presentation only) - the
  worn gear (backpack, bedroll, pouches, thigh holster from player_gear.json "wobble" [stiffness, damping,
  max_deg]; zombie rags by default 60 / 6 / 25 deg) lags behind its bone on a damped spring; long hair swings
  (hair_recolor.gdshader: hair below 0.9 of the body height lags by a per-instance push, the scalp stays) - within
  35 m, at most 12 bodies, tier cloth_wobble off on low. Coats / straps as separate cloth do not exist in our
  models (the MakeHuman / Mixamo clothes are skinned to the body with no cloth bones), so their swing would need
  new bones in the models - left out, noted for the user. Wear on the D-162 character overlay (same shared
  material, per-instance values): grime from distance walked outside (1 per 1500 m, x2 in rain, up to 0.8, rain
  rinses), blood when health drops (1.2 per 100 hp, fades over 15 min), tears from hits of 15+ hp (stay until the
  body is replaced). Every peer works it out from what it sees (movement and health are already synced), nothing
  new on the network. Tested (wear_look): overlay on / off, blood + tear from a 40-point hit, gear swings.
  Perf (wear_look, every body worn vs clean): within noise at all three spots. The close-up of Bonk came out
  backlit indoors in a black jacket, so the wear hardly shows in that shot - the checks carry it.
- **D-165 Polish** (2026-12-02). Already there and kept: SSAO by tier (D-144), interior probes and interior lights
  (D-144), visibility ranges / LOD meshes everywhere (D-043, D-130). Added: InteriorFade (Atmosphere child): a ray
  up from the camera every 0.25 s; under a roof the exposure eases to 1.35 (the eye adjusting to a dim room) and back
  to 1 outside, over the tier's interior_fade_s (1.2 s; low: instant). Smooth LOD: on medium / high every node with
  a draw distance fades out over its margin (visibility_range_fade_mode SELF) instead of popping. Soft contact
  shadows: SSAO also darkens in direct light (ssao_light_affect 0.2 medium / 0.35 high; low has no SSAO). No new
  passes. Tested (polish_look): 1.09 -> 1.35 indoors, back to 1 outside, 6297 / 6297 ranged nodes fade; perf on vs
  off within noise (the LOD cross-fade draws a few more primitives while both are fading).
- **D-166 Breath, paving edges, ground look** (2026-12-02, user report). Breath (particles.json breath, ambient
  particles): alpha 0.38 -> 0.14, a wispy noise puff texture (assets/textures/breath_puff.png) instead of a radial
  disc, fades out within 0.35-1.1 m of the camera (your own breath is a faint wisp, others' read clearly), from the
  mouth (0.14 m under the eyes, 0.25 m ahead), pushed out then rising with light turbulence, every 3.8 +- 0.8 s.
  Paving edges: every curb back, both sidewalk edges and bare road / path edges get a face down to 0.35 m below the
  ground (streets.json terrain_sink.skirt_m), so no gap shows under a slab from the grass; the visible-ground dip
  under paving 0.3 -> 0.22 m deep and 0.75 -> 0.3 m pad. Ground: tint pulled from pink-beige to olive straw
  (0.70 / 0.72 / 0.54), mottled clumps (0.55, 1.6 m) and greener patches (0.9, 9 m) in ground.gdshader; 3D grass
  thinner (2.2 cm) blades, 14 per clump, density medium 1.6 / high 3.2, lighter roots, 45 % green tips. Perf
  (high): street GPU 2.93 -> 2.99 ms, country 3.36 -> 3.23, mid 3.37 -> 3.22; primitives +190-310 k.
- **D-167** (2026-12-05, user: "only open on this monitor (monitor 3)", picked "Right") Test runs and local builds
  open centred on the right-hand monitor (Godot screen 0; tests/screens.tscn lists screens). Done with a git-ignored
  override.cfg in the project root (initial_position_type 3 + initial_screen 0, also the .debug key) so project.godot
  and other machines are untouched; export_local copies it next to the exe. Delete override.cfg to undo.
- **D-168** (2026-12-05, user: "fix the realistic characters that the players make at the beginning... don't look
  realistic and are kind of buggy") MakeHuman player looks fixed (tests/creator_look before / after):
  (1) Hunched neck: HumanoidRetarget aimed each bone at its *first* paired child, so spine_03 lined up on clavicle_l
  and the neck / head pitched ~25 deg forward. Now it uses the child carrying on the chain (_chain_child: same side
  suffix, middle finger for hands) - every probed bone within 1 deg of the UAL mannequin.
  (2) Wide bent-knee "ready" stance: that is the UAL idles themselves (every UAL idle has it - checked Idle,
  Idle_Talking, Sword / Spell / Pistol idles). mh_human "relax_legs" {idle 0.65, idle_gun 0.5} eases the thigh /
  calf / foot turn and pelvis dip back toward rest in those clips only (walk / run untouched).
  (3) Hair floating ~10 cm above the head on the female hairs (the exports came out high and male-sized, in their
  own file too) and too big on smaller heads: appearance.json hair_styles "skull" = the head each hair was made on;
  CharacterAnimator measures each body's skull (head-skinned vertices, head-bone space) and moves / scales the hair
  onto it once (cached), hair hanging below the skull only partly moved and pushed off the shoulders (long hair).
  (4) Hats / goggles floating above heads: "fit": "crown" gear is placed from the top of the skull or hair and sized
  to the skull (new positions in appearance.json).
  (5) No eyebrows (exports came without the eyebrow proxy): painted into copies of the 4 skin textures
  (tools/characters/paint_brows.py -> *_brows.png); the shorts' pink fly button (read as skin) recoloured brass.
  (6) Plastic skin: skin_look roughness 0.62 / specular 0.3 / soft rim. (7) Creator preview: sky ambient, filmic,
  key + fill + rim lights, starts facing you (was flat-lit and showed the back first).
  Cost: first build of a body + hair combo ~0.5 s (skull measure, hair fit, normals) then cached; a creator click
  ~0.1 s. Scope call: no new MakeHuman exports needed (all fixed in code / data).
- **D-169** (2026-12-05, user: "test everything that is possible to be picked... really dial this in and make the
  characters look realistic") Every pickable option rendered in contact sheets (tests/creator_grid: 28 hair x body
  front / back, 84 hat x hair, goggles x 28, extras close and full body, 32 outfit x skin, heights, all 12 clips on
  all 8 bodies) and fixed until they all read right:
  (1) Scalp poking through hair (female hairs on male heads, the ponytail on every head) and hair poking through
  hats: new scripts/visual/character_fit.gd (CharacterFit). The skull is a radial map (HeadMap) from the body's
  head-skinned vertices; after the D-168 move / scale, every hair vertex inside the scalp is pushed out to it, and
  under a hat (wear_shapes.<hat>.press) hair is pressed flat to the skull. Long hair that ended up inside the shirt
  is put back on the outside of the torso (BodyMap).
  (2) Hats / extras were primitive boxes / cylinders / spheres floating on the old rig's numbers (bandolier at the
  hip, scarf like a bow tie, toy top-hat cowboy hat). Replaced by shapes CharacterFit builds on each body: hats and
  goggles as shells on the skull map with clearance (cap with 6-panel crown + curved visor + button, ribbed beanie
  with cuff, glossy hard hat with ridge, brim and headband, cowboy hat with creased / pinched crown, ribbon and
  curled brim, bandana with knot and tails, goggles with strap, metal cups and glass), body wear on a torso depth map
  from the body + clothes (MakeHuman drops the body under clothes): rounded backpack with flap, pocket, shoulder
  straps over the shoulders and a sternum strap with buckle; leather bandolier sash with brass shells; two-wrap knit
  scarf with ends. Materials: fabric / knit / felt / leather / plastic / brass / metal / glass with procedural weave
  / rib normal maps. appearance.json hats / extras now name a "build" with numbers in "wear_shapes"; the old "parts"
  gear for them is gone (zombie gear unchanged).
  (3) Hair shading: more strand contrast, anisotropic sheen along the strands, back light, alpha-to-coverage edges.
  (4) Female heavy + shorts showed a pale band round the thighs: a real see-through gap - MakeHuman cuts the skin
  away under clothes, and on the heavy body the shorts stop ~4 cm above that cut. appearance.json bodies.female_heavy
  "hem_drop" lets that mesh's leg hems down 6 cm (CharacterFit.drop_hem: per leg, the lowest point in 24 directions
  round the opening, 5 cm band). Clothes are also drawn two-sided (mh_human clothes_two_sided) so the inside of a
  sleeve / leg opening never shows through.
  (5) Speed: outfits of the same body share one retargeted clip set (keyed by skeleton rest, not file path); bind
  lookups in the map builders use a byte table. A first build of a new body + outfit is still ~0.3-0.8 s (the
  D-131 retarget + normal / LOD rebuild + maps) and is cached after; a repeat costs ~0.1 s.
- **D-170** (2026-12-06, user: tees "detached and not fitting", hair and head props should be realistic, "everything
  looks like plastic"; answers to my questions) - Realism pass 2 for the player characters:
  assets: use free CC0 / CC-BY assets (hats, hair, cloth textures) - I find them and name the files, the user does
  the downloads / sign-ins; skin + hair shading heavier and on ALL quality tiers (user's call over my High-only
  recommendation); hair: look real up close first (strand cards, proper shading) even with fewer styles at first;
  tee problem seen in the creator preview and on other players in game, women's blue tee first.
  Progress: (a) crew necklines stood off the neck (dark inside showing) - CharacterFit.fit_collar draws the top
  rows of the tee onto the body-map neck ellipse (character_models.json mh_human.fit_collar, gap 8 mm) and leans
  the rim's skin weights on neck_01 (`follow` 0.5) so it moves with the head. (b) Sleeves stayed a rigid tube when
  the arm swung, and on the heavy bodies / women's casual tee left a see-through gap above the arm - the sleeve
  tube in those MakeHuman proxies sits ~45-55 deg off the arm axis about the shoulder (measured in true rest-pose
  space: each vertex through its own weights and bind poses). CharacterFit.fit_sleeve: sleeve = vertices with >=0.3
  upper-arm weight; swings the tube about the shoulder joint onto the arm (joint->hem centre onto joint->skin centre
  on the first whole skin slice), draws it to 12 mm off the arm skin, and gives each vertex the nearest arm-skin
  vertex's weights ramping in from the shoulder; long sleeves (hem past 60% of the upper arm) are left alone.
  Data: mh_human.fit_sleeve {gap_m 0.012, from_t 0.05}; fit_collar reach 0.035 (wider pulled shoulder tops inside
  the trapezius) + follow 0.5. Cloth: mh_human.cloth_look (roughness 0.96, specular 0.2, rim sheen 0.35); skin:
  appearance.skin_look adds sss 0.35 (subsurface, all tiers). Verified with tests/tee_probe (magenta background, idle + run, front / side / back; fit report lines in
  tee_probe.txt). Asset shortlist (pending the user's downloads): Poly Haven CC0 cotton_jersey, denim_fabric,
  brown_leather, knitted_fleece, rough_linen; Sketchfab CC-BY hard hat scan, whitewashstudio beanie, weedlog
  leather cowboy hat, rauschkugel cap, Jayie aviation goggles, whitewashstudio ponytail, carlostorresvfx long hair,
  zHairezt short hair. Bandana stays procedural (the free ones are pirate / eyepatch pieces) with linen cloth.
  Assets round (2026-12-08, the user: "go ahead and get all of these. and also add more realism textures"):
  - Downloads go straight into the project with tools/assets/fetch_assets.tscn (Godot HTTPRequest on the PC):
    tools/assets/fetch_list.json for fixed links (Poly Haven), git-ignored tests/_look/fetch_now.json for Sketchfab's
    short-lived signed links (read from the signed-in browser's download request, used once, deleted). Why: the
    browser pane saves to Downloads, which this session can't reach; Godot writes inside the project.
  - Got: Poly Haven CC0 1k cotton_jersey, jersey_melange, denim_fabric, stretch_poplin, rough_linen, knitted_fleece,
    brown_leather, fabric_leather_02, hessian_230 (assets/characters/cloth/); Sketchfab CC-BY hard hat, beanie,
    cowboy hat, cap, goggles (assets/characters/wear/), long hair, ponytail (assets/characters/hair_cards/);
    credits in CREDITS.md. Skipped "Short Hair" by zHairezt: its page says it is Zepeto's (ripped game asset), so
    its CC-BY can't be trusted; the short styles stay MakeHuman.
  - scripts/visual/wear_import.gd (WearImport): a GLB's parts baked to +Y up / +Z front (yaw_deg, fix_axis/fix_deg
    for a tilted scan), measured against the head it was made for (ref_re mesh in the file, or a src_head ellipsoid
    in data, numbers from tools/assets/measure_wear.tscn), every vertex carried radially onto the player's skull map
    (same height over the scalp, scaled to this head) + clear; normals rebuilt; materials kept, tint_re surfaces in
    the wear colour, hair through hair_recolor in the hair colour. Data: appearance.json wear_shapes.*.glb and
    hair_styles long / ponytail .glb. Real hair only with no hat / goggles - under one the MakeHuman hair (pressed
    flat by CharacterFit) is used so nothing pokes through. Bandana / backpack / bandolier / scarf stay procedural.
  - Realism textures: shaders/cloth_detail.gdshader (garment colour + its own normal map, a tiled Poly Haven fabric
    normal / roughness / weave tone over it; set B inside a UV rect for the jeans half of a tee+jeans atlas) and
    shaders/skin_detail.gdshader (pores + creases normal tiled 40x from tools/characters/make_skin_detail.py,
    roughness up in the pores, subsurface skin mode, rim), made and shared by scripts/visual/surface_detail.gd
    (SurfaceDetail). Rules: character_models.json mh_human.cloth_detail (texture regex -> fabrics, tile, rect),
    appearance.json skin_look pore_tile / pore_strength / pore_rough.

- **Session 2026-12-08 (7-hour run, phases 0-7) - Phase 0 inventory.** Rule for the session: an item that exists
  gets an improve pass (physics / mechanics / looks / animation), only missing parts are built. Already in the game:
  P1 tees (D-168..D-170 fit_collar / fit_sleeve, cloth_detail), interiors (D-144 InteriorLook probes, sunbeams, dead /
  flickering landmark lights, SSAO tier; D-165 InteriorFade exposure ease), no flashlight (D-100-ish note: "not
  needed"). P2: SSAO + light-affect contact darkening (D-165), tonemap in atmosphere.json, interior exposure ease
  (D-165) - no general eye adaptation, no TAA/FXAA setting found, no leaf / cloth translucency, glass exists (D-141).
  P3: D-147 poles + sagging wire MultiMesh + 3 % down spans, lamps, hydrants, cans, signs, mailboxes, benches, meters,
  news boxes; D-148 lane paint chips, crosswalks, manholes, drains, potholes, patches; D-149 fences / yards / toys /
  bikes / grills / chairs; D-151 swinging blade signs; D-153 physics props (cans, bottles, boxes, glass, chairs,
  bikes, shelves). P4: D-157 damage states, D-158 graffiti / weathering, D-159 steeples / silos (water towers ready,
  no OSM data), D-160 clutter / dead grass / corn + soy rows, D-150 story scenes, D-155 horde-slammed doors, D-138
  boarded doors. P5: D-151 flags / tarps / papers on weather wind, D-152 birds / strays / squirrels, D-154 fire
  barrels / steam / drips, D-153 kickable props. P6: zombie types (D-0xx zombie_type_rules + D-139 size look), D-163
  vehicle wear (dents, dirt, faded, glass, open trunks), bikes (bike_rules), D-164 gear wobble + grime / blood /
  tears. Baseline: parse_check now walks scripts/ tools/ tests/ too (was a fixed list of 231): 416 / 416 OK.
  New per-phase perf test tests/phase_perf.tscn (street / inside bonk_house / mid-map, history in
  tests/_look/phase_perf.txt).

## D-171 Session 2026-12-08 Phase 1: the women's tee and interior lighting
- 1a cause (women's blue tee, female_casualsuit01 / 02 on every female body): the rest-pose fit is fine; the faults
  come from skinning. (1) MakeHuman's export deletes the body skin under the shirt, so the shirt's shoulder caps
  carry their own hard spine/clavicle -> upper-arm weight step; with the arms down from the A-pose the caps bunch
  into "shoulder pads". (2) The collar's back edge and shoulder seam had weights unlike the neck skin next to them,
  so skin showed at the back of the neck and the collar opened when leaning. Fix, in CharacterFit (runtime, cached
  per mesh, nothing per frame): fit_sleeve swings the shoulder cap with the sleeve (by upper-arm weight);
  follow_skin copies the nearest skin's weights onto garment vertices within 4 cm (edges at neck / arms / waist)
  and then smooths the weights above 68 % of body height 12 passes over the welded mesh, with neck / head-weighted
  vertices pinned so the collar keeps its fit_collar weights. Data: character_models.json follow_skin
  {reach_m, amount, smooth_passes, smooth_from}. Reason: weights are the cause; reshaping the cloth (tried, see
  FAILED) fought the animation instead.
- 1b cause (interiors flat / washed out / blurry): (1) the outdoor fog (density + height fog below 4 m) filled
  every room - haze over everything indoors; (2) the D-144 probes' flat ambient was 0.05 day and night, so people
  indoors were black shapes; (3) no lamp ever cast a shadow (all generated with shadow_enabled false); (4) sun
  shadow_blur 1.6 smeared window light; (5) only bonk_house / bunker had the interior overlay. Fix: InteriorFade
  eases fog to indoor_fog 0.12 indoors (Atmosphere.fog_mult); probe ambient follows daylight (0.2 day / 0.08 night);
  the nearest light_shadows (tier: 0 / 2 / 4) lamps cast soft dual-paraboloid shadows, re-picked every 0.5 s;
  positional shadow atlas + filter per tier (1024 hard / 2048 very_low / 4096 low); sun shadow_blur 1.0;
  indoor_exposure 1.35 -> 1.2; flicker eases instead of snapping; kearney_high, chillers_hq, kenwood, brix and
  the_other_side get the overlay as lighting_only + slab_rooms (rooms found under thin flat colliders, probes +
  sunbeams + lamp shadows, no clutter / peel - generated landmarks change only in light). Not done: light
  switches (time), no baked lightmaps (Godot LightmapGI bake would need the scenes edited and re-baked per
  re-import - probes are the runtime answer).
- New flashlight (L, data/tuning/flashlight.json, scripts/player/flashlight.gd): Player child; pure decoration
  so the owner toggles it and tells the other peers with a reliable rpc (only the owner's toggle is accepted);
  lags the view a little (follow-through) and sways with walking; eases on / off; only the owner's beam casts a
  shadow and only on tiers with light_shadows. Late joiners see it next time it's toggled (decoration; not synced
  state - flagged).

## D-172 Session Phase 2: rendering quality
- Eye adaptation: CameraAttributesPractical auto exposure on medium / high (tier eye_adapt; atmosphere.json
  eye_adapt min 80 / max 160 sensitivity, speed 0.6, scale 0.4 - a wider range washed interiors out). InteriorFade's
  fixed indoor exposure step is skipped when it's on (fog still eases). Low keeps the D-165 step.
- AA: SMAA (tier smaa) on medium (replaces FXAA) and high (with MSAA 2x); tree leaves use alpha-to-coverage with
  MSAA so crowns stop crawling. No TAA / FSR2: temporal blur is exactly what the brief bans.
- Tone mapping: AgX (atmosphere.json tonemapper) for highlight roll-off in skies and lifted shadows; saturation
  0.95 -> 1.04 to offset AgX's desaturation.
- Translucency: BACKLIGHT on grass blades (0.3, tip-weighted), plant_sway plants (0.3), wind_motion flags / tarps /
  laundry (uniform backlight 0.35), character cloth (0.06); leaves already had it (D-137).
- Contact shadows: kept D-165 (SSAO light_affect); not raised - SSAO is already ~0.6-0.9 ms.
- Shadow detail near the player: high tier sun cascades split at 6 / 18 / 45 % of 100 m (was Godot's 10/20/50).
- Dirty glass: building_wall window glass gets a dust film (heavier low and in blotches, rain runs washing streaks),
  rougher and lighter where dirty, near-mirror where clean so the sky shows (uniform glass_dirt 0.55).
- New tier keys added to GraphicsRules.TIER_SCHEMA (every tier must carry every key).
- Perf: the lamp shadows were the cost, not these: see D-173.

## D-173 Session Phase 3: street detail (most of it existed: D-147 / D-148 / D-149 / D-151)
- Lamp shadow cost found and fixed: positional shadows re-rendered every frame because animated people stood in
  range and the big merged map-cell meshes were casters (~2-3 ms per lamp). Map cells now go on render layer 11
  (WorldStreamer.CELL_LAYER) and CharacterAnimator puts people on layer 12; interior lamps' shadow_caster_mask leaves
  both out, so their shadows stay cached until a door / prop moves (furniture and doors still cast). Interior GPU
  went 6.3 -> 2.7 ms; lamp shadows back up to medium 1 / high 3. The flashlight still lets people cast (one spot map).
- Street lights (new, StreetLightDirector, data/tuning/street_lights.json): every street_lamp clutter instance is
  seeded dead 55 % / flicker 14 % / steady rest (lamps are sparse: ~1 per 100 m of street); at night the nearest working ones within 200 m get a pooled light (no
  shadows) + glowing head; tier street_lights 2 / 4 / 6. Decoration, local on every peer.
- Power lines (D-147) swing in the weather wind: sideways + slight lift, most mid-span, own phase per span; fallen
  spans stay still. Vertex shader only.
- Trash cans that tip and spill (improve: the D-116 curbside cans were static clutter): PhysPropDirector reads kinds
  in from_clutter (trash_can, yard_grill, yard_toy) from the cells' clutter MultiMeshes - every peer makes them
  spots, drops their static collider, and hides the static copy while the host-simulated prop is drawn (for good
  once moved). The prop uses the clutter's own mesh (mesh "clutter"). A trash can that settles tipped leaves a seeded
  litter fan at its mouth (14 bits, 8 pooled spills). Masses: can 7 kg, grill 14 kg, toy 1.5 kg; impact noise for
  zombies like the other props. Host decides, synced as before (D-153).
- Not done (logged): mailbox doors that open (the mailbox is one baked clutter mesh - needs a door part and an
  interaction from the import); fences that break or can be climbed (a vault has to live in the predicted /
  reconciled movement code - a design call of its own, flagged); lot variety beyond D-149's seeds.

## D-174 Session Phases 4-5: world, nature, movement and life (almost all existed: D-150 / D-151 / D-152 / D-153 / D-154 / D-155 / D-157 / D-158 / D-159 / D-160)
- Push-through (new): grass, ground plants, wildflowers, dead grass and the corn / soy rows (plant_sway) bend away
  from players walking through and press down a little. GrassField writes the 3 players nearest the camera into
  the push_a/b/c vec4 shader globals every frame (player list refreshed once a second, slots reused: no
  allocation); wind.gdshaderinc push_offset() adds the bend in the vertex shaders (grass push_m 0.6, plants 0.8).
  Decoration, every peer sees every player's trail.
- Heat shimmer (new, FxDirector): a camera-facing quad over the nearest fx_heat fires (tier 0 / 1 / 2) redraws the
  screen behind it with a rising wave (shaders/heat_haze.gdshader); the screen copy is shared.
- Birds (D-152): flight alternates flap bursts and glides (wings held out) instead of non-stop flapping. Landing
  not added (they still fly off and vanish).
- Kickable props: see D-173 (trash cans, grills, toys joined the host-simulated props with mass / impact noise).
- Not done (logged): doors / windows / boards that open, rattle, break or can be barricaded (only D-155's horde
  doors exist - an openable-door system is its own design: collision, navmesh links, saves); water towers still
  wait on the pending Overpass download; story scenes / graffiti / damage kept as they are.

## D-175 Session Phase 6: zombies and vehicles (sizes, types, gait, deep sounds existed: D-140; vehicles D-163; cloth D-164)
- Hit reactions (improve: the "hit" clip only played): every peer - the Body tips back away from the viewer by
  120 deg x the share of max health the hit took / size (max 16 deg) on a spring (90 / 10) that overshoots past
  upright (follow-through), so a brute flinches less than a shambler; host - a hit of 15 %+ of max health staggers
  it (speed x0.3 for share x 2.5 s, max 0.8 s, / size). Data: zombie_body.json "hit".
- Not done (logged): new death animations (the Mixamo death clips stay); car doors / hoods that open, suspension
  and body roll for cars (cars are baked static clutter - needs the import's VehicleWear to bake open doors /
  hoods, then a re-bake ~60 min); bikes already have spring-damper suspension (D-0xx BikeRules).

## D-176 Session 12-11 job 1a: creator presses without the hitch (tests/creator_hitch)
- Root cause (measured): every creator press rebuilt the whole character - FBX instantiate, dress, retarget, every
  hair / wear fit and material - 230-400 ms warm, up to 660 ms cold; colour was also part of the hair / wear fit
  cache keys, so a colour press refitted meshes.
- Fix: the creator keeps one built model per body x outfit (CharacterAnimator.keep_models) and a press of a "slot"
  key (skin, height, hair, hats, extras, colours) only swaps that slot on the kept model (_restyle: skin material,
  scale, hair parts, wear); a body / outfit press re-attaches a kept model. Fit caches no longer key on colour (the
  colour is applied per surface afterwards); head maps are shared across one body's outfits (hash of the skull
  points). The creator builds every body x outfit on open and warms every hair x hat / extra fit on a worker
  (WorkerThreadPool, CharacterFit.mutex around fits).
- Measured (ms per press, cold max / warm max, tests/_look/creator_hitch_before/after.txt): body 660/399 -> 1.3/1.5,
  outfit 559/324 -> 1.3/1.2, skin 291/230 -> 5.7/1.0, height 231/242 -> 1.1/1.3, hair 541/262 -> 1.1/1.3, hair colour
  233/245 -> 1.2/1.0, hat 589/247 -> 1.2/1.0, extra 423/257 -> 1.0/1.0, accent 256/231 -> 1.1/1.1; the frame after any
  press 6.8-8.9 ms (normal frames). Target <= ~8 ms per press met (worst warm press 1.5 ms).
- Cost moved: opening the creator now takes ~5.8 s on the main thread (building the 8 models + warming the shown
  one); the rest warms in the background (~0.9 s). Logged as open: a loading screen or spreading the builds over
  frames if it bothers.

## D-177 Session 12-11 job 1b: shirts on the female bodies - measured, not fixed yet (tests/shirt_fit)
- New test tests/shirt_fit (every body x outfit x idle / run / throw / swing / crouch, 8-angle turntables
  shirt_tt_<body>_<outfit>_<tag>.png). Second version measures against the WHOLE MakeHuman body (body_<build>.fbx,
  posed with the same skeleton - CharacterFit.body_ref, 4 cm grid): gap off the skin at chest / waist / hips /
  shoulder tops, how much it changes posed, and the top's waist width over the body's. The first version's
  "movement vs the spine frames" numbers also count the body's own bending (males "failed" them too), so they are
  only reported now.
- Found and fixed: the women's cloth rule's UV rect ([0, 0.42, 0.86, 1]) took in the tee's sleeves, so the sleeves
  were drawn with denim weave - now [0, 0.42, 0.742, 1] (measured from the texture islands: jeans end at u 0.741,
  sleeves start at 0.746+). The test also took the LAST matching cloth rule ("male_casualsuit01" also matches
  "female_casualsuit01") - it now takes the first, like SurfaceDetail.rule_for. The overalls rule carries
  "top_is_b": true (the shirt is the rect part there).
- Measured before (idle, p95 off the body, cm): female_avg casual chest 5.6 / waist 2.7 / hips 4.3 / shoulder tops
  9.0, moves 2.5 cm off when posed; female_heavy casual 6.1 / 3.0 / 2.4 / 10.6, 2.9; female_heavy shorts 5.6 / 3.3 /
  3.9 / 10.1, 2.3; female_avg shorts passes (1.0 / 1.2 / 1.7 / 1.8, 0.4). Males (casual) 4.1 / 4.9 / 4.8 / 2.6.
  So: the women's casual tee and every heavy-body tee stand 9-10 cm off the shoulder tops (the "padded shoulders")
  and 5-6 cm off the chest, and they pull a further 2-3 cm off when posed.
- Not fixed: three attempts (FAILED.md) - re-weighting the shoulder / hem by bone distance, transferring the whole
  body's weights (cut the posed pull from 2.5-3 to 0.3-0.8 cm but crumpled the shoulders and lost the bust shape on
  the turntables), and drawing the top in to the body (the numbers didn't follow and the turntables got boxier). All
  reverted; only the UV-rect fix stays. Next thing to try: fit the tee per body in the import (a shrink-wrap to the
  whole body in the MakeHuman / Blender export, then re-export), since the runtime passes fight MakeHuman's own fit.

## D-178 Session 12-11 job 1c/1d: hats and extras on every body - measured, data hook added, not fixed yet
- New test tests/wear_fit: every body x outfit x hat (cap, beanie, hard hat, cowboy, bandana) / extra (backpack,
  bandolier, goggles, scarf) alone, idle / run / crouch; share of the item's vertices > 4 mm inside the posed skin /
  clothes (normals turned away from each vertex's bone - MakeHuman's two-sided cloth normals aren't reliably
  outward), p99 depth, p2 distance (does it touch); sheets wear_fit_<body>_<outfit>_<tag>.png (front / side / back).
- Measured before (fails / 24 runs): cap 0, goggles 0, beanie 4 (1.3 cm deep at worst), bandana 15 (3.2 cm), hard hat
  24 (6 % inside, 3.2 cm), cowboy 22 (9 cm deep crouching - the brim into the shoulders), backpack 24 (27 %), bandolier
  24 (25 %), scarf 24 (37 %). The sheets show the cause for the torso items: on the women's / heavy tees the cloth
  rides up and out over the shoulders once posed (the same fault as D-177), and the scarf, sash and pack straps -
  built on the rest-pose torso - end up under it. Males look right.
- Added (asked for): appearance.json "wear_fit" - per wear build, per body (or "*"), offset / turn / scale in the
  bone's space, applied on top of the fitted shape (AppearanceRules.dress -> CharacterAnimator._build_wear). All
  identity for now: no offset fixes a tee that moves over the item, so the values wait on the tee fix.
- Not done (ran out of time): 1d realism / small physics for the extras (strap hang, hat stays put).

## D-179 Session 12-11 job 2b: one zombie model pick, audited (tests/zombie_model_audit)
- Root cause: the Kearney High enemies (hall_monitor, linebacker, lunch_lady, bearcat, big_darlene) and the
  giant_jackrabbit encounter still listed the pre-Mixamo Quaternius models (zombie_arm / basic / chubby / ribcage) in
  enemies.json. Every spawn path (ZombieDirector, LairDirector markers from data/landmarks/*.json, encounters) already
  went through Zombie._apply_def, so the old models came from the data, not a second code path.
- Fix: Zombie.pick_model(def, index) is now the one place a body's model is picked; for the zombie team it swaps any
  model in zombies.json "retired_models" for its Mixamo replacement (zombie_arm -> mx_zombiegirl, zombie_basic ->
  mx_ch10, zombie_chubby -> mx_warrok, zombie_ribcage -> mx_parasite). The six definitions now list Mixamo models
  directly, keeping variety: hall_monitor [mx_zombiegirl, mx_ch10], linebacker / bearcat / giant_jackrabbit
  [mx_warrok], lunch_lady / big_darlene [mx_zombiegirl] (their scale and tint still tell them apart).
- tests/zombie_model_audit spawns a real body for every source - ZombieDirector enemy_id and every distance band,
  every scene marker, every enemy id named in a data file (landmarks, encounters, loot, scare) and every definition,
  at every pool index - and fails on any zombie-team body not drawn with an mx_ model. Before: 12 failures (the
  school's five types and the jackrabbit). After: 63 zombie sources ok, 0 failures (27 bodies spawned).

## D-180 Session 12-11 job 2a: blood where the hit lands (BloodFx)
- Root cause: zombie_skin's "blood" instance uniform spread flat red noise over the whole body, more with every
  hit; it never knew where the hit was (ZombieLook.set_blood from Zombie._hurt_fx on a health drop).
- Fix: scripts/fx/blood_fx.gd (presentation only, every peer). CombatWorld's shot / pellet / swing RPCs, which every
  peer already gets with the host's end points, note each end with BloodFx; a zombie that then loses health asks for
  the latest note near its capsule (no note: the chest, facing this peer's camera). Per hit: a wound Decal riding the
  bone nearest the shot line (placed inside the limb, projecting out through it; render layer 12 bodies only), wet and
  glossy with a darker rim and flecks, darker and rough after dry_s, gone after life_s; a pooled one-shot droplet
  burst along the shot; a few drips off the fresh wound; BloodDecals splats on the wall the shot was heading for and
  the ground. Headshots (hit at >= 84 % of the body's height) and big hits (share of max health) give bigger wounds,
  more droplets and bigger splats. The whole-skin tint is removed (shader uniform, ZombieLook.set_blood, the
  blood_per_hit number). No new network traffic.
- Caps (zombie_look.json "hit_wounds" / "spray" / "drips", by tier low / medium / high): wounds 12 / 24 / 48 pooled,
  4 per zombie; bursts 3 / 6 / 12; drip emitters 0 / 4 / 8; ground / wall splats keep D-139's per-cell cap.
- Measured (tests/blood_look): 4 wounds after 4 hits, still 4 after 10 (cap); tint gone from the shader; 6 zombies
  taking 20 hits / s for 4 s: frame median 5.5 ms / p95 6.5 / worst 6.9 vs 5.5 / 6.3 / 6.5 with no hits; at most 28
  wounds and 2 bursts live. Shots blood_look_before_* / after_* (1spray, 2settled, 3dried).
- First tries (FAILED): the wound decal at the shot's end point floated in front of the body (the end is on the hit
  capsule, up to 35 cm out) and barely touched it; a "wounds" key clashed with D-139's wounds range in the same file.

## D-181 Session 12-11 job 3: interior props - loot containers built by kind, worn, varied, opening
- Audit (data/landmarks/*.json): 209 loot containers under 161 names, every one drawn as a flat-colour BoxMesh
  (LootContainer._ready, one shade per placement, no texture); 900 decorative props are LandmarkKit boxes (763) and
  cylinders (137) over 91 materials; the Meepo dock is vertex-coloured cuboids.
- Fix (containers - the lootables the playthrough named): scripts/visual/container_mesh.gd (ContainerMesh) builds
  each container from its kind and size - fridge (hollow, liner, wire shelves with bottles, freezer door, gasket,
  handle), safe (thick walls, dial, handle, a shelf of boxes), toolbox (tray with tools, latches, hinged lid with a
  handle), crate / trunk / footlocker (slats, corner bands, hasp, battened lid), locker (bays, partitions, vents,
  latches, number plates, kick plate), shelf (posts, boards, goods), desk / drawers / register (top, pedestal, drawer
  fronts, a top drawer that slides out with papers), vending / token machine (glass, product rows, coin panel, flap),
  bin / dumpster (rim, junk, a lid on big ones), bag, cabinet (shelves of goods, one or two doors). Kind from whole
  words of the name (data/art/containers.json order + words; "bin" is not in "cabinet"), so no landmark re-bake;
  a "kind" export overrides. Front turned away from the nearest wall (rays). One shared shaders/prop_wear.gdshader
  (chipped paint showing bare metal on panel edges, rust blooms and streaks, wood grain, scuffs, grime low down,
  roughness / metal per part, a small bump) so they batch; per placement (seed = container_id) paint from the kind's
  palette and wear / rust / dirt ranges as instance uniforms, and one of four content layouts (meshes cached per kind
  + size + layout). Doors / lids / drawers swing or slide when LootUI opens the container and shut when it closes,
  eased with a little overshoot, with the kind's sounds from existing events (metal latch, slam, thud); this is the
  opener's own view (decoration, nothing new on the network).
- Meepo dock: looks only (D-082 / D-065 locked: 4 slots, instant charge, use unchanged) - the stand is
  ContainerMesh.dock_stand (rubber feet, vented back, cable conduit, padded cradles, contact plates, labels) in the
  worn material; the charge lights keep their glow. tests/meepo_test 10 / 10 pass.
- Measured (tests/prop_gallery): 12 kinds side by side; 8 lockers with different ids get 4 shared meshes and 8
  different paint / wear (before: 8 meshes, all one shade); draw calls for the gallery view 35 -> 98 (each container
  is its body plus up to two moving parts, all one material). Shots prop_gallery_old_code / after / after_open,
  dock_look_before / after.
- Not done (ran out of time): the 900 decorative LandmarkKit boxes / cylinders (needs their materials reworked and
  every landmark re-baked through its builder); loose items you can knock off shelves; other peers seeing a door open.

## D-182 Session 12-11 job 4: no grass on sidewalks; natural tree placement
- 4a root causes (tests/sidewalk_grass, before: 3,370 of 131,322 clumps on paving, 2,693 on sidewalks, 5,259 within
  0.3 m): (1) masks were 1 m per pixel and a pixel only counted as paving when its centre was inside, so up to half a
  metre of every sidewalk edge stayed open ground; (2) a cell's sidewalk / road meshes run past its own square, and
  the neighbour cell's mask never saw them - whole strips of sidewalk along cell edges grew grass (421 clumps on one
  block by home); (3) the decay "weeds_sidewalk_seams" put weeds across whole sidewalk slabs.
- Fix (pipeline, build_grass_masks): masks at 0.5 m (grass.json mask_m); paving / roofs grow by paving_buffer_m 0.3
  (whole pixels, at least one, diagonals included); a first pass collects every paving triangle that spills past its
  cell and paints it into the neighbour's mask. decay.json weeds_sidewalk_seams chance 0 (crack_weeds at paving edges
  stay). Masks regenerated for all 800 cells (about 4 min). Mask memory 4x per loaded cell (256 KB each).
- Measured after: 6 of 117,450 clumps on paving (all one spot by home, counted twice), 78 within 0.3 m (pass);
  street / downtown / mid / four sidewalks by home. Shots sidewalk_grass_before_* / after_*.
- 4b trees (build_cells + vegetation_builder, rules in vegetation.json "natural_trees"): street trees jitter along
  (0.3 of the spacing) and sideways (0.6 m), noise-driven gaps (scale 70 m, strength 1.4), size x0.7-1.25; yard trees
  sometimes get 1-2 clump-mates 2.5-5 m away (0.35); every tree leans up to 5 deg and gets a +-14 % tint from a hash
  of its position (MultiMesh colours - still one instanced draw per species, LODs unchanged). Species mix unchanged
  (already mixed per D-117).
- Measured (tests/tree_look, trees only): street CV 0.69 -> 0.60, in a line 11 -> 11 %; mid 8 -> 5 %, downtown
  9 -> 6 %; leaning / own tint 0 -> ~80 % / 100 %. Only home_mid (rows 9-12) and downtown (rows 3-5) were re-baked
  with build_cells; the rest of the map keeps the old trees until the next full build_cells (about 65 min).

## D-183 Session 12-11 wrap-up: client body dressed before it was ready (coop_test regression)
- coop_test failed every client step (client joined, then never answered). The client's log (coop_test now starts
  the client with --log-file tests/_look/coop_client_log.txt) showed player.gd net_look's setter calling _dress_body
  before _ready - body (@onready) still null and is_local not yet set, so the client's own body errored in the
  synchronizer. Fix: the setter dresses only once the node is ready (is_node_ready()); _ready already dresses
  remote bodies. coop_test: PASS, 30 checks, 0 failed. (One rerun in between failed to connect at all - WebRTC
  "max connection attempts reached" - a network flake, not this.)

## D-184 12-12: other players see a container open while someone loots it
- LootContainer: the host calls _sync_open() when its viewer list goes empty <-> not empty and tells every player
  within containers.json open_sync_m (60 m) to swing the doors / lid (_open_seen rpc; the host's own view directly).
  Only nearby players, because a streamed spot exists only where its cell is loaded. Looks only - nothing gameplay
  rides on it. A late arrival sees it shut. set_open ignores a repeat, so the opener's own LootUI call and the
  host's word don't play the sound twice.
- Proof check added to caps_coop_test step 1 ("looks: the host saw the client's container open and shut again").
  NOT PROVEN yet: since the full build_cells of 12-12 both coop tests fail before that point (client never answers
  step 1), also with open_sync_m 0 - see STATE.
- Also 12-12: tests/top_probe.* deleted (user ok); full build_cells + build_grass_masks run, so D-182's trees and
  grass masks now cover all 800 cells.

## D-185 12-12: CharacterWeather typed loop over freed meshes
- coop_test's host broke into the debugger at character_weather.gd _apply: `for m: MeshInstance3D in meshes` assigns
  each entry to a typed variable BEFORE the is_instance_valid check, so a body re-dressed after its mesh list was
  taken (a joining client's look arriving) is a script error (a debugger break in test runs). Loop is untyped now and
  a freed entry clears the list so it is taken again. Not seen again in 4 coop runs.
- coop_test / caps_coop_test: the host now waits (up to 60 s) for the client to answer a "ready" ping (step 99)
  before timing the real steps; coop_test's client also writes tests/_look/coop_client_beat.txt (twice a second, and
  every frame over 400 ms) because its own log is cut off when the host stops it.

## D-186 12-12: creator warm-up off the worker thread (root cause of the co-op test freezes)
- Watching the screen showed 8 test clients from today's runs still open, all "not responding" on the character
  creator. Root cause: D-176's creator warm-up ran CharacterAnimator.warm_fits on a WorkerThreadPool task, holding
  CharacterFit.mutex while it loaded / fitted hat and goggle models (WearImport.fit); a joining client dressing a
  body on the main thread waited on that mutex - for seconds (the 13 s frame) or for good when the worker in turn
  waited on the main thread (deadlock). The stuck clients then slowed every later run too.
- Fix: the other kept bodies are warmed on the main thread, one body per frame, after the shown one (about 0.8-1 s per
  frame for the first 5 frames the creator is open). creator_hitch still passes: worst press 3.2 ms cold, 1.0 ms warm.
- Proof: no client hangs in 4 co-op runs since; caps_coop_test PASS 0 failed, incl. D-184's "the host saw the
  client's container open and shut again" (D-184 now proven); coop_test 30 of 31 (bike check below).
- coop_test's bike check now measures the remote bike's lean step per 1/60 s (was per frame, which failed at the
  ~37 fps two debug windows get). Still 4.3 deg against a 3 deg limit - open, see STATE.

## D-187 12-12: 40 % fewer parked cars (user: "decrease the amount of cars on the map by 40%")
- data/art/clutter.json placement: driveway_car_chance_per_house 0.35 -> 0.21, parking_fill 0.35 -> 0.21, jam_chance
  0.55 -> 0.33 (each x 0.6). Applied by the full build_cells run of 12-12 afternoon.
- The user's crashes "in high car areas like Centennial disc golf" were NOT the cars: see D-190 (reflection probes).
  tests/car_crash_probe (walks round centennial_dgc, logs cars / nodes / memory / frame time) never crashed before
  the cut either.

## D-188 12-12: every house gets a roof (user: "all houses should have roofs with varying conditions")
- Cause of "no roof": footprints less rectangular than gable_min_rectangularity (0.85) got a flat roof drawn in the
  plain wall colour - from above it read as a white slab with no roof. Now per class (building_looks.json):
  house 0.55, shed 0.5 (global stays 0.85 for other classes), so L- and T-shaped houses get a pitched roof over their
  rectangle.
- Second pass (the mid-map shots still showed white flat tops): house class max_area_m2 400 -> 600 (bigger homes and
  duplexes get a pitched roof too), and flat roofs on large buildings now take one of building_looks.json
  flat_roof_colors (tar / gravel / membrane, darker; the old single 0.36 grey read as white in the sun).
- Varying condition: new details.roof_wear in building_looks.json, drawn by build_cells._roof_wear on gabled roofs:
  tarps (16 %, blue / brown / grey, 1.6-3.4 m), bare / missing-shingle patches (28 %, also on burned roofs), moss
  (30 %). caved_roof_chance 0.06 -> 0.10.
- CONFLICT WITH LOCKED D-157 (flagged to the user): D-157 has half of burned buildings lose the whole roof (shells).
  damage.shell_of_burned is now 0.0 so every house has a roof (burned ones keep their black, charred roof). One data
  line to undo if the user wants shells back.

## D-189 12-12: real interior props instead of boxes (user: "hundreds of different props")
- User picks: free CC0 model packs; download all ~250 -> 359 Poly Haven models (1k glTF, 721 MB) in
  assets/props/polyhaven/ via tools/assets/fetch_interior_props.tscn (data/art/interior_props_source.json).
  tools/assets/build_prop_catalog.tscn writes data/art/prop_catalog.json (id -> path, role, size, centre, tris;
  roles by whole-word tokens; over max_dim_m or max_tris = "skip").
- Where boxes become models (data/art/interior_props.json):
  - LandmarkKit: a box whose material is in box_roles (one rule or a list; min/max height, min_xz / max_xz footprint)
    keeps its collision but is not drawn; touching boxes of one role are grouped and PropFit.plan fits models to
    the group (aspect + height score, a light-model nudge tri_weight, rows longer than row_ratio use only models
    under row_max_tris, tiled along long groups, hashed pick from the best pick_from_best).
  - Hand-made scenes (bonk_house, bonk_bunker): name_roles (Couch, Desk, Counter, KitchenIsland, Vanity, TV, ...)
    hide the box mesh and place models (InteriorLook._swap_named).
  - InteriorLook clutter chairs / tables / shelves / boxes become models; new decor scatters tabletop and floor
    pieces in every interior (interiors.json decor: per_m2, caps per room / building, kinds_per_role 4 so one
    building loads a few models per role).
- PropStream (scripts/world/prop_stream.gd): all of the above is kept as data and only built while a camera is within
  load_m (45 m) of the building's props, loaded on a background thread, a few per frame; freed past unload_m (70 m).
  First version instanced everything at load: bonk_house GPU 13.4 ms and 6.2-6.6 GB video memory; streamed: 2.9 ms.
- Leftover boxes with no matching free model: Big Apple arcade cabinets / ball returns / karts, bar toilets, Kenwood
  cafeteria tables (thin tops), pews in Merryman. Each kit build log now ends with "box-shaped: ..." listing them.
- CREDITS: Poly Haven models (CC0).

## D-190 12-12: crash fix - too many reflection probes on screen (the user's crashes)
- Reproduced with tests/props_look (teleporting between landmarks): with a log file (temporary override.cfg [debug]
  section) the crash is "Reflection probe atlas index invalid. Maximum amount of reflection probes in use (16) may
  have been exceeded", then null framebuffers, a failed pipeline and a fatal index -1 in the renderer.
- Cause: InteriorLook bakes a ReflectionProbe per room for every listed landmark, and landmarks are always loaded; in
  dense spots (downtown, campus, Centennial) more than 16 were in view. Fix: probes start hidden; every 0.5 s the
  nearest max_live (12) within live_m (60 m) of the camera are on, across all buildings (interiors.json probe).
  props_look then visited all 6 landmarks with 0 errors (it crashed on the 3rd-6th every time before).

## D-191 12-13: props where people would put them; less stutter (user: "props ... too much and in some places they
## dont make sense", bowling scoreboards became floating tools, boxes left, lag and stutters)
- Gravity (LandmarkKit): a furniture box becomes a model only if its bottom rests on a flat face drawn by the kit
  (floor triangles, slabs, counters - bucketed 4 m), on another furniture top or on the ground (interior_props.json
  ground_tol_m). Anything hung up (Big Apple score monitors) stays the box it was. box_roles rules can list ids
  (tv / monitor -> TV models only). One long seat box (theatre / bleacher rows, no_row_roles) stays as built -
  Merryman had rows of white dining chairs. couch_a/b/c -> sofa, wood crates to 1.05 m -> crate.
- InteriorLook decor / clutter models: far fewer (per_m2 0.06, 6 a room, 40 a building), floor pieces and clutter
  models only against a wall with the long side along it, all four footprint corners on one surface (no overhang,
  no floating), nothing above, gap_m from each other; tries_each spots per wanted piece. Clutter furniture no longer
  lands in the middle of rooms (as a box or a model). Tool / electronics weights low.
- Stutter: tests/stutter_walk (sprint routes). Fixes: probe hysteresis_m 15 (a probe shown again re-renders),
  PropStream 3 models a frame, WorldStreamer frees unloaded cells a piece per frame (free_budget_ms 2). Remaining
  hitches (11-14 per 100 s sprinting, 35-95 ms) all come when new map cells are added and first drawn (render CPU
  10-21 ms that frame) - the cell streaming itself, not the props. Kenwood walk-through: none.
- Perf in the landmarks (props_look 12-13): GPU 2.8-3.0 ms everywhere (Merryman 8.35 -> 2.83, Kenwood 6.2 -> 2.86 -
  the tiled chair rows were the cost), 500-1200 draw calls, video memory 3.0-4.5 GB.
- tools/landmarks/build_all.tscn: rebuilds every kit landmark headless (~15 s).

## D-192 12-13: Kenney CC0 kits for what Poly Haven lacks (user: "download whatever model packs you need")
- Downloaded (tools/assets/fetch_kenney.tscn, signed links from each kit page, .glb only + License.txt, ~13 MB of
  zips): furniture-kit (140), mini-arcade (20), car-kit (50), survival-kit (80) -> assets/props/kenney/<kit>/.
  tools/assets/import_assets.tscn runs the importer headless (no editor window).
- interior_props.json extra_models: the ones used, each with height_m; build_prop_catalog adds them as role
  "fixture" (never picked as decor, only by ids) with a "base" scale so they stand height_m tall; PropFit /
  InteriorLook apply base. Mapped: toilets (porcelain), arcade machines (Big Apple cabinet + charred), ticket machine
  (console), karts, tyres, cots (bedroll frame), stools (KH steel cubes), washer / dryer, kitchen counters and island
  (kitchen cabinets / drawers - the Poly Haven sideboard looked like a plain box). chair_black -> chair, plastic kids'
  chairs to 0.55 m.
- Big Apple: the separate screen + marquee boxes on each cabinet are no longer drawn (the arcade model has its own).
- Bug found: hand-made landmarks (bonk_house, bunker) merge all their box meshes at load (StaticMeshMerger), so
  InteriorLook had nothing to hide and the name_roles swap never happened there - the couch / counters / desk were
  always boxes. The merger now leaves name_roles furniture unmerged. Bonk's house now has its kitchen cabinets,
  sofa, table, desk, beds as models.
- Still boxes: lockers, bowling ball returns / ball racks, Kenwood plastic tubs, golf carts, piano. Lockers and ball
  returns are box-shaped machines anyway; no CC0 model found.
- CREDITS: Kenney (CC0).

## D-193 12-13: more models we didn't have (user: "keep looking for models that we dont have in the game yet")
- Kenney CC0 kits added: mini-shop, food-kit, retro-urban-kit, factory-kit, city-kit-industrial (assets/props/kenney).
  Used so far: survival boxes / barrel / bucket / packed bedroll, pallet, books, radio, table lamp, laptop, trash can,
  coat rack, microwave, toaster, coffee machine, shopping cart / basket, hand truck. Food, factory and most urban
  pieces are on disk, unused yet.
- Poly Pizza single models (data/art/polypizza_models.json, tools/assets/fetch_polypizza.tscn, credits in
  assets/props/polypizza/CREDITS.txt; CC0 or CC-BY with the author named): lockers x2, golf cart, piano, container
  shelf, filing drawer, dumbbell, barbell, treadmill, computer, office chair, safe, bicycle, lawn mower, cooler, keg,
  first aid kit, backpack, record player, sewing machine, gas can. Searched gently (one page every 2.5 s) - poly.pizza
  rate-limits fast scraping.
- Use: lockers replace every locker box (KH, Cope, country club, pool); piano and golf cart rules exist but those
  boxes aren't standing on anything, so they stay boxes. interiors.json decor.sets give each furnished interior its
  own mix: bonk_house home, bunker survival, KH / Kenwood school, Chillers hideout (gym gear, safe), bars.
- Swapped single furniture (TV, couch, beds, desk, table, washer...) is one model, not tiled (name_roles tile false) -
  Bonk's TV stand had become a row of TVs.

## D-194 12-13: the missing ones (user: "find some and add them")
- Poly Pizza (CC-BY, credited): 3 punching bags (gym), ATM + 2 vending machines (new role "vending": Chillers,
  schools, bars), boxing gloves (Chillers tables). Big Apple "machine" boxes -> claw / slot / vending models.
- No free ball-return model anywhere searched (Poly Pizza, Kenney, Poly Haven): big_apple.gd now builds one shaped like
  one (base, rail track with 1-4 balls, domed hood) instead of a single box.
- Golf carts: country_club.gd draws each cart as one box standing on the ground, so it becomes the golf cart model (the
  old raised body + roof + posts never counted as standing). Ground check tolerance 0.15 m at y 0.
- LandmarkKit: when no model fits a furniture group it now draws the boxes (before: nothing drawn, collision left - an
  invisible solid). wood 0.6-0.85 m tall with a 0.7-2 m top -> table.
- Still boxes in Big Apple: ball racks, prize shelves.

## D-195 Fallout 4 style main menu, landmark cinematic and loading screen (12-13)
User: "make the main menu loading screen look like fallout 4s loading screen and scene cinematicly across different
landmarks across the map in the back".
- StartMenu: no backdrop, a dark fade on the left 60% of the screen, title + list top-left, flat uppercase options that
  fill pale green-white with dark text on hover/focus (mouse-over focuses). Pages and signals unchanged.
- MenuCinematic (scripts/ui/menu_cinematic.gd, data/art/menu_cinematic.json): while the menu is up a camera orbits one
  of 12 landmarks at a time (shuffled), each at its own hour, fading through black between shots. It points
  WorldStreamer.spawn_hint at the shot and waits (max settle_s 6) for WorldStreamer.settled_at() before fading in.
  stop() on session start restores spawn_hint and the hour (a new world still starts at its start hour).
- LoadingScreen (scripts/ui/loading_screen.gd, data/art/loading_screen.json): black, one of 40 catalog models turning
  slowly in its own SubViewport world (key + rim light, muted colour, vignette), drag to turn / wheel to zoom, a tip
  (18, written to match real features) and a spinner. Shown from Play / Host / Join until the local player exists and
  the map around them has loaded (min 3 s, max 25 s). Model size and centre are measured from its meshes, because the
  catalog's centre is not consistent between packs (first try floated some models out of frame).
- Both are skipped when Main runs with user args (test clients) or headless, so the co-op tests are unaffected.
- Checks: parse_check 454/454; tests/menu_look (new): menu GPU 2.7-2.8 ms, 340-990 draw calls, 2.6-3.1 GB video
  memory; loading screen 2.5 ms; caps_coop_test PASS.

## D-196 Big Apple + UNK main campus rebuilt from USGS LiDAR (12-13 / 12-14)
User: rebuild the Big Apple, then UNK (buildings around campus, interiors later) "as accurately and realistically
mathematically possible". User picked: USGS LiDAR (over photo estimates), main campus + 1 block, data-driven generator.
- Sources (data/map/accurate_sites.json, fetched by tools/map_import/fetch_accurate_sources.tscn into the git-ignored
  data/map/source/accurate/): USGS 3DEP NE_SouthernNE_2018_D19 QL2 LiDAR tiles 9202 9203 (Big Apple) and 9105 9106
  9205 9206 (UNK), ~4 points/m2, public domain; USGS NAIP aerial photo per site; OpenStreetMap per site (Overpass).
- LAZ reader: tools/map_import/laz14/laz14.c (C; the PC has no Python or compiler, so it runs in the cloud workspace).
  Ground matches the 3DEP DEM to ~5 cm (MAD) on all six tiles.
- Measuring (tools/map_import/accurate/*.py, numpy/scipy/OpenCV): 0.5 m DSM / DTM rasters; the LiDAR is shifted onto
  the OSM outlines (2.0-2.75 m W, 0.25-0.5 m N; outline IoU 0.72-0.79). Per building: ground from true ground hits in
  a ring round it; flat roofs split into height tiers (1-D clustering of roof heights, labels spread over the
  outline, tiers as rectangles in the building's own axis); parapets; rooftop units (blobs 0.8-6 m over their tier);
  pitched roofs (gable / hip / shed from slope directions, eave 8th and ridge 99th percentile). Trees: local maxima of
  the canopy height model -> spot, height, crown radius. Output data/accurate/<site>.json (game map coords).
- Generator (tools/map_import/accurate_buildings.gd + build_cells _build_accurate / _place_accurate / _hip_roof):
  the generic OSM / Microsoft building under a measured one is skipped; each tier's rectangles are unioned and
  clipped to the outline, walled from the ground to its height with the building's look + storey height, flat roof,
  parapet; units as boxes; pitched roofs to the measured eave / ridge. Random street and yard trees are left out
  inside the sites; the measured trees are planted instead (narrow crowns -> conifer mix).
- Facades (tools/map_import/accurate/facades.py, from photos): UNK halls campus_brick (red-brown brick, tall punched
  windows), Library near-windowless, Health & Sports Center light precast, dorm storey heights ~3 m. New looks
  campus_brick, brick_tan, precast, metal_panel (Poly Haven corrugated_iron_02, CC0). building_wall shader: COLOR.a
  < 1 = per-building storey height (old walls unchanged).
- Built after the 2018 flight, so NOT LiDAR: Big Apple east block + the strip south of its middle (heights kept),
  Big Apple 2021 indoor go-kart building (not in OSM / Microsoft: traced from NAIP, ~2,680 m2, height 7.5 m estimated),
  Bess Furman Armstrong Hall and 6 small buildings (left to the generic builder).
- Big Apple shell: roofs 7.66 m (west), 7.82-8.05 m (middle), south annex 6.95 m (was 5.05), ~0.27 m parapets;
  split-face block to 3 m + beige ribbed metal above (LandmarkParts outline "band").
- Counts: UNK 543 buildings (102 flat, 434 pitched), 3,241 trees; Big Apple area 15 + the kart building, 549 trees.
  Chillers HQ (Student Union), Cope Stadium and North Field House stay the hand-built landmarks.
- Checks: parse_check 457/457; tests/accurate_look (new) shots of both sites: GPU 2.76-2.90 ms, 447-833 draw calls,
  3.4-3.8 GB video memory.

## D-197 (12-14) Real signs everywhere, Big Apple real layout, Gottschalk Tower + Cope Amphitheater from LiDAR
User asked: Big Apple interior to its real offer; fix floating text; real signs with real names and different fonts
(downtown bars first); John Pork and encounter signs; all text the player sees must make sense; Yanney tower and
amphitheater realistic.
- Signs: SignMaker (scripts/world/sign_maker.gd) turns any sign dict {text, pos, yaw_deg, size, color, style, sub?,
  mount?} into a Label3D in a real font on a physical backing (board, box, badge, plank, banner, blade, frame) or
  painted on; styles in data/art/sign_styles.json (32, incl. carved_wood / badge_lit / otherside / gillies_script for
  the bars, big_apple / fun_zone, park_plaque, western, scrawl_plank, chalk, paper, neon, led, stencil). Fonts: 16
  Google Fonts (OFL / Apache 2.0) in assets/fonts, listed in data/art/fonts.json, fetched by tools/assets/fetch_fonts.
- SignMount (scripts/world/sign_mount.gd, runtime): a board with nothing behind it snaps to the wall within 3 m
  behind it, else hangs from a ceiling on rods, else stands on two posts (lowered to 1.2 m when it was floating more
  than 3 m up). Waits for the ground's collision (streamed cells) before it decides.
- Converted: every LandmarkParts sign, downtown bars, Chillers (sign moved down onto the wall), Cope, Kenwood,
  Kearney High, Merryman, RV park, pool, country club, collection point, co-op, POI storefronts (channel letters),
  encounter / oddity signs (EncounterSite), John Pork's stand (Lobster banner, marker menu, "SCRAP METAL ONLY" - his
  trades really are scrap_metal), disc-golf hole numbers + course box (the HUD already prompts "E"), pool tables
  (idle text moved off the floating billboard onto a chalk score stand; the HUD shows "E Play pool"). Font only:
  street blades (Overpass), store boards (Bebas), notes (Permanent Marker), Archway (Playfair), Cope field (Anton).
- Text fixes: POI name typos via pois.json name_fixes (Cunningham's Journal on the Lake, Bish's RV of Kearney, Earl
  May Garden Center); unnamed POIs read CONVENIENCE STORE / RESTAURANT; generic store boards lose at most one middle
  letter (was any letter: "LAUND OM T"); the windshield oddity reads "PARKING TICKET #4,118"; OTHERSIDE / Gillies /
  Brix "BAR & GRILL" / Big Apple "FUN CENTER" match the real signs. NPC nameplates stay (UI).
- Big Apple (bigapplefun.com offer; room placement INFERRED): Bar & Grill 8 bar pool tables + a 12 ft snooker table
  (non-playable) + darts; 36 lanes; 5 duckpin lanes in the annex west room (door moved to the approach end); Game Room
  + PRIZES; east block = Nexus Arena gel blasters (the old laser-tag maze) | Jurassic Play glow golf (12 holes, fake
  rock, glowing plants, Quaternius CC0 dinosaurs from Poly Pizza via big_apple.json "models") | Ballocity 3-level soft
  play (5 ft levels, padded steps, slide, ball pit, nets, shoe cubbies, benches); the 2021 indoor go-kart building
  (NAIP outline) is now part of the landmark with an indoor track edged with white / red barriers (blocks that would
  sit on the track at tight bends are dropped), check-in counter, helmet racks; skipped in data/accurate/big_apple.json.
- Gottschalk Tower (LiDAR tiles 9003/9103 + OSM way 421567213): brick shaft on the OSM outline 5.0 x 6.7 m turned
  -13.7 deg; steel deck at 18.3 m, 10.6 x 10.4 m, 3 m past the shaft on the north over the stairs; brick lantern room
  (door west) to 21.7 m; grey metal roof peak 25.0 m (80 ft); 4-flight switchback stair cage under the deck's north
  side (LiDAR landing at 13.7 m); round 26 m plaza; maroon "John & Carmen Gottschalk Tower" sign.
- Cope Amphitheater (LiDAR + OSM way 492818629 + NAIP): arched truss canopy 21.6 x 17 m, eaves 6.2 m, crown 7.2 m,
  six columns; raised stage (0.9 m, not measurable under the roof) with red stone pylons; open back to the lake;
  concrete plaza + two curved seat walls (LiDAR steps at 18.5 / 23.5 m from an arc centre 5 m behind the canopy
  centre); lawn sweep along the measured profile to +3.2 m; loop path round the lawn at measured heights; maroon
  "Ron & Carol Cope Amphitheater" sign.
- Checks: parse_check 462/462; build_all (now also archway, Yanney, collection point, co-op) all exit 0;
  tests/text_look (new) 18 shots, GPU 2.0-2.6 ms, 351-1,378 draw calls, 3.2-4.5 GB video memory.
- D-197 follow-up (12-14 evening): SignMount leaves meta "mount" (wall / hang / posts / ground / none) and
  tests/sign_audit reads it (with a stand-in ground plane): 57 wall, 12 posts, 1 ground, 31 painted, 0 floating;
  the last plain-font labels got fonts (golf tee signs Oswald, Meepo dock stencil); NPC nameplates stay UI.
  Kart barriers that would sit on the track at tight bends are dropped. Yanney: landmarks.json "grass_clear" circles
  (build_grass_masks, new) and "no_plant_rects" keep the tower plaza, the amphitheater plaza / seat walls and the
  loop path bare - OSM farmland had planted corn rows across them.

## D-198 (12-18) Downtown futsal: 3v3 cage, first to 5, AI fill-ins, FIFA-style ball and touches
User asked: a futsal minigame with FIFA-based physics and animations, court downtown looking like their photo (turf
cage, kick boards, netting all round and overhead, small goals in the end boards), full walls, always 3v3 with small
nets, AI when there aren't enough players, first to 5.
User picks (AskUserQuestion): camera first-person (over my FIFA side-camera recommendation); Mixamo soccer clips
(they downloaded them into assets/characters/mixamo/animations/futsal/, gitignored like all Mixamo files); walk in and
press E at a gate to join; location "next to Chillers' block" - I flagged that Chillers HQ is at UNK, not downtown,
and kept the court downtown as first asked: the open lot at Avenue A & East 21st St, a block east of Copperfields /
Brix (landmarks.json futsal_court).
- Rules: scripts/rules/futsal_rules.gd (FutsalRules, pure, 60 Hz on the host): ball gravity / drag / Magnus curl /
  low bounce / rolling friction; boards, nets, roof, posts / crossbar capsules, goal nets; FIFA-style dribble touches
  (close control walking, long pushes sprinting, steals between touches, first-touch easing); shot error from
  over-power, sprint and first time; assisted pass in a 42 deg cone led to the mate's run; lob; header; angle-based
  tackles; AI at 10 Hz (shoot on a clear lane, pass under pressure, dribble away, chase by intercept time, the
  deepest player covers the goal-ball line). Tuning in data/sports/futsal.json.
- Net: scripts/sports/futsal_match.gd (FutsalMatch under the court landmark): host feeds human positions / look into
  the rules, 20 Hz unreliable snapshots, reliable events; clients interpolate 0.11 s behind. Clients send only
  request_use (join by gate index / leave) and request_kick(kind, charge, aim). AI bodies are CharacterAnimator
  survivors with team rings. Players more than 45 m away or dead leave; AI takes the spot.
- Controls (SportInput "futsal"): hold left = shot power (red past over-power), tap right = pass (tackle when the
  ball isn't in reach), hold right = lob. HUD: score, state line, power bar, mini-radar bottom right.
- Court: tools/landmarks/futsal_court.gd + data/landmarks/futsal_court.json: 30 x 15 m turf, 1 m boards, nets to
  4.6 m, roof net 5.2 m, 3 x 1.5 m goals, two side gates, 4 floodlights, benches, "DOWNTOWN FUTSAL" sign.
- Clips: HumanoidRetarget maps Mixamo bone names; character_models.json mh_human "retarget_extra" adds 11 futsal
  clips (pass, penalty kick, strike forward jog, chip, header, scissor kick, tackle, trip, receive, idle, standing up).
  Not used: goalkeeper clips (no keepers in 3v3), directional jogs (the animator has no strafe blend). Victory /
  Soccer Idle were not in the folder: celebrate is skipped.
- Sounds: 12 synthesized wavs (tools/audio/build_futsal_sounds.py).

## D-199..D-201 (12-19) Gun handling, casino near UNK, Sweet Sensations club - user picks
User asked: guns lower and smaller on screen, CoD-like aim down sights (zoom a bit, look down the sights); a casino
near UNK with casino physics and blackjack / poker / roulette; a gentlemen's club downtown named Sweet Sensations
(real place: an adult toy / lingerie shop at 2009 Central Ave; in game a club with dancers).
Picks (AskUserQuestion): dancers in lingerie / bikinis (suggestive, no nudity); user downloads Mixamo dance clips I
name; Texas Hold'em with AI filling seats + co-op players, host deals; caps cashed into chips at a cage (real wins /
losses); casino on an empty lot along Hwy 30 near UNK; mid size (2 blackjack, 1 hold'em, 1 roulette, slots, cage,
bar); ADS zoom per weapon (existing feel.ads_zoom); sway + walk bob + recoil kick (no sprint lower / reload dip).
- D-199 done first: Viewmodel places the gun (CharacterAnimator.fp_place): hip low right pointing at the crosshair's
  convergence, aimed = the gun's sight line on the screen centre; guns with a scope / optic zoom hide while aimed
  like the sniper did (the hunting rifle's scope lens is opaque).
- D-200 casino built: Golden Loper Casino on the open lot south of Hwy 30 / W 24th St, ~400 m west of UNK's core
  (map -214.7, -1830.3; the lots north of the highway are campus lawn). 2 blackjack (6 decks, S17, 3:2, double, no
  split / insurance; 2 seats kept by AI patrons), 1 hold'em (6 seats, AI in every seat nobody sits in, blinds 1/2,
  a person's stack is their chips), 1 single-zero roulette (spin physics from a seed, run on every peer), 8 slots
  (93 % return), cashier cage (1 cap = 1 chip, item casino_chip). Host-authoritative like the other games; people
  play through a mouse HUD while seated. Dealers / patrons are only built near the casino.
- D-201 club built: Sweet Sensations as a downtown_bars entry (east side of Central at the 20th St end of Brix's
  block; Brix's last annex block was cut back). Dancers = Mixamo characters the user downloads (dancer_1..3.fbx) with
  Mixamo dance clips (anim set mixamo_dance); until then the clothed CC0 survivor_lis stands on stage at idle. Not
  raider-held (no spawns). The stand-in decision: MakeHuman bodies can't wear lingerie (exports cut the body away
  under clothes), so lingerie / bikini needs Mixamo characters dressed that way.
- D-202 HUD + activity lock + new inventory (12-19, user's request):
  - Minimap 40 % smaller (210 -> 126 px, fonts scaled to match); quest tracker text 40 % smaller (16 -> 10).
  - No weapons during activities: every activity node joins group "activities" with has_player(peer);
    Player.busy_activity() blocks slot keys / fire / reload / aim, and the host's WeaponHolder holsters (net_mesh ""),
    so others see empty hands too. Disc golf rounds keep the disc out. Gun comes back on leaving.
  - Inventory = Sons of the Forest style (user picked every option): a canvas mat rolls out under an angled top-down
    camera (own 3D world in a SubViewport over the running game - the world keeps running); every item has a fixed
    home spot by category zone (data/ui/inventory_mat.json); items are 3D - real weapon models, made-up primitive
    stand-ins for everything else (ItemModel); hover lifts and spins, click selects, right click uses / equips,
    double click = default action; Use / Slot 1 / Slot 2 / Equip / Unequip / Drop / Drop all.
- D-203 Load-in lag, inventory lag, controls menu (12-19, user's request):
  - Cause found with tests/startup_hitch (frame times split by phase: process_frame handlers, deferred flush, each
    Main child's _process via probe nodes, render): the CharacterCreator's warm-up. It opens on every load-in,
    built every body x outfit in one ~5 s frame (loading screen frozen), then fitted a whole body's hair / hats per
    frame (550-780 ms each) for several seconds - also after the creator was closed, so the first seconds in the world
    and the first inventory opens stuttered.
  - Fix: _prepare spreads the work - one body a frame (the preview swapped straight back, no flicker), then one fit a
    time in a 4 ms budget, only while the creator is open; the loading screen waits for the bodies (bodies_built).
    Arrow presses stay instant (creator_hitch: worst warm press 1.5 ms).
  - Encounter NPC body files load on a thread at start (EncounterDirector): a site with a person 603 -> 10-150 ms.
  - Controls list: 13 pt text in a fixed 780x330 scroll box (ControlsList.build returns a ScrollContainer); start
    menu Back above the list + Esc goes back; pause menu list has its own Back (menu buttons hide meanwhile), Esc
    leaves the list first.
- D-204 Inventory + creator polish, bikes (12-19, user: "players still sit inside the bikes and look like they don't
  ride the bike naturally ... do whatever until u fix it"):
  - Inventory: slot tags / stack counts draw over the models (no_depth_test), tags top-left / counts bottom-right,
    gear copies 0.085 m apart so [1] / [2] don't overlap. Opening with every item: worst frame 29 ms.
  - Creator: the shown body's fits are warmed behind the loading screen (it waits for `prepared`); the other bodies'
    only after the player tries another body, and only while idle 1.5 s (single fits take up to 250 ms). Creator
    screen 0 frames over 25 ms; loading 7 s; presses <= 1.4 ms warm.
  - Bike rider: the body is placed so its hip joint sits 0.1 m over the seat top (BikeMesh.seat_point, hip measured
    from the ride clip each frame: CharacterAnimator.ride_hip) - it was a fixed rider_y per bike that left the hips
    0.25 m down inside the bike. rider_y in bikes.json is now an extra tweak (all 0). Knees pole 0.1 out (was 0.4,
    bow-legged).
  - Other players' bikes: each host snapshot is kept and drawn NetClock.INTERP_DELAY behind like the rider's position
    (was eased toward the newest numbers), stamps evened to the learnt send interval, and the view clock advances by
    the frame delta (the CPU's 6 / 14 ms frame wobble showed as alternating lean steps). coop_test 31/31 for the first
    time: copy's biggest lean step 2.9 deg per 1/60 s vs the host's own 3.1.
  - WeaponHolder._rebuild publishes net_* on the host only: a client re-reading its gear (after the host's wear flush)
    reset its own net_mag to a full magazine (coop_test "client 7: fired" fail).
- D-205 After a playthrough (12-19, user): gun bob, textured interiors, real bunk beds, fists on the longboard.
  - Walk bob: the viewmodel read the body's velocity, which is 0 on most drawn frames (only set in the physics step)
    - now the speed is measured from the body's movement over 0.1 s; bigger bob (gun_feel.json fp_bob amp 18 / 14 mm)
    plus roll / dip (rot_deg [1.4, 1.0]). tests/bob_probe: walk 19 x 14 mm, sprint 35 x 23 mm of gun movement.
  - Interiors: 11 new Poly Haven CC0 photo textures (plaster, ceiling, old wallpaper, dirty carpet, tile, wood floor,
    concrete wall / floor, wool, linen, cotton). data/art/surface_textures.json maps flat-colour materials to them:
    hand-built scenes (StaticMeshMerger, by sub-resource id per scene file: the bunker's concrete / floor / steps /
    metal / wood, Bonk's house's inner walls / floors / carpet / tile / siding) and kit landmarks (LandmarkKit at build
    time: plaster / wall / ceiling / carpet / tile / house_floor). World-triplanar, the old colour still tints them.
    All kit landmarks rebuilt (build_all).
  - Bunk beds: BunkBedMesh builds a steel military bunk in code (square-tube posts, rails, spring decks, ladder rungs,
    guard rail on the room side, rounded linen mattresses, olive wool blankets, cotton pillows) - Poly Haven has no
    bunk bed and Kenney's is toy-like. The bunker's two box bunks replaced (their colliders and sleep spots stay).
  - Kenney kits' texture atlases (Textures/*.png) downloaded too: their .glb models had been importing white
    (the white pallets / bedrolls in the bunker).
  - Longboard: while on the Meepo, WeaponHolder uses fists (guns put away, punching allowed, no reload); off it the
    gun comes back. weapon_in_slot answers fists while riding on every peer. meepo_test 12/12.
- D-206 Futsal like Rematch (12-19, user: keep first-person, keep 3v3 no keepers, all four mechanic groups, "ball
  feels laggy, field a bit small", controls in a new Futsal tab).
  - Aim: shots / passes / chips / lobs go exactly along the look direction (FutsalRules.kick_velocity), power from the
    charge; error only from over-charging, sprinting, first time and volleys. The 42 deg pass assist is gone; the AI
    leads its own passes (pass_charge).
  - Ball control: walking = close control (spring to 0.5 m ahead, capped correction, so turns take a moment);
    sprinting = the old touches; first touch traps when walking, lets it run when sprinting (Rematch's chosen touch
    without another key).
  - Moves: knock-on (F), feint / fake shot (R, AI defenders within 3.5 m freeze 0.6 s), dodge (V: SportMoves on the
    Player body, predicted on both sides from a held flag FLAG_DODGE 512; rules give 0.32 s where tackles fail),
    slide tackle (crouch while sprinting, also SportMoves; wins the ball in reach, 0.6 s down after win or miss so
    the client can predict it), defending stance (right click held away from the ball: control reach 1.25 m).
    Stamina 0..1: sprint drains, moves cost, tired at 0 until 0.3 (Player asks FutsalMatch.sprint_ok; clients use
    the snapshot's tired bit). No jockey slow-down (would need another predicted speed rule).
  - Match: 5 minutes, leader wins at 0:00, level = golden goal. No fouls, walls live (as before).
  - Court 36 x 18 m, rotated 90 deg and moved 12.5 m into the open part of the lot (the long way didn't fit
    between the north buildings and Avenue A); turf_y 0.18 on a paver deck because the lot's OSM paving sits over
    0.05. Cells rows 3-5 cols 21-23 and grass masks rebuilt.
  - Lag: FutsalMatch.process_physics_priority 10 (after the players), clients draw their own dribble at their
    predicted feet and their own kick locally for 0.3 s (predict_kick), snap 30 Hz, interp 75 ms.
  - All tuning in data/sports/futsal.json (control / kick / moves / stamina / net); controls listed in ControlsList
    FUTSAL (tabs); InputMap actions futsal_dodge V, futsal_lob Q, futsal_knock F, futsal_feint R.
- D-207 Playtest fixes (12-19, user): interior lighting strips, smaller bottom HUD, bigger + zoomed-out minimap,
  less robotic futsal players, a quick instant replay on every goal.
  - Strips: InteriorLook's per-room ReflectionProbes (interior ambient) were exactly the room's size with
    blend_distance 0.4 m, so for 0.4 m along every floor, ceiling and wall the sky ambient faded back in. Now the box
    is the room + grow_m 0.15 per side and blend_m 0.1 (data/art/interiors.json probe).
  - HUD: StatusBar chips 34 -> 24 px, icons 22 -> 15, text 18 -> 13; Ammo label 22 -> 15 pt; caps line lowered to
    match. Minimap SIZE 126 -> 150, VIEW_M 360 -> 480.
  - Bodies: mh_human (players, NPC survivors, futsal AI) gets walk = UAL Walk (ref 1.4 m/s), jog = Jog_Fwd above
    2.2 m/s, run = Sprint above 5.0; CharacterAnimator plays "jog" when a model has it. Futsal AI roots ease their
    yaw (12/s) and lean up to ~7 deg forward / 8 deg sideways from their acceleration.
  - Replay (my call, kept short as asked): every peer within 45 m records ball + players at 30 Hz; 0.6 s after a goal
    it plays 2.5 s before to 0.5 s after the goal at 0.7x from a camera high in the far corner behind that goal,
    every player drawn by a body (remote players' real bodies hidden meanwhile), "REPLAY" under the minimap; the
    player's camera comes back after. goal_pause 4 -> 5.5 s so play doesn't restart under it. No skip key (not asked).
    Tuning in data/sports/futsal.json replay.
- D-208 Camera bob, key rebinding, Fallout-style map (12-19, user; map answers: markers only (streets / terrain
  always shown), discoveries shared by the whole group, found by walking near, home known at start).
  - HeadBob (scripts/player/head_bob.gd, data/tuning/head_bob.json) moves only the local Camera3D (under Head) from
    the body's measured speed: vertical dip per footfall, sway + roll per stride, landing dip; eases in / out; off in
    the air, on bikes / the board, swimming, dead, in cutscenes; leaves the camera alone at rest (bike chase cam).
    On by default, Settings toggle (user://settings.cfg [view] head_bob) for anyone it bothers.
  - Keybinds (scripts/settings/keybinds.gd): one key or mouse button per action replaces its events; only changed
    actions are saved ({"key": physical keycode} / {"mouse": button}); Main applies them first thing; reset brings
    back project.godot's events. KeybindPanel (scripts/ui/keybind_panel.gd) lists ControlsList's general actions plus
    the futsal-only ones once each. Hard-coded keys (R take all, bike B / R) stay as they are.
  - Discoveries (scripts/world/discoveries.gd, "Discoveries" under Main): host checks every 0.5 s, broadcasts finds
    (reliable), syncs late joiners, saved via SaveDirector SUB_DIRECTORS "discoveries" = {ids}. MapPlaces
    (scripts/world/map_places.gd) resolves places.json positions from landmarks.json / pois.json / lat-lon at run time,
    so adding a place is a data edit (no map rebuild). Platte River and I-80 are "always" geography. Two unnamed OSM
    shops are "Corner Store" / "Roadside Diner".
- D-209 Futsal realism (12-19, user: "make it realistic and keep adding things"). My picks, nothing locked changed:
  - CharacterAnimator: retarget_extra entries can "loop" and be "in_place" (hips' x / z walk-off removed);
    loco_key / loco_speed let an owner choose the locomotion clip (one-shots still win). "jog" added to LOOPING.
  - FutsalMatch._pick_loco: angle of the body's velocity against its facing -> forward (animator's walk / jog /
    sprint), forward diagonals, strafes, back diagonals, backpedal; ready stance under 0.35 m/s; rate = speed /
    ai.anim_jog_ref (3 m/s). Same for remote human players in the match (cleared when they leave).
  - FutsalRules: AI face the ball within ai.watch_ball_m unless carrying or sprinting; _wall_pass (both legs clear,
    bounce point from board_e) tried at ai.wall_pass_chance when no lane is open; kick.error_tired_deg.
  - FpKickLeg on the local body (not the camera: visible when looking down, not floating when looking up).
  - Score boards: two Label3Ds at 3.4 m over the side boards ("DOWNTOWN FUTSAL / E at a gate to play" when idle).

- **D-210** (2026-12-19, user pick "1" of: MakeHuman asset packs / Mixamo characters / other site) Club dancers are
  MakeHuman exports dressed in MakeHuman community clothes (opaque swimwear / bodysuits, so the body cut under
  clothes doesn't show - D-201's lingerie limit stands), matching the creator's look. Body files can live in the
  repo (CC0 + CC0/CC-BY clothes, credits in assets/characters/makehuman_dancers/README.md); the dance clips stay
  Mixamo (gitignored). Dancers keep their mx_dancer_N IDs and the survivor_lis fallback.
- **D-211** (2026-12-22, user picks: full body with smart arms / own drawn icons / captions move up) Your own body in
  first person: Player.body is dressed for the local player too, head (neck bone) shrunk, arms shown only when the
  Viewmodel shows none (empty hands, on the Meepo). Looking down slides the body back (0.14 -> 0.32 m) and leans the
  spine 34 deg away so the chest doesn't cover the legs; the arms are turned back to hang straight. Hidden whenever
  another camera has the screen. On the Meepo everyone's body stands side-on, head turned forward. Sprint lowers and
  cants the gun (gun_feel fp_sprint), still in view. Map: one icon per place (assets/ui/map_icons/<place id>.svg, from
  tools/map_icons/build_map_icons.py), shown at every zoom; red = raiders only, everything else cream; a name that
  would cover an icon or another name is left out until you zoom in. Captions: Roboto Condensed Bold (Fallout 4's
  UI font, OFL), 17 px (was 22), and they slide above whatever is in group "bottom_prompts" (prompt_rects()).
  Replaces D-120's "disc HUD moves above the captions".

- **D-212** (2026-12-22, user: "make whatever changes necessary to make the characters and zombies as realistic and make
  them fit the style of the game") Four parts, all data-driven:
  1. Clothes are fitted OFFLINE, not at runtime: MakeHuman's exports held clothes made for its 1.66 m start-up body, which
     was the bulge. fit_outfits.py moves them to the right body, re-weights, lets them settle, patches the FBX in place.
     The runtime passes (D-168..D-179: fit_collar, fit_sleeve, follow_skin) are off for player outfits. The tee is plain.
  2. Posture: the retarget keeps each body's own natural rest for torso, neck, head, collarbones and feet and takes only the
     clip's movement; clip_sets.relaxed = Mixamo idle / walk / run. UAL ready stance stays for longboard and disc throws.
  3. Light: characters never use RIM (on rough cloth Godot's rim is a glow over the whole garment); character_shading.json
     holds roughness, saturation / brightness limits, dust; occlusion is a baked per-vertex table. World lights untouched.
  4. Zombies: blood, veins, dust baked per model (assets/characters/mixamo/look, gitignored like all Mixamo files), human
     zombies stand without the Warrok's bent knees, 35 % of mx_ch10 are far-gone (ribs, skull). Heights unchanged (D-112).
  Raiders, Suits, survivors and ubc_* keep their ids, heights and slots; only what is drawn changed. Kit survivors live on as
  fp_lis / fp_sam / fp_shaun for the first-person arms. Looking down: your body also tips 13 deg back over its heels.
  Long hair ends at hair_tip_h (0.76 of the body height). Clothes credits are in CREDITS.md (CC-BY).
- **D-213** (2026-12-23, user: "optimize storage by deleting anything not needed, and then add hands and small realistic
  animations to the gun ... so it's not just floating")
  1. The hands are the player's OWN: FpArms cuts the dressed body to its forearms, so skin, sleeves and look always match (kit
     survivors only stand in where a model has no MakeHuman body). Grips are data, solved offline against the weapon mesh.
  2. Gun parts are bones inside the one weapon mesh: no extra draw calls. Third person moves parts only in a reload within 12 m.
  3. All motion is looks only: damage, spread, fire rate, reload and aim times untouched; sight error under 0.05 deg.
  4. The right hand works the bolt on the hunting rifle and SVT (that is the side the handle is on).
  5. Textures: BC1 prop colours, BC5 prop normals, BC7 characters / weapons / world, max 2048; Kenney and Poly Pizza palettes stay
     uncompressed (they bleed). New downloads: run tools/assets/compress_textures.
  6. Repeated plants and props in cells are links to world/generated/cells/shared, not copies.
  7. Raw downloads are not kept once the game files are made from them, if a list or script can fetch them again.
- **D-214** (2026-12-23, user: "delete the old builds. then fix feet sinking in certain places, make the ground solid, then fix
  zombies to make the zombies feel and look more realistic, do anything you need to")
  1. What is drawn is what is solid: every cell has a "Paving" collider made from the drawn roads, slabs, curbs and paint, with
     invisible ramps at open edges. Lawns now meet the sidewalks: this replaces the sunken ground of D-134 / D-166.
  2. House front steps (17 cm, nobody could climb them) and landmark slab edges of 9-32 cm have collider ramps. Drawn-only floors of
     landmarks get a generated collider (data/map/landmark_floors.json -> world/generated/landmark_floors); landmark scenes untouched.
  3. Zombies keep their average speeds, sight, damage and heights. New: weight in starting, stopping and turning, a pulse with
     each step, feet that stand still, own stoop and limp, arms reaching when near, six strikes timed to the host's hit.
  4. The dead fall as ragdolls and stay 60 s or more (6 / 12 / 20 bodies by quality tier). Looks only, each peer for itself.
  5. Ten ordinary Kearney people (MakeHuman, assets/characters/dead) replace most Mixamo zombies. The Warrok STAYS the Bloater
     (D-113); dead_bloater, a fat man, is made but not used: the user's call.
  6. Paths: at most three new ones a tick, far zombies re-plan after 10 % of the distance, noises wait their turn.
  Host and clients need the same cells: release them together.
- **D-215** (2026-12-23, user: "npcs turn away from you when you get close"; "fix the random spawning people for random events")
  NPCs turn by their rotation in the WORLD (event sites and landmarks are turned themselves). Every random-event person, the Chillers,
  Gus, Wren and the Cone King have a body of their own (25 ev_* models, tools/characters/people.json + build_people.py); no body is shared.
- **D-216** (2026-12-23, user: "fix the casino and make it more realistic and unique ... feel like you are in the casino"; "make the
  gentleman's club feel alive ... lively and loud music"; "feel like there are really people there and you are living in both")
  1. Casino: one idea, the golden pronghorn (our own design, not the UNK mark): neon sun, prairie-night dome, running neon herd. 24 slots in six
     designs, table pit, Watering Hole bar, cage, Salt Lick high-roller room, self-playing piano. Rules, odds, payouts, networking unchanged.
  2. CrowdPerson / CrowdStage: about 40 background people a place who sit, play, deal, drink, dance, talk, glance at you and change what they
     do; overheard lines from data/crowd/chatter_*.json. Per peer from seeds, no network, no gameplay.
  3. Club: six computed tracks, a DJ set from the world clock (same for everybody), lights and dancers follow the beat, bass only through the
     walls; Settings: Music volume, "Reduce flashing lights" (never over 3 flashes a second). D-201's content limit stands: adults, clothed.
  4. No leaves or gnats under a roof (they followed the camera indoors as beige squares).
  5. In data/encounters/rare_events.json the Wanderer is now the figure at the corner and the beggar sits in the bunker (helper's pick; open to change).
- **D-217** (2026-12-24, user: "a companion system like fallout ... only after doing multiple quests for them"; "3 quests for evan"; "if a companion isn't
  active he should go back home"; "a new character named colin "mcgoat" at the casino"; wear "not major just minor") - user picks marked (U)
  1. (U) Bonk has to be earned too: he waits at his house and joins after 3 short quests near home. Changes D-031's "with you from the start"; everything
     else in D-031 / D-032 (fights, essential, no friendly hits) holds. Worlds saved before keep him, and his quests are still on offer there.
  2. (U) Evan: shotgun, runs in to about 11 m, now and then hands you something he found. 3 quests about his conspiracy: Rabbit Ears, Clean Shirts Dirty
     Hands, 3:12 (hold the antenna). Offered once Five Years of Static is done.
  3. One companion for the whole party (default, not asked). Asking somebody along sends the other one home; he walks off and is home as soon as nobody
     looks. At home a companion doesn't fight and is no target. While Evan travels, quest markers for him point at him.
  4. (U) Colin's quest "The House Never Bleats": three clues, three suspects, name the cheater. 500 chips to every player.
- **D-218** (2026-12-24, user: "switch the bloater, change the card tables, update the graphics on the outside of the houses ... match the casino and club";
  "fully remake the interior of all the bars downtown ... realistic but worn down"; "all the graphics across the map match the same realism but weathered
  vibe"; "rebuild the interior of the high school, make every room unique"; "a cool and unique boss fight for hunter conner") - user picks marked (U)
  1. Bloater and Glutton use dead_bloater, the human with the belly; the Warrok body stays for the football people, the bearcat and the giant jackrabbit.
  2. Card tables: moulded aprons with nails, leather, cloth, wood and brass that wear in different places on every table. Rules unchanged.
  3. (U) Hunter: "Detention", three phases: sniping from the bleachers with a laser; lights out, hunting by flashlight; the scoreboard drops and he brawls on
     the burning court.
  4. (U) The four bars stay raider bars with fights and loot, each with its own worn interior and its own way the raiders took it over. Sweet Sensations unchanged.
  5. (U) Kearney High gets a second floor and a new plan; quests, enemies and loot are placed again.
  6. (U) After those: downtown streets and shops, Chillers HQ and the Archway, Kenwood, Merryman and the Big Apple, Bonk's house and the bunker.
  7. Crash fix found on the way: a hidden ReflectionProbe keeps its slot in the renderer's atlas (16 slots). InteriorLook now takes hidden probes out of the
     scenario, which frees the slot, and ranks by distance to the room's box. Probes built into landmarks ("Indoor_*") are ranked too.
  8. Found on the way: only the host put bosses in group "bosses", so co-op clients never saw a boss bar. Fixed in zombie.gd. House numbers were mirrored; fixed.
- **D-219** (2026-12-25, user: "making the nature aspects more realistic ... reactive to the player and zombies ... rework yanney ... fix the bunge grain elevators ... climbed on the ladders ... new npc named dorn ... a rare 1 of 1 weapon"). (U) = user's own pick.
  1. (U) Look: overgrown late summer. Tall seeded grass, dry corn, heavy trees. Plants from CC0 photo scans on atlas cards; trees grown by tools/trees into 3 detail steps.
  2. (U) Plants bend, stay trampled for a while and break (corn, bushes, weeds) under players, zombies, shots and blasts. No stealth system. Each machine works it out alone (nothing on the network): it is looks only.
  3. Yanney Park is its own landmark (yanney_park) after OSM, elevation data and aerials. The Peg's gardens moved about 125 m south to where they really are.
  4. Bunge elevator is its own landmark (bunge_elevator): real position beside the tracks, 36.7 m roof, plain lettering, no logo. Ladders are a general piece (scripts/world/ladder.gd), usable on any landmark.
  5. Dorn: fictional, blond, on the elevator's roof. (U) quest "Signal from the top": three relays on high places, then hold the cable box while he broadcasts.
  6. (U) 1-of-1 weapon: the railgun he built (railgun_dorn, "Q.E.D."). One per world, for the first player who asks for the answer. 1 Scrap Metal a shot.
  7. NEW LORE, the user has not confirmed it: a tenth station answers, signs "H" (points at Halvorsen, fits mq5b). Only text in data/dialogue/dorn.json.
  8. No fall damage exists, so jumping off the 37 m roof costs nothing. Left as it is: the user's call.
- **D-220** (2026-12-25, user: "add fall damage, and then push to github beta 2.0"). Free up to 5 m, 8 at 5 m rising evenly to all health at 15 m
  (fall_* in data/tuning/player_movement.json, MovementRules.fall_damage; the landing speed counts as a drop, host only). Armor doesn't help,
  deep water saves you, not on the motorcycle, not for companions or enemies. Release beta2.0; the next ones are beta2.1, beta2.2 ...
  The public repo leaves out: Mixamo files and what is baked from them (assets/characters/ao), generated cells and backups, raw lidar.
- **D-221** (2026-12-26, after the first real two-PC session of beta2.0: crash on joining and later, both sides stutter, slow start on a GTX 1080). (U) = user's pick.
  1. (U) CHANGES D-002 for enemies: each PC loads its own area and runs the zombies near its player (perception, brain, movement, swipe claims).
     The host still decides spawns, health, damage, loot, quests, saves, and checks what a runner sends. A cheating friend could affect zombies: accepted.
  2. The host loads only collision around friends who are elsewhere, never their models and textures.
  3. (U) Casino: weapons are put away automatically inside.
- **D-222** (2026-12-27, user: "fix up the john pork vendor and make his stand more realistic, also add more vendors around the map and make the roads more realistic"). (U) = user's pick.
  1. (U) Six new vendors, one in each part of town; guns and ammo, food / medicine / clothes, bike and scrap parts, oddities.
  2. (U) Vendors buy and sell in bottle caps and pay about 25 % of an item's price. John Pork keeps his scrap barter lines as well.
  3. (U) Roads "neglected": cracks, tar lines, patches, faded paint, some weeds, all flat to drive. All in shaders/street_surface.gdshader +
     data/art/streets.json, no map rebuild: refresh_street_materials.tscn is enough. The old main photo (road_cracked) was nearly red and read as dirt.

- **D-222 vendors in detail:**
  1. (U) Six new vendors, one in each part of town: Roz (guns, downtown, Merryman lot), Mai (food and medicine, Kenwood Elementary near home), Lamar (clothes and armor,
     Kearney High), Jo (bike and scrap parts, Big Apple lot, south), Professor Quill (oddities, one legendary piece a day, by Cope Stadium), Dutch (hunting guns, Bunge elevator, east).
     Fictional adults, bodies of their own (ven_*, no shared bodies, D-215). Guns twice, because six vendors share four kinds: helper's pick.
  2. (U) Vendors buy and sell. Price = the item's value in bottle caps (John Pork's old disc prices are the same numbers); they pay 25 % of the pile, rounded down. Rolled gear costs
     by tier and condition (worn 0.7, standard 1, pristine 1.6, legendary 3; condition halves it at worst; mods added). Everybody buys everything sellable.
  3. Never sellable: quest items, worthless things, equipped gear, casino chips (the cage cashes them), things the world gives away without end (Meepo, the three starter
     discs), the Q.E.D., strange key, lottery ticket. One list: data/vendors/vendors.json "never".
  4. Host decides everything (stock, caps, distance 6 m, weight up to where you could barely move). Fresh stock at 6:00 game time, what is left is saved. Vendors never run out of caps
     and don't resell what you sold them: simplest reading of the request, open to change.
  5. John Pork keeps his scrap barter lines; "Let's trade for caps" is new. His stand is a real one; places of the records board and the Meepo dock unchanged.
  6. NOT decided, the user's call: vendors have no safe zone (D-101), so zombies can reach you while the window is open.

- **D-223** (2026-12-27, user: "start working on realistic motorcycles"). (U) = user's pick.
  1. (U) New detailed models, plus how they ride, how they sound and the rider's animation.
  2. (U) The five bikes stay (same ids, saves keep working) and two new ones come: a big touring bagger and an old police bike.
  3. (U) Weathered, different per bike: dust, rust, scratches, faded paint, some cleaner than others.
  4. (U) Riding realistic but forgiving: heavier feel, real braking and grip per surface, few surprise crashes.
- **D-223 in detail** (made in the cloud; helper's calls inside the user's picks):
  1. The two new bikes: `bagger_1700` "Homesteader Grand Tour 1700" (V-twin, fork fairing, bags, top box, boards; streets everywhere, weight 1.0) and `patrol_900` "Constable Patrol 900"
     (flat twin with shaft drive, screen, red / blue lamps, siren, radio box, "POLICE"; only within 1.1 km of downtown, about 8 % of the bikes there). Lamps and siren are only for show.
  2. Two more bikes change the draw: an untouched parked bike in an old world may be another model now. Bikes somebody has moved or ridden keep model, colour, fuel and place.
  3. Models are built by scripts (Blender's Python only for cutting outlines and shadow rays), not downloaded: no licence, no real makes, any number can be changed in bike_list.py.
  4. Wear comes from the bike's id (fade, chips, rust, dust, oil): same on every PC, stays with the bike in the save.
  5. Riding: D-083's manual clutch and D-085's turn_grip 2.0 stay. New: weight (a bike falls into the lean in 0.6 s dirt .. 1.2 s bagger, was 0.25 s for all), throttle and brakes build up, load goes
     to the front, the front never locks, the rear may (slide, never a fall), Space + S = rear brake alone, engine braking per bike, grip by ground and rain. No new way to crash.
  6. The ground is known by its collision body's name: "Terrain" counts as grass (dirt and grass can't be told apart there), "Paving" road, "Bridges" and all else concrete.
  7. First person (V): the seated body's own arms and the real clocks; the rider sits up more than others see him, the horizon tilts 60 % of the lean.
  8. Getting on / off is only for the eye (1.0 / 0.75 s): the bike can be started and ridden off at once, as before.
  9. Engine sound is heard up to 170 m (was 90).

- **D-224** (2026-12-27, user: "vendors should have a safe space, and also remove all buildings and trees from the roads, then rebuild houses so houses look realistic. a lot of the
  houses just look boxy ..., then add more weather enviroments like acid storms and add a massive crater from the bombs that were dropped north of the archway in the empty field. along
  with yr new houses, make some lootable and able to go inside. also add more real places like fast food restaurant and stores ... everything should be optimized to run good"). (U) = user's pick.
  1. (U) Vendors get a safe zone (D-101 rule). My call: 25 m round the stand, so the town stays dangerous.
  2. (U) No building, tree or other solid plant on any road.
     H (houses, my calls): kinds follow age (distance from downtown) and footprint; everything stays on the real footprint, wings and porches are cut out of it. Closed houses are boarded, planked or
     blind; an open one has its door standing open on its hinges, no boards. 1 in 5 or 6 open houses is nailed shut in front and open at the back. Insides are files of their own, loaded within 34 m.
     A house whose rooms cannot all be walked to stays closed. Split levels, duplexes, flats, burned and caved-in houses are never open. No basements; upstairs only in two-storey houses with room for stairs.
     Interior doors stand open and have no collider. HordeMotion no longer slams house doors (its drawn-over door floated). A footprint that touches a carriageway is moved up to 6 m, else dropped.
  3. (U) All houses rebuilt; about 1 in 6, all over town, can be entered and looted, with varied floor plans; the rest are boarded up. Opens D-218's houses again on his request.
  4. (U) The crater: radioactive, about 200 m wide, glowing pool, radiation hurts, a mutated boss and rare loot at the bottom, in the field north of the Archway.
  5. (U) New weather: acid storm (burns you and your gear until you find a roof), radiation storm (glowing sky, fallout, stronger zombies), tornado (sirens, a real funnel, take shelter),
     ash fall and snow (cold).
  6. (U) New real places, all four groups: 2nd Avenue fast food, big stores, gas stations and motels, hospital / police / cinemas. Real names in plain lettering, no logos (as D-209).

## D-225 12-27: all cars again (user 18:42: "have less cars in general ... more car variability, like style, model, color, wear, and replace them ... doors ... floating, redo all the cars and make them varried and realistic")
Own fleet of 14+ body styles with states built into the mesh (doors, hoods and trunks open on their hinges), paint and wear per car in one shader, about HALF as many cars (my number), every lane passable on a
motorcycle. The loose story_car_door panels, raised lid slabs and door_ajar panels on houses go. Supersedes the models of D-116 and the worn copies of D-163. Wrecks stay on roads, trees and buildings don't (D-224).
- **D-224 W weather in detail** (helper's calls inside the user's picks; numbers in weather.json / weather_hazards.json):
  1. Acid, radiation and tornado together come about once an hour (0.98 in 1,800 simulated hours): none in the first 20 minutes a world is played, at least 34 minutes between two, never one after another. 45 / 60 / 70 s of warning
     (HUD line, the sky already turns, sirens for the tornado). Radiation more often at night, no tornado in winter, snow mostly in winter. The host can hold any weather from the pause menu, now a list.
  2. "Outside" = nothing solid straight above (the lightning's test: any roof, porch or canopy; trees don't count). Only the tornado wants walls too (6 of 8 sides): a gas station canopy is no shelter from it.
  3. Acid: about 110 s from full health to the ground on bare skin, worn armor keeps up to 70 % off and loses about 17 % condition in a whole storm, the weapon in hand less than half of that. Green puddles on paved ground burn for 3.5 minutes
     after it. Zombies smoke but never die of it.
  4. Radiation is an effect that adds up (1 dose in 50 s outside): from 1.5 doses it hurts, at 3 you throw up; it wears off by itself (100 s a dose) or with Iodine Tablets (new: pharmacies, the school nurse, Suit trucks, Mai). Id "radiation" in
     effects.json: the crater can use the same one. Zombies outside: 25 % faster, 35 % less damage, a green glow. Bosses unchanged.
  5. The tornado is one funnel, 12 m/s, on a line past somebody who is outdoors (45-260 m), never within 110 m of the bunker (450 m in a world's first hour). Within 120 m it pulls, in the core it lifts you up to 8 m; debris hurts within
     38 m and wears armor. It throws riders off, kills zombies it runs over, flings loose props. Parked bikes, cars and houses stay as they are.
  6. Snow and ash are a dusting in patches, not a winter: the trees are in leaf. They use the season's snow, so ground, roads, roofs, cars, grass, evergreens and footprints take it. Leaves of broad trees stay green. Cold is mild (6 % slower a dose);
     a roof or a burning barrel warms you, padded clothes help.
  7. "Reduce flashing lights" now also caps lightning at 22 % and stops the slipping picture lines of a radiation storm.
     Places, my calls (helper P): 25 places. Footprints are the real ones (OSM / Microsoft). Hy-Vee, Menards and Target stand north of the map's edge in truth: they took over the biggest
     nameless buildings on the same street (Hy-Vee 1657,828; Menards 1713,321; Target 1799,-2060). Every sign is in one house font (Oswald capitals), also where the brand uses a script.
     Hospital: 60 x 30 m to walk into (ground floor and one ward floor), the tower and the south wing are closed. Cinema 8: three of the eight screens. Motels: 6 to 8 rooms open, the
     others shut doors with drawn curtains. Special: pharmacy cage (Walgreens, hospital; one key item for both), armoury (police; key in the chief's desk), projection room (World Theatre).
     Raiders hold Taco Bell, Phillips 66, Menards, Cinema 8 and the upper floor of Motel 6; zombies the rest. Doors between halls are 1.5 m wide: that is what the navmesh needs.
     The plain POIs of Perkins, Conoco, Arby's, Red Lobster, Walgreens and McDonald's 25th St are replaced; their map ids stay, so what is discovered stays discovered.
- **D-225** (2026-12-27, user: "have less cars in general, but also have more car variability, like style, model, color, wear, and replace them. also it looked like some doors were custom placed to look like
  open doors, and they looked bad and were floating, redo all the cars and make them varried and realistic"). (U) = user's wish. Replaces the models and placement of D-116, the worn copies, lids and spills of D-163
  and the loose doors of D-150 / D-044.
  1. (U) Half the cars (536 -> 260 in the 31 cells of the cloud copy), at most four of a jam; groups stay loose, no long rows. A way of 2.3 m stays free on every road.
  2. (U) A fleet of our own: 21 bodies (fifties sedan to 2018 crew cab, police, ambulance, school bus, box truck, grain truck, road tractor, trailer, farm tractor), invented makes, 96 body + state meshes. Built by scripts
     (tools/vehicles/cars), no downloads, no licences.
  3. (U) Nothing loose: open doors, hoods, trunks and tailgates are parts of the mesh, turned on their hinges, with the opening, sill, seats and engine behind them.
  4. (U) Every car its own: 26 colours, two-tones, odd or primed panels, plates, lettering of four firms, wear 0.4 .. 1.0, broken lamps and panes, all from one seed in the MultiMesh custom data; two materials for all.
  5. My call: farm trucks and tractors take over beyond 3.3 km from downtown; road tractors only on the big roads, half of them with a trailer; burned-out cars about 1 in 40 (car_fleet.json, places).
  6. My call: the covered car (D-044) stays, half as many. The saloon in Bonk's garage, the RVs of the RV park and the Suits' collection truck stay as they were built.
  7. The encounter driver's car has a real open hood (it was a floating slab too).
- **D-224 C bomb crater in detail** (helper's calls inside the user's pick "Radioactive boss arena"):
  1. Place: map (5696, 832), 40.67499 -99.03615, about 430 m north-north-east of the Archway. The field straight north of it is a lake on the map (OSM way 140214475), so it lies in the empty field beside that. No road or building
     touched; the service road that ends at (5845, 896) leads to the rim.
  2. Size: 200 m rim to rim, rim 8 m over the field, floor 25 m under it, pool 40 m wide. Two ways down: a haul road (467 m, at most 11 degrees, also for motorcycles) and a scramble on the south side. No other wall can be climbed.
  3. The landmark brings its own ground; the map cells get a hole of exact squares. So the map can be made again without losing it, and it can be shaped again without touching the map.
  4. Radiation is the one effect of the radiation storm. The place decides how far you fill up: rim 0.1 dose, low ledge 1.1, floor 1.9, pool 5. On the floor it starts to hurt after about 40 s, then up to 9 health a minute; the pool takes
     about 190 a minute. Riot helmet, kevlar and riot legs together keep the floor harmless. Iodine Tablets take 2.5 doses.
  5. Boss "The Yield": a farmer who would not leave, 5.4 m, 3,200 health, three phases (Planting, Germination, Harvest) with swing, slam, thrown boulder, charge, eruptions out of the ground and a wave from the pool that only a boulder
     or a ledge stops. Hardest blow 36 of 100, shortest warning 0.57 s. With more players he takes less per hit, attacks sooner and calls more of the dead; warnings are never shorter. Drops "Half-Life", a revolver found nowhere else.
     No boss has music in this game, so he has none.
  6. Seen from I-80 as a low black rim, a tail fin and a column of steam (glowing green at night) on medium and high; on low the view ends at 250 m.
  7. Look after the first notes: thin veins and a soft rim on the glowing dead, broken glass under dirt instead of a net of plates, dark water by day, one light inside the boss.

## D-226 12-27 evening: hospital, hotels, futsal (user 22:13: "build the hospital in between yanney and the high school, and make it pretty good sized and detailed ... make the exteriors as realistic as possible and just make the interiors make sense
and look good too, make the rooms varied and keep adding lore to all the new building you make")
- **D-226 O the hotels in detail** (helper's calls inside his words):
  1. Real places and outlines from the map; no photo could be opened from the cloud, so fronts are my design in the usual colours of such houses. Names in plain Oswald letters, no logos.
  2. Crowne Plaza: two wings of 5 storeys (floors 2-4 open, floor 5 locked), two stairwells, roof, lobby with processing desks, bar and grill, kitchen, coffee shop, laundry, gym, water park with a slide you climb, conference centre with ballroom,
     processing hall and 4,117 suitcases. Inside on several floors as well: Hampton, Fairfield, Candlewood, Tru + Home2, La Quinta, Comfort Inn, Quality Inn, AmericInn, Holiday Inn (covered pool court). Convention Center: one hall and a gallery, bridge to the Fairfield.
     Only outside: Holiday Inn Express, Microtel, Country Inn, Days Inn, Clarion, two wings of the Holiday Inn.
  3. Each hotel has its own people: Crowne = Processing Site 3 and its night manager; Hampton = the families; Fairfield = the clean shirts (Suits); Candlewood = the Compact, who lived there longest; Tru against Home2 = a war over the ice machine; Holiday Inn = raiders, the Deep End;
     La Quinta = the vending fair; Comfort Inn = yellow bands waiting for the bus; AmericInn = hunters; Quality Inn = an inspector.
  4. Quest "Late Checkout": Crowne desk -> Marisol's ledger (Crowne 403) -> Hampton 312 -> card -> Fairfield 407 (Bus 9 with 41 people is still at the hospital on 22nd Avenue) -> card -> floor 5, the Night Manager (small boss, 1,500 health) -> the bell.
     Reward: 400 caps; he drops "Do Not Disturb", a quiet bat found nowhere else, and the brass bell.
  5. All storeys share the same heights, so all hotels share one set of materials; only one storey is loaded and drawn.
  6. Hotel lots sit on fixed ground heights (Crowne group -1.95, Holiday Inn -1.72, Fairfield and Convention Center -3.2): real slopes there are under 2 m.
  7. NEW LORE, not confirmed by the user: bands green stay / white go / yellow hospital; 4,117 people; Ambrose Tilley, Marisol Quint, the Compact, the Deep End, the Smiths.
- **D-226 R the hospital in detail** (helper's calls inside his words):
  1. Kearney Regional Medical Center at its real place, whole real outline (OSM ways 261415372, 1056769912). To walk into: the middle and the emergency wing (99 rooms, bathrooms and corridors on two storeys, courtyard, roof with helipad); the other wings are closed.
     No photos could be opened from the cloud: massing, entrances and drives follow the map data, materials are my design (buff stone, brown brick, white panels, glass). Plain letters, no logo.
  2. Two stairs and a roof you reach by them; lifts are dead. The upper east wing is locked (Isolation Key Card, in the chapel's offering box).
  3. Bed Nine, a small boss (1,500 health): four machines keep him alive. While they run he heals and hardly feels a hit; switching one off (E) calls patients. Unplugged he is a normal strong zombie. No body of his own yet: an existing one, taller and paler.
     Drops "Second Opinion", a fire axe found nowhere else (105 damage, a little faster), and the Lot 7 batch sheet. New items: Trauma Kit (heals 80), Adrenaline Pen (25 s faster, takes 15 % less), Hospital Pudding, Incubator Tomato.
  4. Notes are read on a sheet at the side (new), not as a toast: walk on, press E again or walk away to close it. The reader alone sees it; a flag it sets counts for the whole group.
  5. NEW LORE, the user has not confirmed it: the government men gave people at "Processing Site 3" a shot called Lot 7 ("vitamins", blue wristbands). It makes the dead LISTEN; what gets them up is the hum from under the Archway at 3:12 (Evan's quest).
     The hospital shut its doors to keep it in, not out. Dr. Marsh left "to find somebody who fixes escalators" (Evan). Other threads through the 25 places: Edie walks from Good Samaritan to her husband Walt in the plant room; Dee, driver of bus 9;
     Kyle, the raider with four nineteenth birthdays. All people are made up. 90 notes, at least two in every place.
- **D-226** (2026-12-27 22:13, user: "build the hospital in between yanney and the high school ... pretty good sized and detailed, build the crown plaza hotels and other hotels in that area and make some rooms lootable and be able to go inside multiple floors ...
  exteriors as realistic as possible ... interiors make sense ... rooms varied and keep adding lore to all the new building you make, also fix futsal and make it as similar to rematch 3v3s as possible")
  1. (U) Hospital = Kearney Regional Medical Center at its real spot (804 22nd Ave); hotels at their real spots round the Crowne Plaza, several floors walkable.
  2. (U) Futsal: third person camera like Rematch, only during a match (REPLACES "keep first person" of the first futsal round); no goalkeepers (stays). He finds the ball laggy or sticky, the controls clunky, the players stiff.
  3. Lore frame (mine): the government men ran "Processing Site 3" in the hotels in the first weeks; the sick went to the new hospital, which then shut its doors.

- **D-226 S futsal like Rematch 3v3** (2026-12-27/28, user: "also fix futsal and make it as similar to rematch 3v3s as possible"; his answers: "Third person, like Rematch", "No keepers", broken: "Ball feels laggy or sticky, Controls feel
  clunky, Players look stiff or robotic"). (U) = user. What Rematch does and what we do: outS/REMATCH.md. Replaces D-198 / D-206 / D-207 (bodies) / D-209 for futsal.
  1. (U) Third person while you play, back in your own eyes when you leave. This REPLACES the locked "camera first-person" of D-198 / D-206. No goalkeepers stays.
  2. Nothing but inputs comes from a guest: the futsal keys are flags of the movement intent (512, 2048 .. 32768), the host and the guest's own PC run the same rules on them. No more kick / move / stance requests.
  3. The ball is never on a spring: feet touch it, it rolls. No dice in tackles, no random spread except at a sprint, first time or tired.
  4. A kick goes to the dot in the middle of the picture, power and curve decide how. No help, no lock-on.
  5. Keys as in Rematch: LMB shoot, RMB pass, F lob, Space push / dribble move / dash / dive, Ctrl stance, E tackle, C flick, Shift Shift extra effort, R or middle mouse call, V look at the ball, hold E to leave. Old futsal keys (V, Q, F, R) are gone.
  6. 4 minutes, 4 goals ahead ends it, level = golden goal, else one last attack for the side with the ball.
  7. Pitch 40 x 24 m (was 36 x 18). It stood ACROSS AVENUE A on the map (its longitude was never moved with D-206's text): now 27.3 m east, in the lot between Avenue A, the alley and E 21st St.
  8. My calls: football kits in team colours with numbers for everybody on the pitch (people get their clothes back); bots in three grades (Lunch break, Street, Club) that go up when people win and down when they lose by 3; the crowd is a tape
     from the court's loudspeaker; the gates are shut while people play, leaving puts you outside yours.

## D-227 12-28 morning: railroad, overpasses, country club, college, parks, futsal moves (user 06:16: "fix all the known issues, then add the railroad tracks that go all the way across town that is parallel to railroad st., fix overpasses on 2nd avenue,
30th avenue, ans M avenue, and make sure there are actual overpasses where they should be. redo the country club, as it's hard to access and looks bad now, add collins park near e 15th street, add central community college north of the high school where it
would actually be, and move the futsal court downtown to west lincoln way park near 30th ave, and add other blank soccer fields there. also make the futsal arena look worn down and match the vibes and graphics. make all this look realistic and detailed")
- **D-227** his answers (all (U), locked):
  1. Railroad: wrecked freight trains to loot, climb and fight around. (Not chosen: a moving train, a handcar.)
  2. Country club: "rich raiders with a boss", members only, golf clothes, good loot; new clubhouse with real rooms, proper entrance road, pool, patio. The 18 holes stay playable.
  3. College: half and half - survivors hold one wing and need you to clear the other.
  4. The old futsal lot downtown becomes a cracked parking lot with weeds, wrecks and some loot. The arena itself moves to West Lincolnway Park, looks worn, plays as before.
  5. Tracks and parking lots come from OpenStreetMap (data/map/source/kearney_rail_parking.osm.json, tools/map_import/fetch_railways): three main tracks, sidings, spurs, real level crossings; 82 parking lots.
- **D-227 G** West Lincolnway Park, arena, old lot (choices of mine inside his picks; all can be changed in tools/places/lincolnway_plan.py):
  the arena stands between the car park and the picnic shelter, 105 m east of 30th Avenue, because two ball diamonds fill the ground right at the avenue; a sign at the drive, a banner and fairy lights lead there. Four blank soccer fields: two of 100 x 64 m, one 50 x 32, one 42 x 28.
  Field two has a crop duster in it, field four the camp of a team that waits for the second half. The match, its walls, sizes and keys are untouched; only the lamps are brighter (the turf is darker). The landmark keeps its name futsal_court, so the place stays discovered.
  No loose ball: the kickable things (D-153) have no ball yet, and he asked for one only if it exists. No safe zone at the arena, as before. Story: LOT 7 again (nine notes, data/lore/lincolnway.json).
- **D-227 D The Bricks** (downtown; his answers (U), locked): walk into Cunningham's Journal, Thunderhead Brewing, the Museum of Nebraska Art, a donut shop, a coffee roaster, a radio station besides library, Yanda's, Kearney Combat, ABC Drug; pawn shop and barber stay shut
  fronts. Bar raiders own downtown by night, scavengers by day (some trade). Kearney Combat: a fist-fight ladder for caps, bets, a champion's prize, saved per player. Mine (helper D):
  1. Brick streets are the same streets: data/map/main_street.json names the OSM ways, main_street.gd lays them in build_cells; brick is a switch of street_surface, not a new shader.
  2. 63 closed lots + 10 open houses are places of the D-224 kit, written by tools/places/bricks_plan.py from the National Register list (storeys, brick, cornices); a silent place per side of a block, each at its own height.
  3. Street furniture, market and barricades are six silent places too (plan key "street": no ground of their own), heights from tools/places/bricks/bed.json.
  4. Day / night: marker meta "when" (LairDirector) and "hours" of a person (ResidentNpc). No director of its own.
  5. The challenger can't die in the ring: the last blow leaves him on 1 health and he has lost. Both sides of a fight together always pay less than was put in.
  6. Daylight Donuts stands at 2120 Central (its real address is on 2nd Avenue); insides and the fronts of library, hall and garage are made up. Nobody real appears.
  7. The closed shops the bars drew beside themselves (annexes) are gone where the new houses stand.
- **D-227 J** the college (my choices inside pick 3, all (C)):
  - The real outline (OSM way 1023709520): front wings at 44 degrees to the streets, the long wing square to the map. Where they meet there is a three-cornered glass-roofed yard, "the elbow": the wall of lockers, desks and plate runs through it.
  - Materials as in the builder's own description of the real house (thin brick, charcoal concrete with a slate face, pale precast behind). No photo could be opened from the cloud; shapes of windows and roofs are mine.
  - Held wing = a safe zone, 10 people, peaceful. Lost wing = 32 enemies, hazards with two switches (gas tap in the yard, main in the plant room), a boss.
  - The boss is not another "switch the machines off": Old Flux, welding instructor, who welded the wing shut from the inside. Read his hood: down = hits barely count, he strikes an arc (do not look), lifts the hood to admire the seam = now.
  - Afterwards: the gate rolls open, the lost wing becomes a safe zone, Deke, Marisol and Odell move in, the store sells more, a workbench in the welding shop is free to use.
  - Uniques: The Final Grade (hammer, uses the fire axe's model) and Flux's Hood (helmet; also shields the eyes from the arc).
- **D-227 T** (railway; my choices inside point 1): the three mains share one profile (smoothed ground of the middle track + 0.2 m = `RailLine.height`), spurs have their own and meet at the switches. The ground is graded in the height field,
  not in finished cells. A rail is 8.5 cm high in the collider (17 cm to look at): low ramps, so feet, zombies and motorcycles get over it anywhere; crossings are flat. Ties and rails are real ones up to 105 / 250 m, beyond that the bed's shader
  paints them: one draw per cell. Everything on 9 m each side of a main track (4.6 m of a spur) goes, buildings only when nearer than 2.15 m to a track centre. Abandoned tracks: a low overgrown bed with some rotten ties, only where nothing stands.
  Six sites with 78 cars: coal drag (west of 30th Ave), car carriers with one boxcar in the canal, burned tank cars, the Fifth Avenue wreck (Lot 7, Suits), the yard (raiders "Section Gang", June Abbott's caboose), a grain train under Bunge's loadout.
  Story: conductor June Abbott pulled the emergency brake at 3:12 on the train that was to bring Lot 7 to every county seat along the river. That is why only Kearney is not crossed out (reg_lot7).
  Weeds on the ballast: thin, dusty, few (decay.json rail_weeds), after the first game pictures. The tracks pass under every overpass: their node "Rail" stays out of RoadRelay.onto_decks (V).
  Bunge's three sheds over the spur are open below 5.3 m now, its two hopper cars and the Co-op's one are the railway's models.
- **D-227 downtown** (user 06:28: "also have a separate agent start reworking downtown, buildings that aren't already downtown like the library, yandas, kearney combat, abc drug etc and brick roads make it unique and realistic"). His answers (U, locked):
  6. To walk into besides his four: Cunningham's Journal, Thunderhead Brewing, Museum of Nebraska Art, donut shop, coffee roaster, radio station. (Not picked: pawn shop, barber: shut fronts.)
  7. Downtown belongs to the bar raiders by night and to scavengers by day; the streets change with the time of day.
  8. Kearney Combat: a fist-fight ladder for caps, betting on yourself, a unique reward for the champion.
- **D-227 N** car parks and Collins Park (my calls, not the user's):
  1. A car park is a street surface, not a landmark: built from the map in build_cells, so a re-import makes it again. Where OSM has no outline, the ground round its parking aisles is the lot. 110 lots, 42 hectares, 11,700 places.
  2. Aisles inside a lot are no roads of their own any more: one surface, wheel tracks where the aisle runs. Lots nothing led to got a drive to the nearest road. One in seven is old concrete.
  3. Cars stand between the lines; 13 % (big lots) to 24 % (small ones) of the places are spots, about half of them get a car, at most 22 spots a cell. Cars at houses without a drive get a worn gravel track.
  4. Lots at landmarks that bring their own asphalt stay theirs; the ground of the other D-227 helpers is left out by rectangles in data/art/parking.json "others_ground".
  5. Collins Park: the diamond and the block are at their real place, everything else is my own layout from the real list (playground, splash pad, shelter, restrooms, concession stand, half a basketball court). Story: the day Bus 9 stopped here (links to the hotels' Marisol, the hospital's Dee Hatch, the Suits).
- **D-227 V** overpasses and bridges (my calls, not the user's):
  1. An overpass has a designed road (data/map/viaducts.json), at least 7 m over the rail and 4.8 m over roads, ramps 5-6 %, crest rounds of 90-130 m (a motorcycle at 40 m/s stays on the road).
  2. Ramps: walls with panels where houses or streets are near (2nd Ave both ends, 30th and M south, E 22nd west), grass banks where the elevation data shows them or the ground is open (30th and M north, Avenue H, Highway 10).
  3. E 20th St dips 0.9 m under Avenue H: the real bridge has only about 4.2 m there, without the dip the ramp to E 19th St would have been over 7 %.
  4. Foot ways that are drawn beside a viaduct in the map ARE its walkway now (30th Ave, Avenue M). The two I-80 ramps at Highway 10 are drawn as roads, else the overpass would end in the air.
  5. Small canal bridges: the elevation data has them filled in. The canal is cut open under them along the water, the road keeps its height.
  6. Under them: the Troll of 2nd Avenue (toll: one shopping cart), raiders' Weigh Station at Avenue M, track inspector Lorna Beck's garden at 30th. A box truck hangs over the rail at 2nd Avenue.
- **D-227 B** Kearney Country Club (the user's pick: rich raiders with a boss; everything below are MY calls inside it, open to change):
  1. The ground: steps instead of one plate (house and pool 28.6, car park 25.2, courts 21.05, the hill between as it is). The old plate made an 8 m cliff on the south side: that was why nobody got up there. The drive starts at the real bridge of 19th Avenue; the part of the OSM road that ran through the new house is replaced by our own.
  2. The house: 48 x 28 m, two storeys and a cellar, 37 rooms, brick and clapboard, veranda with a balcony on top. Four ways in: front door, terrace doors, kitchen yard, cellar hatch behind the house.
  3. The people: the real members left in good order on the first night (nothing criminal about the real club). The WAITING LIST moved in. Chairman Prescott Lyle Winthrop III is really Gary Lund, who ran a car wash and was no. 1 on the list for eleven years. All names made up.
  4. The fight "The Hearing": interview / vote / sudden death, 2,600 HP, golf-ball machine on the gallery that can be unplugged for 45 s.
  5. Guest pass: with it the members leave you alone on the ground floor and outside until somebody is hurt or seen where guests do not belong; forgotten 90 s after everybody has left.
  6. Quest `sq_club` "Guest of a Member" from Harriet Pell (79) at the bridge south of the gate: ledger, chairman, guest book, back to her. 350 caps and her ball. Rewards of the boss: the driver "Handicap" (unique), key to The Dues.
  7. The club is no longer a safe zone within its walls and drive (safe_zones.json "except"); the course still is, so golf goes on undisturbed.
  8. Holes 1, 2, 9, 10, 11 and 18 are mown; the others have gone dry and high. Lies of the golf game are unchanged.

- **D-227 F the known issues** (helper's calls):
  1. A boss always gets a body: he wakes before the ordinary ones, and when all 32 lair bodies are awake the ordinary enemy farthest from everybody (over 25 m) goes back to sleep for him.
  2. Disc golf: whose throw it is is worked out again in the moment of the throw, so somebody who went down or left holds nobody up.
  3. Set down on a part of the map that is not loaded (respawn, travel): the ground is there at once, houses and plants come within the next frames. Before, the game stood still until all was there.
  4. Futsal: a ball at another player's feet is drawn as the host has it, never as a free ball (it rolled away and jumped back). Nothing changed in rules, keys or feel.
  5. Shaders are not made on threads of our own (see FAILED); the start screen counts percent instead of files.
