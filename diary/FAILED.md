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
- 2026-11-29 D-133: fix_road_clutter only printed its result to the console, and the run's process had exited
  before it was read - result unknown. Now it also writes tests/_look/fix_road_clutter.txt. Bike sideways drift came
  from slide using signf(lean) when steer was ~0: any tiny lean on straight braking slid the tail.
- 2026-11-29 D-135: the first lighting_look "street" spot (home + 18 m) landed in a back yard behind a wall - the
  bench now finds an asphalt strip near home (road_near). The low sun lit almost nothing (energy x sin(elev) x 1.15
  was ~0.1 at 5 deg, so dusk was lit by the lavender sky only) - now sqrt of that.
- 2026-11-29: the PC went offline mid-test (lighting_look re-run): no result file, the screenshots were saved.
- 2026-12-01 D-136: `var sun := 1.0 - (x.night() if x else 0.0)` - Godot can't infer a type through an untyped
  node call in a ternary; written offline, caught by the first compile. Typed it `: float`.
- 2026-12-01 D-136 tests: RenderingServer.global_shader_parameter_get() is editor-only (errors in a running game,
  returns null) - tests read WeatherDirector._wet_sent / _wind_sent and Graphics.setting() instead. First crack
  pattern (Voronoi at UV x0.55, 1-3.5 cm edges, -60%) looked like huge black lightning bolts on every wall.
- 2026-12-01 D-137 test: compared draw calls calm fog vs storm to prove the wind adds none - wrong, a storm turns sun
  shadows off (562 vs 309). Now the same storm with the wind globals zeroed (303 vs 303).
- 2026-12-01 D-138: `var corners := r.prop == "vine_stub"` - type can't be inferred from a Dictionary field compare
  (typed `: bool`). Ivy leaves at the foot could dip 15 cm below y = 0 (rotated leaf tips) - leaf centres now kept
  at least one leaf size up (takes effect at the next re-bake; buried leaves were invisible anyway).
- 2026-12-01 D-139: ZombieLook.dress walked the body right after set_model, when the OLD model was still in the tree
  (queue_free) - its meshes went into _look and were freed a frame later ("cast a freed object"). Skip queued ones.
  Test mistakes: physics off on a test lineup also stops _update_visuals (T-poses, no hit effects) - the test now
  drives visuals itself; the cap check counted every live splat, not the one cell.
- 2026-12-01 D-140: rags as thin primitive boxes read as flat grey cardboard panels on the zombies' backs - replaced
  by a generated torn-strip mesh. Test mistakes: 3 m was too short to count fewer steps for the brute (3 vs 3); the
  camera shake fades within 0.5 s, so it is now checked at its peak; a survivor placed under a porch roof landed on
  the roof (ground_y returns the first hit from above).
- 2026-12-01 D-141 surface_look: a helper named `_set(on)` clashed with Object._set(property, value) (parser error,
  signature mismatch) - renamed _toggle. Never name test helpers after Object virtuals (_set, _get, _notification).
- 2026-12-01 D-141 surface_look second run: the pause menu opened mid-run (Esc pressed on the PC while the test
  window had focus) and covered the "after" shots. LookBench now turns off the pause menu's input for test runs.
- 2026-12-01 D-141 shoulder tint upload: ground.gdshader already carried the D-142 rain_rings include, which wasn't on
  the PC yet -> the shader failed to compile and every lawn rendered plain white (looked like snow). Uploaded the
  include + the `rain` global. Upload a shader's includes and globals with it.
  Worse: refresh_street_materials ran while the shader didn't compile, so set_shader_parameter found no uniforms and
  ground.tres was saved EMPTY (that was the white). Re-ran the refresh once the shader compiled - parameters back.
- 2026-12-01 D-143 water_look: the new water params never reached the game - every baked cell carries its own
  embedded copy of the water ShaderMaterial (cell_1_1.scn::ShaderMaterial_...), so re-saving water.tres did
  nothing. WorldStreamer._use_shared_materials now points each cell's Water mesh at the shared water.tres, like
  the ground and streets (D-115).
- 2026-12-01 D-144 interiors_look: 0 rooms found - bonk_house's ceiling MeshInstances are merged away at load by
  StaticMeshMerger, so looking for Ceiling*/Mesh found nothing. Rooms now come from the ceilings' CollisionShape3D.
- 2026-12-01 D-145 particles_look: far smoke columns didn't show from 300 m (a copy placed by hand did) - the
  emitters are children of WeatherDirector, whose transform dragged them; all ambient emitters are top_level now.
  The breath check looked at emitter 0, which belongs to the first body in "players" (Bonk), not the local player.
  Still invisible after that: visibility_range_begin = 120 m hid the columns from every distance tried (300 m
  included). Dropped it (min_m 0) - the columns draw out to 1.8 km and show from 300 m.
- 2026-12-02 D-148 curb ramps: 0 placed - the corner rule's not-on-road branch rejected them because the ramp centre
  sits on the carriageway edge. Fixed with on_road true + lift (flush like the storm drains).
- 2026-12-02 D-148 storefront signs: the Label3D text read mirrored from the street - basis (right, UP, out) had the
  label's +X pointing left seen from outside. Fixed with Basis(-right, UP, out); pixel_size 0.0045 -> 0.006 (too small
  to read from the sidewalk).
- 2026-12-02 D-148 curb ramps after the fix: placed (331 in the downtown rebake) but at back 0.8-1.6 m from the
  corner point they sat out on the crossing street's asphalt (the corner point is where this street comes within
  half + margin of the crossing centreline, which is inside a wider crossing road). back_m -> 2.0-2.6, beside the
  crosswalk's middle; takes effect in the job-4 full rebake.
- 2026-12-02 D-149 yards_look close shots: from 4.5 m out / 3 m up the "back yard" camera landed inside the house next
  to the fence and the street / mid views barely showed fences. Moved the close cameras to 7 m out / 6 m up with
  before / after pairs.
- 2026-12-02 D-150 blood trail: invisible on asphalt - the first blood_drag colour (0.26, 0.03, 0.03) is about as
  dark as the road. Brightened to (0.5, 0.06, 0.045); the trail now reads on the road and the sidewalk. The
  barricade close shot first put the camera inside the house; stories_look now picks a camera spot with a clear
  line to the scene.
- 2026-12-02 D-151 wind_look motion check: first version compared the middle third of the screen with the prop
  shown vs hidden - grass / tree sway in the same wind swamped it (the tarp "moved less" than the empty view) and two
  close cameras landed inside buildings (the hanging sign was filmed through the wall). Now: the camera spot needs a
  clear line both ways, the props' own wind is frozen (material amount 0) for the baseline so the rest of the scene
  moves the same, and the difference is taken in a small box round the prop's screen position, 8 pairs.
- 2026-12-02 D-151 loose papers: with the wind material's amount at 0 the papers still fluttered and shrank / grew
  (only the slide was scaled by amount), so "frozen" wasn't. All of skitter's motion now scales with amount.
- 2026-12-02 D-152 animals: no birds ever sat on the wires - the spawn picked one random span per cell and gave up
  if it was over 45 m away (most of a 256 m cell is). Now it tries 8 spans per cell. Dogs / cats could also spawn
  on flat roofs (the ground ray hit the roof); only birds may now spawn more than 2.5 m above / below the camera.
- 2026-12-02 D-153 phys_look: the kick shot's camera stood inside the storefront the box leaned on; phys_look now
  picks a camera spot with a clear line to the prop.
- 2026-12-02 D-154 FxDirector read the global shader parameter "wetness" back with
  RenderingServer.global_shader_parameter_get - editor-only (an error at runtime, and it returned nothing, so the
  float() broke). It reads WeatherDirector.wet.x instead.
- 2026-12-02 D-154 fx_look: the close-ups found nothing at first - FxDirector works round the camera and the test
  moved only the player; it now points the camera at the spot before waiting. The first fire found was inside a
  burned house's walls (only its light showed); the close-up now picks a lit barrel.
- 2026-12-02 D-155 horde_look: the glass pane had fallen through the world before the crowd reached it - it spawned
  at the import's height-field height, buried in the raised sidewalk, and the thin box was pushed out through the
  ground. Bodies now stand on a ray-cast surface when they spawn, and glass uses continuous collision.
- 2026-12-02 D-156 LootDB: `var ok := not table.has("caps") or (...)` - a parse error (the inferred type of a Variant
  expression); typed as bool.
- 2026-12-02 D-157 damage_look: the "shell" check failed (a ray from above hit a roof at 3.4 m). The house example
  came from a context row - built for neighbour lookups but never saved - so the test stood at a stale cell with a
  whole roof. HouseDetails now skips examples while build_cells is on a context cell (cell.context).
- 2026-12-02 D-158 prep: house_details first stored wall edges as cell "walls", but build_cells already uses that
  key for the per-look wall SurfaceTools (a Dictionary) - renamed to "wall_edges" before any bake.
- 2026-12-02 D-157 wall holes: the first hole was placed at a random point along the wall and landed on a boarded
  window, half hidden by ivy - it barely read. Holes now sit on a pier between two windows (walls with < 2 window
  bays get none) and the radius is capped to the pier.
- 2026-12-02 D-157 damage_look: the hole close-up camera stood inside the next house; it now steps in front of
  whatever is between it and the wall (clear-view ray), except for the high shell view.
- 2026-12-02 D-158 first wall-art bake: tags, ads and warnings landed across windows and the one mural covered a
  row of them; the sun-bleach / north-moss / streak terms (0.35 / 0.5 / 0.3) were too faint to see in the shots.
  Now: art on walls with windows snaps to a pier between two windows (capped to the pier width), murals only on
  windowless walls (chance 0.12 -> 0.25 to make up), AC rust drips 0.5-0.8 m; bleach 0.6 (more desaturated),
  north moss 0.7 up to 2.2 m, streaks 0.45 as distinct runs (thresholded noise) instead of a soft wash.
- 2026-12-02 D-158 sun side: the "south" wall came out in shadow and the "north" one sunlit - the game's sun is at
  a fixed azimuth (atmosphere.json sun_azimuth_deg 215 = in the north-west sky; untouched, not part of this job), so
  true-south bleaching sat on the shady side. The wall shader now takes sun_side (toward the game's sun, set at
  import from that azimuth): bleach on the sunny side, moss / streaks on the shady side.
- 2026-12-02 D-159 skyline_look first pass: the views looked into the low evening sun (the game's sun is in the
  north-west) through haze, so the towers hardly showed, and the before shots came from a different bake. The
  skyline pieces are now their own meshes (Skyline near / SkylineFar in the far shell) so one run shoots each view
  with them hidden then shown, from the sun's side at 13:00. Also: rebuild_rows rebuilds whole build batches (3
  rows), so "rows 1-3" rebuilt rows 0-5 - rebuild_skyline now says rows 0-5.
- 2026-12-02 D-160 first crop bake: the cheap far crop strips (two crossed opaque planes per 8 m of row) were also
  drawn up close, so every field looked like rows of brown walls hiding the corn. VegetationBuilder now takes a
  plant's "visible_from_m" as the MultiMesh visibility_range_begin: far strips only beyond 55 m (corn) / 50 m (soy),
  the real rows to 70 / 60 m. nature_look's collision check measured the ground with a ray that landed on the
  tractor / pivot themselves; it now takes the ground beside them.
- 2026-12-02 D-159 / D-160 collision: pivot towers and tractors did not collide - the builders appended collision
  faces through a PackedVector3Array held in an Array ([SurfaceTool, cell.b_faces]) and cast with `as`, which
  wrote to a copy. The skyline check had passed only because the test rows hold no silo / water tower / mast.
  SkylineBuilder now gathers faces itself and assigns them back to the cell (begin(cell) / flush()); GroundNature
  uses the same. Steeples / the bell tower get their collision at the next bake of their rows (the final re-import).
- 2026-12-02 D-158 murals: the full re-import placed no mural anywhere - no generated non-house building has a
  windowless side wall >= 12 x 5 m. Left as is (data: wall_art.json murals min_edge_m / min_wall_m / no_windows);
  open for the user.
- 2026-12-02 local exe: the exported game failed to load main.gd - InteriorMesh (D-144) calls DecayMesh, which lived
  in tools/map_import/ and the export leaves tools/ out. An exclude-filter exception did not help (the class still
  went missing). DecayMesh moved to scripts/visual/decay_mesh.gd; the old tools file is a stub (not deleted - the
  user's call). Export filter left as it was. export_local now logs the broken lines.
- 2026-12-05 D-168 character fixes: (1) a UV-box cut of the body's groin triangles for a "bulge" through the
  shorts did nothing visible - the pink thing was the shorts texture's pink fly button; removed the cut, recoloured
  the button. (2) Hair fit scaling the whole long hair to a small head pulled the hair down the back inside the
  shirt (collar showed through): the part below the skull now only partly moves (5th skull value) and is pushed out
  (6th). (3) Test helper typed `mi.mesh.surface_get_array_index_len` on a gear CylinderMesh - only ArrayMesh has it.
- 2026-12-05 D-169: (1) BodyMap built from the body mesh alone came out nearly empty and back to front - MakeHuman
  drops the body under clothes (torso is shirt), and +x = up x forward is the body's left, so "keep +x on the right"
  flipped forward too. Now built from body + clothes, forward from the head's +z. (2) Torso grid at 1 cm had front
  and back in few cells (sparse vertices): 2 cm cells + gap filling. (3) The heavy-shorts pale band took four wrong
  guesses - texture background padding, tinting the frayed hem, widening the legs along the thigh bone, dropping by
  thigh weight (the hem is weighted to the pelvis) - before a magenta-background probe (tests/hem_probe) showed the
  sky through a real gap; fixed by dropping the hem per direction round each leg opening. (4) GDScript: `for side in
  [-1.0, 1.0]` is Variant (type it); PackedFloat32Array in a for-loop list is a copy (assign back); a `round`
  parameter shadows the built-in.
- D-170 collar: the first fit_collar halved the pull on vertices far from the neck to protect the shoulders; on
  the heavy body the back of the collar stayed ~3 cm off the neck (dark inside seen in a forward-leaning run).
  Fade cut to 15%.
- D-170 sleeves, in order: (1) radial pull toward the bone axis did nothing on the heavy tee - the hem was found
  from torso-side vertices (r < 14 cm), so the real sleeve never got full weight; (2) copying nearest-skin weights
  from the shoulder down swung the whole shoulder cap with the arm (puffed shoulders); (3) translating the sleeve so
  its hem centre met the skin's cut-edge centre: the cut edge is one-sided, so the shift was a bogus 7 cm sideways
  (puffed / flared); (4) selecting by distance to the arm missed the tube, which sits ~50 deg off the arm; (5) the
  first long-sleeve pass (men's shirt) used only upper-arm skin weights down the forearm - flaps at the elbows.
  What worked: weight-selected sleeve swung about the shoulder joint, whole-arm radius map, weights ramped over the
  full sleeve, long sleeves skipped.
- D-170 assets: JS fetch of Sketchfab's signed-in API from the browser page was refused by the safety check (it
  read the account); clicking the page's own Download button and reading that request's response worked. Browser
  downloads land in Downloads (not reachable) - Godot HTTPRequest into the project instead.
- D-170 wear fit, first numbers: cowboy hat ellipsoid head too small (0.19 m wide in hat units) -> the hat came out
  huge and down over the eyes; hard hat head too low in the shell -> covered the eyes. Bigger reference heads that
  fill the crown, rim ~0.5 head-widths below the top.
- D-171 tee: "snug" pass pulling cloth further than 1.2 cm off the shoulders back toward the nearest skin vertex
  (rest pose) - barely changed the posed shoulders (the bulge comes from the weights when the arms come down, not
  the rest shape) and left faceted patches at the back collar. Replaced by weight smoothing.
- D-171 tee: weight smoothing without pinning the neck lifted the collar into a polo-like flap on the throw pose;
  pinning neck / head-weighted vertices fixed it.
- D-171 interiors: the origin-grid room view (LookBench._room_view) lands outside for bonk_bunker (underground)
  and kearney_high (origin outside); the test uses a found room instead. bonk_bunker has no Ceiling* colliders,
  so it has no probes - not fixed (bunker is hand-built; would need a slab_rooms try).
- D-171 tee: 24 smoothing passes from 64 % of height spread the upper-arm weights into the sleeve hems: skin holes
  through the sleeves from behind (avg body, shorts). Back to 12 passes from 68 %.
- D-173 lamp shadows: fewer shadowed lamps (4 -> 1) and a smaller atlas (4096 -> 2048) barely changed the cost
  (~2-3 ms); the cost was re-rendering every frame (animated people in range) over the huge map-cell meshes. Fixed
  with shadow_caster_mask instead.
- D-172 graphics tiers: adding keys to only some tiers fails GraphicsRules validation (every tier must carry every
  key) and the whole file falls back to engine defaults - added shadow_split_at to all tiers.
- D-173 street lights: 68 % dead within 90 m lit nothing - the lamps are ~100 m apart; 55 % dead within 200 m.
- D-173 clutter props: a cell that unloads and reloads is a new node - the clutter MultiMesh kept in a prop's source
  was freed (crash in _mesh_node); spots are now re-read when the cell node changes.
- D-177 shirts (12-11), all measured with tests/shirt_fit and reverted:
  - Re-weighting the top by distance to the shoulder bone segments (spine_03-neck, clavicle, upper arm) + moving
    thigh weight on the hem to the pelvis: shoulder puff 5-7 -> 4-5 cm only; the hip "bulge" didn't move because the
    test was measuring the jeans' left leg (wrong UV rule - see D-177).
  - Whole-body weight transfer (4 nearest body_<build>.fbx vertices, inverse distance) on the top: posed pull off
    the body 2.5-3 -> 0.3-0.8 cm, but the shoulders crumpled on the turntables (sleeve cloth near the armpit took
    torso weights while its outside took the arm's) and the tee lost its bust shape; keeping the sleeves' own
    weights didn't save the look.
  - Drawing the top in to the body past 1.2 cm (keep 30 % of the rest): fit_top's own count said p95 5.4 -> 2.6 cm,
    but the test's per-region gaps barely moved (waist even rose on female_heavy shorts) and the turntables read
    boxier - the whole-body normals / nearest points don't line up with the tee well enough (5 % of tee vertices
    measure 2 cm "inside" the body).
  - Re-placing vertices after a weight change was needed (v = new skin xf^-1 * rest place); the outfits' binds
    turned out consistent (rest x bind spread 0), so that was not the cause.
- D-176 creator: first version cached models but still refitted on colour (fit keys held the colour) and built
  cold fits on the press (hair 97 ms, hat 256 ms, body 616 ms) - fixed by colour-free keys + preload / warm.
- D-180 blood (12-11): wound decal centred on the shot's end point with 22 cm depth - the end is on the hit capsule,
  well in front of the skin, so most wounds missed the body; now centred on the shot line where it passes the bone.
  Naming the new settings "wounds" in zombie_look.json silently replaced D-139's wounds range (duplicate JSON key)
  and crashed ZombieLook.vary - renamed hit_wounds.
- D-181 containers (12-11): first build wound every face clockwise (as Godot's docs say for front faces) - every
  panel showed its inside; these SurfaceTool triangles want counter-clockwise seen from outside. Then each part
  (door / lid) started a new SurfaceTool and the body was committed from the last part's tool - only lids showed;
  the body keeps its own tool now. Lids opened 109 deg went through the wall behind - 83 deg now. The first wear
  numbers chipped and rusted half of every panel.
- D-182 grass masks (12-11): the 0.5 m masks + 0.3 m buffer alone left 1,330 clumps on paving - the cause was cell
  edges (a cell's sidewalk spilling into the neighbour's square was never painted in that mask), not resolution. The
  first buffer used a radius test (dx2 + dy2 <= r2) that skipped diagonal pixels at r = 1 px.
- Session 12-11 wrap-up: caps_coop_test stalled twice with no output at all (host never reached "client joined",
  no timeout fired); cause not found. It passed on the third run after the test logs the client and submits the
  host's name prompt without checking it is visible (it was visible). Stray client processes from coop runs I had
  stopped may have been involved - unproven.
- 12-12 hat fit by appearance.json wear_fit nudges (hard hat x1.05 + 6 mm up, cowboy 1 cm down, beanie x1.03 on
  female_heavy, bandana clear 6 -> 11 mm): no help - fails per 24: hard hat 24 -> 24, cowboy 22 -> 21, beanie 4 -> 4,
  bandana 15 -> 21. Reverted. The sheets show no visible clipping on the hard hat (its "inside" share is likely the
  scan's inner harness) and the cowboy brim's back resting on the tee's raised shoulder (1b), so the metric, not the
  hats, is what needs work next.
- 12-12 co-op tests after the full map rebuild: NOT solved. Ruled out: D-184 (fails with it off and with the old
  loot_container.gd), PC load (user confirmed idle), time_scale (nothing sets it). Seen: the client has single frames
  of 13 s at first load and 2-7 s after each long teleport (one run nearly passed: 1 fail, a bike frame step); in other
  runs the client answers the ready ping and then its test coroutines never resume (no heartbeat at all) while it
  still reacts to the host (bike mount works); one run the client never connected (WebRTC fell back to offline).
- 12-12 D-176's worker-thread warm-up: deadlocked joining clients on CharacterFit.mutex (D-186). Anything that loads or
  fits models while holding that mutex must stay on the main thread.
- 12-12 interior props instanced at load (every landmark's furniture and decor models built up front, always loaded):
  bonk_house GPU 13.4 ms, Kenwood 18.4, Merryman 22.1; video memory 6.2-6.6 GB. Replaced by PropStream (D-189).
- 12-12 PropFit with no triangle limit on rows: Merryman's theatre seat rows tiled 5-20k-triangle chairs (3.5 M
  primitives in view). Fixed with row_max_tris / tri_weight. Merryman is still 7.9 ms GPU WITHOUT the models (the
  hall itself, not checked) and Kenwood 5.3 ms.
- 12-13 cell instancing on a worker thread (WorldStreamer): no change in tests/stutter_walk hitches (the cost is the
  first draw of a new cell, not building the node tree). Removed.
- 12-13 first gravity check only knew box tops: Kenwood's floor is raw triangles, so every desk turned back into a box.
- 12-13 decor with one try per piece: the wall / footprint checks rejected nearly all (Kenwood got 1). tries_each 6.

## 12-13 D-196 LAZ reader: return-context table from memory was wrong
- laz14.c first used a remembered 16x16 "number_return_map_6ctx" table: XY drifted after ~700 points per chunk (the X/Y
  median buffers picked by return context were wrong; Z and classes still looked fine, which hid it). Fixed by deriving
  the 6 contexts from their meaning (single / first of 2 / last of 2 / first / middle / last of many): whole tile then
  lands inside its exact 1 km bounds and ground matches the DEM. Check any LAZ change against the DEM, not by eye.

## 12-14 D-197
- Plaza still grassy after the grass-mask clear circles: the stalks were the cell Vegetation corn rows (OSM farmland
  under the park), not GrassField. Exclusion_radius_m only removes buildings; plants need no_plant_rects.
- tests/sign_audit's "behind" distance can't judge SignMaker signs (boards have no collider, mounts run on physics
  frames): read the sign's "mount" meta instead.
- PC went offline mid build_cells (~07:30): the run had already finished; check cell mtimes before rerunning 85 min.

## 12-18 D-198 futsal
- First AI-vs-AI test: matches too fast, 8 goals from 5 shots (AI shot from 11 m with 5 deg error, nobody covered
  the goal). Fixed with 7 deg error, 9 m range, last-man cover, lane bypass only under 3 m.
- HUD laid out on a zero-size parent: score centred on x=0 (cut off behind the minimap), radar off screen. FutsalHud
  now sizes itself to the viewport every frame.
- Net shader edits showed no change in game: landmark .scn files carry the shader inside them. Rebuild the landmark
  (build_futsal_court.tscn) after any shader edit used by a landmark material.
- Cords drawn at least lw + fwidth wide fattened to 1.7 cm at 2 m; now a sub-pixel cord stays 1 px and fades.
- Release build crashed at quit (0xC0000374 heap corruption; the editor run quit cleanly) once the court's AI
  bodies were built at load. Bisected with temporary game flags in one export (--no-futsal clean, skipping the bots'
  set_model clean, skipping retarget_extra still crashed). Cause: CharacterAnimator / CharacterFit / WearImport /
  HumanoidRetarget static caches (incl. detached hair-part MeshInstance3D nodes) torn down after the servers. Fix:
  CharacterAnimator.release_caches() from Main._exit_tree. Likely hit any release build quit after a character was
  built; the smoke test never built one before.

## 12-19 D-199..D-201
- First-person guns: the arms are hidden for real gun models (D-127), so the gun's pose came from invisible arm clips
  and floated mid-screen, turning sideways when aimed. Fix: Viewmodel places the gun directly (fp_place).
- First ADS pass hid the AR too (any gun with "zoom"); scopes now mean zoom >= 1.5 (hunting rifle 1.6, sniper 3).
- JSON numbers are floats: Array.has(100) on [10.0, 50.0, 100.0] is false - the cage refused every purchase and the
  bet steppers couldn't find their step. CasinoKit.ints() for those lists.
- CasinoHud on the zero-size HUD parent was off screen (same as FutsalHud): sized to the viewport.
- Jolt can't scale a CylinderShape3D non-uniformly (the oval poker table): a box instead.
- character_models.json rewritten by json.dumps reformats the compact futsal lines: insert by text instead.
- The export's model check failed on the dancers (files the user hasn't added yet): models can now be marked
  "optional" (ModelCheck skips them while missing and only loads them when present).
- Inventory SubViewport with own_world_3d: .world_3d is null -> picking crashed; use find_world_3d().
- Inventory items fitted by footprint alone made bottles / tall items tower: scale capped (max 1.8, height <= 0.2 m).
- Building all ~130 item models on open() took ~1 s: now built progressively in a 3 ms budget a frame, guns
  preloaded on a thread at startup. A ~140 ms first-open hitch remains (first render of the mat's world).
- casino_coop_test first run never checked hidden cards: the client wasn't dealt into hand 1; loops 3 hands now.
- activity_lock_test: E doesn't leave golf / Drop Zone games (you walk off; golf needs leaving the whole course).
- 12-19 load-in hitch hunt: per-node _process probes showed nothing big - the time was in process_frame signal
  handlers (GDScript coroutines). Dumping process_frame.get_connections() + reading every "await" found the
  creator's warm-up loop. Lesson: when probes show nothing, split the frame into signal handlers / deferred flush /
  nodes / tail before guessing (shader-compile and cell-streaming guesses were wrong this time).
- 12-19 remote bike smoothness: smoothing the snapshot stamps alone made it worse (4.7-4.9 deg steps). A per-frame dump
  showed alternating 1.8 / 3.3 steps = wall-clock frame jitter; fixed by a delta-driven view clock. The coop_test
  limit (flat 3 deg) was also below the host bike's own lean rate (3.1) and counted the test's own 0.6 s screenshot
  stall: now host-relative and skips 0.5 s after the shot.
- 12-19 warming every body's creator fits behind the loading screen made each load-in ~5 s longer: shown body only.
- 12-19 D-205: copied player.gd from an uploads copy staged at 00:16 (before D-199 / D-202) and committed it with
  force - it wiped the activity lock and the scoped-gun rule on the PC. Recovered from the last build's .pck:
  tools/pck_pull.tscn pulls player.gdc, cloud-side zstd + a GDScript token decoder (GDSC v101: header counts,
  XOR-0xb6 identifiers, Variant constants, line/column maps, tokens each with a u32 line) rebuilt the code, and the
  diff was re-applied. Rule: always re-stage a file before editing it, and commit with expectedMtimeMs.
- 12-19 Kenney textures: removing the import checksums alone didn't make `--import` reimport the .glb files; the
  editor's filesystem cache also had to go (tools/kenney_reimport.tscn does both).
- 12-19 StaticMeshMerger looked surface textures up by the scene root's name, but LandmarkLoader renames the root
  ("bonk_bunker"), so the bunker stayed flat: now keyed by the scene file name.
- 12-19 D-206 futsal court move: after rotating / moving the court the turf was hidden under the lot's own paving
  (an OSM parking surface drawn a few cm over the flattened terrain, above turf_y 0.05) - not the terrain (rays
  showed terrain at 0). Fixed by raising the turf on a paver deck (turf_y 0.18), no cell change needed.
- 12-19 a top-down probe camera can't be set on the bench player's camera: the player's look code overwrites its
  rotation every frame (court_space_look's picture is useless; its raycasts are what count).
- 12-19 D-207 hunting the interior strips: hiding the ReflectionProbes from a test proves nothing - InteriorLook
  re-ranks and turns the nearest probes back on every 0.5 s; overriding every mesh's material in a landmark crashed
  InteriorLook's sunbeam code (null shader material). Sun off / SSAO off / shadow bias 0 / fog off didn't change the
  strip; a ray showed the strip and the wall above were the same mesh and material -> the probe blend.

- 2026-12-19 D-210 MakeHuman under remote control: computer_open_application starts nothing (the Start-menu entry
  needs mhstartwrapper / args) -> launch pythonw.exe makehuman.py from Godot (tools/assets/launch_mh.tscn). In the
  background, clicks on MakeHuman's Qt tabs are refused ("only accepts real mouse input") -> batch export through a
  user plugin instead of the GUI. Mixamo download from the built-in browser opens a save dialog on the user's
  screen that I can't answer (Samba Dancing never landed) -> use clips the user downloads.
- 2026-12-22 D-211 first-person legs: moving the body back alone (0.33 m) still filled the bottom of the view with
  chest, leaning alone (0.14 m) left the belly over the legs - it takes both. Leaning the spine also swings the hanging
  arms into view: turn the arms back by the same angle. Testing the Meepo by only setting net_riding: host_tick clears
  it without a board in the inventory (host_add("meepo")). Disc out off a course is put away the same frame (test in a
  real round). Two run_project calls close together kill the first one (unzip never ran).

- 2026-12-22 D-212 clothes: settling cloth in the game's idle caught it between arm and trunk (settle in an own
  arms-hanging pose); letting trunk cloth collide with the arms dragged the shirt sides; hiding every bit of skin that pokes
  through in any pose ate forearms; taking 1.2 cm off the shoulder gave bottle shoulders (0.7 cm + smoothing). The three
  runtime fit passes tear holes at the collar on the re-fitted outfits: keep them off.
- D-212 posture: own torso rest with spine bones paired by NAME bends at the wrong height (map by height); UAL Sprint
  leans 45 deg and skates at 7 m/s; one height offset per clip sinks lying bodies 20 cm.
- D-212 light: lowering rim does not remove the halo, only no RIM does. Patterns on VERTEX swim (already skinned in
  Forward+): bake them or use the table's standing position. Dust 0.75 turned shoes tan; fading to neutral grey made orange pink.
- D-212 zombies: thresholded 3D noise blood = red paint; "cloth" picked by saturation caught skin and dyed it green; "Zombie
  Stumbling" falls over every 4.9 s and can't be a walk loop; cavity from a wide blur of the normal map = worms.
- D-212 cast: pushing one-piece suits off the skin brings the shirt through the jacket; Blender's collapse decimate tears stripes
  across UV islands; women's sweaters and side-parted hair don't work on men.
- D-212 own body: moving it nearer the camera (0.18 m) filled the view with belly; tipping the whole body back works.
- 2026-12-23 D-213 hands: fitting fingers to the gun as a hollow shell put them through the frame (fill the weapon across x);
  pulling the thumb web onto a rifle stock turned the forearm through the stock; the bat's left hand fitted alone went into
  the wood (mirror the right one); cutting arms by strongest bone left long spikes (drop vertices with > 2 % body weight);
  one elbow point for all guns showed the rifle elbow; brown multiplied dirt looked like a rash (go toward the skin's grey).
- D-213 motion: a bat / axe pointing straight ahead at the blow needs wrists bent 90+ deg (keep the tip 25-35 deg up); setting the
  new weapon's hip pose at once on a switch makes the old one jump. Idle fidgets don't run --headless (mouse never captured).
- D-213 parts: free offsets in the parent's frame flung the revolver's rounds up right (use the gun's own axes); spare rounds
  waiting 0.36 m below the gun float at the hips in third person (3 m below). `class Side` clashes with Godot's enum Side.
- D-213 storage: compressing textures made .godot/imported BIGGER (Mac copy of each); the gain is video memory and the build.
- D-213 stutter: stopping systems one at a time never ended the once-a-second dropped frame - no system made it, it was the
  aftermath of the 140 ms zombie freeze. Performance.TIME_PROCESS holds the worst of the last second, not this frame.
- D-213 warm-up on a worker thread, two versions that HUNG the game: (1) load() / instantiate() on the WorkerThreadPool task:
  the packaged game never finished --check-models; (2) files loaded first by load_threaded_request and only looked up with
  load() on the worker: still hangs inside load() while the main thread is loading too, so release_caches waited for good
  (closing the game seconds after opening it). Works: the main thread builds the source scenes, the worker touches no file,
  no scene and no renderer. Found only because export_local runs the packaged exe.
- D-214 ground: a 1.5 cm lip between lawn and curb in the collider stopped capsules (contact at 46 deg), so the lip is only drawn. One ramp
  per 4 m edge left a 12 cm wall where slabs cross: edges are split at 0.4 m. HeightMapShape3D unturned is up to 9 cm off in Jolt
  (squares split along the other diagonal): turned 90 deg it is exact. Indexing meshes made the files bigger.
- D-214 ground tests: "38 % of doorsteps sink" was false (window AC units, doormats, rubble). Judge by standable things only.
- D-214 walking: finding the standing foot by height (these clips lift it 6 cm) let both slide: use its speed under the body. Longer steps
  up to 1.3x became lunges (1.12 now). Picking walk / run by momentary speed flipped several times a second.
- D-214 ragdolls: one round 44 deg limit on the hips pulled the legs apart; limb friction 0.85 left bodies on hands and knees, 0.3 in
  the splits (0.35 plus tipping over an upright trunk). About 2 % killed against a wall still stay propped up.
- D-214 bodies: Godot re-imports a .gltf only when the .gltf itself changes, not its .bin (a checksum in "extras" forces it).
- D-214 zombies standing still for good on the new ground: the navmesh lies up to 0.7 m off it and NavigationAgent3D measures the
  distance to a corner in 3D. A bigger path_desired_distance would cut corners at walls; NavStep moves the path to the feet instead.
- D-214 performance: Performance.TIME_PHYSICS_PROCESS is the WORST tick of the last second, not the mean. Judging by it sent me after foot
  planting, the pavement and the animation rate for an hour; frame time without vsync over 150 frames gave the answer. The cause was
  paths: 0.85 ms each, asked every tick by every zombie at the end of its path. My first limit let noises skip the queue: 48
  hearing one shot cost 27 ms in one tick. Half-rate poses from 10 m in hordes won under 1 ms and were dropped.
- D-215: rotation.y in ResidentNpc is local: in a turned event site an NPC was off by exactly the site's angle (24 of 31 faced away).
- D-216 crowd: dressing player bodies as guests costs ~1 s a person: own light cas_guest_* bodies. Spawning by the distance of each person left 13 people
  in the club: the building decides for everybody, from 45 m.
- D-216 looks: neon by high emission turns white with AgX: lower energy, saturated colour, a halo. Additive glow with fog on = square grey cards
  (fog_disabled). A worn-carpet mesh on the carpet z-fights: wear belongs in the carpet's material. POSITION written in only one branch of a
  vertex shader makes the rest of that material vanish.
- D-216 club music: first mix (-7 LUFS) buried the top end under 12 dB too much bass: EQ to a target curve, clip per band. Auto exposure darkens rooms with
  beams: wash lights and lighter walls, not more beams.
- D-216 headless table test stayed green while nothing was drawn (a guard returned early): it now checks that cards and chips appear.
- D-216 stutter at the door (dancers 125-149 ms, event people 109 ms): fitting the clips ahead was not enough. The dancers' mesh normals now come from
  a worker (sums only; reading and building the mesh stay on the main thread). A model prepared with keep = false is read from disk again for its first
  body: AheadLoader(CharacterAnimator.files_of(id)). And a site that opens seconds after the start overtakes the queue: warm_next + is_warm.
- D-216 judge hitch_test by the third run: the first ones after new files show 70-90 ms frames that are gone later.
- D-216 a class under tools/ used by game code (CasinoRoomMesh) works in the editor and breaks the build: tools/ is not exported. Shared code belongs in scripts/.
- D-217 quest spots worked out from OSM metres around the house were 21 m off (one mailbox on a roof): subtract the house's own map position.
- D-217 Evan aimed with empty hands: a Mixamo body needs "props" (gun meshes on a hand bone) besides weapons_by_slot.
- D-217 four quest people in the casino cost 143 ms on arrival: they were in no warm-up list, so is_warm said yes. EncounterSite now queues its person itself.
- D-218 khs_quest_test and downtown_test pictures show the character creator, not the place: use tests/place_tour.tscn for looks.
- D-218 the game died (signal 4) on the way to the new bars: "Reflection probe atlas index invalid". Capping how many probes are VISIBLE (D-190) is not enough;
  hidden ones keep their slots. instance_set_scenario(probe, RID()) frees them.
- D-218 broken shop windows as dark star shapes looked like cartoon explosions; real broken panes are mostly gone, with remnants along the frame.
- D-218 four boxes of worn material per face with triplanar sampling smeared on turned furniture; one flat frame per face is sharper and cheaper.
- D-218 cutting landmarks into 22-45 m mesh blocks for culling: 2,500 meshes cost about 0.5 GB of video memory, because D3D12 rounds every buffer up to 64 KB. Big blocks (90-180 m) instead.
- D-219 cell baking "hung" for hours: plant_mesh.gd had a parameter i and loops "for i"; the class did not parse, so rebuild_rows died in _ready and its window just stayed open. --import says exit 0 all the same.
  Look in the game log for SCRIPT ERROR about a minute into any long bake.
- D-219 parse checks in the cloud drown in false "Identifier not found" errors of autoloads: check for "Parse Error" lines of the changed files, not for the exit code.
- D-219 cards of grass stretched sideways look lain down; a solid picture for far corn looks like a hay wall.
- D-219 aerial photos are square in degrees, not in metres: same scale both ways put everything in Yanney up to 55 m too far north.
- D-219 reading elevation in GDScript took over 6 minutes; tools ground_grid.py does it in 2 s.
- D-219 railgun beam as a round tube lit by normals cannot be seen from behind the gun: a strip that turns to the camera.
- D-219 leaf cards seen edge-on smear into painterly streaks and a specular of 0.22 turns shaded crowns milky blue: fade cards by viewing angle, mip bias -1, specular 0.06.
- D-219 bald spots in 3D grass looked like grey stone slabs: the ground shader had default specular 0.5 and a colder tint than the grass. Dull, warmer ground and more low tufts.
- D-219 water normals from crossed sines read as corduroy from a dock: drifting value noise.
- D-219 packing changes twice before sending lost the first pack: one zip = send it before the next one is made.
- D-220 the cloud copy's own .gitignore (assets/** ignored) was shipped over the PC's real one: a push would have left out all new art. The
  cloud's extra ignores belong in .git/info/exclude. tools/release/push_preview.tscn shows what a push would send: run it before every release.
- D-221 beta2.0 in co-op: the HOST'S PHYSICS STEP took 31 ms with 40 awake zombies (limit 16.7), so both players stuttered whatever the internet did. tests/net/net_split_probe.tscn
  (two copies on one PC, injected lag) measures it: run it before every release that touches enemies or the network.
- D-221 Direct3D 12 rounds every small buffer up to 64 KB: the same places take 4.5-5.2 GB there and 2.6-2.9 GB on Vulkan (card peak 7.8 against 4.9 GB). An 8 GB card was full.
- D-221 a --headless export skips the shader baker without a word: a first start then compiles for minutes (129.7 s here).
- D-221 a chain on the PC was left alone when the user paused: look at relay_roads.txt / solidify.txt before touching the cells again.

- D-221 plant_cover.gd gave a freed node a type (var m: MultiMeshInstance3D = list[i]) before is_instance_valid: an error every frame for the rest of the session, written to
  the log on disk 60 times a second. It was in beta2.0. Test first, then assign.
- D-222 a bridge deck that only knows its own road puts kerbs and parapets into the road beside it (2nd Avenue is two one-way
  streets 9.6 m apart, each 10 m wide) and across junctions (E 22nd St, N Railroad St, Hwy 30). `bridge_decks.gd` now asks `_joined()`
  for every 4 m and side; twins share one height. Look at a repaired bridge WITH its neighbours, not at one deck.
- D-222 `plant_react_test` fails 5 checks with `--headless`: MultiMesh.get_instance_transform() is identity there. Run it with a window.
- D-222 TextMesh leaves letters out without a word (rye at 32 px: T, 5, 7; playfair: M, e, 6, 8, 9 at any size): a sign read "he Cabinet". Look at every sign; 64 px helped rye.
- D-222 cloth drawn from both sides was lit from the wrong side: Godot's front faces wind clockwise, the shader turns the normal by FRONT_FACING, so du x dv must match the winding.
- D-222 a stand's one lamp over the counter leaves its signs and front pitch black at night: a second, weaker light in front.
- D-222 set_anchors_preset on a control made in code keeps its size 0 (window in the corner): set_anchors_and_offsets_preset.
- D-222 a talk that ends by opening a window: the subtitle's delayed last line took the mouse back. ShopUI ends the conversation first.
- D-222 the first --import of a fresh copy takes over 20 minutes on 2 cores and a killed one starts most of it again: run it once, in the background, without a short timeout.
- D-221 NetState.on_join told a joining player about ~600 loot containers BEFORE quests, dropped items, bikes and tables (they register first): those came seconds late.
  on_join(node, tell, true) = may wait. coop_test's "pre-join drop seen" catches it.
- casino_coop_test failed 4 checks after D-220: the test host hangs 200 m up while cells load, then lands at 60 m/s (fall damage). Tests that teleport must zero the velocity.
- D-221 Godot's shader baker instantiates every scene of the export at once: with 800 map cells "Element limit reached", crash after 18 minutes and 7 MB of errors.
  Bake a small pack with only scenes/shader_warm.scn (tools/release/shader_bake.gd), add the files with an export plugin (addons/baked_shaders).
- D-221 the exported game hung for ever at the start: ShaderWarm (renderer) and ResourceLoader.load_threaded_request(main.tscn) at the same time. One after the other.
  OS.execute() waits for ever for a hung copy: tools/release/smoke.gd has a time limit. tools/maintenance/procs.tscn shows what a copy is doing.
- D-221 a shader used for the first time costs 70-100 ms on the main thread EVERY session (loading its variants), also with a warm driver cache, and again when its
  last material is freed. ShaderWarm keeps its materials in a static list. boot_probe --warm: a ride leg went from 25 frames over 100 ms to 0.
- D-223 a remote bike's lean jumped 8.1 deg a tick (its own: 3.1): the view clock runs in physics ticks, frames come more often. On a 144 Hz screen the copy stood still for a frame or two, then
  moved a whole tick. Sample at view_tick() + Engine.get_physics_interpolation_fraction(), go on a little when a packet is missing and work the guess off softly. In the old way a lost packet made it 10-30 deg.
- D-223 measuring "as drawn" right after `await process_frame` reads the positions of the last physics tick, before anybody's _process: a node with process_priority 1000 sees what is drawn.
- D-223 reset_bone_pose() also resets the scale: the head hidden in first person came back as two floating eyes. Reset position and rotation only.
- D-223 far meshes made from the near one's code with coarse circles showed worn edges everywhere (big corners look convex): edge wear x 0.2 there; pieces under 10 / 50 cm are left out.
- D-223 triangles nobody can see (backs of covers, inside the engine) were a third of a bike: rays from their middles find them.
- D-223 engine synthesis: exhaust pulses through a pipe alone give 90 % of the energy under 120 Hz (mud on small speakers). What is heard is the change of the flow: a first-order high-pass at 400-600 Hz.
- D-223 a function called _set() in a node script doesn't compile (Object has one); the script fails and everything that depends on it with it.
- D-224 W tornado: a tube with noise on it reads as a hose, and dirt drawn as a bowl has a hard rim. Works: a cone hanging from a lowered ceiling, its outline eaten away by the same spinning noise that paints it, and ~200 soft cards that
  face the camera (dirt at the foot, scraps along the edge, cloud where it meets the sky), all in one mesh and one draw. The skins are not sorted: draw the far wall only from inside, or it shows through as dark rungs.
- D-224 W Godot's fog would hide the funnel after 600 m: fog_disabled and its own thinner haze; beyond the camera's reach it is drawn nearer and smaller by the same factor.
- D-224 W snow as `mix(colour, white, 0.42)` everywhere is a veil, not snow: thin cover must be patches (noise against a threshold). A noise made from floor() showed as squares on roofs.
- D-224 W effects that wear off need more doses a second than they lose: cold gave 0.014 a second and lost 0.017, so nobody ever got cold.
- D-224 W a flat bright sky colour turns to paint with AgX: weather colours stay dark (0.1-0.3) and the clouds need their own light and shade.
- D-224 places: letters of a TextMesh vanish at some sizes and in some fonts (playfair lost "Ne"): every letter is tested first, and all signs are in Oswald now.
- D-224 places: doors 0.95-1.3 m wide look right but the navmesh (radius 0.5 m, cells 0.25 m) closes them: zombies inside never came out. 1.5 m is safe; single toilets and motel rooms stay narrow (nobody spawns there).
- D-224 places: a two-storey wall as one row of holes: a window upstairs that overlaps a door downstairs filled the door with a collider. Walls are cut storey by storey now.
- D-224 places: sign lamps outside lit the ceilings inside (no shadows): "out" lamps leave the inside's render layers out. Coloured ceiling tiles came from that.
- D-224 places: script lettering for Walgreens and slab for Hy-Vee came too close to the real wordmarks (coordinator): block capitals only.
- D-224 places: bodies made of egg shapes look like balloons: one long soft shape (PlaceMesh.loft) instead; bed covers as slabs have corners in the air: PlaceMesh.drape.
- D-224 places: a test grid measured with roundi(x / 0.2) falls together at half steps; count cells from the start point.
- D-225 software OpenGL (compatibility) draws cars black: it can't index a const vec3 array with a value from INSTANCE_CUSTOM. Judge car pictures with --rendering-driver vulkan (lavapipe, slower).
- D-225 K.fix() (turn the triangles outward by volume) guesses wrong for open dishes: wheel covers were seen from behind. Orient open pieces by the side they show.
- D-225 soft shadow per vertex: a thin strip lying on a big panel darkened whole door halves, because the panel's few points lie under it. Trim lying on paint casts none (cast=False).
- D-225 panel gaps you can see through shimmer as black dashes from 8 m on: the gap has a rusty floor 12 mm down now.
- D-225 rust from three straight projections of one texture ran along the car's own lines and looked like wood; all three are turned 35 degrees.
- D-225 data/art/clutter.json has entries over several lines: a line-by-line edit left half of one behind. json.loads after every edit.
- D-225 ArrayMesh.shadow_mesh with a simpler mesh in it: the depth prepass uses it as well, so the car goes black wherever the two differ. A second node with SHADOWS_ONLY does it.
- D-224 C crater as a change of the cells' own height field: 4 m squares cannot carry ledges and a road, and every map build would undo it. Works: a landmark with its own ground and exact holes in the cells.
- D-224 C the height fog of the plain filled the hole (52 % at 33 m down): Atmosphere.fog_sink lowers it near the crater.
- D-224 C glowing cracks as a plain Voronoi net read as a giraffe, glow from the occlusion and wound masks as camouflage. Works: warped sheets of two sizes, lines that thin out and end, dirt over half of it; veins from noise contours.
- D-224 C glow by a bright emissive colour on crystals made the boss a white blob: dark body, one light inside.
- D-224 C NAN corners of a HeightMapShape3D break the walk map parser: NavFaces gives it triangles. Path queries across the crater need path_search_max_polygons = 0 in tests, the default gives short paths.
- D-224 C boulder normals mixed 60 % with the flat face look low-poly; 12 % and one more subdivision do not.
- D-224 H the houses looked boxy because every L or T shaped footprint was drawn as ONE oriented rectangle with one ridge (14 x 17 m under a 2 m roof). Splitting the footprint into wings and cutting the front
  back beside a garage fixed it; more window trim would not have.
- D-224 H saved cells: taking the old houses out of the shared collider works by building them once more and comparing triangle middles (2 cm). Bounding boxes would have taken water towers along.
- D-224 H walk maps: Godot joins polygons only when both ends of an edge fall into the same 25 cm raster cells: corners closer than that make dead edges. Pieces are kept 30 cm apart (walk_tiles.gd APART) and every corner
  on a neighbour's edge is added to that edge (nav_cut.gd). The old hollow houses had islands of walk map shut up in them: a way in that ended there led nowhere.
- D-224 H a hall 1.15 m wide left no room for a 0.98 m archway, silently: _connect returned false and the hall was sealed. floor_plan.gd now checks that every room is joined.
- D-224 H reflection probes with only an ambient colour need some dozen frames each until they work: until then rooms are lit by the sky from above (blue floors, brown ceilings). Pictures must wait.
- D-224 H inner walls wound the wrong way are invisible, and you see the neighbour room's wall instead: it looks like a wrong texture, not like a hole.
- D-224 H the walk map server takes a new cell in on a thread: a test that asks after 4 ticks gets the old one. Freed regions stay for a while too.
- D-224 H a script error in a new helper made every house fall back to the plain old one without a word. rebuild_houses prints FAIL when none of the new kind was built.
- D-226 R `git checkout -- assets` after an import resets the .import files, so the NEXT --import does all those pictures again (15 minutes for 68). For new class names alone the list in .godot/global_script_class_cache.cfg is enough: it is written in the
  first minute of an import; one can stop it after that.
- D-226 R visibility ranges count from the middle of a mesh: a house 140 m long as one mesh loses its inside while you stand in its far end. Parts ("chunks") of 20-50 m, each with its own dark panes.
- D-226 R furniture placed by hand closes doors: the first walk test found 14 of 87 rooms shut by a bed, a trolley or a suitcase. Run places_test after every change of regional_rooms.py; a stair landing needs 1.8 m or the walk map ends there.
- D-226 R notes put on counters by numbers hung 0.2-0.3 m in the air or sat inside the counter's solid (nobody can point at them there): regional_test -- --notes measures both.

- D-224 H far shells: finding the old houses as one run of corners worked on fresh shells only. reskin_trees had cut single house triangles out of them (walls painted in leaf colours count as trees in tree_reskin.gd), so 8 of 12
  shells on the PC were "not found". Now by place: alpha 0 and on a footprint. tree_reskin.gd leaves alpha 0 alone.
- D-224 H checking the footprint alone against the streets is not enough: porches and steps of about 90 houses still reached onto a carriageway. The finished plan is tested now (build_cells.gd _porch_off_road).
- D-224 H LiDAR buildings (D-196) are built in a houses-only run too, but were not taken out of the saved cell first: double walls and roofs. Whatever such a run builds must be in cell.old.
- D-224 H Kenney's box, books and radio are toy orange beside worn rooms; the cloud lacks those models, so it only showed on the PC. house_inside_look "stand_ins" shows at least where missing models stand.
- D-224 H a test that samples every 20th cell of 800 found no open house and said "0 of 0 ok". Sample from what is to be tested, and fail when nothing was tried.
- D-226 S a spring that holds the ball in front of you feels sticky at any stiffness. Works: touches worked out for the next one, and a new touch at once when the ball would end up more than 24 cm from where you go.
- D-226 S natural rolling friction moves a dribbled ball only 2 cm between touches (looks glued): a pushed ball slides first and loses 15 % at once (touch_slip).
- D-226 S clips that walk off: this skeleton's hips stand along their own x, so "in_place" (x / z) took the height and left the travel. _nail_root reads the up axis from the rest pose.
- D-226 S body_female_*.fbx carries a man's skeleton (hips at 1.01 m under a 1.55 m woman): bind such a skin anew to the outfit's skeleton. SurfaceTool.begin() forgets set_skin_weight_count(8): fill the arrays yourself.
- D-226 S film strips in software rendering: `--fixed-fps 60` and RenderingServer.render_loop_enabled = false between pictures make them a hundred times faster and give the game its true time.
- D-226 S a guest's forecast of a free ball that reaches ANOTHER man is wrong by a metre or two (he kicks it, the forecast lets it roll): near others the host's word is drawn (FutsalForecast.weigh).
- D-226 S new class_name files are unknown until --import has scanned; a killed --import leaves the list half done.
- D-226 O checking hotel rooms in OpenGL (compatibility) pictures: only 8 lamps per mesh, everything looks far too dark. Use Forward+ on software Vulkan with the rooms' probes.
- D-226 O the first walk test found 90 of 288 chests out of reach: the desk chair in every guest room closed the aisle. Things against a guest room's passage need a free 0.6 m, and an enemy needs 1.3 m of clear width (navmesh radius 0.5, 0.25 m cells, houses stand at an angle to the grid):
  what sleeps in a room gets a hole in the wall instead of a door. No carts in the 2.2 m corridors.
- D-226 O GDScript: `(dict[k] as PackedVector3Array).append(p)` appends to a copy. Use a plain Array in dictionaries.
- D-226 O one bounding terrain pad for a hotel and its car parks lifts or sinks the neighbour's house (pads are upright rects, the last one wins). Lots are pads of their own, laid first.
- D-226 O notes on walls: a sheet looks to +z; given like a picture (back to the wall) it stood inside the wall. regional_test -- --notes finds that.
- D-226 O a cloud copy without all imports built hotel scenes with parked cars that are solid but invisible (their meshes were saved as "nothing") and floors without their stone: build_places only prints "Can't load dependency". Build places where `--import` has run; look for "cars/" in the build's output.
- D-227 G a full --import in a fresh worktree does 1,670 files again and three helpers' imports ran an hour. Importing only the new pictures in a tiny side project with the same res:// paths and copying .import + .godot/imported/* over takes seconds.
- D-227 G a regex that replaced "futsal_court" in landmarks.json worked on the first run and ate two neighbours on the second, because the entry was one line by then. Run such a tool twice and compare the keys with the committed file.
- D-227 G ground_grid sums: MapProjection uses 110,540 m per degree of latitude, not 110,950 (6 m off at the north edge).
- D-227 G 6 mm wires across a cage turn into rows of dashes from 15 m on: at least 2 cm, or none.
- D-227 G wild_flowers.gdshader takes its vertex colours as they are (linear): weeds in sRGB browns had white heads.
- D-227 D dotted "screen door" patches in the brick: hash(cell + half_road) with half_road from COLOR.b: interpolated, it wobbles in the last digit and every pixel throws its own dice. Round what goes into a hash.
- D-227 D windows of the upper storey as holes in the shell's wall closed the shop doors below (the solids of a wall are cut in columns): place_shell splits such a wall at the ceiling. Without holes the panes sat behind the shell's bricks: sills and heads round nothing.
- D-227 D two pieces with one name ("barricade") in the places kit: the first module in PIECES wins, silently. A bed stood on Central Avenue. grep the name first.
- D-227 D `git add -A <folder>` took 14 .uid files of the futsal along. Add files by name.
- D-227 D betting on both fighters (3.0 / 1.5, 4.0 / 1.35, 6.0 / 1.2) paid or broke even; tests/bricks_test checks 1/a + 1/b > 1.
- D-227 D a picture in software Vulkan costs 2-4 s a frame downtown: 5 frames a shot are enough, 14 were not affordable.
- D-227 J OSM to map metres: MapProjection counts 110540 m to a degree of latitude, not 110950: at z -500 that is 2 m, and lots drawn between the lanes lay on them.
- D-227 J a cloud copy that lacks a few imports: `--import` goes over all 1600 files again (an hour with eight helpers). A scratch project with only the missing files AND their .import files at the same paths makes the same names in .godot/imported in a minute; copy them over.
- D-227 J refresh_classes runs a whole --import; stop it once .godot/global_script_class_cache.cfg is new (first minute).
- D-227 J the builder's terrain pads and no_plant rects are map-axis boxes: one rect of a house at 44 degrees became twice as wide and lay over the neighbour. "tile" in the plan enters such a house in squares of 9 m.
- D-227 N building cells with --headless: MultiMesh.set_instance_transform is lost there and ground_tris.gd fails 100,000 times on empty buffers. Cells need a window (cloud: xvfb-run + opengl3).
- D-227 N a cloud copy without assets/models cannot build cells at all: stand-in glTF boxes with hand-made .import files that point to a .scn do (no --import run of 30 minutes needed).
- D-227 N aisles drawn as roads on top of a lot read as gravel lanes through a car park (their crumbled edges): the pieces of service roads inside a lot are left out and the lot's own surface carries the wheel tracks.
- D-227 N a parking outline with arms (U round a lawn): the rows ran across the arms because the smallest rectangle round it gives the direction. blocks() cuts it at its inner corners first.
- D-227 N street trees never asked _clear_of_roads: they stood in the lots until _plant() asked ParkingLots.on().
- D-227 V the bed of a road takes every road sample within 16 m: a service road at the foot of a ramp pulled the ramp down 10-30 cm, and a deck end inside a longer bridge pulled in the ground under it. ViaductPlan.fits() and "before" / "after" on joined decks keep them apart.
- D-227 V a whole way with one deck on it counted as "a bridge crosses nothing": W 18th St laid its kerbs across 2nd Avenue (5-13 cm). Only the pieces on the deck may be left out (_split_at_decks).
- D-227 V walk map on a deck: only triangles whose front looks up become floor. Half of the first deck had none, zombies would have used the walkways only.
- D-227 V a canal under a skewed bridge interpolated straight across the road leaves a wall of earth in it; along the water it works.
- D-227 V the road through a ramp filled with air has walk map inside it; solid layers every 1.4 m under the road stop that.
- D-227 J headless Godot gives back identity for MultiMesh.get_instance_transform (and mostly empty buffers): a headless test cannot say where the plants of a cell stand. Look at a picture (tests/cells_look).
- D-227 J preview_cells in a cloud copy ends without a cell and with exit code 0 when shrub_a / covered_car are missing: copy the stand-in models (assets/models, git-ignored) and their .godot/imported/standin_* files first.
- D-227 J a piece that is made to stand free and gets "one" (wall side) must move half its depth forward: the bookcases' tops came out in the next room as wooden strips.
- D-227 B place pieces: the option "up" lifts ANY piece (place_building). A veranda with "up": 3.6 as the height of its roof hung one storey too high, and a gate boom with "up": -58 as its angle lay 58 m under the road. Name such options differently ("high", "angle").
- D-227 B LandmarkKit.block(a, b) with a frame turned by 180 degrees gives a negative size = a collider of 1 x 1 x 1 m. Turned pieces: PlaceMesh.solid(centre, size).
- D-227 B outside pieces on a deck that reached under the house: the pool's fence cut the ballroom in two and the pool rules stood on the dance floor. Look for outside pieces inside the house's rects.
- D-227 B `--import` in a cloud copy re-imports hundreds of old textures (detect_3d changes their .import files to other formats, 40+ min, never done in the time limit). Import only what is new: a throwaway project with these files and the same [rendering] settings, then copy .import and .godot/imported back (3 min). New people atlases need the .import settings of the old ones (mode 2, mipmaps, detect_3d 0).
- D-227 B a stair of 35 degrees passes or fails the walk map depending on how the 0.25 m grid falls on it (places_test tries two positions for places with a cellar); the built cells are the truth: tests/club_ways.
- D-227 B clothes: a clip rule "points" with width 0 divides by zero (rags at the edges); a trim smears round small collars (use "above" and "below"); gear loops with a medal and braces sink into jackets and loose shirts.
- D-227 B one terrain pad over a slope of 8 m: a cliff. Several pads, each with its own height.

- D-227 F shaders on threads of our own at the start (material.get_rid() on 4-6 Threads while the main thread draws; fine on software OpenGL in the cloud): access violation (exit -1073741819) after about 20 s on the RTX 4060, every time.
  Taken out. The time was lost elsewhere: 8.4 of 22.7 s were three frames that waited for one pipeline behind hundreds of others. Read all shaders first, put things into the world on a layer nobody sees, draw them when the count of pipelines stands still.
- D-227 F MultiMesh.get_instance_transform(), set_instance_transform() and .buffer on a MultiMesh from a file fetch the whole list back from the graphics card and stop the game until it is idle: 4.55 ms (up to 8.4) per group on the RTX 4060. Eight scripts did it for
  every new cell (trash cans, lamps, corn, fires, plants under your feet, trees at the first shot). Invisible with --headless. RenderingDevice.buffer_get_data_async on RenderingServer.multimesh_get_buffer_rd_rid does the same without a wait (MeshPlaces). Mesh.surface_get_arrays() is the same trap.
- D-227 F packed arrays inside an Array are shared: a cache has to hand out duplicate(true), the fits write into what they get.
- D-227 F the walk map left houses out because corners were put on BOTH sides of a sharp tip: the polygon then had the same edge twice, Godot joins only two per edge and says "N edge errors". Navigation settings (merge_rasterizer_cell_scale) change nothing.
- D-227 F crater_test "he is there ..." failed because the boss had beaten the test's stand-in to death during the wall test before it, and nobody wakes for the dead. Only the whole test shows it, parts alone pass. Heal stand-ins between parts.
- D-227 F light cells made --headless had all their trees and trash cans at no place at all (single transforms are lost there, D-225): copy MultiMesh.buffer as a whole. make_light_files does them again once by itself (VERSION).
- D-227 F a flat (singular) body transform: a ray that starts inside something solid hits with normal 0. The light switches of eight hotels were built with it.
- D-227 F a script that dies in _ready leaves Godot running until its timeout and holds a slot: look at the log for "SCRIPT ERROR" first.
- D-227 F scenes/main.tscn runs headless in the cloud with a 20 line stand-in for the Tube add-on (TubeClient, TubeContext) and their lines in .godot/global_script_class_cache.cfg. Never commit it.
- D-227 D nobody on Central in the first PC pictures: two helpers gave the 7th field of a place's "spawns" different meanings; build_places broke off at the first of mine (SCRIPT ERROR, but the scene is saved) and left raiders, traders and music out. One form now: {"up", "y", "night", "when", "wake"}; bricks_test counts the people in the built scenes.
- D-227 D white half-moons over arched windows: the reveal was 20 cm deep, the black behind the cloth 42 cm; from below one looked between them through the house into the sky.
- D-227 D 20-30 materials a block, near, far and in every shadow cascade = 1,280-1,640 draws on Central. Plan key "far_mesh": one mesh with vertex colours stands in from 80-112 m on and throws the shadow close up (place_far.gd); small parts have no meshes of their own.
- D-227 D stand_y: a landmark's height is read before the road bed is cut; things on a street need their own height in landmarks.json.
- D-227 J bushes in a "plants_file" are called tree_bush_round / tree_juniper like the trees; "bush_round" only prints a script error in the bake and nothing is planted.
- D-227 T rails, ties and ballast ran up onto the deck of 30th Avenue (first seen in game pictures): `RoadRelay.onto_decks` lifts every mesh of a finished cell that lies under a bridge's outline onto the deck, the finished tracks too. Whoever adds a node to a cell that passes UNDER bridges must put its name in `RoadRelay.KEEP`. The test only looked at colliders, which stayed below; now it compares every drawn vertex of the tracks with RailLine.height ("at their height").
- D-227 T a full `--import` for four new pictures took everything with it (thousands of files for a second texture format): stopped after minutes. A mini project with only the pictures imports in seconds; its .ctex and .import files are copied over.
- D-227 T sheds and strings of cars placed by reading coordinates off a picture stood on the main tracks: always ask `RailLine.nearest()` for a place, never guess it.
- D-227 T beds of two tracks that meet at a switch ended with a 0.6 m step where the neighbour takes over: a bed must go on under its neighbour (1.5 cm lower) instead of stopping at the middle.
- D-227 T inner walls of open cars wound like the outer ones are invisible from inside (back faces): look into every open model once.
- D-227 T `crack_weeds` (wide cards for pavement cracks) look like cut-off bright green cards on ballast: rail_weeds (thin, dusty, fewer) instead.
- D-227 G grass on painted ground: solid paint is body "Paving", so GrassField's rays never planted there, whatever the mask said (golf fairways have none either). Turf that should grow needs its own mask band.
- D-227 G lines of 16 cm are thinner than a mask pixel (50 cm): rasterising pixel middles missed 98 % of them; trace the triangles' edges.
- D-227 two helpers gave the seventh field of a spawn marker different meanings; both compiled, the builder stopped half way without failing. Look for SCRIPT ERROR in every build log.
- D-227 D nobody on Central in the first PC pictures: two helpers gave the 7th field of a place's "spawns" different meanings; build_places broke off at the first of mine (SCRIPT ERROR, but the scene is saved) and left raiders, traders and music out. One form now: {"up", "y", "night", "when", "wake"}; bricks_test counts the people in the built scenes.
- D-227 D white half-moons over arched windows: the reveal was 20 cm deep, the black behind the cloth 42 cm; from below one looked between them through the house into the sky.
- D-227 D 20-30 materials a block, near, far and in every shadow cascade = 1,280-1,640 draws on Central. "lean" places: one mesh with vertex colours stands in from 80-112 m on and throws the shadow close up (place_far.gd); small parts have no meshes of their own.
- D-227 D stand_y: a landmark's height is read before the road bed is cut; things on a street need their own height in landmarks.json.
- D-227 V road_relay.gd onto_decks() lifts everything in a cell that lies under a deck onto it; the railway came along (rails climbing the piers). New holders in a cell that belong below go into its KEEP list.
- D-227 V "another road at the same height" opens the parapet; the road that goes on where the bridge ends counted as one, so every bridge end had 4 m without a wall. viaduct_test walks along the edges now.
- D-227 F every NavigationAgent3D asks for a new path when the walk map changes anywhere: with 48 zombies each map cell that came or went was a frame of 30-83 ms on the PC with nothing new in the tree. NavWalk.
- D-227 F "the body costs 60 ms" was not the body (2-5 ms of sums) but load() of its baked look, occlusion tables, fabrics and hair by the first one of its kind; a scene kept in memory does not keep those. Only the PC shows it, the cloud has no such files.
- D-227 D pressed-tin ceilings nobody saw: pieces inside stand on the floor (0.12), so y 3.86 lay above the plaster at 3.90. And lamps at 3.2 m burn white spots into a ceiling at 3.9: they hang now (rooms.py hang(), light at 2.67 m).
- D-227 D rooms with furniture along the walls only look empty from the door: PC pictures of all ten showed it at once, the plan didn't.
- D-227: five cell builders at once on the PC (16 GB): 9 + 8 + 7 + 4 + 2 GB wanted, everything swapped, each tile took three times as long, and a picture tour beside it made 37 ms frames that said nothing about the game. rebuild_many now starts by free memory.
- D-227: place_tour `ground: true` measures from the first thing below, so a camera "1.7 m over the ground" under a bridge ended on its deck. Use a landmark's metres or real heights there.
- D-227 F tests that set the player 40 m up and wait 4 s killed him once the ground of a new cell came at once: a dead player has no collider, health.reset() does not bring him back, he fell through the map ("the spitter is 264 m away", "0.0 m beside you").
  damage_mult = 0 on the way down.
- D-227 F flankers hardly ever flanked since D-221: "how many chase him" counted one tick, but zombies over 5 m away think only every 2nd or 4th. Counted over 8 ticks now.
- D-227 F start: reading 174 shaders takes 14-18 s on the PC in every variant. Light through skin is NOT the cause (off: the same); one skin first takes only the single 5 s frame away. Not solved; left as it is.
