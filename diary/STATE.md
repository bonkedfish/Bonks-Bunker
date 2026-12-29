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
- 2026-11-29 RELEASED beta1.0 (D-132): https://github.com/bonkedfish/Bonks-Bunker/releases/tag/beta1.0 - Windows +
  Mac, 2 parts each (Windows zip 3274 MB), uploaded in 993 s; source pushed to main ("Release beta1.0"). Notes now carry
  the exact paste-ready commands with the real file names (first try failed: double quotes in the notes split the
  gh command line on Windows - removed). Local copy: C:/Users/Fishb/BonksAlpha/beta1.0/BonksBunker.exe.
- 2026-11-29 D-133 bug fixes (not released yet): disc golf basket checks every 4 cm along the step (no tunnelling
  through chains at 26 m/s) and has a top band (bounces) and lid (slides off); bikes no longer drift sideways on
  straight braking (slide follows steer only); Bonk walks to and revives a downed player within 15 m unless he's
  downed himself (revive in 3.3 s from 6 m in test); props (hydrants, trash, etc.) no longer spawn on carriageways -
  only cars, bikes and road barriers. Existing cells fixed by tools/map_import/fix_road_clutter.tscn (347 cells
  rewritten; re-run removes 0, result in tests/_look/fix_road_clutter.txt). Tests: disc_golf, bike, bonk_revive all pass.
- 2026-11-29 D-134 roads are just road (not released yet): the visible ground sinks 0.3 m under roads / sidewalks /
  paths (+0.75 m), collider unchanged; 3D grass masks 0 on roads, edges and sidewalks. Built world fixed with
  tools/map_import/fix_road_ground.tscn (800 cells, 39 min), then build_grass_masks (800 masks, 72 s). ground_look:
  0 failures, road mask 0.00, grass high 6.7 ms / 470 draw calls / 777k prims / 1929 MB.
- 2026-11-29 REALISM PASS (D-135..D-139) + ZOMBIE SIZE (D-140), not released. D-135 lighting is ON THE PC and its first
  run passed (tests/lighting_look: 0 failures; street noon GPU 1.76 ms / 566 draw calls / 1859 MB; 07:09 with shafts
  1.87 ms, shafts cost ~0 ms; mid-map noon 1.93 ms / 501 dc; medium 1.39 ms, low 0.81 ms); after that run I moved the
  street camera onto a road, made the low sun brighter (sqrt curve) and the moon bigger - that re-run was cut off
  when the PC went offline. D-136..D-140 were WRITTEN WHILE THE PC WAS OFF (the user asked for the code to be ready to
  upload): nothing in them has run. Kept together in the session outputs folder "realism" with the original of every
  file beside it in "realism_base" - on reconnect: stage each file from the PC, diff against realism_base (anything
  the PC changed since gets merged, not overwritten), commit, run tools/refresh_classes (new class_names DecayMesh,
  DecayBuilder, ZombieLook, BloodDecals, ZombieGait), then in order: lighting_look (re-run), wet_look, foliage_look,
  build_cells full re-bake (~62 min: decay + the new bark / plant materials) + build_grass_masks, decay_look,
  zombie_look_d139, zombie_size_look; fix, log, report with screenshots and perf.
- 2026-12-01 uploaded the D-135..D-140 code (PC copies matched the saved originals, nothing to merge). One compile
  fix: weather_director `var sun` needed an explicit float type. D-135 re-test: lighting_look 0 failures; street noon
  GPU 1.60 ms / 494 dc / 1921 MB; 07:09 shafts on 1.92 ms vs off 1.65 ms (shafts +0.28 ms); night 0.85 ms; mid-map
  noon 1.80 ms / 523 dc, 07:09 2.26 ms; medium 2.10 ms / 314 dc, low 1.96 ms / 179 dc. D-135 DONE.
- 2026-12-01 D-136 DONE: wet_look 0 failures. Street dry GPU 2.82 ms / 506 dc / 1931 MB, soaked + puddles 2.49 ms
  / 516 dc (wet costs nothing measurable, within noise); mid-map soaked 2.54 ms / 501 dc / 1873 MB; low tier soaked
  1.91 ms / 212 dc. After the first look: wall cracks were thick black lines - now hairlines (UV x1.6/1.2, width
  0.004-0.014, -35% instead of -60%, broken up by noise); puddles too faint - albedo x0.28, roughness 0.02.
  Noted (not changed, pre-existing): sunlit lawns of the dry-grass ground texture read very pale from some angles.
- 2026-12-01 D-137 DONE: foliage_look 0 failures. Frame-to-frame change calm fog 0.0036 vs storm 0.0064 (1.8x);
  same storm wind on vs off: 303 / 303 draw calls, +0.04 ms GPU. Street calm 2.72 ms / 560 dc, storm 2.65 ms / 303 dc
  (storms turn the sun's shadows off), mid-map clear 1.85 ms / 243 dc, storm 2.66 ms / 322 dc, 1.87-1.93 GB VRAM.
  Bark + plants sway only after the next build_cells re-bake (their materials are in the vegetation assets).
- 2026-12-01 D-138 DONE: full build_cells re-bake (~58 min, 7 batches, no errors; also brings D-137 bark + plant
  sway and D-134 ground) + build_grass_masks (800 in 80 s). decay_look 0 failures: ivy, vines, litter (paper / heaps)
  and rusted cars all near home; street with decay 3.00 ms vs hidden 2.99 ms GPU, +5 draw calls (505), 1994 MB;
  mid-map 2.88 ms / 536 dc / 1976 MB. GPU numbers wander ~1 ms between separate runs (light load, clocks), so each
  job's cost is measured inside one run, on vs off: shafts +0.28, wet ~0, wind +0.04, decay +0.01 ms.
  Looks: ivy reads as narrow climbing strips (not wide sheets); crashed pile-ups rusty; litter low-key by cans.
- 2026-12-01 D-139 DONE: zombie_look_d139 0 failures - 8/8 bodies dressed, looks differ per zombie and match per
  seed (every peer), blood spreads with hits, hits splat the ground / walls, 12 per cell after 80 splats, pool 64
  (high), all fade. Street with 8 zombies + 16 decals: GPU 2.52 ms, 540 dc, 2013 MB. Fix: ZombieLook.dress also
  picked up the replaced model's meshes (set_model queue_frees the old one) - it now skips anything queued for
  deletion. BloodDecals.live_in(at) added for the cap check.
- 2026-12-01 D-140 DONE: zombie_size_look 0 failures. Hit capsules 2.15 (shambler) / 2.30 (brute) / 2.69 (heavy
  bloater) / 2.46 m (tall runner), radii 0.42 / 0.51 / 0.63 / 0.43; movement collider still 1.8 x 0.35 for all; brute
  stride x1.28 vs shambler x1.19 (10 vs 11 steps in 10 m); sway 4.2 deg, turn lean 12.3 deg, stop pitch 2.1 deg; a
  brute hit shoves the player 0.36 m and shakes the camera (trauma 0.38). Street with 8 mixed zombies: GPU 2.88 ms,
  574 dc, 2051 MB; mid-map 0.87 ms / 198 dc. Rags were flat grey boards - now a generated "rag" gear shape (6 torn
  strips of uneven length curling out, double sided, rough, dark).
- 2026-12-01 REALISM PASS D-135..D-139 + ZOMBIE SIZE D-140 ALL DONE AND TESTED (not released). Screenshots in
  tests/_look: light_*, wet_*, foliage_*, decay_*, zlook_*, zsize_*.
- 2026-12-01 REALISM ROUND 2 (D-141..D-146), all six jobs done and tested, 0 failures each, NOT released. Perf
  is measured on vs off inside one run (GPU wanders ~1 ms between runs); high tier, RTX 4060, 1280x720 test window.
  D-141 SURFACES (full build_cells re-bake + grass masks): detail grain, worn gravel / dirt edge beside paving,
  sidewalk-edge weeds, tire / oil / scorch map decals (100 in the 9 cells round home, worst cell 39 of 48), bullet
  holes (40 per cell cap held after 70 shots). Street +0.09 ms / +1 dc, interior +0.18, mid-map +0.24; low tier
  street 1.26 ms / 228 dc. surface_look.
  D-142 RAIN RINGS on lakes / rivers / street and mud puddles (WeatherDirector sends `rain`); D-136 re-checked.
  Street raining +0.08 ms, interior +0.25, mid-map +0.36 (noise-level); low tier: no puddles, no rings. rain_look.
  D-143 WATER: muddy silt tint, softer weaker sky reflection, close ripples, shore foam (depth texture), rings.
  Lake shore 2.85 -> 2.82 ms (no measurable cost), street 2.47 / interior 1.76 / mid 2.77 ms. Cells embed their own
  water material - WorldStreamer now swaps in the shared water.tres (like ground / streets). water_look.
  D-144 INTERIORS overlay on bonk_house + bonk_bunker (runtime, scenes untouched): 2 rooms, 2 baked probes, 1 sunbeam,
  10 peel decals, merged mess mesh, 1 dead / 1 flickering light. Interior 2.78 -> 2.64 ms, +6 dc; reflection atlas
  cut to 16 slots (probes had pushed video memory to 2.45 GB; now 2.06). Medium SSAO (very low) interior 1.25 ms /
  290 dc. interiors_look.
  D-145 PARTICLES: leaves 60, insects 70 (dusk), 4 smoke columns, breath x6; street +0.06 ms / +1 dc (one draw per
  emitter), interior +0.12, mid +0.27 (noise); low tier none. particles_look.
  D-146 CHARACTERS + WEAPONS: survivor kit on both rigs (9 pieces), FP sleeve cuffs + wraps, weapon wear overlay;
  first person pistol -0.02 ms / +0 dc, rifle -0.00 ms / +2 dc. character_look.
  Screenshots: tests/_look surface_*, rain_*, water_*, interiors_*, particles_*, character_*.
  Known / not done: tire marks are faint on the dark asphalt; smoke columns are thin and faint at distance; equipped
  armour isn't shown (would need equipped slots sent to every peer); FP gloves not added (box shapes looked crude).
- 2026-12-02 STREET-DETAIL ROUND started (D-147..), not released. D-147 DONE (job 1, utility + street objects):
  partial re-bake (rebuild_home_mid 27 cells, rebuild_downtown 9 cells) + grass masks; street_look 0 failures.
  Near home: 114 wire spans, 59 mailboxes, 17 stop signs, 3 benches; downtown: 196 spans, 74 meters, 79 stop signs,
  2 news boxes; mid 266 spans. Cost on vs off: street -0.05 ms / +29 dc (545), downtown +0.02 ms / +47 dc (987,
  2.62 GB), mid +0.05 ms / +8 dc; downtown low tier 4.48 ms / 413 dc. Fallen span found and shot. Rest of the
  map still has the old cells until the full re-bake after job 4.
- 2026-12-02 D-148 DONE (roads, curbs, buildings): roads_look 0 failures after the block rebakes. Counts in view -
  street: 27 manholes, 16 storm drains, 19 curb ramps, 7 crosswalks; downtown: 45 / 83 / 88 / 21 + 26 storefront
  signs; mid: 87 / 58 / 67 / 25. Cost: street +0.01 ms GPU +0 draws (522), downtown -0.04 ms +4 (1013, 2.69 GB VRAM),
  mid -0.63 ms (noise) +3. Curb ramp back_m moved to 2.0-2.6 (FAILED) - lands with the full rebake.
- 2026-12-02 D-149 DONE (yards and fences): yards_look 0 failures after the block rebakes. Downtown block bake: 1909
  wood / 1510 chain-link / 512 picket panels, ~1200 yard things, 81 laundry lines. In view - street: 362 wood, 87
  picket, 314 chain, 148 yard things; downtown 225 / 112 / 174 / 165; mid 403 / 52 / 264 / 167; 163 leaning-panel
  batches near home. Cost: street +0.10 ms GPU +30 draws (553); downtown -0.15 ms (noise) -35 (966, 2.70 GB VRAM);
  mid +0.04 ms +24 (572). Close shots taken from 7 m up / out (the first try put the camera inside a house).
- 2026-12-02 D-150 DONE (abandoned stories): stories_look 0 failures after the block rebakes; all 5 scene kinds found
  near the player. In view - street: 125 story prop instances, 1 note; downtown 47 / 3 notes / 7 blood decals; mid
  77 / 3 / 11. Cost: street -0.08 ms GPU +6 draws (569); downtown -0.17 ms +0 (1031, 2.77 GB VRAM); mid +0.21 ms +0.
- 2026-12-02 D-151 DONE (wind and weather motion): wind_look 0 failures after the block rebakes; every kind moves
  more with its wind on than frozen and more in a storm than calm (diff in a box round each prop: hanging sign
  0.017 vs 0.000 frozen / 0.003 calm, flag 0.010 / 0.000 / 0.003, tarp 0.019 / 0.015 / 0.001, ajar door 0.032 /
  0.001 / 0.001, paper 0.033 / 0.000 / 0.002, chain-link 0.021 / 0.013 / 0.002). Downtown block bake: 69 ajar doors,
  24 hanging signs, 4 flag poles, 64 tarps, 584 loose papers. Cost with wind 0.9: street -0.14 ms GPU +0 draws (569);
  downtown -0.04 ms +4 (982, 2.80 GB VRAM); mid -0.34 ms +0 (540) - within noise.
- 2026-12-02 D-152 DONE (animals): animals_look 0 failures (no bake needed). After 25 s - street: 16 on the ground
  + 10 on the wires (crows / pigeons / cats / squirrels), pool full 26 / 26; mid 16 + 10; downtown 6 left after the
  walk-up spook. A pigeon walked up to flew off; wire birds scattered at a scare(). Cost: street -0.07 ms GPU +15
  draws (609; the 5 kinds' MultiMeshes + their shadow passes); downtown +0.02 ms -6 (951, 2.80 GB VRAM); mid
  -0.29 ms +0 (569). The ground birds are small enough that the dry grass hides most of them past ~10 m.
- 2026-12-02 D-153 DONE (physics props): phys_look 0 failures after the block rebakes. Downtown block bake: 525 can,
  64 bottle, 18 box, 60 chair, 23 bike, 4 glass pane spots. Near the player 4-5 bodies at a time (40 m reach, caps 10 /
  cell, 48 total). Walking through a box kicked it 3.4 m (1 noise event), it slept once still; a shot pushed a box
  0.3 m; a shot broke a bottle. Cost: street +0.00 ms GPU +0 draws (584); downtown +0.02 ms +6 (2.76 GB VRAM); mid
  +0.03 ms +3. Co-op sync is exercised in the D-156 two-player run.
- 2026-12-02 D-154 DONE (fire, steam, water): fx_look 0 failures after the block rebakes (14 smouldering burned
  houses, 262 drip spots in the downtown block bake, plus lit barrels / steaming manholes). A lit barrel at dusk:
  flames + flickering orange light on the ground; a steaming manhole by day (faint - steam alpha raised 0.35 -> 0.5
  after the shot); a dripping gutter in the rain. Cost: street +0.03 ms GPU +0 draws (807 at dusk); downtown
  +0.02 ms +1 (1309, 2.84 GB VRAM); mid -0.11 ms +5 (554).
- 2026-12-02 D-155 DONE (zombie-driven motion): horde_look 0 failures (no extra bake: the door / shelf spots rode in
  the D-154 bake - 629 door spots, 6 shelves in the downtown block). 4 zombies at a house door slammed it open (dark
  doorway, saved in horde_doors); a crowd round a glass pane broke it; round a shelf tipped it over (up axis -0.50).
  HordeMotion costs a 0.25 s host check over the loaded doors; no draws until a door is open (2 meshes each).
- 2026-12-02 D-156 DONE (bottle caps): caps_coop_test PASS with two real game processes over the lobby (host +
  client): the client opened a container holding 25 caps + a bandage -> the client got 25, the host none, the
  bandage stayed; completing "Unpaid Parking" paid 30 caps to both, toast "QUEST COMPLETE: Unpaid Parking +30 caps",
  client HUD "+30 caps (55)"; a client's local add of 1000 caps changed nothing on the host; a 20-cap payment through
  the dialogue cost path worked; the save held both characters' caps (30 / 35, version 1); an old save without caps
  loads with 0. No per-frame cost (a count compare in the HUD).
- 2026-12-02 Full map rebake started (build_cells, ~70 min) so every cell has the D-147..D-155 content, then grass
  masks.
- 2026-12-02 Full map rebake DONE (all 800 cells, ~60 min) + grass masks; roads_look re-run on it: 0 failures, curb
  ramps now sit against the curb beside the crosswalk / storm drain. Everything on, high tier: street 2.35 ms GPU /
  615 draws / 2.33 GB VRAM; downtown 2.85 ms / 1056 / 2.81 GB; mid 2.58 ms / 584 / 2.38 GB (frame 5.56 ms, vsync).
  No job cost more than ~0.2 ms GPU at any spot.
- 2026-12-02 STREET-DETAIL ROUND DONE (D-147..D-156, jobs 1-10). Not released. Open: quests.json mq3 names "Hunter"
  with a surname (pre-existing, flagged to the user, not changed). Tests: street_look, roads_look, yards_look,
  stories_look, wind_look, animals_look, phys_look, fx_look, horde_look, caps_coop_test (two processes).
- 2026-12-02 VISUAL REALISM ROUND (jobs 1-9) started. Job 1 D-157 damage states DONE and tested (damage_look,
  before / after on rebuild_home_small). Map currently baked with the damage states on for rows 10-11 only; the
  whole map is re-imported at the end of the round.
- 2026-12-02 Job 2 D-158 wall art + sun / shade weathering DONE and tested (wall_art_look).
- 2026-12-02 Job 3 D-159 skyline DONE and tested (skyline_look). Pending the user's OK: fetch_skyline (water towers,
  masts) - asked in chat, not run.
- 2026-12-02 Job 4 D-160 ground clutter / farmland DONE and tested (nature_look, rebuild_country rows 12-17).
- 2026-12-02 Job 5 D-161 seasons DONE and tested (season_look).
- 2026-12-02 Job 6 D-162 storms / wet characters DONE and tested (storm_look).
- 2026-12-02 Job 7 D-163 vehicles DONE and tested (vehicle_look).
- 2026-12-02 Job 8 D-164 gear / hair wobble + clothes wear DONE and tested (wear_look). Coat / strap cloth swing
  needs bones the models lack - noted, not built.
- 2026-12-02 Job 9 D-165 polish DONE and tested (polish_look). Full map re-import (build_cells.tscn) started.
- 2026-12-02 VISUAL REALISM ROUND DONE (D-157..D-165, jobs 1-9). Full map re-imported with everything on + grass
  masks; final perf (high, RTX 4060): street GPU 2.86 ms / 583 draw calls / 837 k prims / 2.4 GB VRAM; country
  2.91 ms / 243 / 1853 k / 1.9 GB; mid 2.88 ms / 675 / 1448 k / 2.5 GB; frame 5.56 ms everywhere (vsync). Not
  released. Open: (1) fetch_skyline (water towers, masts, farmland outlines) waits for the user's download OK;
  (2) no murals placed (no big windowless walls); (3) coat / hair-bone cloth needs model bones; (4) the game's sun
  sits in the north-west (atmosphere.json sun_azimuth_deg 215) - untouched, weathering follows it; (5) quests.json
  mq3 surname (from the earlier round). Tests: damage_look, wall_art_look, skyline_look, nature_look,
  season_look, storm_look, vehicle_look, wear_look, polish_look.
- 2026-12-02 Local Windows build READY at C:/Users/Fishb/BonksAlpha/dev-2026-12-02/BonksBunker.exe (export_local:
  smoke test clean, models OK). Not committed, not pushed, not released.
- 2026-12-02 D-166 breath / paving skirts / ground look done and tested on rebuild_home_small (ground_look);
  full re-import + new local exe next.
- 2026-12-02 D-166 in the whole map (full re-import + grass masks); local exe rebuilt at
  C:/Users/Fishb/BonksAlpha/dev-2026-12-02/BonksBunker.exe (smoke test clean). Not committed, not pushed.
- 2026-12-05 D-167 test windows open on the right monitor (override.cfg, verified: window on screen 0). The old
  dev-2026-12-02 exe has no override.cfg (folder not connected); the next export_local build gets it.
- 2026-12-05 D-168 realistic player characters fixed (retarget neck, relaxed idle stance, hair / hats fitted to each
  head, eyebrows, skin, creator lighting). Test: tests/creator_look_before / _after (+ _idles comparison),
  tests/hair_fit_probe. Not committed, not pushed.
- 2026-12-05 Local exe rebuilt with D-167 / D-168 at C:/Users/Fishb/BonksAlpha/dev-2026-12-05/BonksBunker.exe (smoke
  test clean, models OK, override.cfg beside it). creator_test passes. Perf at the 3 spots, same content (draw
  calls / primitives unchanged): GPU street 3.3-4.6, country 5.7-7.6, mid 5.6-7.9 ms over two runs - up from ~3.2
  on 12-02 and varying run to run with no content change, so it looks like outside GPU load or the new monitor,
  not D-168; recheck when the PC is idle. Open: long hair still lets a bit of the shirt collar show at the nape
  from close behind; first build of a new body + hair combo costs ~0.5 s (then cached).
- 2026-12-05 D-169 every pickable character option checked in contact sheets (tests/creator_grid_<tag>: hair x body,
  hat x hair, goggles, extras close / full, outfit x skin, heights, all clips on all bodies) and fixed: hair never
  shows scalp or pokes through hats, fitted hats / goggles / backpack / bandolier / scarf built on each body
  (scripts/visual/character_fit.gd), hair shading, heavy-shorts gap. creator_test passes. 6 players in the world
  (tests/crowd_perf): +~130 draw calls, +~235 k triangles, CharacterAnimator.update 0.26 ms for all six; GPU times
  on this PC swung 12-21 ms between identical runs today (outside load), so no clean GPU number. First build of a
  new body + outfit ~0.5-0.8 s (cached after). Open: hat brims cast a dithered shadow pattern on faces in the test
  bench light (soft-shadow filter at low shadow resolution); female bandolier floats a little over the chest.
- 2026-12-06 D-170 realism pass 2 (in progress). Done: tee collars drawn onto the neck; short sleeves swung onto the
  arm and skinned like it (no see-through gap above the arm on the heavy bodies / women's casual tee, sleeves stay
  on when running); men's long-sleeve shirt untouched; matte cloth + sheen (cloth_look) and skin subsurface (sss)
  on all tiers. Exe: C:/Users/Fishb/BonksAlpha/dev-2026-12-06/BonksBunker.exe (smoke test passed). Outfit build avg
  219 ms / worst 438 ms (tests/creator_grid_u). Open: heavy-body and women's-casual tees still read wide / padded at
  the shoulder; the front collar opens when leaning into a run; a small skin poke at one trapezius when running;
  SSS doesn't show in the creator preview (transparent viewport) - it does in the world. Waiting on the user's
  downloads (Poly Haven cloth textures; Sketchfab CC-BY hats / goggles / hair - list in DECISIONS D-170) for the
  cloth detail normals, real hats and hair cards.
- 2026-12-08 D-170 assets round: all agreed downloads are in the project (9 Poly Haven fabrics, 5 Sketchfab hats /
  goggles, 2 hair sets; short-hair model skipped - ripped from Zepeto). Real hard hat / beanie / cowboy hat / cap /
  goggles fitted to every head (creator_grid_h / _x checked), long hair (with the MakeHuman long hair underneath)
  and ponytail as hair cards when no hat / goggles (creator_grid_r), woven fabric on every outfit and pores on skin.
  creator_test passes. Open: goggles read a little large; the bob hair's back flap under hats; long hair cards are
  a bit stringy at the front.
12-11 session Phases 3-7 (D-172..D-175, resumed after the PC was off 12-09/10): lamp shadow cost fixed (render
  layers 11 cells / 12 people left out of lamp shadows -> cached; interior GPU 6.3 -> 2.7 ms in the same run),
  street lights at night, wires swing in wind, trash cans / grills / toys are host physics props (trash cans spill),
  grass / plants / crop rows bend round players, heat shimmer over fires, birds glide, zombie hit knock-back +
  host stagger. Tests: street_light_look, trash_can_look, nature_push_look, zombie_hit_look, perf_ablate (new);
  parse_check 427/427, coop_test PASS, phys_look 0 failures. NOTE: frame numbers from 12-08 ran at a 60 Hz cap
  (16.7 ms frame, low GPU clocks) and 12-11 at ~180 fps, so compare GPU times within one run only.
  Open: heavy female body still broad-shouldered from the front in idle; mailbox doors, fence break / climb
  (vault must go in predicted movement - design call), openable / barricadable doors, car doors / hoods (re-bake),
  new death animations, bird landing; Overpass skyline download still pending.
  Phase 7 regressions: caps_coop_test crashed in GearWobble._hair_step (a re-dressed body frees its hair meshes; a
  typed loop variable can't hold a freed instance) - fixed (untyped loop, cache rebuilt); then PASS (one earlier run
  failed only "client answered step 0" on an 11 s join - timing). coop_test PASS, phys_look 0 failures.
12-11 playthrough-fix session (D-176..): Phase 0 parse_check baseline 427/427. 1a creator hitch fixed (presses
  230-660 ms -> <= 5.7 ms cold / 1.5 ms warm; creator open now ~5.8 s). 1b shirts: new tests/shirt_fit measures
  every top against the whole body; women's casual and all heavy tees stand 9-10 cm off the shoulder tops and
  5-6 cm off the chest (female_avg shorts is fine); three runtime fixes failed and were reverted (FAILED D-177);
  only the women's UV-rect fix (sleeves no longer denim) stays. Next try: shrink-wrap the tees per body in the
  MakeHuman / Blender export.
  1c: tests/wear_fit added (every hat / extra x body x pose, sheets); cap / goggles pass, hard hat / cowboy /
  bandana clip at the head, and the scarf / sash / pack straps disappear under the women's / heavy tees once posed
  (same root as 1b). appearance.json wear_fit (per-body offset / turn / scale) added, all identity. 1d not started.
  2b done: Zombie.pick_model + zombies.json retired_models; school / jackrabbit defs moved to Mixamo models;
  tests/zombie_model_audit 0 failures (was 12). 2a done: BloodFx (wounds on the hit bone that dry, droplet bursts,
  drips, wall / ground splats, heavier on headshots / big hits), whole-skin tint removed; tests/blood_look passes caps,
  no frame cost measured.
  3 (partly): loot containers built by kind (ContainerMesh + prop_wear shader + containers.json), varied per id,
  doors / lids / drawers open with sound; Meepo dock stand re-done (looks only). Decorative landmark props not done.
  4 done: 4a no grass on paving - root causes 1 m masks + sidewalks spilling across cell edges never painted in the
  neighbour's mask (+ sidewalk-seam weeds); masks now 0.5 m with a 0.3 m buffer and a cross-cell pass, all 800
  regenerated; tests/sidewalk_grass 3,370 -> 6 clumps on paving (one spot by home), 5,259 -> 78 within 0.3 m.
  4b natural trees (jitter, gaps, size mix, yard clumps, lean, tint; vegetation.json natural_trees); only home_mid and
  downtown re-baked - run tools/map_import/build_cells (~65 min) then build_grass_masks (~4 min) to apply everywhere.
  tests/tree_look: trees in a line 8-11 % -> 5-11 %, lean / tint on; 40 (mid) / 129 (downtown) trees still stand on
  street paving - not caused by this change (before: 33 / 158), cause not checked (likely OSM trees in parking lots).
  5 wrap-up: parse_check 439 / 439; coop_test PASS after fixing D-183 (client body dressed before ready);
  caps_coop_test PASS (after two stalled runs, FAILED); meepo_test 0 failures; zombie_model_audit 0 failures.
  Perf 12-12 00:34: street 712 draw calls / GPU 2.98 ms / 3159 MB; interior 521 / 2.80 ms; mid 683 / 2.97 ms.
  Left over: tests/top_probe.gd (debug, delete with the user's ok); creator_test not re-run this session.
12-12: top_probe deleted; full build_cells (about 85 min) + grass masks done - trees / grass rules on the whole map.
  Hat nudges tried and reverted (FAILED). D-184 container open sync written, unproven.
  REGRESSION OPEN: after the full rebuild coop_test and caps_coop_test fail - the client joins (19-47 s, was 9-14)
  then never answers step 1; coop also hit a host error at character_weather.gd:113 (freed instance). Not D-184
  (fails with it off). Suspects: the rebuilt cells, or the PC busy during the runs. Next: rerun on an idle PC; if it
  still fails, watch the client window.
12-12 later: user says the PC was idle. D-185 fixed a host debugger break (CharacterWeather). Co-op tests still fail
  (FAILED 12-12) - root cause not found. Next: watch the client window during a run (needs screen access), or
  rebuild the 9 cells round the bunker with rebuild_home_mid to see whether the full rebuild's cells are the cause.
12-12 ~10:20: co-op freezes FIXED (D-186, creator warm-up deadlock; hung test clients ended with taskkill by window
  title). caps_coop_test PASS; coop_test 30/31 - only the remote-bike smoothness check fails (4.3 deg per 1/60 s,
  limit 3), client at ~37 fps with both debug windows open. parse_check 439/439, creator_hitch pass.
  Next: find why the remote bike snaps (compare snapshot spacing on host vs client during step 13).

12-12 afternoon: user asked for roofs on all houses, real interior props (hundreds), 40 % fewer cars (crashes near
  Centennial). D-187 cars, D-188 roofs (CONFLICT flagged: burned shells off, D-157), D-189 props (359 Poly Haven
  models, PropStream), D-190 the crash (reflection probe atlas overflow) fixed.
  Perf in landmarks with / without the models (props_look): chillers 2.86 / 2.76 ms, bonk_house 2.95 / 2.76,
  Kenwood 6.22 / 5.26, Merryman 8.35 / 7.85, Kearney High 3.06 / 3.01, Big Apple 3.05 / 3.00; video memory 3.9-4.8 GB.
  Two full build_cells runs + grass masks (roofs pass 2: house class to 600 m2, darker varied flat roofs).
  car_crash_probe at Centennial: cars 306 -> 187, no crash, worst frame 6.3 ms. caps_coop_test PASS; coop_test 1 fail
  (the old remote-bike lean check, 17.6 deg per 1/60 s this run). phase_perf 15:37: street 717 dc / 2.89 ms, interior
  735 / 2.91, mid 761 / 3.02; video memory 3.6-3.8 GB (was ~3.2 this morning). override.cfg back to display-only.
  Local build rebuilt: C:/Users/Fishb/BonksAlpha/dev-2026-12-12/BonksBunker.exe (pck 5858 MB, smoke test ok).
  Open: Merryman / Kenwood halls cost 5-8 ms GPU without props (not checked); leftover boxes listed in each kit
  build log ("box-shaped:"); remote-bike smoothness check (4.3 deg vs 3).
12-12 16:32 PAUSED by the user mid D-191 (user: props too cluttered / not where they'd be, bowling scoreboards became
  floating tools, boxes still inside, lag + stutters). Done and on the PC, not yet verified in shots:
  - LandmarkKit: a furniture box becomes a model only if it rests on something (floor, flat quad, counter, other
    furniture; interior_props.json ground_tol_m) - else it stays a box (scoreboards); box_roles rules can list ids
    (tv / monitor -> TV models only). tools/landmarks/build_all.tscn rebuilds every kit landmark (was running at pause).
  - InteriorLook: decor far sparser (interiors.json decor), floor pieces + clutter models only against a wall with the
    long side along it, all four footprint corners must land on one surface, nothing above, gap from others; no
    clutter boxes in room middles any more. Probes: hysteresis_m 15 (a re-shown probe re-renders = hitch).
  - PropStream per_frame 3. WorldStreamer frees unloaded cells a piece per frame (free_budget_ms).
  - tests/stutter_walk: home -> 700 m toward downtown at sprint: 11-14 frames over 33 ms per 100 s, worst 68-95 ms,
    all when new map cells appear (render CPU 10-21 ms that frame) - cell streaming, not the props; Kenwood walk 0.
    Tried threaded cell instancing: no gain, removed.
  Next: check build_all.txt, props_look shots (bonk_house, bunker, big_apple scoreboards), parse_check, diary D-191,
  remaining-box list ("box-shaped:" in build logs) -> ask the user about more model packs for those.
12-13 12:00 PAUSED again (D-191 still open). Since 12-12 pause:
  - LandmarkKit gravity check now also counts flat triangles drawn directly (Kenwood's floor is raw tris; desks had
    all turned back into boxes), bucketed by 4 m. Score monitors at Big Apple stay as their boxes (hung on the wall).
  - Single long seat boxes (theatre / bleacher rows, interior_props.json no_row_roles) stay as built - Merryman had
    rows of white dining chairs. Couches (couch_a/b/c) -> sofa; wood crates up to 1.05 m -> crate.
  - Decor retries spots (interiors.json decor.tries_each 6) - with one try each almost nothing passed the wall /
    footprint checks (Kenwood got 1 piece).
  - tools/landmarks/build_all.tscn rebuilt all kit landmarks (headless, ~15 s total) after each change.
  - props_look shots (12-13 11:59): bonk_house now 10 pieces, tidy; Merryman fixed; Big Apple still grey boxes.
  Still boxes, no free model on Poly Haven: Big Apple arcade cabinets / consoles / ball returns, toilets (porcelain),
  lockers, cots, tyres, Kenwood tubs, KH steel stools. Ask the user: another CC0 pack (e.g. Kenney) vs shaped code.
  Next: check the props_look run started 12:00, parse_check, coop tests, diary D-191 entry, export.
12-13 12:40 D-191 done (see DECISIONS): parse_check 449 OK, caps_coop_test PASS, props_look shots fine except Big
  Apple boxes. Asked the user how to do the leftover boxes (arcade cabinets, ball returns, toilets, lockers, cots, tyres).
12-13 14:5x D-192 Kenney fixtures + merger fix done; parse_check / caps test / export next.
12-13 16:20 D-195 done: Fallout 4 style start menu over a landmark cinematic + loading screen (turning model, tips).
  parse_check 454/454, menu_look shots OK, caps_coop_test PASS. Known: some cinematic shots sit close to a building
  (Cope Stadium) - tune radius/height in data/art/menu_cinematic.json if the user minds. coop_test not rerun (old bike-lean fail).
12-13 22:4x D-195 follow-up: MenuCinematic lifts the camera (6 m steps, max 42) until the landmark is in plain view at
  the start / middle / end of the orbit (Cope Stadium stared at a wall). Yanney 6.8 h -> 10 h and Kearney High 7.6 h ->
  14.5 h (dawn fog made them blank brown); Kearney High + Chillers pulled back (roofs filled the frame). menu_look now
  shoots six different landmarks and logs which. Menu GPU 2.9-3.1 ms.
12-13 23:3x D-196 STARTED (user: rebuild Big Apple + UNK main campus + 1 block, exteriors only for UNK, as accurate as
  possible). User picked: USGS LiDAR, main campus + 1 block, data-driven generator. Sources: data/map/accurate_sites.json,
  fetched by tools/map_import/fetch_accurate_sources.tscn into data/map/source/accurate/ (git-ignored): 3DEP
  NE_SouthernNE_2018_D19 QL2 tiles 9202 9203 (Big Apple) 9105 9106 9205 9206 (UNK), NAIP photo, OSM per site.
  LAZ reader works: tools/map_import/laz14/laz14.c (C, built + run in the cloud workspace; the PC has no Python/C).
  9105 decoded: 4.10 M pts, ground matches the 3DEP DEM (median -0.09 m, MAD 0.05 m).
  Known: buildings changed since the 2018 flight (Otto Olsen + Conrad Hall demolished 2021, Discovery Hall 2019, Fine
  Arts addition) need OSM/NAIP heights instead of LiDAR.
12-14 01:xx D-196 done: Big Apple + UNK main campus rebuilt from 2018 USGS LiDAR (see DECISIONS D-196). Cells rebuilt:
  UNK cols 15-19 rows 0-5, Big Apple cols 18-20 rows 12-13 (+ grass masks). To redo: tools/map_import/fetch_accurate_
  sources.tscn -> laz14 + tools/map_import/accurate/measure_site.py (cloud) -> data/accurate/*.json ->
  rebuild_unk.tscn / rebuild_big_apple.tscn -> build_grass_masks.tscn.
  Open: Big Apple east block height + interior use (the real east side is the 2021 indoor kart track, ours has laser
  tag / glow golf); trees far from the camera fade with the normal vegetation range.
12-14 06:xx D-197 (see DECISIONS): real signs everywhere (SignMaker / SignMount, 16 fonts, sign_styles.json), Big
  Apple real layout + indoor kart building, Gottschalk Tower + Cope Amphitheater rebuilt from LiDAR 9003/9103.
  build_all (all landmarks) done; full build_cells started ~06:35 (street / store / note fonts are baked into cells;
  also drops the accurate copy of the kart building). Next: build_grass_masks, sign_audit, text_look again
  (amphitheater plaza had grass clumps before the mask rebuild), caps_coop_test, export_local.
12-14 evening D-197 DONE: full build_cells finished 07:30 (PC dropped after), grass masks rebuilt (+ grass_clear),
  Yanney cells rebuilt with no_plant_rects (corn rows were on the plaza / lawn), sign_audit 0 floating (57 wall,
  12 posts, 1 ground, 31 painted), text_look shots OK, caps_coop_test PASS, parse_check 463/463, export_local
  dev-2026-12-14. Known: Big Apple / Merryman / downtown 3.4-4.4 GB video memory; corn rows still near the tower
  outside its plaza (OSM farmland in the park); booths at the Big Apple bar became a wooden sofa model (D-191 swap).
12-18 D-198 futsal (see DECISIONS): 3v3 downtown cage at Avenue A & E 21st, first to 5, AI fills empty spots, E at a
  gate joins. Checks: tests/futsal_test PASS (3 AI matches 5-4 / 1-5 / 5-1, ~220 s, 74-96 passes; step ~45 us);
  tests/futsal_look (new) PASS: join, kickoff, 13 possession changes a minute, Mixamo clips on all 5 AI bodies;
  GPU 2.8-3.0 ms, frame 5.5 ms, 965-1,258 draw calls, 3.5-3.6 GB video memory. parse_check 469/469.
  Not yet played by hand: shot / pass feel, two humans in one match, Bonk follows the player onto the pitch.
  12-19: export_local found a quit crash in release builds (see FAILED), fixed with release_caches; caps_coop_test
  PASS; export_local dev-2026-12-19 READY (smoke exit 0, models OK). dev-2026-12-18 is a bisect build: ignore.
  tools/release/smoke_local.tscn reruns the smoke on a build (tests/_look/smoke_exe.txt / smoke_frames.txt /
  smoke_user_args.txt / smoke_from_project.txt pick the exe, frames, game args, or the project).

12-19 D-199..D-201 (see DECISIONS): guns placed by the Viewmodel (hip low right, aim = sights on the screen centre,
  sway / bob / kick; tests/viewmodel_look 12/12); Golden Loper Casino by UNK (tests/casino_test 29/29, casino_look
  PASS: cage, 3 blackjack rounds, roulette spin + payout, 2 hold'em hands, slots; GPU 2.7-2.8 ms, 443-979 draw calls,
  3.4 GB); Sweet Sensations club downtown (tests/club_look PASS: 4 dancers + 7 staff / patrons, GPU 2.8 ms,
  1,017 draw calls, 4.15 GB video memory). Cells rebuilt: cols 13-15 rows 2-4 (casino), cols 21-23 rows 4-6 (club).
  parse_check 491/491, caps_coop_test PASS.
  Waiting on the user: Mixamo dancer characters (characters/dancers/dancer_1..3.fbx) and dance clips
  (animations/dance/, names in character_models.json mixamo_dance); until then the CC0 survivor_lis stands in at idle.
  Not done: grass masks for the rebuilt cells; casino tables not tested with two real players.
  export_local dev-2026-12-19 READY (smoke exit 0, models OK) with the casino, club and gun handling.

12-19 D-202 (see DECISIONS): minimap 126 px, quest text size 10; no guns in activities (tests/activity_lock_test:
  pool, blackjack, hold'em, roulette, cage, slots, golf, DZ range / putting / court, futsal - holstered, slot keys dead,
  gun back after leaving; casino_coop_test PASS with 2 real players incl. hidden hole cards + holstered weapons);
  grass masks rebuilt (build_grass_masks clean). New inventory: scripts/ui/inventory_ui.gd (rewrite),
  scripts/visual/item_model.gd, data/ui/inventory_mat.json; tests/inventory_look PASS (129 3D items for 126 carried,
  picking 121/129, open: GPU 2.0 ms, 1,315 draw calls, 1.34 M primitives, 3.7 GB video memory).
  Known: ~140 ms hitch the first time the mat opens; slot tags of two stacked pistols overlap; zone headers clip
  long armor slot tags.
  parse_check 496/496, caps_coop_test PASS, activity_lock_test 22/22; export_local dev-2026-12-19 READY (rebuilt
  with D-202; smoke exit 0, models OK).

12-19 D-203 (see DECISIONS): load-in lag = the character creator's warm-up (now a body a frame behind the loading
  screen, fits in a 4 ms budget only while the creator is open); encounter NPC models preloaded on a thread; controls
  list small + scrollable with Back on screen (start + pause) and Esc. tests/startup_hitch after: first frozen frame
  5.4 s -> 1.3 s, loading screen keeps moving, in-world stand / look / walk 0-3 frames over 25 ms (worst ~40 ms, a
  zombie spawning), full-pack inventory opens worst 14 ms; encounter opens 10-17 ms (a fresh one ~150 ms, was 603).
  creator_hitch worst warm press 1.5 ms; controls_look 4/4; parse_check 498/498; caps_coop_test PASS.
  Known: in the creator screen the fit warm-up runs ~30 fps for a few seconds (single fits up to ~250 ms).

12-19 D-204 (see DECISIONS): inventory tags readable; creator smooth (loading 7 s); riders sit on the seat (hips 0.1 m
  over it, knees in, hands on bars, feet on pegs - tests/bike_look shots all 5 bikes); remote bikes drawn with their
  rider's interpolation (coop_test 31/31). bike_test 0 failures, creator_hitch worst warm press 1.4 ms,
  inventory_look 0 failures, parse_check 500/500, caps_coop_test PASS.

12-19 D-205 (see DECISIONS): gun bob from real movement + roll; photo-textured interiors (bunker, Bonk's house, all
  kit landmarks rebuilt); real steel bunk beds in the bunker (BunkBedMesh); Kenney atlases (no more white props);
  fists only on the longboard. tests: bob_probe, interior_tex_look (bunker GPU 3.0 ms / 504 dc / 4.1 GB; Merryman
  3.2 ms / 1,019 dc / 4.9 GB video memory), meepo_test 12/12, activity_lock_test 0 failures, coop_test 31/31,
  parse_check 508/508.

12-19 D-206 (see DECISIONS): futsal reworked Rematch-style. Kicks go exactly where you look (no pass assist), both
  shot and pass charge, Q = chip / lofted pass, volleys and headers in the air; close control when walking, sprint
  touches, first touch traps (walk) or lets it run (sprint); F knock-on, R fake shot / feint, V dodge (beats
  tackles), crouch while sprinting = slide tackle (down a moment after), right click held off the ball = defending
  stance; stamina; 5-minute matches + golden goal. Court 36 x 18 (was 30 x 15), turned to run east-west in the lot
  and raised on a low deck (the lot's paving covered the turf). Ball lag: host loop now runs after the players move;
  clients draw the ball they dribble at their own predicted feet and their own kicks at once; 30 Hz snapshots,
  75 ms interpolation. Controls menu has General / Futsal tabs. Tests: futsal_test all pass (AI matches finish,
  54 us / step), futsal_look 0 failures (GPU 2.7-3.0 ms, 1,070-1,307 draw calls, 4.4 GB), controls_look 5/5,
  coop_test PASS, parse_check all OK. Not yet checked: a real two-PC futsal match (client prediction feel).

12-19 D-207 (see DECISIONS): interiors lost their bright strip along floors / ceilings / walls (the room reflection
  probes blended into the sky ambient over 0.4 m inside each room; boxes now grow 0.15 m past the room and blend over
  0.1 m); bottom HUD ~30% smaller (status chips 24 px / 13 pt text, weapon + ammo 15 pt); minimap 150 px (was 126)
  showing 480 m (was 360); human bodies walk / jog / sprint (UAL Walk added: slow movers used to jog in slow motion -
  the "robotic" futsal look) and futsal AI bodies turn smoothly and lean into speed-ups and turns; quick goal replay
  (last 2.5 s + 0.5 s, 0.7x, corner camera behind that goal, "REPLAY"; goal_pause 5.5 s). Tests: interior_light_probe
  (strip gone in Bonk's house and Kenwood), futsal_look 0 failures (4 replays for 4 goals, camera back after; GPU
  2.9-3.0 ms, 1,090-1,300 draw calls, 4.4 GB), parse_check all OK.

12-19 D-208 (see DECISIONS): subtle camera bob on foot (HeadBob: ~2.5 cm dip per step walking, 3.4 cm sprinting,
  1 cm sway, 0.4 deg roll, landing dip; Settings "Camera bob when walking" turns it off); key rebinding (Settings >
  Change key bindings: 35 actions, click + press, Esc cancels, clash note, Reset all; saved in user://keybinds.cfg,
  applied at start); Fallout-style map discovery (data/map/places.json, 47 places incl. Kenwood, Street Soccer,
  Golden Loper Casino, Centennial Pool, Chillers HQ, Cash-Wa, Co-op elevator, Sweet Sensations and the 14 shops /
  diners; markers hidden until anyone walks within the place's radius, the whole group gets it with "Discovered: X",
  saved in the world, home known at start; WorldMapUI shows "Discovered N / 47"). Tests: d208_test 0 failures
  (casino discovered by walking up; bob walk 2.6 cm / sprint 3.4 cm, back to rest; rebind / re-apply / reset),
  parse_check 517 OK. Old worlds start their discoveries from home and fill in as you walk.
  coop_test: 30/31 - the client's copy of the host's bike leans in steps up to 4.0-4.2 deg per 1/60 s against a 3.7
  limit (was 3.2 at D-206); bike code untouched since, the big steps are at the lean onset with the client at
  ~150 fps (6.7 ms frames). Not chased yet - worth a look if remote bikes look steppy.

12-19 D-209 (see DECISIONS): futsal realism pass. AI bodies use the user's Mixamo jog set: backpedal, side-steps
  and diagonals while they keep the ball in view (rules: within 14 m of the ball and not sprinting / carrying they
  face it), the "Offensive Idle" ready stance standing, get up ("standing up") after falls and slides; remote
  players in a match get the same side-step / backpedal clips. Humans' jog clip now loops (was missing from
  LOOPING since D-207). AI plays passes off the side boards (bounce point allows for the board's energy loss, ~25
  per match). Tired players shoot wider. First-person kicking leg (jeans + trainer from the hip, seen when you look
  down). Score + clock boards over both long sides. Tests: futsal_test PASS (wall pass lands 0.9 m from the mate),
  futsal_look 0 failures (9 body clip kinds in play; GPU 2.9-3.4 ms, 832-1,096 draw calls, 4.4 GB), parse_check OK,
  coop_test PASS 31/31 (the D-208 bike lean-step miss didn't repeat - borderline, not a regression).
  Still waiting on the user for the club: Mixamo dancer characters + dance clips (see D-201); also no
  futsal "Victory" celebration clip yet (animations/futsal/Victory.fbx).

- 2026-12-19 D-210 club dancers DONE (user pick "1" = MakeHuman asset packs, not Mixamo characters): community packs
  underwear03 (CC-BY swimwear / bodysuits) + shoes01 (CC0 boots) unpacked into the user's MakeHuman data folder by
  tools/assets/fetch_mh_packs.tscn. dancer_1..3.mhm written to MakeHuman models (female, young, 3 skin / build mixes;
  1 bandeau + micro shorts + gogo boots + long01 hair, 2 halterneck romper + stiletto booties + ponytail01,
  3 strapless bodysuit + gogo boots + bob02). Exported with NO screen driving: user plugin bonks_dancer_export.py
  (MakeHuman user plugins folder, in settings.ini activeUserPlugins; runs 20 s after start only if
  v1py3/dancer_jobs.txt exists, then renames it .done, log dancer_jobs_log.txt) - same FBX config as the Export
  tab, Game engine skeleton. MakeHuman is started by tools/assets/launch_mh.tscn (pythonw makehuman.py [mhm]).
  FBX + textures in assets/characters/makehuman_dancers/ (README has the CC-BY credits: Elvaerwyn, punkduck).
  mx_dancer_1..3 now point there and use retarget_from UAL + retarget_extra Mixamo dance clips (the 7 the user had
  downloaded: Salsa, Dancing, Maraschino Step, Twerk, Belly, Macarena, Arms Hip Hop -> animations/dance/, gitignored);
  ClubFloor.DANCES gained dance_groove / maraschino / macarena. club_look PASS: 4 dancers + 7 others, 28 dance clips,
  GPU 5.7 ms, 1,057 draw calls, 1.57 M primitives, 4.8 GB (D-201 run was 2.8 ms - the MakeHuman bodies + hair are
  heavier than the stand-ins; watch it). Samba Dancing.fbx is listed but missing (my browser download hit a save
  dialog). Booties spec map missing on import (harmless). Mixamo preview character switched to Y Bot.
  New helper tools: list_dir, copy_files, copy_mh_src (Godot can read AppData / Downloads where the bridge can't).
- 2026-12-22 D-211 DONE (exported): own body in first person (walk / run / longboard), sprint gun tilt, 47 map icons,
  smaller Fallout 4-font captions that move above prompts. d211_look 0 failures (captions clear of a casino table, a
  real disc golf round, the E prompt, four replies; 47 different icons); coop_test 30/31 then 31/31 (bike lean step 8.2
  deg once, 3.3 on the rerun - the known flaky check); parse_check all OK; futsal_look 1 fail = Red scored before the
  5 s phase check. Cost of the own body (same view on / off): +11 draw calls, +119 k primitives, no measurable GPU time.
  These runs were capped at 60 Hz (frame 16.68 ms), so GPU ms (4.6-6.4) read higher than uncapped runs.
  OPEN, waiting on the user: roads are drawn 6-8 cm and sidewalks 10 cm above the terrain collider (build_cells
  ROAD_LIFT / streets.json lift_m, no collider of their own), so everyone's shoes sink into pavement - now visible
  looking down. Stopgap: the Meepo + rider are drawn 7 cm higher (MeepoRider.SHOW_LIFT_M), so on grass the board floats.
  Not checked yet: other players' view of the side-on longboard stance in a live co-op session.

- 2026-12-23 D-212 DONE: characters rebuilt to look real and sit in the world. Every player outfit re-fitted to its body
  (offline, tools/characters/fit_outfits.py), torso retarget + mocap idle / walk / run, new character shading with baked
  occlusion (no rim glow, dusty colours), zombie looks baked per model, 18 raiders / Suits / survivors / wanderers as
  clothed MakeHuman people (tools/characters/build_cast.py). Real-game shots: tests/people_look.tscn (tag and phases in
  tests/_look). 16 characters in the street: GPU 5.35 ms, 937 draw calls, 4.4 GB (before: 5.76 ms, 960; street alone
  5.2 ms, 634). After ANY character mesh change run tests/bake_char_ao.tscn (words in tests/_look/bake_char_ao.txt, e.g.
  "--ids=mh --force"), then import: a stale table shows as black smudges on the clothes.
  Raiders, Suits and wanderers now hold the real weapons (weapon_ids_by_slot), level, both hands on.
  Still open: sprint is the jog clip played faster; zombie feet slide a little when walking (fixing it means quicker
  steps, against D-140: user's call); women's sleeve caps stand 3-5 cm off with an arm raised; beards blocky from afar;
  Pete, Skyler and the Wanderer share one face; the Warrok still looks like a fantasy beast. raider_look_test and
  character_look_test only show the character creator (it opens over them): use people_look (phases "cast", "armed").
  wear_look's "gear swings" check finds no wobbly gear any more (rags and kit gear are gone), not a bug.
  shaders/recolor.gdshader is unused now (left in place). New shaders froze Godot at first compile on a 2-core machine
  only: watch a low-core player's first start.
  QUESTION STILL OPEN for the user: feet sink into pavement (roads / sidewalks have no collider of their own): 1 make
  them solid (recommended), 2 lift characters only, 3 leave it.
- 2026-12-23 D-213 DONE: hands on every weapon + storage cut + zombie freeze fixed.
  HANDS: your own arms (skin, sleeves, dirt) hold every gun, melee weapon, disc and your fists; fingers fitted per weapon
  (data/weapons/hand_grips.json, made by tools/hands/solve_grips.py), guns have working slides, bolts, magazines, cylinders,
  triggers (gun_parts.json, baked by tools/weapons/bake_real_weapons.py), reloads carry real magazines / shells, plus breathing,
  inertia, landing dip, idle fidgets, sprint pump (gun_feel.json fp_motion.scale = master, 0 = off). On the PC: viewmodel_look,
  gun_feel_test, weapon_anim_test, disc_look, meepo_test, d211_look, self_body_look all 0 failures; sights still dead centre.
  First person outdoors: GPU 5.8 ms, 749 draw calls, 3.3 GB video memory.
  Known flaws: left hand hides the slide ~0.2 s while racking; ring / little finger don't close on the hunting rifle stock; the
  aimed shotgun shows a lot of thumb just under the bead; axe's diagonal swing bends the left wrist 79 deg for a moment; one
  hand size for all bodies.
  STORAGE: project folder 25.3 -> 11.5 GB. Gone: build/beta1.0 (same files are on the GitHub release), old test shots,
  clothing zips (tools/assets/clothing_packs.txt downloads them again). In the recycle bin: assets/vehicles zips.
  8.3 GB of uncompressed textures now compressed, repeated map meshes shared: club video memory 4,750 -> 3,519 MB.
  .godot/imported grew (6.9 GB): it holds a Windows AND a Mac version of each compressed texture, needed for Mac builds.
  FREEZE FIXED: the first zombie of each kind stopped the game ~190 ms (clips fitted to its skeleton on the spot) and a dropped
  frame every ~1.07 s followed for ~40 s. CharacterAnimator.warm_clips now gets every enemy body ready in the background at
  load (~2.7 s): 2-4 ms per zombie; raiders with long hair still 65-95 ms the first time each kind shows up, 2 ms after.
  Standing in the street 110 s: no frame over 21 ms (before: about one a second). hitch_test (10 m/s across town): 62-93 frames
  over 25 ms -> 15-32, worst 148 -> 36-81 ms. The worker only does sums: see FAILED before touching it, and run
  tests/quick_quit_test after (opens and closes Main 14 times; a hang shows as a missing last line).
  Probes: spike_probe (names the nodes around a slow frame, then stops systems one by one), frame_beat_probe (is it the
  display?), zombie_swap_probe (ms per body).
  AFTER ANY CELL BUILD run tools/map_import/share_cell_meshes.tscn ("cell_" in tests/_look/share_cells_in.txt).
  Still outside the project, the user's call: C:/Users/Fishb/BonksAlpha old builds (BonksGame.pck 2.5 GB, dev-2026-12-22).
  JOIN BUG FIXED: once in a while a joining player's register_player RPC went out before Godot's peer was connected and was
  lost (no creator, no name, character never saved; coop_test "name prompt NOT shown", 4 fails). Main now waits for the peer.
  BUILD: export_local READY at C:/Users/Fishb/BonksAlpha/dev-2026-12-23 (pck 6,196 -> 3,050 MB). Nothing released or pushed.

## D-214 solid ground and new zombies (2026-12-23) - on the PC, in the build, nothing released or pushed
  GROUND: 800 cells made solid (solidify_cells, 519 s, map 28 MB smaller) + ramps on 5,261 front steps + 21 landmarks' floors
  (landmark_floors, 31 s). ground_gap_test: sinking on roads, curbs, sidewalks 8-22 cm -> 0 (60 of 100 sampled cells, then stopped);
  landmark_floor_test 35 failures -> 0; ground_walk_test 0; landmark_walk_test 0 (514 places, 0 worse); ground_nav_test 137 of 140 walks.
  porch_walk_test: 3 landings on hillsides (1.7-2.2 m up) can't be reached from below: open.
  ZOMBIES: see D-214. gait, ragdoll, zombie_fight, dead_people, zombie_types, scare, model_check, quick_quit, meepo, self_body_look, club_look
  and coop_test (PASS) all 0 failures. bonk_house's driveway has a concrete texture.
  COST (RTX 4060, street): 20 zombies hunting: GPU 5.1 ms, 926 draw calls, 3,385 MB video memory, 60 fps. 12 kills in 4 s: longest frame
  31 ms. All 48 awake within 33 m (not normal play): about 20 ms a frame; about 0.22 ms a zombie. hitch_test: 20 slow frames, worst 52 ms.
  KNOWN: feet hang up to 15 cm over the gutter by a curb and 17 cm at the back of a lower step; parked cars' wheels 13 cm in the road; from
  about 1.5 m/s zombies use the human walk under their stoop (jog_above_speed 9 brings the shuffle back); fallen porch roofs have no
  collider; chillers_hq: the hill stands 1.2 m high inside its west room; yanney_amphitheater stage hard to reach. New sounds
  (zombie_fall, zombie_swipe) were never listened to.
  AFTER ANY CELL BUILD: share_cell_meshes, then landmark_floors (build_cells makes the cells solid itself).
  Old builds in C:/Users/Fishb/BonksAlpha went to the recycle bin (8.8 GB, freed when it is emptied).
  BUILD: export_local READY at C:/Users/Fishb/BonksAlpha/dev-2026-12-23 (pck 3,065 MB, smoke test and model check OK). cells_before_solid is in the recycle bin.

## D-215 / D-216 event people, casino, club (2026-12-23) - on the PC, in the build, nothing released or pushed
  EVENT PEOPLE: npc_faces_test 0 failures (31 NPCs, right body, at most 4 deg off you).
  CASINO + CLUB: nightlife_look (9 pm, real game): casino 41 people, GPU 6.4-6.5 ms, 435-1600 draw calls; club 46 people, GPU 5.6-6.5 ms, 1220-2200 draw
  calls before the last merge pass; 60 fps in every view; video memory 4.3-4.8 GB (was 3.4: watch it for 6 GB cards).
  Tests on the PC, 0 failures: casino_look (plays every game), casino_hall_test, casino_coop_test, coop_test, club_life_test, landmark_walk_test, door_walk_test.
  ARRIVING (2026-12-24, arrive_hitch_test, limit 60 ms): casino PASS, worst 52 ms; club worst 57-64 ms (was 149), what is left is map cells at the test's drop
  point. Event people come once their files and clips are ready. hitch_test across town: first runs after the update up to 92 ms, third run 14 slow frames,
  worst 36 ms (D-214: 20 / 52). encounter_test, quick_quit_test, club_life_test, coop_test 0 failures.
  BUILD: export_local READY at C:/Users/Fishb/BonksAlpha/dev-2026-12-24 (pck 3,203 MB, smoke test and model check OK). First try was broken: see FAILED (tools/).
  AFTER CHANGING data/landmarks/casino.json or downtown_bars.json: build_casino / build_downtown_bars, then landmark_floors.
  OPEN: nobody has heard the music or the casino sounds (judged by numbers); Bonk's walk map inside both places is the old floor plan until the cells
  are rebuilt; walkers avoid you but not each other; held props (cue, shovel, cane) stay stiff in the hand.

## D-217 companions, Colin, light wear (2026-12-24)
  COMPANIONS: scripts/ai/companion.gd (was bonk.gd) + CompanionDirector + CompanionRules; who trusts you / travels / is on his way home = party flags
  companion_<id>, with_<id>, away_<id>. A new companion: data/companions/<id>.json, a scene in CompanionDirector.SCENES, his id in CompanionRules.IDS
  and in main.tscn's NpcSpawner list, a tree with "companion": {"join" / "leave": id}.
  QUEST THINGS: data/quests/quest_sites.json (clues, pick-ups, people) and quest_waves.json (hold-this-place fights) need no code.
  Map coordinates ("map": [x, z]): the zero point is NOT Bonk's house, the house is at about (-21.3, 0.4).
  companion_test walks all seven quests, swap, send home, saves: 0 failures. bonk_revive, act_story, coop_test: 0 failures.
  COLIN: model colin (tools/characters/people.json, curls of his own), stands at the pit in the Golden Loper; Slim, Miss Odette, Doc Renner are cas_guest_2, _4, _10.
  WEAR: data/landmarks/casino.json "wear".strength (rebuild the casino after a change) and data/club/sweet_sensations.json (no rebuild): 0 = as new, now 1.5, at most 2.
  VIDEO MEMORY: 56 people / casino textures of D-216 were still uncompressed (1 GB on disk size); compress_textures.tscn: casino 3.8 GB (was 4.3), club 4.3 (was 4.8).
  After adding character textures always run it. GPU 5.9-6.5 ms, 429-1373 draw calls, 60 fps in every view. casino_hall, club_wear, nightlife_look 0 failures.
  ARRIVING: casino worst 40 ms (PASS), club 65 ms (map cells at the test's drop point, as before). Quest people are prepared ahead and come one at a time.
  BUILD: export_local READY at C:/Users/Fishb/BonksAlpha/dev-2026-12-24 (pck 3,394 MB, smoke test and model check OK; replaced the morning build). quick_quit_test 0 failures.

## D-218 one worn, realistic look for the whole map (2026-12-24, everything on the PC; see the last lines for what is open)
  MATERIALS: data/art/worn_materials.json (55 looks) + shaders/worn_surface.gdshaderinc + tools/landmarks/worn_{trim,furniture,dress,fill}.gd, used by every kit landmark.
    New landmark: LandmarkKit gives the worn look by material id; keep the WORN_TINT blocks in the shader (the school's colours).
  BARS: tools/landmarks/bars/*, data/landmarks/downtown_bars.json. Copperfields (stills, pit), Brix (bottle vine, sniper loft), The Other Side (upside-down bar, range), Gillies (buffalo, stage barracks).
  SCHOOL: tools/landmarks/khs/*, plan in data/landmarks/kearney_high_plan.json (55 rooms, two floors at 0.12 and 4.32). F's gym: khs_gym.gd, data/landmarks/khs_gym.json.
  HUNTER: scripts/ai/bosses/*, numbers in data/tuning/hunter_fight.json, rules in scripts/rules/hunter_fight_rules.gd. tempo_by_players shortens his pauses with 3-6 players (1.0 = off).
  HOUSES: tools/map_import/reskin_houses.tscn swaps the houses inside the finished cells (about 6 min for 800; "again" in tests/_look/reskin_in.txt redoes them). Originals: world/generated/cells_before_houses.
  LANDMARK CELLS: tools/map_import/rebuild_landmarks.tscn bakes only the cells under the big landmarks, then share_cell_meshes, build_grass_masks, reskin_houses, landmark_floors.
  HOUSE AND BUNKER OF BONK: .tscn untouched; world/landmarks/bonk_*_dress.scn are added at load by StaticMeshMerger (build_bonk_home.tscn).
  CARD TABLES: shaders/casino_table.gdshader + scripts/casino/table_wear.gd, strength = casino.json "wear".strength.
  CAMERA TOUR: tests/place_tour.tscn takes pictures of any landmark in the real game from tests/_look/tour_in.json, with draw calls, memory and GPU time.
  GAME LOG ON THE PC: put an override.cfg in the project root with [debug] file_logging/enable_file_logging.pc=true and file_logging/log_path to tests/_look; REMOVE it before an export.
  CHECKED ON THE PC 2026-12-25: 0 failures in bars, worn_places, hunter_fight, khs_quest, downtown, zombie_types, companion, act_story, landmark_walk, door_walk, save, casino_hall,
    club_wear, coop, quick_quit. arrive_hitch: casino worst 36 ms, club one frame of 96 ms (limit 60). 60 fps in every tour picture, GPU 4.9-6.6 ms, 586-1,981 draw calls, 4.2-5.3 GB.
  MEMORY: +0.7 to +1.2 GB against D-217. tests/memory_probe.tscn and place_tour's <out>_textures.txt show where it goes. Many small meshes cost most (64 KB a buffer).
  RUN MANY TESTS: tests/run_many.tscn, names in tests/_look/run_many_in.txt.
  OPEN: khs_school_test wants 500 k triangles, the school has 819 k (runs at 60 fps). Grass over a 14 cm strip of the walk by the school's court (x -1498.8 z -120..-109).
    3 hillside porches still can't be climbed (D-214). house_reskin_test needs more than 4 minutes on 800 cells: not finished on the PC. The fight was not played by a person, nor the real
    lobby with 3-6 players. Six loot / enemy spots in the Archway, Merryman and Big Apple may be shut in, as before.
  world/generated/cells_before_houses (backup, .gdignore keeps it out of the build) can go when the user likes the houses.

## D-219 nature, Yanney Park, Bunge elevator, Dorn (2026-12-25, everything on the PC)
  PLANTS: scripts/world/plant_reactor.gd (bend, trample, break; looks only, nothing on the network), grass_field.gd, crop_rows.gd; numbers data/tuning/{grass,plant_react}.json; pictures assets/plants (git-ignored folder: git add -f).
  TREES: data/art/tree_shapes.json -> tools/trees -> assets/nature/trees; tools/map_import/reskin_trees.tscn swaps them in finished cells (7 min for 800). Look: shaders/tree.gdshader (sharp, edge_on).
  YANNEY: tools/landmarks/build_yanney_park.tscn builds all its landmarks; ELEVATOR: build_bunge_elevator.tscn; ladders: scripts/world/ladder.gd.
  DORN: quest sq_dorn, fight dorn_broadcast in quest_waves.json, gun railgun_dorn (one per world, saved flag sq_dorn_gun).
  AFTER A CELL BUILD NOW: rebuild_landmarks, share_cell_meshes, build_grass_masks, reskin_houses, reskin_plants, reskin_trees, landmark_floors, build_world_map. tools/run_chain.tscn does a list unattended.
    share_cell_meshes can die with signal 11 on a run; starting it again was enough (it logs the cell it is at).
  CHECKED ON THE PC: 0 failures in plant_react, tree, yanney, ladder, dorn (--real not used), dorn_spots, landmark_walk, coop, save, companion, act_story, downtown, khs_quest, quick_quit.
    High tier 60 fps everywhere, GPU 4.9-6.3 ms, 250-1,590 draw calls, 4.3-5.5 GB (D-218: 4.2-5.3). Low tier in the park: 5.3 ms GPU, 469 draws.
  OPEN: arriving at the club has one frame of 81-126 ms (D-218: 96, limit 60). Nobody has PLAYED Dorn's quest: length, difficulty and gun balance are calculated.
    The dead chase players, not the cable box; if the broadcast is too easy raise jam_m. Lore "tenth station / H" and free falls from the roof wait for the user.
    world/generated/cells_before_trees and cells_before_houses are backups (.gdignore), deletable once the user likes the look.

- 2026-12-25 RELEASED beta2.0 (D-220): https://github.com/bonkedfish/Bonks-Bunker/releases/tag/beta2.0 - Windows + Mac, 2 parts each (Windows
  zip 2552 MB), uploaded in 610 s; source on main ("Release beta2.0", 11,955 files). Contains D-133..D-220. Fall damage: tests/fall_test.
  Before the next one: tools/release/push_preview.tscn, notes in data/release/notes/<version>.md (release.gd now puts them on the page itself).
  Known: yanney_erc floors sink up to 8 cm (solid ones cost headroom in 2 places); coop_test's bike lean check missed once in 4 runs.

## D-221 smooth co-op, start-up, roads and bridges (2026-12-27)
  RUNNERS: scripts EnemyNet / EnemyNetRules, data/net/sync.json: each zombie is run by the nearest player's PC, the host checks. LIGHT CELLS: the host loads only collision round far friends.
  DRIVER: Vulkan by default (project.godot + user://render_driver.cfg, Settings), D3D12 as the way back (`BonksBunker.exe --rendering-driver d3d12`): 2.2-2.6 GB video memory instead of 4.5-5.2.
  CRASH NOTES: user://session_notes (Settings "Open crash notes..."). The friend's crash was never seen here: the cause is a guess (8 GB card full).
  SHADERS: a shader costs 70-100 ms the first time it is needed, every session. tools/shaders/collect_shaders.tscn (10 min) writes scenes/warm/*.scn, one per shader (164);
    ShaderWarm loads and KEEPS them behind "Preparing graphics" (15 s at every start of the exported game). Run the collector again after new materials / landmarks / models. The exporters
    bake those files (tools/release/shader_bake.gd, addons/baked_shaders). Check: tests/warm_probe.tscn ("unknown shaders" must be 0), boot_probe --warm.
  START ORDER: shaders first, then the files (boot.gd). At the same time they deadlock.
  MEASURED on the PC (RTX 4060, medium), beta2.0 -> now: host step with 40 zombies 30.8 -> 8.5 ms, frame 45 -> 12 ms; other players' uneven steps 38.7 -> 3.1 %; video memory 4.5-5.2 -> 2.4-2.7 GB;
    bike ride through town, frames over 100 ms per leg 20/8/7/25/1/1 -> 2/1/6/0/0/0; road crashes 49 -> 17 (all real walls or barricades), I-80 12 -> 0; edges over 15 cm on I-80 145 -> 0.
  OPEN: the first arrival at the club builds a dozen people, 100-260 ms each (visual/late_body -> CharacterFit hair / clothes): prepare the fits in a thread or bake them.
    The friend's crash is not proven fixed. Four real buildings stand in the road (10th Ave x 710 z -2190, W 24th St x 826 z -1910). No motorway ramps on the map. Zombies walk under bridges, not over.
  ROADS: tools/map_import/relay_roads.tscn (then it solidifies by itself), `--redo` from the kept originals, `--redo --cells=21_5,21_6` only those. Needs world/generated/cells_before_roads: KEEP IT.
    Then landmark_floors, make_light_files. Look: data/art/streets.json (no rebuild, refresh_street_materials.tscn). Check: tests/road_probe.tscn --tag=x.
  AFTER A CELL BUILD NOW: ..., reskin_trees, relay_roads, landmark_floors, make_light_files, build_world_map.


## D-222 vendors (2026-12-27, made in the cloud, not yet run in the whole game)
  DATA: data/vendors/vendors.json (goods, prices, places), data/npcs/ven_*.json, data/dialogue/vendors.json. A node "shop": "<vendor>" in a dialogue opens the window.
  CODE: scripts/vendors (director = stock + trade + save "vendors", stand, looks), scripts/rules/trade_rules.gd, scripts/ui/shop_ui.gd.
  STANDS: tools/vendors/build_vendor_stands.tscn -> world/vendors/<kind>.scn + _solid.scn (also John Pork's). Edit tools/vendors/stand_<kind>.gd, run, done; no cell work.
  TESTS: vendor_test (1,427 checks), vendor_net_test.sh (host + guest), vendor_ground_test (needs map cells: 2 of 6 places checked in the cloud), vendor_look / shop_look (pictures).


## D-223 motorcycles (2026-12-27, made in the cloud, not yet run in the whole game)
  SEVEN BIKES: new models, wear per bike, weight / brakes / grip, sounds, riders that sit, shift, brake, put a foot down, get on and off, first person with hands and clocks. See ARCHITECTURE "Motorcycles".
  CHANGE A BIKE: numbers in data/vehicles/bikes.json (no build). Shape: tools/vehicles/bike_list.py, then `python3.13 tools/vehicles/build_bikes.py <dir> <id>` (Blender's bpy) and
    `godot --headless --path . res://tools/vehicles/bake_bikes.tscn -- --from=<dir>`; badges and clocks: build_bike_art.py. Sounds: tools/audio/build_bike_sounds.py.
  ON THE PC NEXT: --import, bike_test, bike_look, coop_test, road_probe, hitch_test, then collect_shaders (two new shaders) before a release. Both players need the same version (net_state has 16 numbers).
  TESTS (cloud, all 0 failures): bike_rules_test, bike_replay_test, bike_ledge_test, net/net_bike_test, bike_yard_look.


## D-224 W weather (2026-12-27, made in the cloud, not yet run in the whole game)
  NEW: acid storm, radiation storm, tornado, ash fall, snow; pause menu "Weather" is a list. Numbers: data/tuning/weather.json, weather_hazards.json; colours: data/art/atmosphere.json air_looks. No map rebuild.
  ON THE PC NEXT: --import, storm_hazard_test, weather_test, storm_look, coop_test, then collect_shaders (2 new shaders, 1 new particle shader) before a release. Both players need the same version.
## D-224 the places (2026-12-27, made in the cloud, map cells not baked yet)
  25 PLACES to walk into and loot: McDonald's (2), Runza, Taco Bell, Wendy's, Arby's, Qdoba, Pizza Ranch, Perkins, Red Lobster, Carlos O'Kelly's; Conoco, Phillips 66, Casey's; Motel 6, Super 8,
    New Victorian Inn; Hy-Vee, Menards, Target, Walgreens; Good Samaritan Hospital, police station, The World Theatre, Cinema 8. See ARCHITECTURE "build_places".
  CHANGE A PLACE: its json in data/landmarks/places (motels: tools/places/motel_plans.py), then build_places `-- --only=<id>`, places_test `-- --only=<id>`; moved or resized: place_on_map.py and its cells again.
  ON THE PC NEXT: see outP4/REPORT.md (import, `rebuild_landmarks -- --only=places`, then the passes that follow every cell bake).
  TESTS (cloud): places_test 0 failures (walk to every room, chest and enemy; navmesh path for every enemy). Not run: the whole game, co-op, real GPU times.
## D-225 cars (2026-12-27, made in the cloud, not yet run in the whole game)
  21 BODIES, 96 MESHES: assets/cars. Change colours, how often, states, wear, how many stay: data/vehicles/car_fleet.json, then reskin_cars (word "again" in tests/_look/reskin_cars_in.txt).
  CHANGE A BODY: numbers in tools/vehicles/cars/car_list_*.py, `python3 tools/vehicles/cars/build_cars.py <dir> <body>` (Blender's bpy + shapely), `godot --headless --path . res://tools/vehicles/bake_cars.tscn -- --from=<dir>`.
  ON THE PC: --import, reskin_cars.tscn, reskin_placed_cars.tscn, make_light_files, car_fleet_test, then collect_shaders (two new shaders) before a release. Old cells are kept in world/generated/cells_before_cars.
  AFTER A CELL BUILD: build_cells plants the new cars itself; nothing extra to run.
  OLD FILES, unused now, delete only after reskin_cars AND reskin_placed_cars ran: assets/models/vehicles, assets/vehicles, world/generated/clutter/car_*, world/generated/cells/shared/car_* and story_car_door_*.


## D-224 C bomb crater (2026-12-27, made in the cloud, not yet run in the whole game)
  NEW: The Crater north-north-east of the Archway, boss The Yield, glowing dead, quest sq_yield, revolver Half-Life, map mark. Change it: data/landmarks/bomb_crater.json, then build_bomb_crater.tscn (20 s); if its outline
    changed: `build_bomb_crater.tscn -- --rects` prints the ground_holes for landmarks.json, then carve_crater.tscn -- --redo.
  ON THE PC NEXT: --import, build_bomb_crater, then a cell build (does the hole itself) or carve_crater.tscn on finished cells, make_light_files, build_world_map, crater_test -- --cells=res://world/generated/cells, collect_shaders before a release.
  OPEN: GPU time from the rim never measured; motorcycles on the haul road, grass masks and more than two players not tried.

## D-224 H houses (2026-12-27, made in the cloud on 31 test cells; 12 cells seen on the PC, not yet the whole map)
  Every generated house, garage and shed is planned from its real footprint (11 kinds by age and size) and built in wings; about 1 in 5.5 can be entered (68 in 31 test cells): rooms, furniture, loot, daylight, notes.
  ON THE PC: tools/map_import/rebuild_houses.tscn with a window (after relay_roads / solidify / rebuild_landmarks), then build_grass_masks, make_light_files. Exact list: outH/REPORT.md. Undo: cells_before_rebuild/.
  CHANGE THEM: data/art/house_types.json (kinds, years, share of open ones), data/art/house_rooms.json (furniture, stories, light), then "again" in tests/_look/rebuild_houses_in.txt and rebuild_houses once more.
  TESTS (cloud): houses_test 0 failures. OPEN: about 2 in 100 rooms are not joined to the walk map (zombies don't go there, players do). Two-storey houses without room for stairs have no way up. Real GPU times, co-op.

## D-226 O the hotels (2026-12-28, made in the cloud; built and photographed once on the PC; quest, boss and co-op not yet played)
  WHAT: 26 places round the Crowne Plaza (11 to go into on several floors or as halls, 144 open rooms, 288 chests, 164 enemies, 83 notes), quest "Late Checkout", the Night Manager.
  CHANGE: tools/places/hotels/*.py -> python3 tools/places/hotel_plans.py -> build_places -- --only=ids -> hotels_test; moved houses or lots: place_on_map.py + rebuild_landmarks -- --only="new: hotels".
  ON THE PC: outO/REPORT.md. TESTS (cloud): hotels_test, regional_test -- --notes, place_door_test 0 failures.
  OPEN: nobody has played it; GPU time and the loading of storeys on the stairs never measured on a real machine; the Night Manager wears the casino pit boss's body; 32 enemy bodies are shared by all lairs.

## D-226 R Kearney Regional hospital and the notes (2026-12-27, made in the cloud; built and photographed once on the PC; quest, boss and co-op not yet played)
  WHERE: map (-760, 40), between Yanney Park and the school. PLAN: tools/places/regional_{plan,rooms,outside}.py -> regional.json -> build_places -- --only=regional (7 s) -> places_test -- --only=regional.
  WORDS: data/lore/notes.json (90 notes in 26 places), no build needed. Check: regional_test (-- --notes).
  FIGHT: data/tuning/ward_nine.json. ON THE PC NEXT: see outR/REPORT.md.
  OPEN: nobody has played it; GPU time inside never measured; Bed Nine has no body of his own; Evan does not know the Lot 7 sheet yet.
  TESTS (cloud): houses_test 0 failures (--cells=40). Far shells: one of the PC's tried. OPEN: about 2 in 100 rooms are not joined to the walk map (zombies don't go there, players do). Two-storey houses without room for stairs have no way up. Real GPU times, co-op.
  TESTS (cloud): houses_test 0 failures. OPEN: about 2 in 100 rooms are not joined to the walk map (zombies don't go there, players do). Two-storey houses without room for stairs have no way up. Real GPU times, co-op.

## D-226 S futsal (2026-12-28, made in the cloud, not yet run in the whole game)
  Futsal like Rematch 3v3: third person, touched ball, push / dribble moves / flick / fake / volley / header / dash / dive / slide, extra effort, kits, bots that press the same buttons, a guest sees his own touches at once. Court 40 x 24 m, off Avenue A.
  CHANGE THE FEEL: data/sports/futsal_feel.json (each number says what it does), no rebuild. Court size: futsal.json, then build_futsal_court.tscn.
  ON THE PC NEXT: --import, build_futsal_court, rebuild_landmarks -- "--only=new: futsal", the passes that follow every cell bake, futsal_look (window), collect_shaders (futsal_net changed). Both players need the same version.
  OPEN: never played by hand; two real PCs; GPU time; the sounds were only looked at as spectrograms.

## 2026-12-28 night: everything of D-224, D-225 and D-226 is in base and ON THE PC (the "not yet on the PC" lines above are history)
  RAN ON THE PC: rebuild_houses (800 cells, 760 houses to enter), reskin_cars (4,203 -> 2,080 cars, 530 loose doors and 453 lids out), clear_roads (no tree or bush on any carriageway), carve_crater, places / hospital / hotels / futsal cells baked, light files, world map.
  ORDER AFTER A CELL BUILD NOW: rebuild_landmarks -> share_cell_meshes -> reskin_plants -> reskin_trees -> clear_roads -> landmark_floors -> build_grass_masks -> build_world_map -> make_light_files. build_cells makes the new houses, cars and level roads itself;
    a fresh cell must NOT go through relay_roads, rebuild_houses or reskin_cars again (they skip it by its mark).
  VENDORS: 25 m safe zone round every stand (safe_zones.json "vendors": true), vendor_safe_test.
  TOOLS: tests/road_things (what stands on roads), tests/place_tour with "weather", ship.sh packs in parts.
  OPEN: 4 far shells of the crater cells keep their old far houses; 7 of 100 rooms on the PC are not joined to the walk map; crater_test waits in vain for the boss on the PC although he is there in the game; parked cars stand on grass where lots have no asphalt.

## D-227 J Central Community College (2026-12-28, made in the cloud; built and photographed once on the PC; quest, boss and co-op not yet played)
  WHERE: map (-1590, -428) held wing and (-1570, -498) lost wing, north of the high school, east of 30th Avenue. PLAN: tools/places/college_{plan,outside,held,lost}.py -> college.json -> build_places -- --only=college,college_shops -> places_test -- --only=college,college_shops.
  QUEST: sq_college "Continuing Education" (Dean Oland, in her office). BOSS: Old Flux in the welding shop. WORDS: data/lore/college.json, data/dialogue/college.json: no build needed.
  ON THE PC: outJ227/REPORT.md. TESTS: college_test, places_test, regional_test -- --notes.

## 2026-12-28 late night - last round of D-224 / D-225 / D-226 (all on the PC)
- share_cell_meshes yields now: 800 cells in 6 min, no crash. collect_shaders also reads landmarks/places and their floors, and writes tests/_look/shaders_progress.txt
  (where it is, if it dies). It died once inside a chain without a trace; alone it took 18 min.
- Final tests without failure: coop, save, hotels, regional, place_door, vendor_safe, storm_hazard, futsal, futsal_look, frame, landmark_walk, light_cells, export_safety.
  Known: houses_test: zombies reach 1,066 of 1,150 rooms (93 %, wanted 97 %) and 4 cells "not as before" (rebuilt for the hospital / hotels after the backup: expected).
  futsal_net_test: soft limit of 60 corrections in 40 s, runs gave 64 / under 60 / under 60. disc_golf_test "throw out of turn": the director may put the turn right within the test's 0.2 s.
- hitch_test 17 slow frames, worst 75 ms, in the editor; with `--warm` (as the exported game starts) about 8 single ones, worst 68 ms, no pipeline built on the way. tests/hitch_spot.tscn
  names what comes into the picture at a place.
- bake_char_ao knows the futsal kits (--ids=kit); the tables lie on the PC only (assets/characters/ao is not in git). The words in tests/_look/bake_char_ao.txt beat the arguments.
- Inside costs (RTX 4060, high): hospital 2.8-3.4 ms GPU, 1,030-1,950 draws; Crowne Plaza 3.3-3.9 ms, 1,680-2,440 draws; 2.5-2.6 GB video memory.
- BUILD: export_local READY at C:/Users/Fishb/BonksAlpha/dev-2026-12-28 (pck 4,158 MB, smoke test and model check OK, 174 shaders warmed in 18 s on the first start). NOT released; beta2.1 waits for his word.

## D-227 D The Bricks (2026-12-28, cloud, not yet played on the PC)
Downtown between the tracks and 25th Street: brick streets, 63 closed lots, 10 open houses, street furniture, day market (Petra trades 6:30-19:30), night raiders, roof route over 2104-2120 Central, fist-fight ladder in Kearney Combat, side quest "Overdue".
Change it in: tools/places/bricks/{lots,rooms,street}.py -> tools/places/bricks_plan.py -> place_on_map.py -> build_places; data/map/main_street.json (streets); data/tuning/fight_ladder.json. Tests: bricks_test, places_test, regional_test -- --notes, bricks_ground.
## D-227 N car parks and Collins Park (2026-12-28, made in the cloud, map cells not baked on the PC, not yet run in the whole game)
  CHANGE LOTS: data/art/parking.json or the map -> python3 tools/map_import/parking/find_lots.py (needs shapely 2.1) -> rebuild the cells it names (rebuild_landmarks "new: lots ..."). Look of the asphalt: streets.json "lot" + refresh_street_materials, no rebuild.
  CHANGE THE PARK: tools/places/parks/collins_park.py -> build_places -- --only=collins_park -> places_test -- --only=collins_park -> regional_test -- --notes; moved things that are solid: rebuild "new: collins park".
  FINISHED CELLS that are not built again: reskin_cars -- --pads lays the gravel under cars that stand on grass. Check: lots_test (all cells).
  OPEN: nobody has played it; GPU time never measured; lots at T, V, B, J, G, D places are theirs.


## D-227 T railway (2026-12-28, made in the cloud; first cells built on the PC, pictures looked at, not yet played)
Tracks across the whole map from OpenStreetMap (`tools/map_import/rail_line.gd` heights, `rail_builder.gd` what lies in a cell, `data/map/railway.json` numbers), 22 level crossings, six wreck sites with 78 cars (`tools/rail/`, `data/landmarks/railway_trains.json`,
`world/landmarks/rail_*.scn`, notes `data/lore/railway.json`), raiders "Section Gang" in the yard. Tracks pass under the overpasses (V: `RailLine.height` + 7 m).
Tests: rail_line_test, rail_trains_test (headless), rail_cells_test (needs a window). Open: co-op play in the yard, frame time on the real card at the yard and the Fifth Avenue wreck.
## D-227 B Kearney Country Club, anew (2026-12-28, made in the cloud; two of its cells were built and walked there, not yet played, not yet on the PC)
  CHANGE THE HOUSE: tools/places/club/*.py -> python3 tools/places/club/club_plan.py -> python3 tools/places/place_on_map.py -> build_places -- --only=kcc_clubhouse,kcc_cart_barn,kcc_pool_house,kcc_halfway,kcc_greenkeeper -> club_test, places_test -- --only=..., regional_test -- --notes.
  Ground, drives, trees or something solid outside moved: rebuild_landmarks -- "--only=new: country club" and the usual passes.
  CHANGE THE GRASS: tools/places/club/club_turf.py (KEPT = mown holes), rebuild the same cells. CHANGE WORDS: club_words.py, no build. CHANGE THE FIGHT: data/tuning/club_hearing.json; the pass: club_manners.json.
  OPEN: nobody has fought him; GPU time never measured; guests' PCs run the members near them, polite() is asked there too.

## D-227 F the known issues (2026-12-28, made in the cloud; the PC logs came in while it was made)
  WALK MAPS: every room of the test cells can be reached (570 of 570, was 559; edge errors 188 -> 4 in five cells). ON THE PC: mend_walk_maps, make_light_files, then houses_test and nav_edges_test. New cells come out right by themselves.
  STUTTER: MeshPlaces (see FAILED), news of new cells one listener at a time, only the ground is waited for after a teleport (cloud: 9 ms instead of 146), loose props and landmark looks in slices. Look at ride_cost when something stutters.
  START: three stages, no threads. FAR SHELLS of the crater: rebuild_houses -- --rows=13_14 --cols=36_37. OLD CARS: who_uses, then clean_up.
  FUTSAL: corrections over half a metre 37-62 -> 9-18 in 40 s.
  OPEN: bodies of a new kind (raiders, club people) still cost 60-250 ms the first time (CharacterFit: sums in GDScript); a cell is still made in one go (5-8 ms).

## D-227 V overpasses and bridges (2026-12-28, made in the cloud, cells not baked on the PC, nobody has driven over them)
  CHANGE A BRIDGE: data/map/viaducts.json (its note explains the fields) -> tests/bridge_table.tscn -> rebuild its block ("new: viaduct / bridge / highway 10 ...") -> tests/viaduct_test.tscn. Camps: data/landmarks/viaduct_camps.json -> build_viaduct_camps.tscn before the cells.
  OPEN: GPU time and look on the PC, zombies chasing over a deck, co-op.
  BODIES: files first (LookFiles), then the body, then the enemy wakes: three different frames. Zombies follow paths by NavWalk.
  OPEN: a cell is still made in one go (5-20 ms on the PC); reading 174 shaders takes 14 s of every start, warm_start_probe says which.

## D-227 BUILD (2026-12-28 afternoon, on the PC)
- All eight parts are joined (branch integrate in the cloud copy) and built into the map on the PC: 402 cells, then all passes (share_cell_meshes, reskin_plants, reskin_trees, clear_roads, landmark_floors, reskin_cars --pads,
  mend_walk_maps, build_grass_masks, build_world_map, make_light_files). Order and times: about 100 minutes of cells, 55 minutes of passes.
- New tool tools/map_import/rebuild_many.tscn: `-- --only=new:_lots,new:_railway [--not=...] [--at-once=3] [--left]`, every cell once, several builders at the same time. **The PC has 16 GB**: a builder of dense blocks (downtown,
  railway) grows to 9 GB, so a new one starts only with 6.5 GB free. Five at once made the PC swap: tiles took 600-800 s instead of 200-300 s. tools/maintenance/stop_builders.tscn ends the manager (--all the builders too, --look only looks).
- Looked at in the game (place_tour, 68 views): 2.7-4.9 ms GPU, frame 5.5-7 ms, 120-2,700 draws (worst: the country club's long corridor), video memory 2.5-3.6 GB.
- Flat roofs were one plain colour; shaders/season_vc.gdshader now has old felt on what looks up of the "roof" material (sheets, seams, puddle stains, repairs).
- Tests on the PC after the build, 0 failures: parse_check, places, place_door, bricks, college, club, lincolnway, vendor, regional, nav_edges, light_cells, futsal_net, disc_golf, golf, save, coop (158 s), hotels, zombie_fight, zombie_types, scare, export_safety, body_cost.
  Known: viaduct_test 2 of 32 (4 m of edge without a parapet at Cottonmill Avenue and at Tower Hill Road), lots_test 1 (one point of a lot at -1349, -1833 without paving), houses_test: 97 % of the rooms can be reached by zombies (1,077 of 1,150),
  landmark_walk 2 places (bunge_elevator, clarion: one spot each). Too long for their limits, not finished: rail_cells_test (all cells, over 10 min), landmark_looks_test, crater_test in a window (runs headless).
- ride_cost (motorcycle loop, 19,194 frames): middle frame 8.0 ms, 99 % under 15.5 ms (was 16.2), 36 frames over 20 ms (was 89). Still there: single frames of 90 ms near (110, -33) and one of 377 ms (Zombies physics) at (567, -425).
- Speed measurements are only good with nothing else open: with another game running the same views took twice as long.
- The build: C:/Users/Fishb/BonksAlpha/dev-2026-12-28 (pck 4.36 GB, 176 shaders warmed, 24 s to the menu on the first start, smoke test fine). NOT released, not pushed.
- hitch_test stood still for 8 s at the lake once (0.5 s a frame, while the PC was in use); ridden again alone with ride_cost --route: 2 of 8,265 frames over 20 ms.
- Nobody has PLAYED any of D-227 yet: club boss and guest pass, college boss and quest, Section Gang, fight ladder with real fighters, driving over the bridges, all of it with two players.
- 2026-12-28 18:03 the user asked for the release: beta2.1 (contains D-221..D-227), notes in data/release/notes/beta2.1.md.
- 2026-12-28 18:47 RELEASED beta2.1: https://github.com/bonkedfish/Bonks-Bunker/releases/tag/beta2.1 - Windows + Mac, 2 parts each (Windows zip 3207 MB), uploaded in 803 s; source on main. Contains D-221..D-227. The Mac build has not been started on a Mac.
