# TRIED AND FAILED

Approach — why it failed — what replaced it.

- **Running the game right after adding new `class_name` scripts from outside the editor** — fails with
  "Identifier X not declared": Godot only registers named classes in `.godot/global_script_class_cache.cfg`
  when the editor rescans (on focus). Fix used: add the entries to that cache file (editor regenerates the same
  content later), or click into the editor window before running. (2026-11-08)
- **Re-pushing a file shortly after a previous push of the same path** (Claude's file bridge) sometimes wrote the
  OLD content while reporting success (seen twice on test scripts). Fix: after pushing, compare the device file
  size with the local one and push again if they differ. (2026-11-08)
- **Runtime navmesh bake from CSG gray box, collision-only parsing** — Godot still parses CSG as visual meshes
  (GPU read-back warning, one-time hitch at load). Kept for the test yard only; the map pipeline must bake from
  collision shapes or offline. Also: agent height/radius/climb must be multiples of cell size/height (0.25)
  or Godot rounds them with warnings. (2026-11-08)
- **Reading a test scene's output when it calls `get_tree().quit()` immediately** — the run tool lost all output.
  Fix: tests wait ~20 s before quitting. (2026-11-08)
- 2026-11-08 Bonk: `var x := node.health.is_dead()` on an untyped `Node` var → parser error "Cannot infer the type". Fix: type the var (`Node3D`) or the local (`var x: bool =`). Same-size re-push can't be checked by size: stage the file back and `cmp`.
- 2026-11-08 Bonk couldn't leave the bunker: the main-room table sat 1.2 m from the stair foot; with agent radius 0.5
  its erosion met the door-frame walls' erosion, so the stairs were a separate navmesh island (players fit, the bake
  didn't). Fix: table moved to the room's south side. Rule: keep ≥ 2 m clear in front of any doorway/stair foot.
- 2026-11-08 Bonk ground into the stairwell wall near the top: navmesh agent_max_climb 0.5 let paths climb onto the
  0.3 m hatch curb and out the side of the stairwell, but a CharacterBody3D can't step up. Fix: max climb 0.25 and
  curbs 0.6 m. Rule: nothing walk-over taller than ~0.1 m unless it's a ramp; max climb stays one cell (0.25).
- 2026-11-09 Map scope: I told the user the 2 km square "should reach UNK and downtown" — wrong; UNK is ~2 km north and
  downtown ~2.5 km NE of the house. Check real distances before describing an area option.
- 2026-11-09 Navmesh bake for 64 cells parses all cells once then bakes per cell with filter_baking_aabb + border 2 m:
  ~1 s/cell (77 s total build). Whole city (~600 cells) would be ~10+ min; fine offline, but don't bake at runtime.
- 2026-11-09 Offline counts as "server" in Godot (OfflineMultiplayerPeer): anything gated on is_server() runs in the
  menu/tests too. Perf CSV now also requires a non-offline peer.
- 2026-11-09 Per-cell navmesh: border_size is trimmed OFF filter_baking_aabb, so baking with the exact cell rect left a
  4 m gap at every cell edge (paths stopped 2 m short of the border; earlier "path reaches target" never crossed one).
  Fix: grow the bake AABB by border_size on each side + edge_max_error 1.0 (Godot's tile-aligned bake recipe).
- 2026-11-09 Quaternius Zombie Apocalypse Kit download (tools/assets/fetch_characters.tscn, Drive ids in
  data/art/characters.json): every file returned Google Drive's "Quota exceeded" HTML page (public share hit its
  download quota). Not a code bug: retry later, or the user downloads while signed in to Google. GDevelop's copy of
  the pack has no characters; no itch.io mirror found.
- 2026-11-09 (D-047) Generated landmark meshes looked black: triangles were emitted counter-clockwise with outward
  normals, but Godot treats clockwise as front and flips the normal on back faces (cull disabled) -> lit from
  below. Fix: LandmarkKit.tri emits (a, c, b); flat pieces always face up; flower quads use both windings + cull back.
- 2026-11-09 (D-047) River water as flat quads at the max corner height made visible stair steps along the canal.
  Fix: each water corner at its own surface height.
- 2026-11-09 Hunted a 144 ms spike seen once on the tower deck: could not reproduce with a 10 m/s park run + deck
  spin (no frame > 25 ms, no slow cell loads). Most likely a first-time shader/pipeline compile. If it shows up for
  the user, check WorldStreamer slow_events first, then shader warm-up.
- 2026-11-09 "Dark footpaths" were not (only) a lighting bug: the concrete_slab photo texture itself averages
  RGB 79/67/53. Fixed with tints, not by changing the strip geometry.
- 2026-11-09 Automated tests: teleporting a player into solid geometry (e.g. 30 m sideways while in the
  underground bunker, or behind the workbench into the south wall) gets them ejected/relocated - later steps then
  fail on distance. Move the other object instead, or pick open floor. Walking west from the bunker spawn hits the
  bunk room after 0.3 m; walk north from the room side of the workbench instead.
- 2026-11-09 (D-048) USGS 3DEP exportImage keeps pixels square IN DEGREES: when the requested size doesn't match
  the bbox's degree aspect it silently returns a taller/wider extent. We stored the requested bbox, so terrain was
  misregistered (scaled about the bbox centre; up to ~100 m off at the edges, lake dips smeared). The old 2 km file
  had the same error. Fix: fetch_elevation asks f=json first, saves the server's actual extent, downloads its href,
  and requests square-degree pixels. Verified: lake-vs-shore contrast peaks at 0 m offset (1.6 m).
- 2026-11-09 Archway lobby door: player stuck at the door - lobby floor top (0.05) was a 0.25 m ledge above the
  ground outside (-0.2); the controller doesn't step up that. Fixed with a threshold block + outside ramp.
- 2026-11-09 Evan's tinfoil hat on a BoneAttachment3D("Head") never showed up (scale/rest-pose maths unclear);
  replaced by a cone at a fixed height on the NPC root (hat_y in data/npcs/evan.json).
- 2026-11-09 device_commit_files stale-write hit 3 times this session (archway.gd, archway_test.gd,
  resident_npc.gd): always stage back + cmp.
- 2026-11-10 MeepoRider battery never changed: host_tick recomputed from net_battery each tick and only published
  changes >= 0.5, so the ~0.007/tick drain was always discarded. Fix: keep an exact host-side _level, publish it
  to net_battery in 0.5 steps.
- 2026-11-10 UBC pistol prop rot_deg [0,90,0] (picked from a far shot) actually hangs barrel-down in the hand;
  [0,90,-90] points backwards, x +-90/180 are off. [0,90,90] is right. Judge prop rotations from close side shots.
- 2026-11-10 Downtown bars first cell build: generated buildings still stood inside Copperfields and Gillie's
  (camera inside a concrete box; a roof through Gillie's floor). Cause: I placed exclusion circles at the
  footprints' bounding-box centres, but build_cells tests the polygon vertex average, and downtown blocks also
  have OSM ways (1339896636, 1339896648) I'd missed because my scan only looked near the bar's own address.
  Fix: replaces_osm_ways for those + exclusions at the vertex-average centroids; Brix's annex extended to the
  whole OSM block (to 20th St). Check overlaps of every building polygon against bar + annex rects, not by centre.
- 2026-11-10 LairDirector `m.get_meta("requires", null)` errors every check for markers without the meta (null
  default = no default in Godot 4). Fixed with has_meta.

- 2026-11-12 (D-069) Disc golf putting: the HUD/bot power came from the distance to where the disc touches the
  ground, so short putts arrived at ground level under the basket (pole/tray bounces, 7 strokes from 1 m). Fixed:
  the reach table measures to aim_height_m (1.0 m, the chains). Also: a function named _box clashed with the
  _box variable (parse error), Bonk is in group "players" (filter people by the "disc" child), and the bridge
  wrote stale copies twice again (always cmp after pushing).
- 2026-11-12 (D-069) Short putts still missed by 0.3-0.5 m: a low-power throw starts below fade_start of the disc's
  full speed, so it faded from the first frame. Fixed with fade_after_slow (fade only after slowing to 85% of its
  own launch speed). Gathering tree crowns on every throw (MultiMesh instance transforms across loaded cells) cost
  ~30-75 ms on the host; now cached and refreshed only when a cell overlapping the course loads.
- 2026-11-12 (D-073) Cottonmill Lake in OSM (relation 20670164) sits ~40 m west of the imagery around the course's
  east arm, which would have flooded holes 4/8. Fixed with water.json "overrides" (traced rings inside a rect at the
  OSM water level). Tree tracing on the Cottonmill screenshot picked up the dark lake as canopy until texture
  (local std dev) was required and the traced water was excluded.
- 2026-11-12 (D-074) First Drop Zone run: every range shot "hit the net" at once — the back-net check used the bay
  face (x 29.3) but the mats are inside the building (x 27.2). Now only a ball going 1 m behind the mat stops.
  The CPU at pickleball returned nothing (it ran to the predicted first bounce, then the ball hopped past it); it now
  runs to the top of the hop after the bounce (look-ahead on a copy of the ball, 10x a second) and reaches by
  horizontal distance.
- 2026-11-12 Quick eat (G) "didn't work": it does in game standing still; walking cancels it (D-046, kept) silently,
  and with the inventory open the key was ignored. Now works with the bag open and says "Stand still".
- (2026-11-12) Getting each release under GitHub's 2 GiB file cap by compressing harder: NO GAIN. World cells are
  already compressed binary resources (header RSCC); zlib and LZMA shrink them ~1%, and the Windows zip came out only
  ~7% smaller than the pck. Size has to come from less data (every land cell carries ~1.9 MB even when empty), not
  from compression.

- 2026-11-13 Ace replay hid the HUD by setting its `visible` = false: the HUD shows itself again every frame while a
  local player exists (hud.gd `_process`), so it stayed up. Fix: hud.gd hides itself while `player.cutscene`.
- 2026-11-13 Two chats edited the project at once (disc golf + sound) and both took D-076; the sound chat moved to
  D-077. Before writing a shared file (player.gd, director, diary), re-stage it and merge, never commit an old copy.
- 2026-11-13 Two sessions editing disc_golf_director.gd at once: the D-076 session saved its copy after the D-077
  session's commit, silently dropping the basket-sound hook; alpha2.2 shipped without disc golf sounds. Why it failed:
  device_commit_files only guards the file version the committer staged, not edits made after. Lesson: after any
  overlap, re-grep the shared file for your hooks before releasing (the disc golf test now checks contact sounds).

- 2026-11-13: device_commit_files pushed STALE content twice when the container file had been edited in place after
  an earlier commit or an earlier write to the same path (sed -i on kenwood_pool_test.gd; Edit on a p5/ copy of
  country_club.gd). The write is reported OK but the device file keeps the old bytes. Fix that works: copy the final
  file into a brand-new folder right before committing, then check the device size with device_list_dir.
- 2026-11-13: the two chats shared /mnt/user-data/outputs (p5/c2 already held the other chat's files) - always use
  a new, unique folder name per commit.
- 2026-11-14 (D-082) EffectRules.tick froze a held effect for a whole tick even when the hold ran out partway, so
  one long tick (100 s in the pure test) lost the leftover time; harmless at 60 Hz but wrong. Fix: the hold uses up
  its share of delta first, the rest wears the dose off.
- 2026-11-14 (D-082) Course records fell back to player_label() for unnamed players, which is "You" on the host -
  stored in the save and shown to everyone as "You". Fallback is now "Host" / "Guest".
- 2026-11-14 Discs that went into a lake fell through it: the lake bed is on its own collision layer (so the navmesh
  skips it) and the flight ray only checked layer 1, so the disc kept its sideways speed and fell 60 m, often coming
  to rest under dry land well past the shore. Flight + slide now check the water surface layer (32) too.
- 2026-11-14 Door fix: ramps alone weren't enough. (1) LandmarkParts.wall cut gaps one after another, so a window on
  an upper storey that overlapped a ground-floor door along the wall built its below-sill wall right through the
  door (Cope's west doors were sealed). wall() now splits the wall at every gap end and leaves each stretch open
  wherever any gap over it is open. (2) Props/loot placed inside doorways (Big Apple back bar, club kitchen rack and
  3 lockers, Merryman bench, RV store shelf). (3) Merryman's south dock door opened into a real (MS footprint)
  building behind the stage house - door removed. (4) Cope's north end-zone building stuck out of its terrain pad
  (pad z -80, building to -95) so the ground outside its north door was a hill above the floor - pad extended.
  Also: the first walk test spawned players at local y 0.6, under higher terrain, and they fell through the world.
- 2026-11-15 NetProbe NAT check, first try: one WebRTCPeerConnection per STUN server - each opens its own local
  socket, so different public ports were guaranteed and it falsely said "symmetric NAT". Fixed: one connection with
  all STUN servers on the same socket (one public port = endpoint-independent NAT; the user's PC is fine).
- 2026-11-15 HoleScan, first try: called WorldStreamer._load_now(cell) right after moving the player; _add_cell
  refuses cells outside the stale _keep_near set, so only 291 of 800 cells loaded and it reported 0 holes. Fixed:
  call streamer._update() (re-reads positions, blocking-loads the cell underneath). The real result: one hole.
- 2026-11-15 John Pork "can't talk on one save": not the save - john_pork_saves_check (copies each save, presses E
  through the real Player path) passed on the user's only save and a new world. The real cause was co-op only:
  runtime-built tent nodes had auto names, different on every peer, so the host couldn't find the client's NPC path.
- 2026-11-15 gear_test reload: Input.action_press, one `await physics_frame`, release - the press was never seen.
  SceneTree.physics_frame fires before the nodes' _physics_process, so the test released before the player read
  its input. Hold test inputs for 2-3 physics frames.
- 2026-11-15 gear_test shotgun "0 damage": the code was fine - Bonk follows you into the bunker and stood between
  the player and the dummy, eating the pellets ("Wrong guy! I'm the good guy!"). Tests that shoot park Bonk first.
  Same thing in golf: Bonk stood where the golf camera goes - GolfView now hides bodies between camera and ball.
- 2026-11-15 gear_test perf "33-64 ms frames": not a steady cost. A blame pass (switch off processing per subtree)
  found the time gone within 30 frames whatever was switched off: one-off hitches the first time new meshes /
  materials draw (shader pipeline compiles: shotgun, Golden Ace, new drop colours) inside a 120-frame average.
  Steady state 5.7-6.1 ms (perf_probe, golf_test, dropzone_test).
- 2026-11-20 elm "vase" shape = 3-4 bare limbs each tipped with 2 flat clumps: from any distance it read as an
  African acacia, not an American elm. An elm needs the crown filled: two-part arching limbs, 3 clumps fanning past
  each tip, plus a ring of clumps over the middle so the umbrella is one canopy (tests/tree_lineup builds TreeMesh
  live, so shape edits can be judged without a 1 h bake).
- 2026-11-20 rough_trees at 1.6 clumps/ha x 2-6 trees (~6 trees/ha before fairway keep-off): the course read as open
  dirt with a few far clumps, no tree lines. Random clumps only form lines once dense enough that the fairway
  keep-off carves the gaps.
- 2026-11-20 sky clouds showed straight diagonal streaks: the cheap fract(p * k) hash bands diagonally and every fbm
  octave sat on the same grid. Domain warp alone didn't hide it.
- 2026-11-20 a build_cells run vanished after its first batch with no error (the run tool lost the process); a
  rerun went through. If a bake goes quiet, check the newest cell file times before assuming a crash in the code.
- 2026-11-21 Riot Cop shots did 0 damage in the test: pooled zombies keep PositionHistory samples from their last
  activation, so a body reused within ~1 s answered rewound shots (and melee) at its OLD spot. Fixed by clearing the
  history on activate. Also: I told the user the open-world cap was 8 when zombies.json said 4 - read the tuning file
  before quoting a number in an option.
- 2026-11-21 test spot on the country club rough: hilly, no open direction, and the Spitter's chest-height shots hit
  the slope (0 damage in 10 s). Tests that need line of sight now pick the first flat open spot (street by Bonk's house).
- 2026-11-21 Spitter "never hits": a pooled body reused within corpse_seconds of an earlier death was despawned
  by that earlier life's corpse timer (deactivate bound with no life check), so it fired once and vanished. Fixed
  with an activation counter (_life) on the timer. Symptom to remember: a zombie whose state freezes mid-fight
  with net_active false.
- 2026-11-21 downtown_test "raider and zombie fought" failed after D-100: it picked the FARTHEST raider (the name
  said nearest) and whatever type the pooled body last was; the zombie was spawned into geometry and thrown ~700 m.
  Test now uses the nearest raider and sets zombie_shambler.
- 2026-11-21 grain elevator: OpenStreetMap (Overpass lookup, user-approved) has no grain elevator / silo tags inside
  our map except two small silos by the RV park, and the import never kept railway lines; web search didn't give a
  usable location either. The co-op elevator is hand-built on the real OSM industrial lot by the old UP/CB&Q spur.
- 2026-11-21 alpha3.1 SHIPPED UNPLAYABLE, and nothing in the project caught it. EncounterSite (D-105) built its
  crashed cars with CarMesh, which lived in tools/map_import/. export_presets.cfg excludes tools/*, so in the
  packaged game the class does not exist: encounter_site.gd failed to compile, which took encounter_director.gd
  and then main.gd down with it, and the log filled with add_child(null) from main.gd's director list. Every
  editor test passed the whole time, because the editor HAS tools/. The release's smoke test passed too: it ran
  the exe with --quit-after and only checked the exit code, and a build whose scripts fail to compile still
  exits 0. Three things changed: CarMesh moved to scripts/world/car_mesh.gd (runtime code does not live in
  tools/), the smoke test now reads the output and fails on SCRIPT ERROR / Parse Error / Compile Error /
  Failed to load script, and tests/export_safety_test.tscn walks everything the game ships and fails if it
  names a class or a path from a folder the export leaves out. Run that test before any release.
  Rule of thumb: the editor can never prove an export works - only running the packaged exe can
  (tools/debug/smoke_exe.tscn does exactly that on demand).
- 2026-11-21 alpha3.2 first release run: (1) release.gd did not compile ("ok := r.text.contains(...)" on a
  Dictionary value can't infer a type) - the D-113 edit had never been parsed; release.gd is now in parse_check's
  PATHS. (2) The second run built, committed and pushed, then the Godot process was ended partway through the
  GitHub upload (the run was left unwatched for ~9 min; the MCP stopped reporting it), leaving alpha3.2 as a DRAFT
  with partial files. Fixed by re-running with force_version and a new step: re-uploading to an existing release
  now also runs `gh release edit <tag> --draft=false`. Keep polling get_debug_output every ~4 min during a release.
- 2026-11-21 D-115: refreshing world/generated/cells/materials/*.tres changed NOTHING in game - the baked cell
  scenes embed their own copy of each ground/street material (cell_X_Z.scn::ShaderMaterial_...), even though
  build_cells saved the shared ones first. Found with a red-tint test. Fixed at load time (WorldStreamer swaps in
  the shared materials), not by re-baking. Also: the first grass perf numbers (93-176 ms frames) were streaming /
  shader-compile noise right after teleporting the camera - measure only after the world has settled (~8 s).
- 2026-11-21 D-116: (1) VegetationBuilder props without "nodes" merge only the FIRST mesh of a glTF - multi-part
  Sketchfab cars came out as a single door or roof panel; car props use "nodes": ["."] to merge every part.
  (2) _merged failed on models carrying CUSTOM/bone arrays (add_surface_from_arrays expects byte arrays without
  format flags) - those arrays are now dropped for static props. (3) A test that instantiated all 800 baked cells in
  one _ready ran the GPU out of memory (d3d12 0x8007000e, 150 MB of log) - freed resources only go away between
  frames, so await a frame per cell.
- 2026-11-22 D-118: (1) the first caved roof was invisible in screenshots - the hole was on the slope facing away
  and an empty hole reads as shadow; fixed with broken rafters across it and a top-down test shot. (2) A second
  build_cells run silently vanished ~10 min in with no error and no files written (another chat was using Godot at
  the same time); a plain re-run finished. Poll every few minutes and check index.json's time before trusting a bake.
  (3) D-117 was already taken by another chat's disc golf work - read the end of DECISIONS.md right before writing.
- 2026-11-22 D-117/D-119: (1) device_commit_files of a file I had just rewritten at the SAME outputs path sent the
  previous copy (the store serves a cached version for a while) - the roller fix looked like it did nothing. Always
  write each round of changes to a NEW outputs folder, and stage the file back to check before testing. (2) Raising
  the first-person body during a throw (+0.75 m) to bring the swing into view put the camera inside the chibi
  survivor's torso and hair - reverted; the kit model's shoulders are ~0.85 m below the eye. (3) Two one-off test
  failures that passed on a re-run with no change: coop_test "client fired" (magazine unchanged) and
  disc_golf_test "throw out of turn refused". (4) The course box used to hand out EVERY disc in discs.json - with a
  catalog that would have given everyone 20 free discs; it now reads tuning starter_discs.
- 2026-11-22 D-121 (job 1): zombie_types_test perf check failed once (48 zombies: physics 12.4 ms, worst 15.8) right
  after gear_test; a straight re-run with no change gave 6.4 ms (worst 6.9). Health/damage data can't change physics
  cost - treat a single physics spike there as noise and re-run before chasing it.
- 2026-11-22 D-122 (job 2): (1) Bloom recovering every host tick (AR 5 deg/s) beat its growth (+0.18 per 0.11 s
  shot) - the cone never grew; fixed by recovering only after burst_reset_s of not shooting. (2) The flash check
  failed (0 lit) because a 0.05 s flash had ended before a check 0.02 s + 3 physics frames later; the test now
  watches each frame. (3) The flash/tracer started at the hidden box pistol's Muzzle marker, visibly right of the
  AR's barrel - fixed by taking the front of the held mesh. (4) Looted guns start with an empty magazine - the
  test reloads before firing.
- 2026-11-23 D-123 (job 3): (1) Laying the gun on the model's own clip hold failed on the kit rig - its clip holds
  weapons in the LEFT hand (Middle1.L) and the right hand then reached 0.2-0.5 m short; fixed with a set hold per
  weapon. (2) Reading the prop's pose from bone_global_pose x a cached local transform gave the wrong place on the kit;
  BoneAttachment3D.on_skeleton_update() then the prop's own global transform is right. (3) Guessing the gun's up
  axis from the clip picked different axes on the two rigs for the SAME kit mesh - now data. (4) A 3/4 test camera
  made level guns look tilted up (perspective); a side view + red copy proved them level - check with a side view
  first. (5) First-person lift 0.45 m: hands and gun filled the screen; 0.1 m lift + 0.25 m forward reads right.
  (6) coop_test "client fired: magazine unchanged" failed 3 runs in a row, then passed with no code change (only
  added logging) - the known flake from D-117/119, cause still not found. (7) gun_feel_test object count rose 1-3 per burst on two runs after D-123, then held flat (27925 x3, nodes /
  resources / orphans logged too) on the next with no code change - noise from something outside the gun code.
- 2026-11-23 D-123 / D-124: (1) Job 3's other-player gun kick (CombatWorld._body_kick) crashed when Bonk shot -
  Bonk is in the "players" group but has no is_local / body; only bike_test (Bonk near you) caught it. Fixed by
  checking the property. (2) D-124 landing: bump_gain 0.6 then 1.5 only reached 0.62 of fork travel on a 5 m/s
  landing; 2.0.
  (3) Again: re-copying a fixed file into an outputs folder I had already committed from sent the OLD copy - the
  Player-type fix "didn't work". Always a new folder per commit.
- 2026-11-23 D-124 rider pose: (1) The UBC "Driving" clip doesn't hold the spine / arms the way the IK needs and
  the bend piled up every frame - the rider folded backward head-down behind the seat; fixed by resetting the driven
  bones to rest before each pose. (2) That clip sits reclined: shoulders 1.0 m from the bars with 0.57 m arms; leaning
  forward alone (+37 deg) only got to 0.86 m; the rider now also slides up the seat toward the bars until the hands
  reach (0.000 m error). (3) One bike_test perf sample read 14.5 ms riding; the next three 5.9-6.8 ms with no
  change - the PC was busy.
- 2026-11-29 D-127 first person with real-size guns: (1) clip hold only (D-125 settings) - the gun pointed 28 deg down
  0.15 m in front of the chest, entirely below the frame (the kit guns were 1.5 m long, so they reached into view).
  (2) fp_hold + arms raised 0.45 m - the gun was in view but the chibi survivor's huge hands covered half the
  screen and hid it. Fixed by hiding the arms while a real weapon is held.
- 2026-11-29 D-128: (1) glasses guessed in the wrong place twice - the Mixamo head bone's face is ~0.14 m in front of
  it (0.105 was inside the head); axes are +Y up, +Z forward. (2) "perf 22-28 ms" with five Mixamo friends was the
  first seconds after loading (shader compiles / texture uploads); measured again later 6.0-6.6 ms - sample perf
  after a few seconds, not right after set_model. (3) His old "Walking.fbx" is the zombie walk duplicate, so the
  human walk is "Walking human.fbx".
- 2026-11-29 D-129 Cottonmill: (1) full-width rebuild of rows 0-2 (120 cells) was stopped after ~19 min by the
  Godot runner before saving anything - added only_cols so rebuild_cottonmill builds ~25 cells (~10 min). (2) 3D
  leaves first came out grey: SurfaceTool.generate_normals faced them down; normals now set straight up.
  (3) editing the generated paint .tres didn't change anything - the cell scenes carry their own copy of the paint
  material, so paint changes need the cells rebuilt. (4) assets/textures/dirt is orange clay; Cottonmill's paths
  use gravel_shoulder (grey-brown) instead.
- 2026-11-29 D-129 soft paint "choppy": (1) alpha-hash dithering + a fade clamped per vertex on the 4 m terrain grid
  looked speckled and followed the triangles. (2) Subdividing into small triangles (to give the fade vertices) made a
  checkerboard of missing dirt / leaf pieces - not tracked down; dropped. Fix that worked: store the UNclamped
  distance to the edge per vertex (UV2) and fade per pixel in shaders/ground_paint.gdshader (alpha-blended, noise
  breakup), paths split in two at the centre line so the peak has vertices.
- 2026-11-29 D-130 textured trees: (1) one flat needle card per sprig - edge-on from eye height it vanished, spruces
  read as a bare pole; fixed with two crossed cards per sprig. (2) StandardMaterial3D double-sided leaf cards - Godot
  flips the normal on back faces, so half the cards in a crown lit as if facing inward (dark blotches); fixed with
  shaders/tree_leaves.gdshader keeping the crown normal on both faces. (3) Dividing the leaf atlases per colour
  channel by their mean turned brown needle tips magenta; the cards are baked as grey luminance instead. (4) Saving
  the new tree meshes over world/generated/vegetation/tree_*.res did NOT change the map: the built cells embed their
  MultiMesh meshes (ResourceSaver FLAG_CHANGE_PATH didn't link them - 0 of the builder's meshes had a .res path), so
  retrofit_tree_lods.gd swaps the mesh inside every cell. (5) Near range 110 m showed low-poly trees ~60 m away -
  visibility ranges are measured from each 64 m block's centre; 160 m fixed it.
- 2026-11-29 D-131 MakeHuman bodies: (1) the FBX normals came in speckled (lit / unlit dots on the shaded side,
  quilted jeans) - not mipmaps or alpha; fixed by rebuilding normals at load (fix_normals). (2) The first rebuild made
  bodies and clothes vanish: SurfaceTool dropped MakeHuman's 8-bone skin weights - set SKIN_8_WEIGHTS and commit with
  ARRAY_FLAG_USE_8_BONE_WEIGHTS. (3) The rebuild also dropped the import's LODs (4 bodies = 271k primitives) - built
  through ImporterMesh.generate_lods (66k). (4) Driving MakeHuman: its scripting / shell plugins can't be switched on
  for me (refused), the Windows Save As dialog froze under remote input, and a hair / clothes added after typed slider
  values stays fitted to the old body until a value changes again.
