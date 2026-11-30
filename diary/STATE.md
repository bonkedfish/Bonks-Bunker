# STATE

_Last updated: 2026-11-12 (disc golf)_

## Where we are
First playable slice: 1–6 players over WebRTC (lobby codes via our signaling server), first-person
movement (walk, sprint, jump, crouch with headroom check) on a gray-box test level, host-authoritative
with client prediction and remote interpolation. F3 perf overlay.
Verified: ENet version imported and ran clean on RTX 4060 / D3D12. WebRTC version: see below.

## Networking (D-009)
Tube addon (`addons/tube`) + WebRTC GDExtension (`addons/webrtc_native`) installed.
`scripts/net/net.gd` wraps TubeClient; config (app ID, trackers, STUN, TURN, timeouts) in `data/net/network.json`.
`server/` (old self-hosted signaling server) is unused — safe to delete.
Verified 2026-11-08: main scene loads clean with Tube; `tests/net_host_probe.tscn` created a lobby (a public tracker
accepted it, code issued, no 403/TLS errors on 4.7.2). Not yet verified: a second player joining.
Tube quirk handled: if all trackers fail during create, Tube never emits session_created; Net starts the session anyway (LAN-only).

## How to test co-op locally
Editor → Debug → Customize Run Instances → enable multiple instances, set 2. Run (F5).
Instance 1: Host → lobby code shows top right. Instance 2: type code → Join.
Online: friend runs the game, types the code. Nobody port-forwards.

## Combat slice (2026-11-08)
Pistol (slot 1) + bat (slot 2), lag-compensated hits, friendly fire 25%, mag/reload/reserve, arc melee,
health + downed/revive (E) / bleed-out / respawn (D-015), HUD status line, tracers, 3 training dummies.
Verified: `tests/combat_rules_test.tscn` 23/23 pass on your PC (incl. downed/revive timing); main scene loads clean.
Not yet verified by playing: shooting/swinging feel, hit markers, reload, friendly-fire downing, revive over network.

## Zombie slice (2026-11-08)
Shambler (D-016..D-020): pooled ×8 (cell cap), spawns out of sight / far away, wanders on runtime navmesh,
investigates noise (pistol 35 m, bat 3 m), chases on sight, telegraphed swipe (15 dmg), ignores downed players.
Verified: logic tests pass on your PC; `tests/zombie_smoke_test.tscn` hosts the real level → 8 spawn and
wander on the navmesh (see FAILED/notes for noise→chase result). Not yet verified by playing with 2 windows.

## Loot + inventory slice (2026-11-08)
D-021..D-027. 12 items, 5 loot tables, 5 containers in the yard (ammo crate, toolbox, kitchen cabinet,
fridge, junk pile with heavy junk for testing overweight). Inventory screen Tab/I; containers E; Take All R.
Pistol spare ammo = 9mm Rounds in inventory (start 36). Capacity 60; >60 slowed + no sprint; ≥75 barely moves.
Verified: 43/43 logic tests on your PC. Smoke test in the real level: you looted by hand during it (ammo 36→44,
+3 duct tape), the crate then reported empty and Take All on it changed nothing. Same run: noise → 3 zombies
INVESTIGATE (only those within 35 m) → 2 spotted the player → CHASE.

Host/Join now ignore extra presses while a session is starting or running (double-click showed an error).

## Neighborhood slice (2026-11-08) — Alpha map
Main scene is now the real block around 810 17th Ave (gray box moved to `scenes/test_yard.tscn`, dummies too).
Pipeline (re-runnable, on your PC): `tools/map_import/fetch_osm.tscn` (geocodes + downloads OSM, writes
center back into `data/map/import_config.json`) → `tools/map_import/build_cell.tscn` → `world/generated/neighborhood_17th_ave.scn`
(35 buildings merged into 1 mesh + 1 collider, roads, ground with bunker-stair hole, boundary walls, 40 zombie spawns).
Landmarks (`data/map/landmarks.json` → `scripts/world/landmark_loader.gd`): `world/landmarks/bonk_house.tscn`
(generic 14×11 m 1-story: living, kitchen, hall, 2 bedrooms, laundry; 4 loot containers) replaces OSM way
1056927162 (west side of 17th Ave, nearest the geocoded address — CONFIRM with user it's the right house);
`bonk_bunker.tscn` under the backyard (main room, bunks, storage, generator room; ramp+steps from hatch; 4 containers
incl. backyard junk pile; player spawns). Landmark boxes merge to a few meshes at load (static_mesh_merger.gd).
Navmesh baked at runtime from collision shapes (no GPU read-back warning anymore).
Verified (smoke test, real level): navmesh 1254 polys; host spawns standing in the bunker main room (y -4);
8 zombies spawn on neighborhood streets 60-230 m out and wander; bunker ammo crate refuses from spawn,
opens in reach, rolled 11 rounds, Take All 36→47. Not yet verified: walking the stair ramp up/down by hand.
Geocoder labelled the address "Riverside Mobile Home Court" — OSM houses there have no house numbers.
UPDATE (D-030): user sent a street photo of 810 17th Ave → confirmed the west-side house. bonk_house.tscn rebuilt
to the real exterior on the real L-shaped outline (3-car garage, stone, porch, gables, siding, white backyard fence
with gate on the garage side, driveway, sidewalk); interior = guessed ranch layout (office, entry, great room +
kitchen, hall, master, bath, laundry→garage, bedroom 2), 6 containers. Bunker moved to cell (-41.8, 0.4), inside
the fence. Cell rebuilt (hole moved). Verified loads clean, navmesh 1317 polys, spawn on bunker floor.
Generator scripts for landmark scenes live outside the project (Claude's scratchpad); the .tscn files are the source of truth now.

## Bonk slice (2026-11-08) — D-031..D-034
`scenes/bonk.tscn` (orange capsule + blue cap, nameplate) in main.tscn, starts beside the bunker spawns.
Host-only AI (`scripts/ai/bonk.gd` + pure `scripts/rules/companion_brain.gd`, numbers in `data/companions/bonk.json`):
follows the nearest player on the navmesh (walk >3.5 m, run >12 m, teleports behind them >60 m), 5 Hz sight check for
zombies, 0.5 s reaction then pistol every 0.6 s with spread (infinite reserve, reloads), bat inside 2 m. Never hurts
players. Downed like a player; gets himself up after 20 s (or a player revives him with E) at 60 HP.
Dialogue: own JSON (`data/dialogue/bonk.json`: barks per context + tree `bonk_talk`), validated by `scripts/data/dialogue_db.gd`.
E on Bonk → host `scripts/dialogue/dialogue_director.gd` runs the conversation; lines show as subtitles for every
player within 25 m, reply buttons only for the talker; Esc or walking away ends it. Barks: idle, combat, kills,
reload, downed, revived, a player downed, friendly fire.
Verified: 54/54 logic tests on your PC; smoke test in the real level: Bonk spawns 1.9 m from the host at 150 HP,
talk → first line + choices → choice 1 → reply → leave all work over the real RPCs.
Not yet verified by playing: Bonk fighting zombies, getting downed, 2-window conversation.
Fix 2026-11-08 (user: "glitching on objects, can't get out of the basement"): bunker table moved off the stair-foot
walkway, hatch curbs 0.3→0.6 m, navmesh agent_max_climb 0.5→0.25, Bonk repaths only when the leader moves >1 m.
`tests/bonk_follow_test.tscn` checks the ramp navmesh + path bunker→yard and logs "STUCK" with what he's touching.
Verified: path reaches the yard; Bonk followed up the stairs, through the yard, down again and into the house, no STUCK.
D-035 sidestep when a player walks into him; D-036 Fallout-style captions (scripts/ui/subtitle_ui.gd).
Verified: 60/60 logic tests; follow test walked the player straight at Bonk: he moved 2.3 m aside, closest 1.0 m
(contact 0.7), player walked 9.2 m through. Smoke: reply caption "You: …" shows first, then "Bonk" line + 2 options.
Not yet seen by eye: caption look on screen; sidestep inside the stairwell (should back out down/up the ramp).

## Saves (2026-11-09) — D-037
Menu: pick a world (or "+ New world" + name) before Host. `scripts/save/`: save_format.gd (pure shape/version/
migrate/check), save_store.gd (files, atomic write + .bak), player_identity.gd (per-install ID), save_director.gd
("Saves" node: open/start/apply/capture/autosave/F5/quit). Tuning `data/tuning/save.json`. HUD shows "Game saved".
Verified: 69/69 logic tests (9 save-format checks); `tests/save_test.tscn` real round trip: loot crate, move, hurt,
move Bonk → save → scramble → reload from disk → position, items, health, empty crate, unopened toolbox, Bonk all back.
Tests now host a throwaway "zz test" world and delete it. Two game windows on one PC share the install ID, so the
second window gets a separate guest character each session (by design, see D-037).
Not yet verified by hand: menu world list, autosave toast, client rejoin restoring their character.

## Next up (post-Alpha, user order 2026-11-09)
A. ~~Save/load~~  B. ~~Quality tiers + perf report~~  C. ~~Map streaming~~ (2 km square; UNK/downtown not inside yet)

## Quality tiers + perf (2026-11-09) — D-038
Autoloads `Graphics` (scripts/settings/graphics.gd, applies tiers to window + WorldEnvironment/Sun/cameras as they
appear) and `Perf` (scripts/perf/perf_monitor.gd, 1 s samples, budgets, host CSV). Pure tier pick: scripts/rules/
graphics_rules.gd. Esc → settings menu (scripts/ui/settings_menu.gd). F3 overlay now a RichTextLabel fed by Perf.
Verified: 74/74 logic tests; real level on your RTX 4060: auto → High (scale 1.0, MSAA 2x, SSAO, far 1000, shadows);
switching to Low applied scale 0.67, FXAA, far 250, no shadows, 60 FPS cap, then back. Bunker spawn: 5.6 ms/frame
(~178 FPS), 83-87 draw calls, 206 MB VRAM. CSV log written while hosting (not offline).
Not yet seen by eye: Esc menu, red over-budget values.

## Map streaming (DONE 2026-11-09) — D-039
Code written + pushed: tools/map_import/{tiff_reader,fetch_elevation,build_cells}.gd(+.tscn), scripts/world/
{height_field,cell_grid,world_streamer}.gd, landmark_loader (y from index), zombie_director (pool_size 24,
cell_cap 4 per cell, spawn only in cells near players, despawn in unloaded cells), main.tscn (World streamer
replaces Neighborhood + runtime Navigation bake), data/map/{import_config,landmarks (house terrain_pad),streaming}.json.
Pure tests 88/88 (cell grid, height field + pads, TIFF plain/deflate/float-predictor).
Pipeline run order on the PC: fetch_osm.tscn (2.2 km Overpass, slow) -> fetch_elevation.tscn (USGS 3DEP
exportImage, uncompressed F32 TIFF) -> build_cells.tscn (64 cells + shells + navmesh + index.json) ->
tests/streaming_test.tscn, then smoke/save tests (they need the cells; main.tscn has no ground without them).
Landmarks stay resident (not streamed) so container/sync node paths match on all peers; generated cells hold
no networked nodes, so each peer streams on its own (host: around all players + Bonk; client: own player).
Pipeline ran on the PC 2026-11-09: OSM 237 buildings / 273 highway ways (OSM is sparse here — most Kearney houses
aren't mapped); USGS 550x550 px, 650.7–662.8 m, map centre 655.4 m; build_cells 77.7 s: 212 buildings, 1116 zombie
spawns, 26316 navmesh polys, landmark lot y 0.067. Verified (tests/streaming_test.tscn): spawn on terrain, 9–12 near
cells + 64 shells, 5.6 ms/frame, 178 draw calls, 229 MB VRAM; teleport 800 m east -> new cells loaded, old freed,
worst frame while streaming 11.6 ms (budget 16.7), zombies only in new cells (≤1/cell), 47 m nav path reaches target;
back at bunker worst 9.0 ms. Save test 11/11 on the new terrain.
Buildings (D-040, 2026-11-09): Microsoft footprints (fetch_buildings.tscn, 1148 kept, 857 with heights, 3 MB) fill
gaps where OSM has no building; OSM wins on overlap, landmarks excluded. build_cells 63.9 s: 212 OSM + 801 Microsoft
buildings (203 dupes of OSM, 1 at landmarks), 50137 navmesh polys. Navmesh cell-border gap found + fixed (FAILED.md).
Streaming test after rebake: 5.6 ms/frame, 108-183 draw calls, 167-210k prims, 229 MB VRAM, worst streaming frame
9.5 ms; nav paths now cross cell borders (bunker -> street 20 pts, 0.0 m off; east 0.0 m off).
Realism phase 1 (D-042, 2026-11-09): user approved 5 Poly Haven CC0 textures (34 MB, md5-checked, imported as
VRAM-compressed + mipmaps). build_cells now gives each building a class/look (data/art/building_looks.json), gable
roofs on near-rectangular sheds/houses, flat roofs elsewhere, photo-textured walls with procedural windows
(shaders/building_wall.gdshader). Rebuilt OK (64.5 s). tests/look_test.tscn saves screenshots to tests/_look/.
Siding recolored (recolor 0.8, paint colors in data) — look_test confirms gray lap siding, windows, gables.
look_test perf: 5.7-6.0 ms frame, 105-181 draw calls, 305 MB VRAM (+76 MB textures); one-off worst-frame spikes
(22-145 ms) during camera jumps, not investigated (suspect first-use shader compile). PHASE 1 DONE.
Phase 2 (D-043, 2026-11-09): 5 more textures downloaded (44 MB; fetch_textures now skips ones already on disk).
build_cells: textured dry-grass ground (shaders/ground.gdshader), Street_<surface> meshes (asphalt/concrete/gravel/
sidewalk by OSM surface tag; alleys gravel, driveways concrete), worn centre/lane lines, curbs + 1.5 m sidewalks with a
2 m grass parkway along residential/tertiary/secondary streets, all stopping at intersections (no corner ramps yet);
shingle texture on pitched roofs. Rebuilt OK (64.7 s, 234 road ways). look_test: ground/sidewalks/curbs read well;
asphalt looks dark brown in the fog (tint in data/art/streets.json if wanted). Tier was LOW (user's saved choice):
51-88 draw calls, 263 MB VRAM, 16.7 ms vsync idle, ~21 ms while capturing WITH THE EDITOR OPEN (not a clean number).
Trees (2026-11-09): user approved 6 Poly Haven models (38 MB, tools/assets/fetch_models.tscn; textures capped at 1K
to save VRAM). build_cells places ~30k plants: street trees in the grass strip, yard trees + foundation bushes per
house, grass clumps/stumps/fallen trunks scattered (data/art/vegetation.json); 30% of trees bare. Trees/stumps/trunks
have colliders (navmesh goes around them). streaming_test (LOW tier, editor open): 16.7 ms vsync-capped, 106-129 draw
calls, 99-103k prims, 357-376 MB VRAM, worst streaming frame 35.8 ms, nav paths 0.0 m off. PHASE 2 DONE.
Known: generated trees are stylized low-poly (vertex colour), no trees in far shells (pop-in at the near-cell edge),
no curb ramps/corner sidewalks, asphalt reads dark brown in fog. Phase 3 next: clutter + atmosphere.
Phase 3 (D-044, 2026-11-09): 13 Poly Haven models (130.7 MB, textures at 1K). build_cells places ~1,900 clutter props
from data/art/clutter.json via a second VegetationBuilder (now generic: "nodes" regexes merge parts of modular glTF
sets, auto box/cylinder colliders from the mesh bounds): power poles (alleys + streets), lamps on bigger streets,
hydrants at corners, utility boxes, barrier checkpoints, generated low-poly wreck cars (CarMesh: sedan/pickup/SUV,
faded/rusty/burned) + tarp cars at curbs and in the street, trash cans/bags by the curb, yard + alley junk,
chain-link fence runs on alleys (one collider per run). Atmosphere node (scripts/world/atmosphere.gd +
data/art/atmosphere.json): warmer sun, sky gradient, height + distance fog, filmic tonemap, softer shadows.
streaming_test (LOW, editor open): 16.7 ms vsync-capped, 79-105 draw calls (look_test up to 174), 413-471 MB VRAM,
worst streaming frame 25.0 ms, nav paths 0.0 m off. PHASE 3 DONE. Known: VRAM up ~95 MB (imported models keep full
vertex buffers; only index LODs are reduced), wreck cars are stylized boxes, no power lines between poles.
Next (roadmap): phase 4 characters (D-045) — user downloaded the kit by hand (Drive quota blocked the tool):
14 self-contained glTFs in assets/characters/zombie_apocalypse_kit/glTF/ (one skin each, embedded textures).
Zombie clips: Crawl Death HitReact Idle Idle_Attack Jump* No Punch Run Run_Arms Run_Attack Walk Wave Yes.
Survivor clips: Death Duck HitReact Idle Idle_Gun Jump* No Punch Run Run_Gun Run_Slash Run_Stab Slash Stab Walk
Walk_Gun Wave Yes.
ZOMBIES DONE (2026-11-09): scripts/visual/character_animator.gd (CharacterAnimator, models by ID in
data/art/character_models.json) replaces the capsule Body in scenes/zombie.tscn; enemies.json "models" lists the 4
zombie types, picked per pool slot. Clip from measured speed (walk/run speed-scaled), net_attacking -> Punch,
health drop -> HitReact, dead -> Death (corpse now visible until it despawns). Far (>35 m) zombies animate at 10 Hz.
tests/zombie_look_test.tscn: all 4 load, face the camera, switch idle/walk/attack/death correctly; 100-110 draw
calls, 479 MB VRAM, 60 fps (LOW). PLAYERS + BONK DONE (2026-11-09): capsules replaced by CharacterAnimator survivors (data/art/character_models.json:
player_models Lis/Sam/Shaun picked by peer id until character creation; Bonk = survivor_matt via bonk.json "model").
Other players: gun clips when slot 0, weapon mesh per slot (weapons_by_slot), Duck when crouched, Death pose when
downed/dead (old rotate/scale capsule hacks removed). Local player: Viewmodel/Arms = same model in first-person mode
(fp_offset, head/legs/feet bones shrunk, no shadows), slash clip on melee swing, old box gun/bat hidden (Muzzle kept
for tracers). tests/character_look_test.tscn screenshots. KNOWN: first-person view only shows the weapon from behind
at the bottom of the screen, arms barely visible (Quaternius proportions: short arms, big head) — needs hand-tuning
of fp_offset in the editor or a dedicated FP arms asset. Remote players don't play an attack clip (no fire flag is
replicated). VRAM ~500 MB.
Known: Godot warns "navigation region synchronization had N edge errors" (overlapping edges where tile borders meet);
paths still work. UNK (~2 km N) and downtown (~2.5 km NE) are OUTSIDE the 2 km square — needs a bigger/offset grid.

## Next up (Alpha order)
1. ~~Networked gray box + FP controller~~
2. ~~Transport: WebRTC + Tube signaling~~ — remaining: optional TURN relay for strict NATs (open decision)
3. ~~One hitscan gun + one melee, host-validated damage, health~~ (needs a play test)
4. ~~One zombie type (host AI, navmesh), pooled, per-cell cap~~ (needs a play test)
5. ~~Loot containers + weight inventory (data-driven by string ID)~~ (needs a play test). No item use/drop yet.
6. ~~Bonk's house / bunker / 17th Ave blockout~~ (OSM pipeline; needs a play test)
7. ~~Bonk follows group + dialogue~~ (needs a play test) → Alpha feature-complete

## Known gaps
- Public trackers can be flaky (5 configured)
- No TURN relay: players behind symmetric NATs can't connect yet
- Remote interpolation uses packet arrival time (jitter shows on bad connections)
- Host sees remote players move in packet-sized steps (no host-side smoothing yet)
- Exports: `data/*.json` must be added to export include filter
- No quality tiers yet
- Client can show 1–2 phantom tracers when the mag empties (ammo count lags by ping); host never fires them
- Other players don't see your viewmodel or a third-person swing (no character model yet)
- Downed players are shown as a lying capsule; no crawl, no downed pistol

## Survival + items (D-046, started 2026-11-09)
STAGE 1 DONE (needs + timed use): data/tuning/survival.json + scripts/rules/survival_rules.gd (pure);
Player children "Needs" (PlayerNeeds: host drains, empty meter = 0.5 HP/s with attacker -1, low = no sprint) and
"ItemUse" (H quick heal, G eat/drink, inventory Use button; host-validated timer, cancelled by moving >1 m/s or a
hit, heal halved while a meter is low). items.json "use" blocks on bandage/painkillers/beans/water. HUD line
"HP / FOOD / WATER" + "Using X 40%". Saves store needs (optional field, old saves load full). Respawn floors needs
at 50. tests/survival_test.tscn: 8/8 PASS.
NEXT: stage 2 world drops/pickups (Drop button, saved, per-cell cap), stage 3 bunker workbench + recipes.

## Yanney Park + water (D-047, started 2026-11-09) — survival stages 2/3 paused
OSM re-fetched with water/waterway/leisure/grass (kearney_2km.osm.json). Local coords (x east, z south, m from
810 17th Ave): Tailrace canal way 334903861 x -106..-66 (N-S, ~80 m W of the house) + Tailrace Trail; park polygon
way 150846440 x -485..-75 z -283..623; Yanney Park Lake way 150636879 x -420..-124 z -105..456; tower way 421567213
at (-327, 40); Environment Resource Center (-346, 206); Peterson Senior Center (-231, -85); Splashground
(-383, 256); park entrance road from W 11th (z -289) at x -245 to a loop at (-290, -110); Yanney Ave x -480.
Gardens + pavilion (not in OSM): NW corner, x ~-470..-260, z ~-280..-70, pavilion near 11th St (satellite).
Platte north channel z ~490..700. Plan: (A) water pipeline: lakes/waterways carve terrain, water surface + swim
volumes, lake bed on its own collision layer so the navmesh skips it; swim movement. (B) Yanney landmark scene:
tower (climbable), pavilion, gardens layout, amphitheater, marina/boathouse, splashground, overgrown dressing.
STAGE A DONE (2026-11-09): tools/map_import/water_builder.gd (WaterBuilder) + data/map/water.json +
shaders/water.gdshader. 11 water bodies carved on the 4 m terrain lattice (lakes: flat surface 0.35 m under the
lowest shore point, bed sloping to 3.5 m; waterways: surface = centre-line ground - 0.9 m, rounded channel; Platte
by name override 45 m/1.6 m; never within 2 m of a drivable road). Bed collider = WaterBed body on layer 16, water
surface collider layer 32 (mask 0); navmesh parse mask excludes 16+32; player/zombie/Bonk mask 3 -> 19.
Player swims (MovementRules.water_mode/swim_velocity, tuning in player_movement.json): wade >0.5 m x0.6 no
sprint, swim >1.2 m floats feet 1.4 m down, Space up / Ctrl down, no firing. tests/water_look_test.tscn: lake
centre depth 3.5 m, canal ~2 m, player floats eye 0.28 m above water in lake + canal. Perf: unchanged (draw calls
87-262 high tier, frame 5.6 ms). Next: stage B (Yanney landmark scene).
STAGE B DONE (2026-11-09): tools/landmarks/ (LandmarkKit + yanney_tower/gardens/amphitheater/erc/splashground +
build_yanney_park.tscn) generates 5 landmark scenes world/landmarks/yanney_*.scn from data/landmarks/yanney_park.json
(one merged mesh per material, box/trimesh collision) + data/landmarks/yanney_plants.json (327 trees/shrubs/grass,
planted by build_cells via the landmark's "plants_file"). Registered in data/map/landmarks.json with terrain pads.
Order to regenerate: build_yanney_park.tscn, then build_cells.tscn. tests/yanney_look_test.tscn: screenshots +
scripted climb of the tower (reached the deck, 21.0 m, in 24.7 s). Perf (high tier): draw calls 51-253, frame
5.6 ms, VRAM ~656-669 MB (+~80 MB), one 144 ms hitch while turning on the tower deck (streaming many cells in view
from height?) - watch it. Known rough spots: footway strips render dark; flower clumps blocky up close; band shell
plain; ERC/pavilion solid-ish (pavilion enterable, ERC not). Next: user review, then survival stage 2 (drops).
POLISH + PERF PASS (2026-11-09): tests/hitch_test.tscn (10 m/s run across the park, 360 spin on the tower deck):
no frame over 25 ms, no cell add/blocking load over 12 ms -> the earlier 144 ms spike was a one-time shader compile
(cached), not streaming. WorldStreamer now prints + keeps slow_events for any cell add/blocking load > slow_ms
(streaming.json). Far shells now have low-poly trees (6-sided double cones in the shell mesh, no extra draws).
Street strips wound clockwise (were back faces); concrete_slab texture is very dark (avg 79/67/53), so concrete +
sidewalk tints raised in streets.json and the Yanney "path" colour -> paths read as concrete. Flower beds use
shaders/wild_flowers.gdshader (stems + petal heads cut from each quad). Band shell is a quarter-dome with a rust rim.
Perf high tier: draw calls 171-249, frame 5.5-5.6 ms, VRAM ~664 MB. Climb test still reaches the deck (21.0 m).
Next (user's earlier list): survival stage 2 (drops/pickups).
SURVIVAL STAGE 2 DONE (2026-11-09, D-046): world drops. Inventory Drop / Drop All -> WorldDrops ("Drops" node in
main.tscn, scripts/inventory/world_drops.gd) host validates (alive, owns it), removes from the inventory, puts a
pickup ~1.1 m in front (scattered 0.35 m) on the ground; per-cell cap 20 (oldest removed, DropRules.over_cap);
anyone takes it with E ("E  Take X" on the HUD, host checks reach). Pickups = pooled small coloured boxes by
category on layer 4 (interactables), no collision with movement, no shadows. Spawns/removes go to every peer by
reliable RPC; joining peers get the full list. Saved as world "drops" [[item, count, x, y, z]] oldest first
(optional key, no version bump; SaveFormat.drops_of cleans it). Tuning data/tuning/drops.json.
tests/drops_test.tscn 11/11 PASS (drop one/stack, refusing unowned, cap, pickup, out-of-reach refused, save
round trip); save_test still ALL PASS. Not yet tried with a real second client. Next: stage 3 bunker workbench.
SURVIVAL STAGE 3 DONE (2026-11-09, D-046): Workbench in Bonk's bunker (scenes/workbench.tscn, replaces the old
table at the same spot/footprint, so the navmesh is unchanged). E -> "E  Use Workbench" -> CraftingUI lists every
recipe (makes / needs have-need, short items red); Craft is instant; host checks alive + in reach + ingredients,
takes them, gives the result. Recipes are data: data/crafting/recipes.json via RecipeDB (validated against
items.json); pure CraftingRules.missing/can_craft. Starter recipes (placeholders, edit freely): Patch-up Bandage
(1 duct tape), Hand-load 9mm x10 (2 scrap), Break Down Wrench (-> 2 scrap), Strip Car Battery (-> 3 scrap),
Make a Baseball Bat (3 scrap + 1 tape). tests/crafting_test.tscn 9/9 PASS. Survival D-046 complete.
NOTE: test spots must be on the room side of the bench - it backs onto the bunker's south wall (inner face z 5.0).
TWO-PLAYER CHECK (2026-11-09): tests/coop_test.tscn hosts, then launches a 2nd game process
(OS.create_process, same scene, --role=client --code=XXXXX) that joins through the real Tube/WebRTC lobby; host
drives steps by RPC, both sides report. 19/19 PASS: lobby 0.5 s, join + body 3.0 s; client sees host, Bonk,
zombies and a drop made before it joined; client prediction moved 7.2 m and host agreed; client's copy of the
host 0.00 m off (standing still); timed bandage over the network (HP 50->75); drop + pickup both ways;
crafting at the workbench after a host-side teleport (client reconciled); firing host-confirmed (mag 12->11);
swimming in Yanney lake (mode SWIM both sides, eyes 0.28 m above water); client leaves cleanly; save keeps host +
guest characters. Screenshots tests/_look/coop_client_*.png. Same PC + LAN broadcast only: a real internet
connection (STUN/NAT) still untested; no TURN relay yet. Also: main.gd no longer recaptures the mouse while the
crafting window is open.
BIGGER MAP + PLAYER MAP DONE (2026-11-09, D-048): import config "area" = 30 x 20 cells (x -1280..6400,
z -2816..2304; CellGrid.from_config / area_rect). Fetched for the new box: kearney_landmarks.osm.json (4.0 MB),
kearney_landmarks_elevation.tif (15.1 MB, 2580x1330, server-confirmed extent - see FAILED), msbuildings (2.2 MB).
build_cells now builds 3 rows at a time + 1 context row each side (never saved) and frees each batch: 600 cells
in ~14 min, 1.93 GB on disk (3.2 MB/cell avg, 6.0 max), 7530 buildings, 258k plants, 12.3k zombie spawns, 779k
navmesh polys, 80 water bodies. Landmark heights: house 0.071, tower 3.356 (on its mound again).
In-game map: tools/map_import/build_world_map.tscn renders parks/water/rivers/9024 buildings/2140 roads at 2 m/px
(3840x2560) in a SubViewport -> world/generated/map/world_map.res (1.1 MB lossless) + world_map.json (area,
labels). Look + labels in data/map/world_map.json. WorldMapUI (M, scripts/ui/world_map_ui.gd): wheel zoom about
cursor, drag pan, centred on you; arrow for you, P2.. for teammates, Bonk; major labels always, minor when zoomed
in. tests/big_map_test.tscn: UNK / downtown / Archway area / east edge all stream in, 5.6 ms frames, 128-409 draw
calls, VRAM 584-825 MB (downtown highest); teleport-only blocking loads 20-35 ms. Map open: 5.8 ms.
Pipeline order now: fetch_osm -> fetch_elevation -> fetch_buildings -> build_yanney_park -> build_cells ->
build_world_map. NOTE: the Archway landmark itself isn't modelled yet (just the real I-80/roads there).
ARCHWAY + EVAN (2026-11-09, D-049) DONE: tools/landmarks/build_archway.tscn (archway.gd, data
data/landmarks/archway.json) -> world/landmarks/archway.scn: 26 meshes, 4.8k tris, 74 collision shapes (incl. step-free door ramp). Cells + world map rebuilt (archway ground y -6.5). Placed by
landmarks.json "archway" at the span middle (map x 5495.5 z 1405; replaces OSM way 140213931, exclusion 95 m, no
terrain pad so I-80 stays). Span 19.8 x 80 m, deck floor 9 m up, between a north tower (east-face lobby door,
switchback stairs) and a south tower (Evan's camp); brick + stone towers, copper roofs, bronze eagles, "THE
ARCHWAY" signs, visitor centre (closed) by the parking lot. Rooms: wagon trail, buffalo/Pony Express + jerky
smoker, 1950s diner with broken overlook window, gift shop (raccoon). 25 loot containers (new tables
archway_exhibit / archway_gift_shop / archway_diner / evan_stash), 7 shadowless omni lights.
Evan "Jerkin'" Jenkins: ResidentNpc (scripts/ai/resident_npc.gd, data/npcs/evan.json, survivor_shaun + tinfoil
hat at hat_y): never fights, can't be hurt, greets / idle-barks, faces you. Dialogue data/dialogue/evan.json: jerky
(gives 2 new item evans_jerky), raccoon/Gary/bridge-soup rambling, trades (1 duct tape -> 15 ammo, 3 scrap ->
painkillers, repeatable), 5 survival tips that are real hints. Dialogue system generalised: request_talk(npc_path),
NPCs give display_name/dialogue_tree/def; DialogueDB merges FILES; node "give" (+give_every_time) and choice
"cost"/"cost_fail". Gifts reset per session (not saved).
Pipeline order: ... -> build_yanney_park -> build_archway -> build_cells -> build_world_map.
tests/archway_test.tscn 0 failures: walks in the lobby door, up the stairs, through all 4 rooms to Evan (37 s,
ends on the 9 m deck), jerky gift +2, trade fails without tape, tape -> +15 ammo, talk ends, container rolls.
Perf at Evan: 5.6 ms frames, 181-317 draw calls, VRAM 534-540 MB. Shots tests/_look/archway_*.png.
Known: hat_y set to 1.7 by eye after the 1.9 test shot (not re-shot). Exterior rendering is blocky (box towers,
no windows); span clearance over I-80 is lower than the real one where the terrain rises at the towers.
ALPHA BUILD (2026-11-09): tools/export/export_alpha.tscn runs the editor headless --export-release
"Bonks_Bunker_Alpha1" -> C:/Users/Fishb/BonksAlpha/ (BonksGame.exe 104 MB, BonksGame.pck 2045 MB,
libwebrtc_native...template_release.x86_64.dll 3.9 MB) and zips it to C:/Users/Fishb/BonksAlpha.zip (2006 MB),
~3 min total. Preset now includes *.json and excludes tests/tools/data/map/source/diary/server.
tools/export/smoke_alpha.tscn launched the exported exe for 600 frames: exit 0, no extension errors (only the
usual forced-quit sync warnings). The headless export logs a harmless "can't open debug webrtc dll" when a game
instance is running at the same time. Real-internet join still untested (no TURN).
FIRST ALPHA FEEDBACK (2026-11-09): online co-op worked between two PCs. Bug: "two Bonks on one screen" - could not
reproduce on one PC (coop_test step 10 added: client sees exactly 1 Bonk at the host's Bonk position after the host
teleports him - PASS). Fix anyway by construction (D-050): Bonk no longer a static main.tscn node; host spawns him
via NpcSpawner at session start, clients only get the replicated one; freed on session end. Evan rewritten (D-051):
trader + government-conspiracy lore, tips removed, 5 repeatable dialogue trades. Needs a new alpha build + a
real two-PC retest to confirm the Bonk fix.
CHILLERS + CHEMS (2026-11-09, D-052/D-053) - built, cells rebuilding, test pending: effects system
(data/effects/effects.json, EffectRules, ActiveEffects "Effects" on Player + synced net_effects, Health.damage_mult,
Needs.drain_mult, ItemUse "effect", HUD effect list, Chems inventory tab); 5 chem items; chiller_stash loot table.
tools/landmarks/build_chillers_hq.tscn -> world/landmarks/chillers_hq.scn (27 meshes, 6.2k tris, 223 shapes):
union with walkable ground floor, grow room (emissive grow lights - LandmarkKit materials now take "emission"),
throne room (ramp up the dais), camp (tents, bonfire, van). 12 loot containers; Meekachu + 3 Chillers
(ResidentNpc: hat now optional via hat_color, new "smoke" wisp). Dialogue data/dialogue/meekachu.json (FILES).
MAIN QUEST + KEARNEY HIGH (2026-11-09, D-054/D-055): an earlier run of this request was interrupted after writing
the quest system, quest book, lairs/bosses, Kearney High builder and quest dialogue locally (only the re-fetched,
widened map sources had reached the PC). Resumed: added missing NPC data (hunter, wren, wren_home, gus; Skyler/
Patches quest trees; Gus + Wren-at-home in chillers_hq.json), school.json in DialogueDB.FILES, wren_free flag,
Hunter boss model -> survivor_shaun (not Bonk's Matt), KHS world-map label, zombie.gd Vector3 inference fix.
world/landmarks/kearney_high.scn: 20 meshes, 10.1k tris, 325 shapes. Cells rebuilding for the 32 x 20 area.
NOTE: after adding a script with a new class_name, run tools/refresh_classes.tscn (headless --import) before
running scenes from the command line, or they fail with "Identifier not declared".
Cells rebuilt for 32 x 20 (kearney_high ground 2.14). tests/khs_quest_test.tscn 0 failures: Act 1 starts, mq1/mq2
complete with rewards, reach KHS ticks, lair enemies wake (3 near gym, 11-12 in the north hall), Wren -> mq_wren,
Hunter talk -> fight (NPC hides, boss + guards spawn), Hunter + guards did 20 HP in 2 s, enrage at 50%, boss flag,
keycard drop -> pickup -> Detention done -> Acknowledged active, Wren freed and walks home, quest book on J.
Perf in the school: 5.6 ms frames, 148-257 draw calls, VRAM ~730 MB. Boss bar hides while the quest book is open.
Known: lobby + gym interiors are dark and bare; toasts queue (5 s each) so a burst of quest news lags; if every
player goes down near a boss it sleeps and comes back at full health.
BONK BARKS + FILLER LOOT + MEEPO + NEW MODELS (2026-11-09, D-056/D-057/D-058) - built + pushed, tests pending:
Bonk: 27 idle barks + context barks (landmark arrivals once each, bosses within 30 m, players riding/high) and a
deeper "Let's just talk" tree (bonk.json; bonk.gd _context_barks). Meepo: "meepo" gear item from the bunker's
MeepoDock (group meepo_chargers), B rides (MeepoRider "Meepo" player child, MeepoRules pure, data/tuning/meepo.json),
11 m/s, battery drains rolling / recharges near the dock, no firing, >=15 dmg knocks you off, HUD shows battery.
Models: Quaternius UBC male/female + UAL anims unpacked into assets/characters/{ubc,ual}; 6 new player models
(ubc_* in character_models.json) dressed by shaders/outfit.gdshader (bone-region colours) + hair + hand props;
first-person arms use fp_model. Filler loot: tools/landmarks/build_pois.tscn (+ poi_building.gd) built 14 small
POIs (diners, gas station, pharmacy/vet, stores, garage, offices) from tagged OSM buildings -> world/landmarks/
poi_NN.scn + data/map/pois.json (merged into landmarks by landmark_loader + build_cells); build_cells now writes
LootSpots (invisible streamed LootContainers, layer 8 only, no Sync) on curb cars, trash cans, porch packages and
yard barrels/boxes, <=40 per cell; streamed spots save/restore their contents through SaveDirector.world on
cell load/unload (host). New loot tables poi_*, porch, trash, car_trunk. Cells rebuilding.
PAUSED by user (2026-11-09 23:42). Done: POIs built (14), cells + world map rebuilt (640 cells, POI heights in
index), tests/filler_loot_test.tscn 0 failures (14/14 POIs placed, POI + loot-spot open/take, spot contents survive
cell unload/reload; perf at Perkins 5.6 ms, 357 draw calls, VRAM 910 MB). POI interiors are dark (one dim light).
NEXT: run tests/meepo_test.tscn (was stopped mid-run, no result), tests/ubc_look_test.tscn, khs + coop
regressions, then export a new alpha (tools/export/export_alpha.tscn + smoke_alpha). Harmless noise: enemies.json
schema warns on unknown keys (scale, tint, boss, ranged...) - schema never updated for D-055 fields.
RESUMED + FINISHED (2026-11-10): meepo_test 0 failures after fixing the battery (see FAILED), riding 9.6 vs walking
4.3 m/s. ubc pistol prop now rot_deg [0,90,90] (grip down, barrel forward; side close-ups ubc_cand_*.png).
khs_quest_test 0 failures, coop_test PASS (0 failed). New alpha exported: C:/Users/Fishb/BonksAlpha.zip 2160 MB
(pck 2201 MB, up from 2045 - new models + POIs); smoke run exit 0 with the usual forced-quit sync noise only.
DOWNTOWN BARS + RAIDERS (2026-11-10, D-059..D-062) - built + pushed, cells rebuilding, tests pending:
Raider faction on the enemy body (zombie.gd team from "faction"; perceives players + other-faction bodies);
EnemyDB now ignores optional keys in validation (no more unknown-key warnings). Enemies raider_gunner (ranged,
armed), raider_brute (bat via weapon_slot 1, melee), boss copperhead (Pit under Copperfields, enrages at 50%,
drops). Models raider_gunner_m / raider_scout_f / raider_brute_m / raider_brute_f / raider_boss: UBC bodies +
outfit + primitive "gear" props (bone axes measured with tools/assets/bone_axes.tscn: Head/spine/pelvis axes =
model axes, upperarm_l +X down +Y outward; model faces +Z, metres). Bars built by
tools/landmarks/build_downtown_bars.tscn (Copperfields 37 meshes/10k tris, Brix 26/4.7k, The Other Side 30/4.2k,
Gillie's 30/6k). Side quest sq_last_call (auto start). Test: tests/downtown_test.tscn.
DOWNTOWN DONE (2026-11-10): after the exclusion fix (see FAILED) downtown_test 0 failures (bars placed, interiors
clear, raider vs zombie fight, kills_raider counted, Copperhead spawn/enrage/death/drops, Last Call reward,
strongbox), perf at the 21st St camp 5.6 ms, 589 draw calls, VRAM 1330 MB, 8 lair bodies active. coop_test PASS,
khs_quest_test 0 failures. Alpha exported: C:/Users/Fishb/BonksAlpha.zip 2166 MB; smoke exit 0.
Bar positions are estimates from the addresses (Brix and The Other Side least certain) - user to confirm.
START SCREEN + FIXES (2026-11-10, D-063..D-065): StartMenu (scripts/ui/start_menu.gd on $UI/Menu, built in code):
BONK'S BUNKER, Singleplayer (Net.start_offline: OfflineMultiplayerPeer, no Tube), Multiplayer (host/join by code),
Settings (shared SettingsMenu), Controls (from the InputMap), Quit; WorldPicker gained Delete + confirm. main.gd keeps
world_picker / code_field / status_label as getters (tests unchanged). Loot window: Take 1 / Take Stack / Take All,
selection kept between updates. Quest book: tick/untick any active quests (main quests tracked unless unticked),
HUD lists up to 3, map draws a diamond per tracked quest; tracker hidden while the book is open. Meepo: 13 m/s,
drain 0.055/s (~30 min), instant recharge, idle arms/body while riding (no walk bob). World map labels for the four
bars (size "poi": red marker). Tests: menu_test 0 failures, meepo_test 0, coop_test PASS.
HUD ICONS + MINIMAP + PAUSE (2026-11-10, D-066..D-068): StatusBar (scripts/ui/status_bar.gd) draws icon chips
(HudIcons, vector icons in code) for HP/food/water/Meepo, effects on a row above; the old Health label is hidden.
Minimap (scripts/ui/minimap.gd, child of HUD) top-left, rotates with yaw, 360 m across, labels/POIs, Bonk,
teammates, tracked-quest diamonds pinned to the edge; hidden under full-screen windows. F3 perf overlay moved
bottom-right. PauseMenu (scripts/ui/pause_menu.gd, added under $UI by Main): Esc; solo pauses the tree; Save & Quit
-> Net.leave_to_menu swaps Main for a fresh copy (not reload_current_scene, so it also works under tests);
SettingsMenu now only opens on Esc from the start screen. ControlsList shared by start + pause. Meepo cruise 15 m/s,
sprint boost 20 m/s at 3x drain (boost when speed > ride_speed + 0.5). Tests: hud_pause_test 0, meepo_test 0
(13.1 cruise / 17.4 boost avg over 2 s), menu_test 0, chillers_test 0, coop_test PASS.
DISC GOLF (2026-11-12, D-069): Centennial Park DGC, 9 holes par 27 (UDisc lengths exactly; spots traced from the
user's UDisc screenshot, tees on the white pads, baskets at the "Main" icons). E at the course box (by hole 1 tee)
starts a round for everyone within 40 m and hands out Wasteland Driver / Prairie Midrange / Bunker Putter. 3 = disc
out / next disc, hold LMB charge, release throw, RMB cancel, Z/X or wheel tilt, F backhand/forehand, Q scorecard.
Host simulates the whole flight at throw time (60 Hz, physics rays for ground/walls/trunks, crown hits from the
planted trees, basket rules) and sends the path; lie = landing spot, max 8 a hole, 60 m outside the park = out.
Rewards dg_finish / dg_par / dg_ace (Golden Ace Disc); world best in quest flag dg_best_centennial.
Zombies cleared from / not spawned in the park during a round. 265 course trees traced from the satellite image.
Flight: driver 115 m, mid 79 m, putter 54 m at full power on flat ground; fade only once a disc has slowed to 85% of
its launch speed, so putts fly straight. HUD power mark = power that reaches the chains (1 m up).
Cells + world map rebuilt with the course (356 trees around the course incl. street/yard trees; map label added).
Host gathers the course trees once at round start (~75 ms) and again only if a course cell reloads; each throw
then simulates in ~1 ms. tests/disc_golf_test.tscn 0 failures (one run: drive clipped a crown and dropped 18 m
short, holed in 5; another aced), perf at the course 5.7 ms, ~530-550 draw calls, 265 MB.
Regressions after: coop_test PASS, hud_pause_test 0, menu_test 0 (controls list shows the disc keys).
tests/parse_check.tscn = dev helper that loads the disc golf scripts and reports parse errors with line numbers.
STREETS + COTTONMILL + DROP ZONE (2026-11-12, D-070..D-074): map widened 2 km west (x_min -3840, 40 x 20 = 800
cells; OSM, MS buildings and 3DEP re-fetched). Street signs at all 725 named-street intersections (StreetSigns in
cells; Label3D culled at 45 m); 1,151 street names on the minimap (upright). Disc golf scorecard only near the
course (D-071). Quick eat/heal keys work with the inventory open; moving cancels with a "Stand still" note (D-046
kept). Cottonmill DGC: 19 holes (incl. 9½) from the user's UDisc screenshot at 0.53 m/px, 5,296 ft for the 18,
par 4 on 3/10/15; 981 traced trees; Cottonmill Lake's east arm traced into water.json overrides. Drop Zone at 101
11th Ave: building (25 meshes, 7.2k tris), 32 bays, range + 7 targets, nets; target game (20 balls, clubs driver /
7-iron / wedge, carries 200 / 140 / 90 m), 18-hole putting course (generated layout, par 44), 4 pickleball courts
vs CPU. Tests: dropzone_test 0 (range bullseye, putt, rallies: CPU returned 12), disc_golf_test 0 (+ street
signs, Cottonmill built/snapped/round), coop PASS, menu 0, hud_pause 0, quick_use OK. Perf: Drop Zone 6.3 ms /
263 draw calls; Centennial 5.9 ms / 554. Existing saves: streamed loot spots re-key (cell indexes shifted by 8).
RELEASES (2026-11-12, D-075): project now at C:/1Bonks_Bunker (robocopy copy, 3.1 GB, .godot kept; OneDrive original
untouched). tools/release/release.tscn + data/release/release.json: preflight (export templates, git, gh logged in) ->
git init / gh repo create on first run -> export Windows + macOS presets -> smoke the Windows exe 600 frames -> zip,
split >1.9 GB -> commit + push main -> gh release create alphaX.Y --prerelease with both. Added macOS preset
"Bonks_Bunker_Mac" (universal, built-in ad-hoc codesign, library validation off for the WebRTC framework) and
rendering/textures/vram_compression/import_etc2_astc=true (Apple Silicon needs ASTC; first export re-imports textures).
Both presets exclude build/*. First run: preflight stopped — Git and GitHub CLI not installed. Not yet verified: a full
release, the Mac build on a real Mac. tools/export/copy_to_new_home.* is a one-off (safe to delete).
FIRST RELEASE (2026-11-12): alpha2.1 published as a GitHub prerelease at github.com/bonkedfish/Bonks-Bunker.
Windows export 61 s, Mac export 274 s, smoke exit 0, zips ~2.5-2.6 GB -> 2 parts each (user wants ONE zip per platform;
options A shrink / B cloud link / C itch.io offered, undecided). Upload ~21 min. First tries failed: gh said "not a git
repository" because gh couldn't find git (Godot started before Git was installed) -> tool now adds the Git / GitHub CLI
folders to PATH and runs gh auth setup-git. Repo was created PRIVATE (the "public" edit to release.json hadn't reached
disk); made PUBLIC with tools/release/repo_visibility.tscn (applies release.json visibility), verified PUBLIC.
Tooling note: device_commit_files can write a STALE copy when re-committing from a container path used before —
commit from a fresh path and re-stage to verify. Mac build still untested on a real Mac.

## Sound (D-077, 2026-11-13)
System in. Sound files in (2026-11-13): 97 .ogg in assets/audio/, all CC0 (sources in CREDITS.md), made from
Kenney + OpenGameArt downloads by tools/audio/build_sounds.py (cuts shots out of multi-shot takes, layers chains,
strings crunches / gulps into 1-2 s uses, builds a 61 s seamless stereo prairie wind loop). Gaps: smoke = lighter
click + breath only (no CC0 inhale found), .22 shots pitched down for the 9mm (thin), swishes are short. `Sfx` autoload + `data/audio/sounds.json` + 18 event folders
in `assets/audio/` (each has a README.txt saying what goes in it). Hooked: pistol fire/reload/dry, raider gun_fire,
bat swing/hit, player_hurt, jump, land, eat/drink/bandage/pills/smoke (item use, cut on cancel), disc_chains +
disc_basket_clank (timed on the flight path), ambience_wind loop + ambience_distant one-shots. Settings has SFX /
Ambience sliders (saved in user://settings.cfg [audio]). Missing files = one warning per event, then silent.
Verified 2026-11-13: tests/parse_check.tscn all OK on the user's PC (sfx, ambience, every hooked script).
Verified 2026-11-13: tests/sfx_check.tscn finds files for all 18 events (97 total).
Not yet verified: hearing them in game (volumes in sounds.json are first guesses), co-op hearing.

## Disc golf group play (D-076, 2026-11-13)
One thrower at a time with a turn banner for everyone ("YOUR THROW" / "P2 IS THROWING"), toasts on each new thrower
(not when playing alone); tee shots first in tee order (hole 1 random, then best last-hole score, ties random), then
furthest from the basket; the group goes to the next tee when everyone has holed out or picked up; late joiners start
at the group's hole (no par reward / record for an incomplete card). Clicking out of turn shows whose throw it is;
the host refuses it anyway. Wind 0-15 mph, shifts every 25-35 s (toast), drag on air speed: a 15 mph crosswind moves
a full drive ~5.6 m. HUD wind rose left of the bag. Tracer ribbon per thrown disc, gone when the thrower is within
3 m of the disc. Basket marker (arrow + feet, pinned to the screen edge), glowing basket band, tee pad "T" on the
minimap. Ace -> AceReplay on every peer (chase cam, slow-mo at the basket, "ACE!"), players locked + invulnerable,
zombies frozen, HUD hidden; ~7-9 s. Toasts naming a player now say "You" / "Host" / "P2" per peer (they used to say
"You" for the host on everyone's screen).
Tests: disc_golf_test (pure order / tee order / wind; your turn + wind in the round, out-of-turn refused, tracer in
flight and gone at the lie, ace replay locks and lets go). Perf at Centennial 5.6 ms, 551 draw calls.
Not yet verified: turn order with 2+ real players over the network, the replay on a client.

RELEASE alpha2.2 (2026-11-13): sound (D-077) + disc golf group play (D-076). Windows export 54 s, Mac 285 s, smoke
exit 0, zips ~2.5 GB -> still 2 parts each (one-zip question still open), upload 13 min.
https://github.com/bonkedfish/Bonks-Bunker/releases/tag/alpha2.2

DISC GOLF FIXES (2026-11-13, after alpha2.2 playtest): (1) No disc golf sounds in alpha2.2 - the D-076 session saved
disc_golf_director.gd over the D-077 basket hook. Restored, and every flight now carries contact sounds timed on the
path: disc_chains (caught / spat out), disc_basket_clank (tray / pole), disc_tree (canopy branch), disc_thud (trunk or
wall), disc_land (first ground contact); new sound folders from Kenney + OGA "Different steps" (CC0). AceReplay plays
the chains as the disc drops in. (2) 3 took a disc out anywhere - now only inside a course's bounds + leave_m, and
walking off a course puts it away (DiscThrower.on_course). disc_golf_test: 45 PASS, 0 fail (new checks: 3 on / off the
course, contact sounds on a flight). Perf note from that run: Cottonmill showed one 217.7 ms frame right after the
teleport (streaming), Centennial 6.6 ms / 544 draw calls.

KENWOOD + CENTENNIAL POOL (D-078, 2026-11-13): both built and registered in data/map/landmarks.json.
- Kenwood Elementary (915 16th Ave): tools/landmarks/build_kenwood.tscn -> world/landmarks/kenwood.scn, 36 meshes /
  24.3k tris / 552 collision shapes. Real OSM footprint (way 1056847663) squared up, rotated 25.54 deg. Gym (NE, 8.5 m)
  and cafeteria (S, 7.2 m) halls, 1-storey rest with dropped ceiling; 10 wing classrooms + 4th/5th, music, art, library,
  restrooms, Pre-K, kitchen, office + principal, nurse, conference, sensory, lobby. 19 loot, 8 zombie_shambler markers.
  Layout is a best guess from the footprint + imagery (user's choice).
- Centennial pool, drained: tools/landmarks/build_centennial_pool.tscn -> world/landmarks/centennial_pool.scn, 30 meshes /
  10.2k tris / 79 shapes. 24.5 x 29.5 m basin, 3 ft -> 6 ft (north), zero-depth beach SW, mushroom + 2 spray hoops,
  bathhouse (men / women / lifeguard / concession), chain-link fence + open east gate, leaves, puddles, starfish + manta
  floaties, junk. 7 loot, 2 shamblers in the deep end. Exit the basin by the beach ramp.
- build_cells fix: _landmark_rect now bounds all 4 corners (2 corners were only right for 0/90/180 deg; Kenwood is the
  first off-axis landmark). Other landmarks unchanged.
- tools/landmarks/inspect_landmark.tscn now also shoots kenwood + centennial_pool (tests/_look/inspect_*.png).
- build_cells rerun (800 cells, ~31 min). tests/kenwood_pool_test.tscn: 0 failures - both placed at terrain height,
  player stands on the school floor and the pool's deep end (no fall through the ground hole), 5/5 Kenwood + 2/2 pool
  shamblers walk the navmesh (the pool pair climb out by the beach ramp), nurse cabinet / first aid roll loot.
  Perf: Kenwood corridor 5.6 ms, 488 draw calls, VRAM 1161 MB; pool deck 5.6 ms, 695 draw calls, VRAM 1255 MB.
  (Bonk shoots the pool shamblers while the test runs - that's where their lost HP goes.)
Not yet verified: co-op, layout accuracy vs the real interiors (best guess), sound of the empty pool.

FIVE POIS (D-079/D-080) - IN PROGRESS (2026-11-13). Site research done; map coords = MapProjection local (x east, z south):
- Big Apple: OSM way 1038108504, axis-aligned, bbox x 1130..1265 z 476..569 (origin 1197.5, 522). Tall west/middle block,
  taller east block x 1211..1264 z 520..553, low south annex x 1162..1185 z 540..569. Outdoor go-kart loop + pit shed
  (OSM 1187505073/4) at x 1282..1352 z 563..606. Documented: 36 lanes, duckpin, arcade, VR, laser tag (2 levels),
  blacklight mini-golf indoors, sports bar (billiards, darts, 20+ TVs), outdoor karts. Room layout inferred.
- RV park: OSM caravan_site 1431052491 (strip along the lake shore, x 2915..3126 z 1033..1308), lake = OSM water
  139959461 (already carved), office 1363466104 (x 2898..2932 z 1284..1301), bath/laundry 1363466100 (x 3041..3056
  z 1159..1174), shelter 1363466103, beach + dock at x 2880..2900 z 1255..1275. 76 sites (listings), concrete pads.
- Country club: OSM golf_course 150820326 + ~260 golf features (18 holes with refs/par, greens, tees, fairways,
  bunkers, water hazards, cart paths) saved to data/landmarks/source/five_pois_osm.json. Clubhouse 968031951
  (x -167..-139 z -2410..-2378), pool kidney x -122..-108 z -2427..-2408 + round wading pool, 2 tennis courts
  x -102..-68 z -2345..-2305, cart barn/pro shop 492456541 (rotated), maintenance 492456640 (inferred use).
- Cope Stadium: field OSM 134871579 centre (541, -2293.5), heading -1.0 deg; west building 192503191, west bleachers
  850281083, east bleachers 850276067, north end bleachers 850276068, north building 193151046 (lockers etc.),
  scoreboard south end (photo/wiki). Wikipedia's coordinate is ~400 m off; OSM + imagery agree.
- Merryman: whole OSM way 1339905460 ("Central Elementary School", 300 W 24th St) = the Merryman (19,000 sf 2005
  addition + 14,000 sf remodel per Sampson Construction); entrance plaza faces the lot to 22nd St. Raised auditorium
  block x 1472..1530 z -1838..-1810 (imagery). Stage west / house east inferred.
Downloads: OSM API (api.openstreetmap.org map.json) works from the browser pane; overpass-api.de returns 406 there.

FIVE POIS (D-079/D-080) - continued in a second chat (2026-11-13 afternoon; the first stopped after building all five
scenes). Done since:
- country_club.gd fix: GroundProps got the clubhouse sign dicts as "signs" and crashed on load; it now gets
  course.tee_signs ([x, z, yaw, "HOLE n / PAR p  yyy YDS"], 18, generated from the OSM hole lines in
  data/landmarks/source/five_pois_osm.json: par 70, 5,798 yd tee-to-green), clubhouse signs go through Parts.signs.
- 8 loot tables added (existing items only, no blanks): arcade_prizes, bowling_counter, concessions, box_office,
  theater_backstage, locker_room, press_box, pro_shop.
- D-080 painting: tools/map_import/ground_paint.gd + build_cells hook (landmark "ground_paint" file). Lifts per layer
  0.03 / 0.05 / 0.07 / 0.09 / 0.11 m (fairway, tee, green, bunker, path - paths sit over the OSM path strips at 0.10).
  Dev check tests/ground_paint_check.tscn: 27.8k tris over 12 cells, max 4.5k tris / 5 meshes per cell, 0.6 s.
- build_cells also takes "terrain_pads" (list) per landmark (the RV park's 24 m strip tiles).
- landmarks.json: big_apple, merryman, cope_stadium, rv_park, country_club registered (replaced OSM ways, MS-footprint
  exclusions at their build_cells centres (vertex mean, closing point dropped), pads, ground holes for the Merryman
  house rake and the club's kidney pool, no-plant rects, ground_paint for the club).
- world_map.json labels for all five (poi size). tests/five_pois_test.tscn written.
- build_cells rerun with all five (+ paint): ~62 min this time (batches ~470-530 s vs ~250 s on the Kenwood run;
  not profiled - likely the extra landmark geometry in navmesh parsing). build_world_map rerun (5 new poi labels).
- tests/five_pois_test.tscn: 0 failures. All five placed at terrain height (terrain under each pad = landmark y),
  player stands on an inside floor, every container opens and rolls (19 + 16 + 20 + 17 + 15 = 87), lair enemies
  awake at each (RV park: raiders). Perf at the inside spot (frame / draw calls / tris / VRAM):
  Big Apple 5.6 ms / 271 / 262k / 1169 MB; Merryman 5.6 / 596 / 751k / 1308; Cope 5.6 / 439 / 466k / 1358;
  RV park 5.6 / 219 / 203k / 1355; country club 5.6 / 209 / 219k / 1306. Merryman is right at the ~600 draw-call bar.
- Regressions: disc_golf_test 0 failures (52 PASS; Centennial course 628 draw calls, was 544 before the pool),
  coop_test PASS (0 failed), parse_check 49/49 OK.
FIVE POIS: DONE apart from an in-game walk-through by the user. Not done: no release.

PLAYER NAMES (D-081, 2026-11-13): done. scripts/ui/name_prompt.gd (NamePrompt under $UI, group "name_prompt", Esc
can't skip it), scripts/player/name_tag.gd (Label3D over other players, manual distance fade, data/tuning/
name_tags.json), scripts/rules/name_rules.gd (pure clean). Player.net_name replicated by Sync (property 21, on change);
Player.ask_name (host -> owner) / submit_name (owner -> host, cleaned, re-asks on blank). SaveDirector restores
name from the save, asks when missing; SaveFormat player entry has optional "name" (no version bump).
Tests: coop_test PASS 0 failed (host + client prompts, client sees the host's tag text, save keeps both names);
disc_golf_test 0 failures; parse_check 55/55 OK.

RELEASE alpha2.3 (2026-11-13 20:09): published https://github.com/bonkedfish/Bonks-Bunker/releases/tag/alpha2.3
(Windows + Mac, each zip split in 2 parts; 533 s). Contains Kenwood + Centennial pool, the five POIs + golf paint,
disc golf sound/key-3 fixes, player names + name tags (D-081). Release commits now carry data/release/release.json
"commit_trailer" (Claude attribution lines).

MEEPO DOCK (2026-11-13 21:25): bunker Meepo dock (loot table meepo_dock) now holds 10 Meepos instead of 4 - user ask.
Worlds whose dock was already opened keep what their save says is left; new worlds / unopened docks get 10.
Player cap: user asked about 8 players, then chose to do only the Meepo change for now (project brief still 1-6).

RELEASE alpha2.4 (2026-11-13 ~22:00): https://github.com/bonkedfish/Bonks-Bunker/releases/tag/alpha2.4 - adds the
10-Meepo dock. OPEN BUG (not fixed, user deferred): you can't walk into the five D-079 places (and probably the pool's
bathhouse doors / east gate) - the inside floors sit 0.15 m above the ground and the capsule (r 0.35, 45 deg floor
limit) can't step up 0.15 m (Kenwood has door ramps, so it's fine). Big Apple's x -37 bar door is also blocked inside
by the back bar box. Found with tests/big_apple_door_check.tscn (players stop at the threshold, knee ray is clear).
Planned fix (~30-40 min): door ramps for every sill-0 outline/mass gap in landmark_parts.gd + the pool's doors/gate,
move the back bar, walk-in test through every outside door.

BIG UPDATE (D-082, 2026-11-14): code written and on the PC, testing in progress.
- Needs: hunger 180 min / thirst 120 min to empty (survival.json).
- Effects: EffectRules rewritten (doses, strength, hold, scaled comedowns; mods/look/vomit); effects.json stronger +
  longer chems, new drunk (30 s per drink, 12 max, holds 120 s at 8+, vomits at 8+) and hungover. ActiveEffects:
  host strengths 10 Hz -> owner RPC, vomiting; owner sway / drift / lurch / stumble / double vision + blur shader.
- Booze: 16 drinks (beers, seltzers, shots, mixed, boxed wine, moonshine), category "booze" + inventory tab; John's
  Pork Rinds, Gas Station Hot Dog, Corn Dog. Quick eat/drink keys skip anything with an effect.
- Disc golf: drunk/high throw error (host) + power bar jitter; water drop fix (flight stops at the water surface,
  +1, drop where it crossed onto the water); throw swing for other players; course records (saved as disc_records).
- John Pork camp (VendorCamp) at Centennial (1001.4, -307.4) and Cottonmill (-3251.9, -2547.7): tent, vendor
  (barter shop), records board, Meepo dock. Spots picked from OSM + tree data (clear of trees, fairways, roads, pool).
- MeepoDock: E to dock / take back, instant charge, no riding while docked; at both camps + bunker (rack renamed).
- Tests: tests/big_update_test.tscn (new); menu_test + meepo_test now pick the Meepo rack explicitly.

BIG UPDATE (D-082) TESTED (2026-11-14): tests/big_update_test.tscn 0 failures (29 PASS): drink/chem compounding,
hold + sobering + hangover, 8-drink look values, vomit threshold, kush cap, records + board text, drunk throw error,
quick keys skip booze, needs 3x; in game: camp on the ground 16 m from the Centennial box, bought 3 waters from John
Pork for 1 scrap, Meepo dock (charged 100%, no riding while docked, take back), hole record on the board under the
player's name, 8 drinks (impair 0.56, 18 px double vision, stumbling, threw up), disc into Cottonmill Lake (stops at
the water, shore drop 9.7 m from where it crossed, on dry ground), throw swing with the disc in hand (release 0.77 s).
Perf at the camp 5.7 ms / 456 draw calls. Regressions all 0 failures: disc_golf_test (48; Centennial 5.6 ms / 636 dc), meepo_test, menu_test,
coop_test (host + client), hud_pause_test, chillers_test (5.9 ms / 524 dc at Meekachu). Fixed two stale tests:
hud_pause_test now answers the D-081 name prompt before Esc; chillers_test uses the new EffectRules API and reads
baked's numbers from data (baked is now x0.8 damage).
Not verified in game yet: the swing as seen by a real second player over the network; the vendor tent at Cottonmill
(only Centennial looked at; same code); drunk visuals at 12 drinks.

DOORS FIXED (D-079 follow-up, 2026-11-14): landmark_parts.wall() splits walls at every gap end (overlapping gaps used
to leave solid wall); outer_doors() + door_ramps() put a concrete ramp outside every sill-0 outline/mass doorway whose
inside floor sits above the ground; the pool bathhouse doors / deck have ramps (deck.ramps in centennial_pool.json).
Props moved out of doorways (Big Apple back bar, country club prop 22 + lockers, RV store shelf, Merryman prop 78);
Merryman's south dock door removed (it opened onto the building behind); Cope's terrain pad extended to [-92,-99,62,92]
(north door was over a hill) and cells rebuilt. tests/door_walk_test.tscn walks into every outer door + deck ramp:
all pass (Big Apple 7, Merryman 6, Cope 9, country club 11, RV park 5, pool, Kenwood).

MOTORCYCLES (D-083, 2026-11-14): 5 bikes in data/vehicles/bikes.json (Sandhills Scrambler 250, Platte Hooligan 450,
Union Pacific Cafe 500, Cornhusker RR600, Prairie King 1200), 3 stock schemes each, code-built meshes. Mayhem-style
handling in pure BikeRules (clutch + manual gears E/Q with the clutch, stalls, wheelies / stoppies / loops, landing and
impact crashes, fuel + gas cans). Found parked in cells (seeded, 35%), saved under world.bikes. No weapons on a bike.
Host-authoritative: gear rides in the intent, owner predicts + reconciles. tests/bike_test.tscn 0 failures; riding
6.2-6.5 ms / ~417 draw calls; coop_test still 0 failures. Not verified: rider pose on survivor models (only a UBC
model looked at), a bike as seen by a real second player, no crash damage when looping at low speed (by design).

POOL (D-084, 2026-11-14): both Big Apple bar tables are playable 8-ball (PoolTable nodes placed by big_apple.gd from
big_apple.json pool_tables). First person: E sits / leaves, hold-release left click to shoot where you look, aim line +
ghost ball + cue; 2 players or solo practice; ball in hand after a scratch; host simulates the shot (PoolRules, pure,
3 ms per frame budget) and plays it back on every peer. Table status sign hides for the seated player. Games aren't
saved. tests/pool_test.tscn 0 failures (break 5.6 s of play in ~29 ms of work; 6.0-6.8 ms / ~470 draw calls at the
table). Regressions 0 failures: parse_check (92), menu, hud_pause, meepo, big_update, door_walk. dropzone_test: one
FAIL both runs on the scripted pickleball rally (1-0 / 0-0 in 30 s, 12-14 CPU returns). Pickleball code + tuning are
untouched since D-074; the check depends on the CPU's random misses, so the test needs a longer window or a seeded rng.
Not verified: a pool game between two real players over the network.

RELEASE alpha2.5 (2026-11-14): https://github.com/bonkedfish/Bonks-Bunker/releases/tag/alpha2.5 - door fix (45 doors
walkable), motorcycles (D-083), Big Apple pool (D-084). Windows + Mac exports exit 0, Windows smoke test exit 0,
zips split in 2 parts each, published in 813 s.
Release page notes: data/release/notes/alpha2.5.md (full changelog + install steps) set on GitHub with the new
tools/release/release_notes.tscn (gh release edit, exit 0). First run failed: gh's debug log on stderr got mixed into
the repo name, so the login lookup now reads stdout only.

TWEAKS (D-085, 2026-11-14): user asks after alpha2.5. Bikes turn sharper (tuning turn_grip 2.0 in bikes.json x the
lean turn rate; bike_test now measures it: 11.8 m radius at 56 km/h full lean, was ~24). Booze 3x longer (drunk
seconds 30->90, hold 120->360; big_update_test timings scaled). Performance readout can be turned off in Settings
("Show performance stats (F3)", saved user://settings.cfg [ui] debug_overlay; DebugOverlay.set_shown, group
"debug_overlay"); hud_pause_test opens Settings and flips it. Riding controls listed above the bike gauges
(BikeHud CONTROLS, group "bike_hud"); the readout hides itself while that HUD is up. Settings opens over the pause
menu now (move_to_front; it drew underneath before). Tests 0 failures: parse_check (92), bike, big_update,
hud_pause, menu, coop, chillers.

RELEASE alpha2.6 (2026-11-14): https://github.com/bonkedfish/Bonks-Bunker/releases/tag/alpha2.6 - the D-085 tweaks.
Windows + Mac exports exit 0, Windows smoke test exit 0, zips split in 2 parts each, published in 1174 s. Patch notes
on the page from data/release/notes/alpha2.6.md via tools/release/release_notes.tscn (exit 0 for 2.5 and 2.6).
The device bridge dropped during the upload; the release finished on its own and was confirmed afterwards.

BUG PASS (D-091 / D-092, 2026-11-15) - user list after alpha2.6. Design picks recorded as D-086..D-090 (golf swing
meter + country club course, full loot armor + 8 weapons + mods + rarity, Golden Ace = returning throwable,
pickleball rules + timed swings, road barriers removed). Done + tested so far:
- Multiplayer: net_recovery_test 0 failures (bogus code -> fresh menu with reason in 17.7 s, host twice in a row
  without restarting); coop_test 0 failures incl. new step 12 (client presses E on John Pork, host starts the talk).
  tools/net/net_probe.tscn: 5 of 7 trackers answer; the user's NAT is endpoint-independent. TURN still to add once
  the user picks a provider (asked; recommended ExpressTURN free 1000 GB/month, static user/pass).
- John Pork: tests/john_pork_saves_check.tscn passes on the user's save "Kearney" (both tents) and a new world.
- Holes: tools/debug/hole_scan.tscn rays every 3 m over all 800 cells with the player mask: one hole (country club
  pool corners) -> fixed, rescan 0. Fall rescue + "Respawn at Bunker" in player.gd / pause_menu.gd (not yet run).
- Trees / props colliders + disc canopy from TreeMesh shapes, road barriers off: code in, build_cells running
  (started ~00:57 local). After it: disc_golf_test, bike_test, five_pois, door_walk, hole_scan again.
- Player colours / names: code in (PlayerColors, net_color Sync prop 24), not yet run.
NEXT: golf (D-086), armor + weapons (D-087), Golden Ace (D-088), pickleball (D-089); then tests, perf, STATE.

BUG PASS + FEATURES DONE (2026-11-15, D-086..D-095). Everything from the user's list is in and tested:
- Cells rebuilt (build_cells ~57 min): road barriers gone (barrier_chance 0), tree trunk / prop colliders match the
  models. hole_scan after the rebuild: 0 holes in 800 cells. Country club scene rebuilt with the Golf node.
- Gear (D-087 / D-088 / D-093): gear_test 0 failures - roll odds, stats, mods, equip rules, armor resist + wear,
  repair, shotgun pellets on a dummy, Golden Ace thrown and back in 0.5 s, dropped gear keeps its roll, save +
  legacy upgrade. coop_test 0 failures with gear (client fire, craft, John Pork). Melee slot = key 4 (3 = discs).
- Golf (D-086 / D-094): golf_test 0 failures - meter grades, curve (full slice 29 m), carries, putt break, lies;
  range swing with the meter, golf camera, putting line + slope; country club hole 4 played out in 5 by the test
  bot. dropzone_test 0 failures (old pickleball check relaxed: rallies run longer now).
- Pickleball (D-089 / D-095): pickleball_test 0 failures - net camping + spam clicks lose 0-8 (Out, two-bounce
  faults); a timed player gets PERFECT grades and 15-shot rallies.
- Unstick / colours (D-091 / D-092): unstick_test 0 failures - fell under the map, back on ground in 8.2 s; pause
  menu "Respawn at Bunker" works; colours assigned. disc_golf_test 0 failures (Golden Ace reward counted as gear).
- Regressions 0 failures: parse_check (125 scripts), coop, disc_golf, big_update, bike, hud_pause, dropzone.
- Perf: steady 5.6-6.8 ms frames (perf_probe, golf, dropzone, disc golf); one-off hitches when new meshes first
  draw (see FAILED).
Open: TURN relay provider (user to pick; ExpressTURN recommended). Not removed (ask): the D-062 raider barricades
and the RV park junk-gate barricade. No armor visuals on characters yet. Bonk can wander into the golf view
(hidden while in the way).

CHARACTER CREATOR (D-096, 2026-11-15): scripts/ui/character_creator.gd (CharacterCreator, $UI/Creator, group
"name_prompt" so tests' submit("Name") still works), scripts/rules/appearance_rules.gd, data/art/appearance.json,
Player.net_look + submit_look / ask_name(name, look), SaveDirector saves "look" and asks every load-in, Main gives new
bodies a random look, CharacterAnimator.set_model(id, fp, extra). creator_test 0 failures (pure + in game, lineup
screenshots of every hat / extra). scripts/ui/name_prompt.gd is no longer used (superseded, safe to delete).
Release tool: release.json "min_version" (alpha3.0) lifts the auto version for the jump.
RELEASE alpha3.0 (2026-11-15 ~08:51): https://github.com/bonkedfish/Bonks-Bunker/releases/tag/alpha3.0 - everything
from D-086..D-096 (gear, golf, country club, pickleball, creator, net / unstick / colour fixes). Windows + Mac, each
split in 2 parts; page notes from data/release/notes/alpha3.0.md (release_notes exit 0). Next auto version: alpha3.1.
2026-11-15 17:40: user: keep the raider barricades + RV park gate, keep the relay as it is (closes both open asks).
alpha3.0 was already live (published 08:50); the later diary + tools/release/push_repo.tscn (commit + push without
a release, then gh release view) went to main as 02768d7.

2026-11-20 GOLF FIXES + NATURE + SKY + WEATHER (D-097..D-099), in progress:
- Done + tested: golf_test 0 failures (signs on the ground, cup drawn, tracer, pin marker), weather_test (1 blend
  fail fixed: levels blend per component), parse_check 139 OK, country club scene rebuilt with course furniture.
- New files: scripts/golf/ball_trails.gd, scripts/world/weather_director.gd, scripts/rules/weather_rules.gd,
  scripts/audio/weather_sound.gd, shaders/sky_clouds.gdshader, data/tuning/weather.json,
  tools/map_import/plant_mesh.gd, tests/weather_test.*. Changed: ground_props, atmosphere (+ .json), tree_mesh
  (build_species), vegetation_builder (species / plants / far_style), water_builder (shore_points), build_cells
  (mixes, _build_nature, rough_trees), vegetation.json, landmarks.json (country_club rough_trees),
  country_club.json (course.bits), pause_menu (weather button), zombie / lair directors (hearing), disc golf (storm
  wind), main.gd (Weather node).
- build_cells started 09:13 on 2026-11-20 (~1 h) for the new trees / plants.
- 2026-11-20 later: first bake finished (all 12 species + 3 plants present in loaded cells; hitch_test: no frame
  over 25 ms and no slow cell add running at 10 m/s; 6-7 ms frames, 220-300 draw calls in vegetated spots, up from
  ~190). weather_test 0 failures (storm 6.0 ms / 203 draw calls). Looks (tests/nature_look, tests/tree_lineup):
  elm read as an acacia (two flat pads on bare limbs) -> rebuilt as a full umbrella crown; club tree lines too
  sparse -> rough_trees 4 clumps/ha x 3-7 trees (was 1.6 x 2-6); sky streaks -> Hoskins hash + rotated octaves.
  Creator preview camera no longer calls look_at outside the tree. Second bake started ~16:45 UTC.
- 2026-11-20 17:46 UTC second bake done; D-097..D-099 COMPLETE. All 0 failures after it: golf_test (6.1 ms / 253 dc),
  weather_test, disc_golf_test (48 PASS; Centennial 6.8 ms / 724 dc, was 636 - more tree kinds per cell), coop_test,
  big_update_test (6.4 ms / 499 dc), dropzone_test (6.5 ms / 396 dc), creator_test, hitch_test (no frame over 25 ms
  walking at 10 m/s), hole_scan (0 holes). Club rough now reads as wooded strips between fairways; sky streak-free.
  Cross-map teleports still spike for a second while cells + new shaders load (not seen while walking).
  Look tools: tests/nature_look.tscn (4 spots + kind counts), tests/tree_lineup.tscn (species built live).
  Not released: next auto version alpha3.1.
- 2026-11-21 D-100 open-world zombie types DONE: Runner, Bloater, Riot Cop, Spitter (data/enemies/enemies.json),
  picked by distance from bonk_bunker (data/tuning/zombies.json types_by_distance: Shamblers only inside 400 m,
  specials from there, most past 2.5 km), cap 4 -> 10 per cell, pool 24 -> 40. Riot Cop: body shots 25%, head and
  melee full (armor_ping on a blocked shot), helmet + face shield + vest gear (model zombie_riot). Bloater bursts on
  its swing or on death (50 dmg falling to 35% at 4.5 m, hurts zombies and raiders too). Runner hears 1.6x farther and
  runs to noises. Spitter = ranged spit (sound alias). Drops: Riot Cop ammo / riot armor, Bloater + Spitter Caustic
  Bile -> new recipes Pack Shotgun Shells, Load 5.56 Rounds. Fixed: a reused pooled zombie kept its old hitbox for
  rewound shots (PositionHistory.clear on activate). tests/zombie_types_test 0 failures; 40 active zombies: host
  physics 1.0 -> 5.3 ms, frame 6.2 ms, 524 draw calls in town. coop_test, khs_quest_test, downtown_test 0 failures.
  Not verified: Bloater burst / armor ping seen by a real second player; zombie sounds beyond the burst.
- 2026-11-21 IN PROGRESS D-101..D-104 (all code + data pushed, parse_check 159 OK, both landmark scenes built):
  safe zones, Collection Day (Act 1 finale), Act 2 ch.1 at the co-op elevator, Suit watcher. build_cells running for
  the two new landmarks (terrain pads, heights, navmesh); then run tests/act_story_test.tscn + regressions.
- 2026-11-21 D-101..D-104 DONE (map rebaked with the two new landmarks, 04:54 UTC): tests/act_story_test.tscn
  0 failures (safe zones, Collection Day end to end, Act 2 ch.1 end to end, Suit watcher); zombie_types_test, golf_test,
  disc_golf_test, coop_test, khs_quest_test, big_update_test, downtown_test all 0 failures (disc_golf "throw out of
  turn" failed once then passed - flaky). Perf: collection point 6.9 ms / 329 dc, elevator 9 ms / 285 dc, hatch
  6 ms. Fixed on the way: a pooled zombie's old corpse timer could despawn it after reuse (zombie.gd _life);
  Spitter spread 6 -> 3.5 deg; downtown_test now pits the NEAREST raider against a Shambler (it took the farthest
  raider and any pooled type). The Suit watcher model is now loaded at start (no hitch when he first appears).
  Throwaway diagnostic left in tests/diag_fight.tscn (raider vs zombie perception log). Not released (alpha3.1 next).
  Act 2 continues with mq5b_halvorsen (outline only).
- 2026-11-21 D-105..D-109 DONE (random encounters, world oddities, collectibles, rare secret events, 12 side
  quests, F6 debug panel). tests/encounter_test.tscn: 131 PASS, 0 failures; act_story_test and coop_test still
  0 failures after it. What is in: 25 encounter definitions (5 roadside, 10 NPC, 5 rare, + Greg / Safety Inspector /
  Bargain King / Sheriff of Nothing / Chess Master) with 19 NPCs, 19 dialogue trees and 57 barks; 18 authored
  comedic oddities placed at real roadside points near landmarks; 15 collectibles on 105 spots with a display rack
  at the bunker; 10 rare events shown to one player at a time; 12 playable side quests. Perf: a forced site 25 ms /
  317 dc; all 18 oddities built within 150 m of each other (a stress case - in the world they are a neighbourhood
  apart) 5.7 ms / 1368 dc / 392 MB.
  Fixed on the way: host_open now closes the oldest site so max_active always holds (debug_force used to blow past
  it); debug_force keeps min_apart_m when no road marker is free; the collectible rack kept getting renamed Shelf2
  because the old one was still queued for deletion; items.json rejects a "note" key; the ticket car's tickets and
  the sheriff's label were billboard-sized.
  Open / not verified: the rack sits in the BACK YARD (bunker landmark + [0,0,-3.2]), not inside the bunker - say
  the word and I will move it in; no encounter has been met by a real second player yet (only the host-side action
  paths are tested); "hours" conditions run off a derived clock, there is still no day/night lighting (D-109);
  the 12 side quests are walked on flags in the test, not played through end to end by hand.
  Next: play a session with F6 open and tune the weights, then either Act 2 chapter 2 or a release (alpha3.1).
- 2026-11-21 D-110 DONE (day/night cycle, night spawns, sleeping). tests/day_night_test.tscn 0 failures (40
  checks); zombie_types_test, encounter_test, hitch_test, act_story_test and coop_test all still 0 failures.
  One day = 48 real minutes (the clock the encounters already used), sunrise 06:30, sunset 19:30. Night is
  moonlit: the sun light is mirrored across the sky, recoloured blue and dimmed, so it still casts soft shadows;
  the sky goes deep blue with stars; no flashlight was needed. Per-cell zombie cap doubles after dark (10 -> 20)
  and the mix shifts to specials (600 rolls at 1.5 km: 306 specials by day, 459 at night); pool 40 -> 48, which
  is still the ceiling on active zombies - 48 awake = frame 5.8 ms, physics 5.3 ms, 609 draw calls, unchanged.
  Sleeping in either bunk at night skips the whole server to 07:00 and wakes everyone healed, fed and watered;
  by day the bunk refuses. hitch_test found no streamer stalls with the sky running, so the cycle costs nothing
  while walking - but a clock JUMP (sleeping, or a test setting the hour) costs one ~110 ms frame while the sky
  radiance rebuilds. The collectible rack moved from the back yard into the bunker (north wall) and now fits all
  15 types on its two shelves.
  Open / not verified: no second player has seen the clock sync or a sleep skip yet; the dusk band is more pink
  than orange (dusk_color / dusk strength in day_night.json if you want it warmer); nothing else reacts to night
  yet (no lights in buildings, no NPC schedules, loot and encounters are unchanged after dark).
- 2026-11-21 RELEASED alpha3.1 "Nights, Strangers & Weird Nebraska"
  (https://github.com/bonkedfish/Bonks-Bunker/releases/tag/alpha3.1), prerelease, Windows + Mac, 4 split assets.
  Covers D-097..D-110. Source pushed first as 5db9539 (156 files). Timings for next time: Windows export 44 s,
  macOS export 228 s, smoke test ok, windows zip 2429 MB -> 2 parts, mac zip -> 2 parts, upload + publish 810 s
  (about 13 min for the two big parts in parallel) - roughly 20 minutes end to end. Notes written by hand in
  data/release/notes/alpha3.1.md and applied afterwards with tools/release/release_notes.tscn (release.tscn
  publishes generic install-only notes first; that is the two-step flow). push_repo.tscn now takes its commit
  message from data/release/push.json "message" (blank = the old release-tidy default); check_tag is alpha3.1.
  Next auto version is alpha3.2.
- 2026-11-21 alpha3.1 was BROKEN on release and is now FIXED IN PLACE (same tag, same link, assets replaced):
  CarMesh lived in tools/, which the export drops, so EncounterSite -> EncounterDirector -> main.gd all failed to
  compile in the packaged game (see FAILED.md). CarMesh now lives in scripts/world/car_mesh.gd. Verified by
  actually running the packaged exe: tools/debug/smoke_exe.tscn -> "CLEAN: no script or load errors". Guards
  added so it cannot happen again: tests/export_safety_test.tscn (walks everything shipped, fails on any class
  or path from tests/ tools/ server/ diary/ data/map/source/ - currently 0 failures against 10 such classes),
  and the release smoke test now reads the exe's output instead of trusting its exit code. release.json gained
  "force_version", which rebuilds a version in place and replaces its uploaded files (gh release upload
  --clobber) rather than burning a number; it is cleared again now. C:/Users/Fishb/BonksAlpha/alpha3.1 has the
  fixed build. parse_check 177 OK, export_safety 0 failures, encounter_test 129 PASS / 0 failures.
- 2026-11-21 D-111 written but NOT YET BAKED: buildings standing in the middle of roads (user report). Cause was
  Microsoft ML footprints placed with no road check, and road corridors being built after the buildings.
  tools/map_import/build_cells.gd is fixed (roads first, then _on_a_road / _mostly_on_a_road reject footprints
  on the carriageway, counts printed in the summary). The generated cells still contain the old buildings:
  this needs a full build_cells run (~1 h, 20 rows in batches of 3) and then another release to reach players.
- 2026-11-21 D-111 BAKED: full build_cells run (800 cells, 7931 buildings, ~80 min - slower than the 1 h estimate)
  with roads built before buildings and footprints standing in a street dropped. The drop counts were printed to
  the console only and lost when the process closed; next bake, read them before it exits.
- 2026-11-21 D-112 IN: realistic Mixamo zombies on the five open-world types. tests/mixamo_lineup.tscn: all six
  models load and all 12 clips (idle walk run attack hit death scream grab crawl stand_up twitch stumble) retarget
  onto every skeleton, crawl included, nobody sinks or floats. 7.4k-15k triangles, 2K textures (Ch10_nonPBR is
  49.6k triangles with 4K textures and is NOT assigned yet). 48 walking alone: 5.5 ms, 539 draw calls, 585 MB VRAM.
  zombie_types_test in the real world: 27 PASS / 0 failures, 48 chasing = frame 5.7 ms, physics 3.9 ms, 681 draw
  calls - the same as the cartoon models. Mixamo files live in assets/characters/mixamo/ (gitignored - keep a
  local backup; the user downloaded 6 characters and 17 animations, "Walking.fbx" looks like a duplicate of
  "Zombie Walk.fbx" and is unused). Open: whether Warrok stays the Bloater; whether Ch10 joins the shamblers; the
  four scare levers (horror animation, sound, behaviour, screen effects) are approved but not built yet - the
  scream / grab / crawl / stand_up / twitch / stumble clips are already loaded for them. Sound needs CC0
  recordings (screams, breathing, heartbeat) that aren't in the project yet.
- 2026-11-21 D-113 DONE: release.gd runs ModelCheck before exporting and inside the packaged exe after; a missing
  Mixamo model or clip stops the release. tests/model_check_test.tscn 4 PASS (real models pass; a missing model file
  and a missing clip are both caught). NOT YET EXERCISED inside a real export - the next release is the first run of
  the in-exe check; if it fails for a reason other than missing files, look at main.gd's --check-models hook and
  release.gd _models_in_build (it greps the output for "MODELS: OK"). Ch10 added to the shamblers at 2K textures.
  Mixamo textures VRAM-compressed: 48 walking (Ch10 included) = 5.6 ms, 495 draw calls, 272 MB VRAM (was 585 MB).
  Note: these .import settings live inside the gitignored Mixamo folder - if the files are ever re-downloaded,
  re-apply compress/mode=2 + process/size_limit=2048 to the extracted PNGs. Pre-existing and NOT fixed: the raider
  (UBC) textures are also imported lossless (compress/mode=0) - same easy win, not asked for yet.
- 2026-11-21 D-114 DONE: zombie scare features (screams + sprint + horde call, crawlers, feigners, lurkers, night
  stalkers, flankers, stumble gait, bone twitches, night eye shine, groans/breathing/heartbeat/muffle, camera shake,
  grab vignette + desaturation). tests/scare_test.tscn 38 PASS / 0 failures (eyes and grab overlay checked by
  screenshot). Regressions: zombie_types 0 failures (with roles_off), coop PASS, export_safety 0 failures,
  parse_check OK. PERF WATCH: 48 zombies all chasing at night with traits = frame 6.0 ms, physics 7.5 ms, 759 draw
  calls; the same 48 without traits = physics 5.6 ms (it was 3.9 ms at D-112 - measured at a different spot/time,
  but physics is creeping toward the 8 ms test line). If it climbs, look at flankers' path requests and stalker
  look checks first. Sounds are generated, not recorded - fine as placeholders, swap in CC0 recordings if the user
  wants better ones. Not tested by hand yet: how it feels in a real night with 2+ players.
- 2026-11-21 D-115 DONE: realistic ground + abandoned roads + 3D grass. tests/ground_look.tscn 0 failures
  (materials carry the layers, mask exists and reads 0.04 on a road, 42 grass chunks / 11k clumps on high).
  Perf at the test spot, settled: grass high 6.0 ms / 440 draw calls / 621k prims; grass off 6.1 ms / 422 / 461k;
  medium 6.1 ms / 430 / 501k - grass costs ~18 draw calls and ~160k primitives, no measurable frame time. Chunk
  build ~2 ms (one a frame, only when the camera reaches new ground). VRAM ~1.6 GB in the open world. Pipeline
  order is now build_cells -> build_grass_masks (47 s for 800 cells). Not yet in a release. Looks to judge by eye:
  the base dry-grass texture still shows a ~3 m tile pattern from a distance (pre-existing; more grass2/dirt share
  or a larger tile would hide it), the Voronoi cracks read as alligator cracking, the base road_damaged texture is
  brown (the second asphalt brings grey back in patches).
- 2026-11-21 D-116 DONE: realistic cars baked into the map (full build_cells re-bake ~62 min, then build_grass_masks).
  tests/car_lineup.tscn: every model fitted along +Z at a real length (sedans 4.8-4.9 m, trucks 5.4-5.6, Cadillac
  5.8, bus 11) with fresh LODs; pickup_blue needed flip. tests/car_look.tscn 9 PASS / 0 failures: 6,095 cars in
  the map (sedans 3,423, pickups 954, rusty trucks 961, Cadillacs 459, crashed 153, covered 120, buses 25).
  Screenshots show jams on Long Island Rd, crashed cars, flat-tyre driveway cars. Near a jam: ~6 ms, 120-180 draw
  calls, ~0.5 M primitives; two readings of 72-84 ms were taken right after a teleport while cells loaded (blocking
  loads of 86 ms logged) - streaming, not the cars. The wrecked bus lies on its side (that is the model) and blocks a
  lane; widths include open doors / hoods, so box colliders are a bit wide. Not in a release yet. The original zips
  are still in assets/vehicles/ (gitignored); the user can delete them.
- 2026-11-22 D-117 IN PROGRESS: realistic disc golf (built in code). Committed, NOT yet run (a map rebuild by another
  chat had Godot busy): data/discgolf/throw_styles.json (backhand / forehand / putt / tomahawk / roller: power, pitch,
  roll, lift/turn/fade, flip, roller ground roll, hand-made swing keys), course_looks.json (Mach II vs modern baskets,
  asphalt vs concrete tees, post vs frame signs, mulch ring), discs.json shape/plastic/stamp, courses.json "look",
  character_models.json "throw_rigs". New: scripts/visual/throw_pose.gd (ThrowPose), arm_ik.gd (ArmIK; both added
  by hand to .godot/global_script_class_cache.cfg), scripts/discgolf/disc_mesh.gd + shaders/disc_plastic.gdshader,
  basket_mesh.gd (link chains near / strips far), tee_box.gd. F now cycles throw style. To do: parse_check,
  disc_golf_test, tests/disc_look.tscn (screenshots + IK error + perf), tune keys by eye, coop_test, then report.
- 2026-11-22 D-118 DONE: realistic houses baked into the map (build_cells re-bake ~62 min + build_grass_masks 65 s).
  tests/house_look.tscn 7 PASS / 0 failures: house, porch, garage, boarded-up, burned, caved-in roof and large
  building all built (index.json "house_examples" holds one of each for the test). Detail cost, measured by hiding
  the new Trim/Boards meshes: +6..12 draw calls and +25k (edge of town) to +410k (downtown / from the air) primitives;
  frames 5.7-7.9 ms where settled - readings of 21-113 ms were right after teleports (streaming). VRAM 1.65-2.1 GB.
  Looks to judge by eye: burned windows read dark brown rather than black under sun; garage doors are plain panels
  with seams; no interiors (doors are not openable - a caved roof shows the empty inside). Not in a release yet.
  Possible saving if primitives matter: drop the never-seen bottom face of trim boxes (~20%).
- 2026-11-22 D-117 DONE (finished in the houses chat): fixed the leftovers - big_update_test / disc_golf_test still
  passed the old bool to DiscFlightRules.launch and _ace; full putt 25.8 m -> power_mult 0.5 -> 0.47 (24.4 m); the
  roller's release key was out of arm's reach ([0.05,-0.8,-0.8] = 1.13 arm lengths -> [0.04,-0.68,-0.7]);
  disc_golf_test now closes the character creator (it covered every course screenshot). disc_look 0 failures (IK
  error 0-0.011 m everywhere), disc_golf_test 54 PASS / 0, coop_test PASS. Screenshots: baskets with link chains,
  mulch ring, tee pads + signs, discs, survivor poses all read right. KNOWN: in first person the throw is not seen -
  the hand stays 0.9-1.2 m below the camera (disc_look logs it in camera space); user chose to leave it (D-119
  entry). Centennial 723-829 draw calls (was 724 before D-117), 5.7-5.8 ms. The disc HUD panel sits where NPC
  subtitles go (John Pork's lines overlap it when a disc is out). Not hand-played yet.
- 2026-11-22 D-119 DONE: disc catalog. tests/disc_catalog_test.tscn 0 failures: 20 catalog discs (10 base, 10
  premium) + 3 starters, all items, all sold by John Pork 50-140 caps (shop -> "Discs. Real ones." -> 5 pages),
  full-power backhands 54-122 m, bag order fastest first, base slip 2.58 deg vs premium 0.67, 20 throws = base 24%
  / premium 6% beaten in, a fully beaten-in Sandhill Crane ends 6.5 m further right. disc_look_catalog.png shows all
  23. HUD: a dot per carried disc above the panel, the one in hand named with its plastic, flight numbers and
  "beaten in N%". Wear only shows during a round (it rides on the synced card). Base vs premium look: matte + scuffed
  vs glossy + gold foil (the per-player wear is not drawn on the disc). Not in a release yet.
- RELEASE alpha3.3 (2026-11-22): houses (D-118), ground + roads (D-115), cars (D-116), disc golf realism (D-117),
  disc catalog (D-119). Windows export 57 s, Mac 305 s, smoke test + models-in-build OK, both zips split in 2,
  upload ~10.5 min (polled every 4 min - no draft left behind). Notes from data/release/notes/alpha3.3.md applied.
  Windows copy in C:/Users/Fishb/BonksAlpha/alpha3.3 (exe 104 MB + pck 3.1 GB). New tool: tools/release/
  export_local.tscn exports a Windows build of the current project to BonksAlpha/dev-<date> without publishing
  (not run yet - the release did the job this time).
- 2026-11-22 D-120 DONE (not in a release): first-person throws now visible - disc_look 0 failures, the disc is on
  screen at reach and release for all 5 styles and the body comes back after the swing; disc_golf_test 54 PASS / 0;
  the disc panel sits above John Pork's lines (cottonmill_tee1.png). Ground: far blend + broad patches live
  (ground_look 0 failures; ground_far / ground_far_base / ground_far_red shots) - the effect is modest: past ~120 m
  the haze flattens the ground anyway, and the far-LOD terrain (beyond the near cells) is vertex colour and does
  not use this shader. Grass perf unchanged: 6.0 ms, ~450 draw calls. Small leftover: the carried-disc dots above
  the panel can touch the "E: start a round" prompt at a course box.
- 2026-11-22 D-121 DONE (job 1, data only): zombie max health x2.5 (Shambler 200, Runner 112.5, Bloater 300, Riot
  Cop 400, Spitter 175, Hall Monitor 137.5, Linebacker 800, Lunch Lady 225; bosses / raiders / Suits / jackrabbit
  unchanged); gun damage per shot: pistol 25 (unchanged), revolver 70, SMG 27, shotgun 16 x 8 pellets, hunting rifle
  110, AR 38, long rifle 200. gear_test 0 failures (new check: every gun out-damages the pistol per shot; shotgun
  blast on the dummy 112), zombie_types_test 0 failures (new check: health x2.5, bosses unchanged; 48 zombies 6.0 ms
  frame, 6.4 ms physics, 732 draw calls). No visuals changed.
- 2026-11-22 D-122 DONE (job 2, weapon realism): gun_feel_test 0 failures - pattern repeats every 6 AR shots, a
  4-shot burst kicks the view 4.1 deg and is back to 0 1.8 s later, host bloom grows (0.72 deg after 4 shots, cap 3)
  and recovers, cone 1.4 deg hip / 0.70 aimed, flash lit on a shot (at the barrel tip now), casings fly / land /
  vanish (pool, no new objects over 3 bursts), reload bar + 3 cues, damage unchanged. gear_test 0 failures, coop_test
  PASS. Perf firing the AR in the bunker: 6.0-6.4 ms frame, 383-399 draw calls, ~1.7 GB VRAM, 391-394 MB static.
  Shots gun_flash / gun_casings / gun_ads / gun_reload.png. Limit: aiming only nudges the chibi kit gun toward the
  middle - the sights don't line up with the crosshair (job 3 gives the gun a real hold).
- 2026-11-23 D-123 DONE (job 3, weapon animations): tests/weapon_anim_test.tscn 0 failures - all 10 weapons on a
  kit survivor, a UBC body and first-person arms: both hands on the grips (0.000 m error) at rest, through every
  gun's kick and reload (left hand off only where the clip frees it: mag swap, shells, bolt) and every melee swing;
  reloads move the gun 0.19-0.48 m, swings sweep 0.7-1.0 m; switching holsters the AR, then draws the pistol.
  Shots wanim_*.png (+ _fp). gun_feel_test 0 failures (flash at the barrel tip, kick, bloom, no object growth);
  coop_test PASS with a new check: the client sees the host's body holding its pistol (grip error 0.000 m).
  Perf: in game firing the AR 5.8-6.6 ms, 375-377 draw calls (was 383-399), ~1.6 GB VRAM; the anim test scene with 3
  animated bodies 5.9-6.8 ms, 26 draw calls. Limits: kit guns are cartoon-big in the chibi hands (AR 1.5 m); aiming
  still slides the view model (no sight picture); tests/weapon_anim_dbg.tscn is a leftover debug copy of the test.
- 2026-11-23 D-124 DONE (job 4, motorcycles sim-lite): bike_test 0 failures - pure chassis: braking dives the fork
  0.30 -> 0.53 of travel and lifts the rear (0.22), the gas squats the rear (0.44), a 5 m/s landing compresses the
  fork to 0.73 and settles, brake + steer at 58 km/h skids (1.0) with the tail out 16 deg and an extra -0.17 rad/s of
  turn, straight braking at 43 km/h only chirps (0.35), no skid at 11 km/h, power slide leaned over on the gas in 2nd
  (0.83), skid + slide fade on release; rider leans 9 deg past the bike, hangs 4 cm in, shifts 6 cm back on the gas /
  9 cm forward braking; in game the rider's hands are on the grips and feet on the pegs (0.000 m) riding and stopped
  (bike_side.png). All D-083 checks still pass (gears, stall, wheelie, refuel, loop crash). coop_test PASS with new
  steps 13 / 14 on the Cope Stadium field: host and client each ride a dirt bike (40 km/h, lean 46 deg, fork dive
  0.56, skid 0.6); the client's copy of the host's bike leans 46 / dives 0.54 with at most 1.5 deg change per frame;
  the client's own prediction ends 0.00 m from the host's truth. Perf riding at Cope Stadium 5.9-6.8 ms, 529-561 draw
  calls (on foot there 5.8-6.4 ms, 454-496), ~1.8-1.9 GB VRAM. Not hand-played; only the dirt bike and the UBC rig
  were ridden in tests (grips / pegs are computed for all five bikes). The rider slides up the seat to reach the bars
  (the UAL "Driving" clip is reclined), so on the dirt bike they sit near the tank.
- 2026-11-23 end of the four jobs (D-121..D-124), nothing released or pushed. Regression after job 4:
  weapon_anim_test 0 failures, zombie_types_test 0 failures (48 zombies 5.8 ms frame, 714 draw calls), gun_feel_test
  0, gear_test 0, coop_test PASS (now with the bike steps), bike_test 0. Leftovers:
  CharacterAnimator keeps a test-only gun_debug string
  (filled only when a test turns it on). Next: hand-play the guns and bikes; the sight picture for
  aiming (the view model still slides rather than lining up the sights); ride the other four bikes and the kit rig.
- 2026-11-23 user approved: deleted tests/weapon_anim_dbg.* and its wdbg_*.png shots (one-run tools/delete_once,
  which removed itself). Releasing alpha3.4 ("Lock and Load", notes data/release/notes/alpha3.4.md) with
  tools/release/release.tscn, then release_notes.tscn for the long notes.
- 2026-11-23 alpha3.4 PUBLISHED (pre-release, 6 assets: Windows + Mac zips in 2 parts each, upload took 22 min);
  source committed + pushed by release.tscn; release_notes.tscn put the full notes on (all releases exit 0).
  https://github.com/bonkedfish/Bonks-Bunker/releases/tag/alpha3.4
- 2026-11-29 D-125: launches open on the mouse's monitor; first-person gun back to a fifth of the screen (gun_feel_test
  shots gun_*.png). gun_feel_test: all checks pass except the known object-count noise (27841, 27840, 27856); one
  12.9 ms frame sample (373 draw calls, 1.7 GB VRAM) - earlier runs 5.8-6.6 ms. Open asks: MakeHuman NPC models
  (user making them now) and realistic weapons - waiting on the user's picks.
- 2026-11-29 D-127 realistic weapons IN (not yet pushed): 10 baked .glb (0.6-2.6 MB each, 0.9k-36k tris; AR 30k,
  hunting 36k). weapon_anim_test 0 failures, perf 6.8 ms / 28 draw calls / 498 MB VRAM (3 bodies). Shots: real
  guns on the UBC body look right; on the chibi kit survivor they look small (cartoon proportions). First person
  shows the gun alone, lower right, about a quarter of the screen. User asked: MakeHuman NPCs from photos - offered
  A (build + look .mhm I write), B (+ face sliders), C (paid photo-to-head tool); waiting for photos + pick.
- 2026-11-29 D-126 option A (user pick): wrote MakeHuman characters bonk / micah / hunter / evan .mhm into the user's
  MakeHuman models folder (Documents/makehuman/v1py3/models, outside the repo) from his photos: body + head-shape
  sliders and skin only. Hair, eyebrows, glasses and beards are left for him to pick in MakeHuman, because their IDs
  live in the MakeHuman install folder (AppData, access declined earlier). Unknown slider names are skipped by
  MakeHuman with a log warning. Next: he exports each as FBX to assets/characters/makehuman/<name>.fbx.
- 2026-11-29 D-128 friend NPCs IN (not yet pushed): mx_bonk (Leonard/Ch31), mx_meekachu (Lewis/Ch12, Micah),
  mx_hunter (Adam/Ch08), mx_evan (Remy), mx_john_pork (Josh/Ch23 - he downloaded Josh, not Bryce) in
  character_models.json with anim_set mixamo_human (Idle, "Walking human", Running, Pistol Idle, Punching, Hit
  Reaction, Dying, Talking1 - all in the gitignored mixamo folder). NPC data switched: npcs/evan, hunter, john_pork,
  meekachu, companions/bonk, enemies hunter_conner (fallbacks = the old kit / UBC models). Recolours via
  shaders/recolor.gdshader ("recolor" per mesh name), Hunter's glasses = 9 gear boxes on the head bone, Bonk + Hunter
  hold real guns via weapon_ids_by_slot. Their textures re-imported VRAM-compressed at 2K (scene VRAM 1335 -> 280 MB).
  35k-68k triangles each. tests/friends_lineup.tscn: heights 1.80 / 1.88 / 1.83 / 1.68 / 1.52 m, all 8 clips on all
  five, grips 0.000 m; perf all five animating 6.0-6.6 ms (vsync-bound, 200 draw calls); update() 0.04-0.14 ms each.
  Open: Micah's shirt can't be recoloured (one mesh); Hunter boss still scale 1.12 + red tint from enemies.json.
- 2026-11-29 D-129 IN PROGRESS: leaf_litter texture downloaded (13.1 MB, sizes match the API). Committed: GroundPaint
  edge_m soft edges + normal maps, build_cells only_rows + ground_cover plants (lift 0.06, allowed in no_plant_rects),
  PlantMesh "leaves", vegetation plant leaf_litter, data/landmarks/cottonmill_paint.json (69 leaf shapes, 19 dirt
  paths) + cottonmill_trees.json re-mixed (cedar 320, pine 161, spruce 73, cottonwood 107, bare 320) + 1,036 leaf
  drifts, both from tools/discgolf/build_cottonmill_ground.py; course sign "wood_post". Rebuilding rows 0-2 with
  tools/map_import/rebuild_cottonmill.tscn (one 120-cell batch); then build_grass_masks, then tests/cottonmill_look.
- 2026-11-29 D-129 DONE (not pushed): Cottonmill rows 0-2 / cols 0-2 rebuilt (rebuild_cottonmill ~10 min, then
  build_grass_masks). tests/cottonmill_look 0 failures: leaf litter 7,527 paint triangles, dirt paths 2,407, 945 leaf
  drifts in the loaded cells; hole 4 tee 8.2 ms, 319 draw calls, 575 k primitives, 1.5 GB VRAM. Paths use
  gravel_shoulder (grey-brown); signs are black boards on pine posts with smaller text (text_px 0.0017).
  Known: the procedural tree meshes are still low-poly shapes; the lake-shore cottonwoods (generic water nature) stay leafy.
- 2026-11-29 D-129 soft paths DONE (not pushed): Cottonmill rebuilt again; cottonmill_look 0 failures, dirt paths now
  13,382 paint triangles (3 bands per segment), hole 4 tee 8.0 ms / 324 draw calls / 585 k primitives / 1.56 GB VRAM.
- 2026-11-29 D-129 smooth blend DONE (not pushed): soft paint = shaders/ground_paint.gdshader (alpha-blended, per-pixel
  fade from the UV2 edge distance, noise-broken edge; leaves edge 5 m, dirt 1.4 m; leaf corridors 18 m wide, spots
  r 10 m). cottonmill_look 0 failures; top-down shots show a continuous path fading into the leaves. Hole 4 tee
  5.5 ms, 323 draw calls, 577 k primitives, 1.6 GB VRAM. The hard-edged grey strip near hole 4 is the OSM paved trail.
- 2026-11-29 D-130 realistic trees DONE (not pushed): 4 CC0 downloads (bark_broad = Poly Haven bark_brown_02,
  bark_pine = pine_bark, leaves_broad = ambientCG LeafSet024, leaves_needle = LeafSet019; tools/assets/fetch_atlases.tscn
  for the ambientCG zips). tools/trees/bake_tree_cards.py -> assets/textures/tree_cards/ (broad twig clusters 2x2,
  needle sprigs x3, cards.json). TreeMesh "look" mode: UV'd bark tubes + leaf cards (clusters / crossed sprig tiers /
  tufts) from the same rng draws as the old mesh; shaders/tree_leaves.gdshader. VegetationBuilder: textured mesh to
  cards.near_m 160 m, old mesh "mid_..." layer to 300 m, far shell unchanged. All 572 built cells updated in ~4 min by
  tools/map_import/retrofit_tree_lods.tscn (no 80-min rebuild; a full build_cells gives the same). tests/tree_lineup
  (elm 1,444 tris, conifers ~300) + cottonmill_look 0 failures: hole 4 tee 5.8 ms, 415 draw calls (was 323),
  634 k primitives, 1.69 GB VRAM. Known: bare trees are still bare bark tubes (no twigs); cards are big leaves up close.
- 2026-11-29 D-131 parts EXPORTED (by me, driving MakeHuman 1.3 on screen): assets/characters/makehuman_parts/ - 4 bodies
  (body_male_avg / male_heavy / female_avg / female_heavy; skins young light male, young dark male, young light female,
  young "lightskinned_female_diffuse3"), 8 outfits (male: casual = shirt+jeans, work = overalls; female: casual =
  tee+jeans, shorts = tee+denim shorts; all with shoes01) per build, 6 hairs (female bob / ponytail / long on
  female_avg; male short / messy / afro on male_avg). Game engine skeleton (53 bones), binary FBX, metres, feet on
  ground, ~89 MB with textures. Gotcha: a proxy (hair / clothes) added after typing slider values stays fitted to the
  OLD body until another modifier change - nudge a value (height +0.01 and back) before export; the male hairs were
  re-exported after that. MakeHuman's Save As dialog froze under remote input (user restarted it) - type the name in
  the Export tab's File Name box instead (saves to Documents/makehuman/v1py3/exports, then copied over).
- 2026-11-29 D-131 creator DONE (not pushed): HumanoidRetarget (UAL -> MakeHuman, 12 clips, ~200-300 ms the first
  time per body file, cached), CharacterAnimator keys retarget_from / hide_mesh_re / skin_texture / parts /
  fix_normals, model mh_human, appearance.json + AppearanceRules + creator rows rewritten. tests/creator_test 0
  failures; tests/mh_body_test: 40-52k triangles per body (LODs rebuilt after the normal fix), 4 bodies idle / running
  at ~180 fps, GPU 0.8-1.9 ms, update() 0.2-0.4 ms for all four, gun grips 0.000 m. MakeHuman textures re-imported
  VRAM + mipmaps (normal maps flagged). Known: hands stay open around guns; old saves' looks reset to the default
  (the old UBC keys are gone); Performance TIME_PROCESS in that test is unreliable (18 ms with nothing on screen).
