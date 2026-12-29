# CharacterAnimator — presentation only (D-045): instances a rigged character model from
# data/art/character_models.json by string ID, scales it to height_m, turns it to face -Z, and picks its
# animation each frame from what every peer already knows: horizontal speed (measured from position change, so
# host and interpolated clients look the same), attacking, dead/downed, armed (gun clips), crouched, and a health
# drop (hit react). Walk/run clips are sped up/slowed to match the speed so feet don't slide; a model with a "jog"
# clip (D-207) uses walk below jog_above_speed, jog up to run_above_speed, then run - no slow-motion jogging. Far from the camera
# the animation is advanced at far_animation_hz instead of every frame, from half_animation_m every second frame.
# Survivor models carry every weapon as a separate mesh: set_weapon_slot() shows only the one in weapons_by_slot;
# set_weapon_mesh() (players, D-087) shows any of them by its mesh name.
# First-person mode (set_model(id, true)): model placed at fp_offset under the camera, no shadows, and the bones
# in fp_hide_bones (head, legs) shrunk to nothing every frame so only arms + weapon are seen.
# Universal-rig models (D-058, Quaternius base characters): "path" (full res path), "anim_source" (a .glb whose
# AnimationPlayer library is shared onto the model), "outfit" (skin/shirt/pants/shoes colours through
# shaders/outfit.gdshader), "hair" (+ "hair_color") skinned onto the body's skeleton, "props" (weapon meshes copied
# from another model onto a hand bone, named for weapons_by_slot) and "fp_model" (model used for first-person arms).
# "gear" (D-061): primitive meshes built in code and fixed to bones (masks, pads, spikes): {shape: box | cylinder |
# cone | sphere | rag (D-140 torn cloth flap), size [x,y,z] (cylinder/cone: [radius, height, -]; rag: [width, length, -]),
# color [r,g,b], metal, bone, pos, rot_deg}.
# Disc throws (D-117, was clips in D-082): hand-made in code - start_throw(style, disc) plays that style's swing
# (ThrowPose keys: reach-back, pull-through, release, follow-through) on top of the idle clip with ArmIK (torso
# twist / lean + two-bone arm IK, rig from "throw_rigs"), the realistic disc (DiscMesh) in the hand until the
# release; pose_throw() holds a point of the swing (first person, while charging). Every peer runs it for remote
# players; the local player's first-person arms run it through DiscThrower. Hands are otherwise empty.
# Mixamo models (D-112): "anim_set" names an entry in the top-level "anim_sets" (a folder of Mixamo animation FBXs,
# one clip per file) and "anim_override" swaps single clips for this model; MixamoRetarget puts them all on the
# model's own skeleton and names each clip by its key, so "clips" is filled in automatically. "fallback" names
# another model to use when this one's file isn't there - Mixamo files are kept out of the public repo, so a fresh
# clone falls back to the CC0 models instead of failing to load.
# Creator speed (session 12-11): with keep_models (the creator preview) the built body + outfit is kept per "base"
# (the dress minus its slots) and reused; a change of skin, height, hair, hair colour, hat, extra or accent only
# swaps those slots on the kept body (restyle) - no scene load, no refit, no new materials beyond the cached ones.
# Scare looks (D-114): clip_remap swaps one clip key for another on this instance (a stumbler's walk is "stumble",
# a crawler crawls for everything), hide_bones() shrinks bones to nothing (a crawler's legs), `advanced` says the
# pose was re-sampled this frame (so Twitch can jerk bones on top of it), skeleton() / clip_length() for callers.
# Weapon animations (D-123): set_weapon(mesh, weapon_id) holds that weapon with its GunPose animations - the kit
# mesh is drawn as a copy placed from the model's own gun-holding clip plus the playing action (draw, holster,
# reload, swing - gun_action) and kick (gun_kick) clips, then ArmIK puts the right hand on the grip and the left hand
# on the support point (or lets it hang free where the clip says). Switching weapons holsters the old one first.
# Works the same in first person and on other players' bodies, on both rigs ("left" entries in throw_rigs).
# Realistic models (D-127): a weapon whose weapon_anims.json entry names a "model" (.glb from
# tools/weapons/bake_real_weapons.py: grip at the origin, muzzle -Z, up +Y, metres) is drawn with that mesh instead,
# fitted onto the kit mesh's grip and axes.
# Riding (D-124, D-223): while on_bike and ride_pose is set (BikeSeat fills it), RidePose puts the whole body on the motorcycle after the clip.
# MakeHuman models (D-131): "retarget_from" (a scene whose AnimationPlayer clips HumanoidRetarget puts on this
# skeleton; "clips" names which, keys as usual), "hide_mesh_re" (regex: the file's own meshes to drop, e.g. hair that
# came along in an outfit export), "skin_texture" on the meshes matching "skin_mesh_re", and "parts" [{from, mesh_re,
# tint}]: skinned meshes copied from another export of the same skeleton (hair), drawn with hair_recolor.gdshader in
# `tint` - parts don't count toward height_m. "fix_normals": rebuild every mesh's normals and tangents once (the
# MakeHuman FBX normals came in speckled - lit and unlit dots on the shaded side).
# D-168 / D-169: a part with "skull" (the head it was made on, head-bone space [x, top, z, width, ...]) is fitted to
# this body's own head by CharacterFit (moved / scaled, pushed out of the scalp, pressed flat under "hair_press");
# "wear" [{build, bone, color, ...shape}] are hats / goggles / backpack etc. that CharacterFit builds on the body's
# head and torso and that ride on `bone`; "skin_look" sets the skin material's roughness / specular;
# "relax_legs" / "level_head" go to HumanoidRetarget. D-198 "retarget_extra" [{key, from, clip?}]: more clips, each from its own
# file (Mixamo FBX, clip "*" = the file's own), added under `key` when the file is there (Mixamo files stay out of the
# public repo, so the key is simply missing on a fresh clone - callers check clip_length()). D-209: an entry's "loop"
# makes it loop, "in_place" strips the hips' walk-off, D-212: an entry
# whose key is in "clips" too takes its place (the "clips" one is the fallback), "ref_speed" is the speed it walks at,
# "mirror" swaps left and right; "clip_set" names a shared list of such entries in "clip_sets". A model with "idle_b"
# stands in either idle, starting at a random point; "stance" (else idle) is used on the longboard and for throws. loco_key / loco_speed let an owner pick the locomotion clip.
# D-140: stride_mult (set by the owner, e.g. a zombie's size) divides the walk / run playback rate, so a bigger
# body takes slower, longer steps at the same speed; set_proportions() tweaks bones after every animation sample
# (head scale, shoulder / elbow / wrist offsets stretched from their rest, a hunch on spine / neck) - bones the rig
# doesn't have are skipped.
# D-213: in first person a MakeHuman body shows its own forearms and hands on the weapon (FpArms); near bodies in third
# person hold it with fitted wrists and fingers (WeaponHands, HandPose).
# D-214: walk / jog / run are played by the ground covered (StrideClip), clips follow each other through ClipFade, a foot that stands is held on the real ground
# (FootPlant, bodies near the camera); `limp` 1 = clip, gait and planting let go (ragdoll). pace() lets a zombie's owner
# move it with its own steps. body_pose (ZombiePosture) bends the upper body on top of the clip.
# Never affects gameplay (pace() evens out to 1). Depends on: DataLoader, StrideClip, FootPlant, FpArms, WeaponHands, MixamoRetarget, HumanoidRetarget, CharacterFit, shaders/outfit.gdshader,
# shaders/hair_recolor.gdshader, ThrowPose, ArmIK, DiscMesh, GunPose.
class_name CharacterAnimator
extends Node3D

const DATA_PATH := "res://data/art/character_models.json"
const LOOPING := ["idle", "idle_b", "stance", "walk", "jog", "run", "idle_gun", "walk_gun", "run_gun", "crouch"]  # D-209 jog loops too

const GAITS := ["walk", "jog", "run", "stumble", "walk_gun", "run_gun"]
const IDLES := ["idle", "idle_b", "idle_c", "idle_d"]
const PLANTED := ["idle", "idle_b", "idle_c", "idle_d", "stance", "idle_gun", "crouch", "attack", "hit", "talk", "scream", "twitch", "stand_up"]  # D-214 both feet stand

const OUTFIT_SHADER := preload("res://shaders/outfit.gdshader")
const HAIR_SHADER := preload("res://shaders/hair_recolor.gdshader")
const DiscMesh := preload("res://scripts/discgolf/disc_mesh.gd")
const GRIP_M := 0.085  # disc centre from the fingertips (they hold the rim)

static var _data: Dictionary = {}
static var _anim_libs: Dictionary = {}  # anim_source path -> AnimationLibrary
static var _gear_mats: Dictionary = {}  # "r,g,b,metal" -> shared StandardMaterial3D
static var _gear_meshes: Dictionary = {}  # shape + size -> shared PrimitiveMesh
static var _fixed_meshes: Dictionary = {}  # D-131: source mesh -> the same mesh with rebuilt normals

var _def: Dictionary = {}
var _model_id := ""
var keep_models := false  # creator preview: keep built bodies, swap only what changed (session 12-11)
var _models := {}         # base signature -> detached built model (keep_models)
var _head_map: CharacterFit.HeadMap = null  # the current model's maps, for slot builds
var _body_map: CharacterFit.BodyMap = null
static var _tinted: Dictionary = {}  # wear material + colour -> recoloured copy (_retint)
static var _part_src: Dictionary = {}  # hair part scene path -> [mesh_re, [MeshInstance3D copies]] (slot builds)
const SLOT_KEYS := ["skin_texture", "height_m", "parts", "wear", "hair_press"]
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _hidden_bones: PackedInt32Array = []
var _props: Array[MeshInstance3D] = []  # non-skinned meshes (weapons)
var _current := ""
var _last_pos := Vector3.INF
var _speed := 0.0
var loco_key := ""     # D-209: when set (and the model has it), played instead of idle / walk / run (one-shots still win)
var loco_speed := 1.0
var loco_way := INF    # D-226 rad: the way the loco_key clip walks against where the body faces (0 ahead, PI back, +PI/2 left): with it the clip runs by the ground
                       # covered and its feet are held like in a walk; INF = it runs at loco_speed as before
var _last_health := INF
var _hit_left := 0.0
var _oneshot_key := ""
var _oneshot_left := 0.0
var _oneshot_from := 0.0
var _accum := 0.0
var _blend := 0.2
var riding := false  # standing on the Meepo: idle pose instead of walk/run (D-057)
# D-211 your own body in first person: hide_head shrinks the neck (head, hair, hat), hide_arms the upper arms
# (while the Viewmodel shows the gun arms). Bone names from character_models.json "self_view".
var hide_head := false
var hide_arms := false
var lean_back := 0.0  # rad: the spine leans away from the view (looking down past your own chest)
var head_turn := 0.0  # rad: the neck turned about up (side-on on the longboard, eyes forward)
var _self_bones := {}   # "head" / "arms" -> Array[int], per model
var _self_shown := ""   # what was hidden last advance ("" / "h" / "a" / "ha")
var on_bike := false  # sitting on a motorcycle: the "ride" clip, no weapon in hand (D-083)
var _first_person := false
var _model: Node3D  # the loaded model (first person: hidden while a disc is in hand - only the disc swings, D-120)
var _ik: ArmIK            # throwing-arm rig (D-117), found on first use
var _throw_style := ""    # "" = not throwing
var _throw_clip: ThrowPose.Clip
var _throw_t := 0.0       # 0..1 through the swing
var _throw_hold := false  # pose_throw: stay at _throw_t
var _released := false
var _sample := ThrowPose.Sample.new()
var _disc_node: MeshInstance3D  # the disc in the throwing hand
var _disc_id := ""
var _disc_dir := Vector3.FORWARD
var throw_ik_error := 0.0  # m: how far the hand tip ended up from the swing's target last pose (tests)
var limp := 0.0         # D-214 0 normal .. 1 = clip, gait and foot planting fully off (ragdoll)
var plant_feet := true  # D-214 owner's switch
var ride_pose: RidePose = null    # D-223 on a motorcycle: seat, grips, levers, pegs
var climb_pose: LadderPose = null  # D-219 on a ladder: hands and feet on its rungs
var body_pose: RefCounted = null  # D-214 ZombiePosture: apply(skeleton, node, delta, planted share) after the clip
var after_feet: RefCounted = null  # D-226 FutsalPose: apply_feet(skeleton, node, delta) once the feet stand (a leg that goes to a ball)
var fade_s := 0.0        # D-226 > 0: the next change of clip takes this long instead of the usual blend
var stands_l := 1.0     # D-214 how much each foot stands now, by the clip (1 / 1 when not walking)
var stands_r := 1.0
var _legs: Array = []
var _legs_path := ""
var _stride: StrideClip  # of the walk / jog / run playing, null = another clip
var _cruise := 0.0       # m/s over the last step or so: picks walk / jog / run (a zombie surges within a step)
var _moving := 0.0       # s since it stood still (it finds its gait at once when it sets off)
var _way := 0.0          # metres into its cycle (clip size)
var _warp := 1.0
var _heading := 0.0      # rad: the way it moves against the way it faces
var _plant: FootPlant
var _start_foot := 0
var _fade: ClipFade     # D-214 from clip to clip (bodies with human legs; the others use the player's own)
var idle_rate := 1.0    # D-214 how fast this one's idle plays
var stance := 1.0       # D-214 standing: feet this much of the clip's distance apart (FootPlant)
var foot_lift := [1.0, 1.0]   # D-214 habits: how high each foot lifts, how far it turns out (rad)
var foot_splay := [0.0, 0.0]
var _far_m := 35.0
var _far_period := 0.1
var _unseen: Dictionary = {}  # D-221 F
var _half_m := 20.0  # D-214 m from the camera where the pose is worked out every second tick, half the bodies at a time
var _odd := bool(randi() & 1)
var clip_remap: Dictionary = {}  # clip key -> clip key played instead (D-114)
var advanced := false  # the animation was advanced during the last update()
var fight: ZombieFight  # D-214 F: strikes, hit springs, getting up - laid over the clip (null = none)
var hit_clip_s := 0.35  # D-214 F: how long a lost bit of health plays the "hit" clip (0 = never, the owner calls stagger())
var _hit_from := 0.0
var _oneshot_rate := 1.0
var stride_mult := 1.0  # D-140 walk / run play this much slower (bigger bodies)
var _prop_bones: Array = []  # D-140 [bone index, "scale" | "stretch" | "hunch", value, rest origin, axis]
# Weapon animations (D-123).
var _gun_id := ""
var _gun_def: Dictionary = {}
var _gun_mesh := ""
var _held: MeshInstance3D        # the drawn copy of the weapon in hand
var _held_src: MeshInstance3D    # the kit prop it copies (hidden; its clip pose is the base hold)
var _held_bone := -1
var _held_att: BoneAttachment3D  # what the kit prop hangs off (refreshed right after the clip is sampled)
var _held_left := false          # the model's clip holds it in the left hand (the kit survivors do)
var _fp_base := Vector3.ZERO
var _axes_ready := false
var _barrel_ax := Vector3.FORWARD  # weapon-local unit axes (from the clip's hold)
var _up_ax := Vector3.UP
var _side_ax := Vector3.RIGHT
var _grip_local := Vector3.ZERO
var _real_mesh: Mesh                # D-127 realistic model in hand (null = the kit mesh)
var _real_fit := Transform3D.IDENTITY  # realistic model space -> kit mesh space
static var _real_meshes: Dictionary = {}  # model path -> Mesh
static var _rail_glow: ShaderMaterial    # D-219
static var _prop_meshes: Dictionary = {}  # D-213 "file|node" of the model's "props" -> Mesh
static var _warm_done: Dictionary = {}    # D-216 model id -> true, prepared
static var _warm_scenes: Dictionary = {}  # D-213 model id / texture path -> what warm_clips holds in memory
static var _warm_queue: Array = []        # [model id, keep] still to do
static var _warm_running := false
static var _warm_gen := 0
static var _warm_task := -1
static var _warm_nodes: Array[Node] = []  # what the worker is reading
var _ik_l: ArmIK
var _act := ""                   # draw / holster / reload / swing, "" = none
var _act_clip: GunPose.Clip
var _act_t := 1.0
var _act_s := 1.0
var _next_mesh := ""             # switching: shown when the holster ends
var _next_id := ""
var _switching := false
var _kick_clip: GunPose.Clip
var _kick_t := 1.0
var _kick_s := 0.2
var _gs := GunPose.Sample.new()
var _ks := GunPose.Sample.new()
var hand_sample := GunPose.Sample.new()  # D-213 parts: this frame's left / left_at / right_at / left_grab / right_grab
var gun_parts: GunParts          # D-213 parts: slide, magazine ... of the gun in hand (null = none)
const PARTS_FAR_M := 12.0        # D-213 parts: other people's guns move their parts only in a reload this near
var ride_error := 0.0  # m: the farthest hand / foot from its grip / peg last pose (tests)
var grip_error_r := 0.0  # m: right hand tip to the grip last pose (tests)
var gun_debug_on := false  # tests: fill gun_debug each pose
var gun_debug := ""
var grip_error_l := 0.0  # m: left hand tip to the support point while it holds the gun (0 when free)
# D-199 first person: the Viewmodel places the gun itself (camera space = this node's space there): fp_place puts the
# gun's sight point (fp_sight: [m ahead of the grip, m above the top] of the weapon) at its origin, barrel along its -Z.
var fp_place := Transform3D.IDENTITY
var fp_place_on := false
var fp_sight := Vector2(0.02, 0.006)
var _sight_local := Vector3.ZERO
var _fp_arms: FpArms        # D-213 first person: your own forearms and hands on the weapon (null = a kit survivor)
var _body_hands: WeaponHands  # D-213 third person: fitted grips and fingers (found on first use)
var _near_hands := false      # close enough to the camera to bother
var fp_left := 0.0         # D-213 idle fidgets: 1 = the left hand lets go of the weapon
var fp_fists_on := false   # D-213 bare fists: centre of each closed fist, -Z toward the knuckles, +Y back of the hand
var fp_fist_r := Transform3D.IDENTITY
var fp_fist_l := Transform3D.IDENTITY


# Loads model `id` (replacing any previous one). Returns false if the ID or file is missing.
# extra: keys that replace the model's own (a player's look from AppearanceRules.dress, D-096).
func set_model(id: String, first_person := false, extra := {}) -> bool:
	if _data.is_empty():
		_data = DataLoader.load_json(DATA_PATH)
	var models: Dictionary = _data.get("models", {})
	if not models.has(id):
		push_error("CharacterAnimator: unknown model '%s'" % id)
		return false
	id = _here(id)
	_model_id = id
	_def = models[id]
	if not extra.is_empty():
		_def = _def.duplicate()
		_def.merge(extra, true)
	_blend = float(_data.get("blend_seconds", 0.2))
	_far_m = float(_data.get("far_animation_m", 35.0))
	_half_m = float(_data.get("half_animation_m", 20.0))
	_unseen = _data.get("unseen", {})
	_far_period = 1.0 / maxf(float(_data.get("far_animation_hz", 10.0)), 1.0)
	var sig := ""
	if keep_models and not first_person:
		var base := extra.duplicate()
		for k: String in SLOT_KEYS:
			base.erase(k)
		sig = id + JSON.stringify(base)
		if _model and is_instance_valid(_model) and str(_model.get_meta("sig", "")) == sig:
			_restyle(extra)  # same body + outfit: swap the slots only
			return true
		if _models.has(sig):
			_swap_in(_models[sig], extra)
			return true
		if _model and is_instance_valid(_model) and _model.has_meta("sig"):
			remove_child(_model)  # kept for later; the rest of the children go
	for c in get_children():
		c.queue_free()
	_disc_node = null
	_ik = null
	_ik_l = null
	_body_hands = null
	gun_parts = null  # D-213 it drove the old weapon node
	_held = null
	_held_src = null
	_gun_mesh = ""
	_gun_id = ""
	_act = ""
	_throw_style = ""
	_first_person = first_person
	LookFiles.building = id
	var scene := LookFiles.fetch(str(_def.path) if _def.has("path") else "%s/%s" % [_data.kit_dir, _def.gltf]) as PackedScene
	if scene == null:
		push_error("CharacterAnimator: can't load %s" % _def.gltf)
		return false
	var model := scene.instantiate() as Node3D
	add_child(model)
	_model = model
	_dress(model)
	for g: Node in model.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).layers = 2048  # D-173 render layer 12: interior lamps leave moving people out of their (cached) shadows
	model.rotation.y = deg_to_rad(float(_def.get("yaw_offset_deg", 0.0)))
	var aabb := _bounds(model)
	if aabb.size.y > 0.01:
		model.scale = Vector3.ONE * (float(_def.height_m) / aabb.size.y)
	PeopleLook.apply(model, _def)  # D-216 P: "build", "cloth_turn" of a look variant
	var players := model.find_children("*", "AnimationPlayer", true, false)
	_player = players[0] as AnimationPlayer if players.size() > 0 else null
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	_skeleton = skeletons[0] as Skeleton3D if skeletons.size() > 0 else null
	_fp_arms = FpArms.build(model, _skeleton) if first_person else null  # D-213
	_props.clear()
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.skin == null and _def.has("weapons_by_slot") and not mi.has_meta("gear"):
			_props.append(mi)
			mi.visible = false
		if first_person:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hidden_bones.clear()
	_self_bones.clear()  # D-211: new skeleton
	_self_shown = ""
	if first_person:
		var off: Array = _data.get("fp_offset", [0.0, -1.6, 0.1])
		model.position = Vector3(off[0], off[1], off[2])
		_fp_base = model.position
		if _skeleton:
			for bone_name: String in _data.get("fp_hide_bones", []):
				var i := _skeleton.find_bone(bone_name)
				if i >= 0:
					_hidden_bones.append(i)
	if _player:
		_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for key: String in LOOPING:
			var clip := str(_def.clips.get(key, ""))
			if _player.has_animation(clip):
				_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_current = ""
		_play("idle", 1.0, false)
	_last_pos = Vector3.INF
	limp = 0.0  # D-214 F: a new skeleton
	fight = null
	_prop_bones.clear()
	_find_legs()
	if sig != "":
		model.set_meta("sig", sig)
		model.set_meta("def", _def)
		model.set_meta("maps", [_head_map, _body_map])
		model.set_meta("base_h", aabb.size.y)  # measured before the height scale
		_models[sig] = model
	return true


# keep_models: bring a kept body back and restyle it for this look.
func _swap_in(model: Node3D, extra: Dictionary) -> void:
	if _model and is_instance_valid(_model) and _model != model:
		remove_child(_model)
	for c in get_children():
		if c != model and not (c is Node3D and (c as Node3D).has_meta("sig")):
			c.queue_free()
	_model = model
	_def = (model.get_meta("def") as Dictionary)
	var maps: Array = model.get_meta("maps")
	_head_map = maps[0]
	_body_map = maps[1]
	add_child(model)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	_player = players[0] as AnimationPlayer if players.size() > 0 else null
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	_skeleton = skeletons[0] as Skeleton3D if skeletons.size() > 0 else null
	_current = ""
	_play("idle", 1.0, false)
	_last_pos = Vector3.INF
	_find_legs()
	_restyle(extra)


# keep_models: skin, height, hair, hats / extras and their colours on the kept body.
func _restyle(extra: Dictionary) -> void:
	var model := _model
	var d := _def.duplicate()
	for k: String in SLOT_KEYS:
		if extra.has(k):
			d[k] = extra[k]
		else:
			d.erase(k)
	_def = d
	model.set_meta("def", d)
	var skel := _skeleton
	if skel == null:
		return
	for n: Node in skel.get_children():  # the old hair / wear
		if n.has_meta("slot"):
			skel.remove_child(n)
			n.queue_free()
	if d.has("skin_texture"):
		_apply_skin(model)
	var base_h := float(model.get_meta("base_h", 0.0))
	if base_h > 0.01:
		model.scale = Vector3.ONE * (float(d.height_m) / base_h)
	CharacterFit.mutex.lock()
	_build_parts(skel, model)
	_build_wear(skel, model)
	CharacterFit.mutex.unlock()
	CharacterShading.apply(model, _def)

# D-140 the loaded model's height_m (1.8 if it has none).
func height_m() -> float:
	return float(_def.get("height_m", 1.8))


# D-140: bone tweaks for this model (data/tuning/zombie_body.json "proportions"), resolved once per model.
func set_proportions(p: Dictionary) -> void:
	_prop_bones.clear()
	if _skeleton == null:
		return
	for key: String in p:
		var e: Dictionary = p[key]
		for want: String in e.get("names", []):
			var lw := want.to_lower()
			for i in _skeleton.get_bone_count():
				if not _skeleton.get_bone_name(i).to_lower().ends_with(lw):
					continue
				if e.has("scale"):
					_prop_bones.append([i, "scale", float(e.scale), Vector3.ZERO, Vector3.ZERO])
				elif e.has("stretch"):
					_prop_bones.append([i, "stretch", float(e.stretch), _skeleton.get_bone_rest(i).origin, Vector3.ZERO])
				elif e.has("hunch_deg"):
					var ax: Array = e.get("axis", [1.0, 0.0, 0.0])
					_prop_bones.append([i, "hunch", deg_to_rad(float(e.hunch_deg)), Vector3.ZERO, Vector3(ax[0], ax[1], ax[2]).normalized()])
				break


func _apply_proportions() -> void:
	for b: Array in _prop_bones:
		var i: int = b[0]
		match b[1]:
			"scale":
				_skeleton.set_bone_pose_scale(i, Vector3.ONE * float(b[2]))
			"stretch":
				_skeleton.set_bone_pose_position(i, (b[3] as Vector3) * float(b[2]))
			"hunch":
				_skeleton.set_bone_pose_rotation(i, _skeleton.get_bone_pose_rotation(i) * Quaternion(b[4], float(b[2])))


# D-214 Z3: a model's own file, or (the dead people ship with the repo, their Mixamo clips don't) its clips, are absent.
static func _files_missing(def: Dictionary) -> bool:
	if not ResourceLoader.exists(str(def.path)):
		return true
	var clips: Dictionary = _data.get("anim_sets", {}).get(str(def.get("anim_set", "")), {})
	return clips.has("files") and not ResourceLoader.exists("%s/%s" % [clips.get("dir", ""), clips.files.get("idle", "")])


# Model definition by ID (empty if unknown).
# D-198: drops the shared body caches (detached hair-part nodes, meshes, materials, fit maps, clip libraries) while
# the engine is still up; Main calls it on exit. Release builds crashed at quit (heap corruption) once bodies had
# been built, because these statics were torn down after the servers.
static func release_caches() -> void:
	LookFiles.release()
	ClipOverlay._made.clear()  # D-214 F
	BodyRig._rigs.clear()
	_warm_gen += 1
	_warm_queue.clear()
	_warm_running = false
	_warm_clean()
	HumanoidRetarget.drop_held()
	for srcs: Array in _part_src.values():
		for pm: Node in srcs:
			if is_instance_valid(pm):
				pm.free()
	for d: Dictionary in [_part_src, _anim_libs, _gear_mats, _gear_meshes, _fixed_meshes, _tinted, _real_meshes, _prop_meshes, _warm_done, _warm_scenes,
			CharacterFit._heads, CharacterFit._head_sig, CharacterFit._bodies, CharacterFit._hair, CharacterFit._wear,
			FpArms._cuts, HandPose._grips, CharacterFit._mats, CharacterFit._tex, CharacterFit._refs, WearImport._src, WearImport._fit,
			StrideClip._cache, ClipFade._tracks, HumanoidRetarget._libs, CharacterShading._mats, CharacterShading._tables]:
		d.clear()


# The model that is really used for `id` on this machine (Mixamo is kept out of the repo: its fallback).
static func _here(id: String) -> String:
	var models: Dictionary = _data.get("models", {})
	var hops := 0
	while models.has(id) and models[id].has("fallback") and models[id].has("path") and _files_missing(models[id]) \
			and models.has(str(models[id].fallback)) and hops < 4:
		id = str(models[id].fallback)
		hops += 1
	return id


static func model_here(id: String) -> Dictionary:
	model_def(id)
	return _data.get("models", {}).get(_here(id), {})


static func model_def(id: String) -> Dictionary:
	if _data.is_empty():
		_data = DataLoader.load_json(DATA_PATH)
	return _data.get("models", {}).get(id, {})


# Universal-rig extras: shared animation library, outfit colours, hair, hand-held weapon props.
# "recolor" (D-128): {mesh node name: [r, g, b]} redraws those meshes in that colour, keeping the texture's shading
# (CharacterShading) - Mixamo characters' clothes, hair and beards.
func _dress(model: Node3D) -> void:
	var skels := model.find_children("*", "Skeleton3D", true, false)
	var skel: Skeleton3D = skels[0] if skels.size() > 0 else null
	if _def.has("anim_set") and skel:
		for old: Node in model.find_children("*", "AnimationPlayer", true, false):
			old.get_parent().remove_child(old)  # the FBX's own (T-pose) player: ours replaces it
			old.free()
		var anim_set: Dictionary = _data.get("anim_sets", {}).get(str(_def.anim_set), {})
		var lib := _humanoid_set(model, skel, anim_set) if bool(anim_set.get("humanoid", false)) \
			else MixamoRetarget.library(_model_id, model, skel, anim_set, _def.get("anim_override", {}))
		var mx := AnimationPlayer.new()
		mx.name = "AnimationPlayer"
		model.add_child(mx)
		mx.root_node = NodePath("..")
		mx.add_animation_library("", lib)
		mx.deterministic = bool(anim_set.get("humanoid", false))
		var clips := {}
		for k: StringName in lib.get_animation_list():
			clips[str(k)] = str(k)
		_def = _def.duplicate()
		_def.clips = clips
		_def.merge(anim_set.get("gaits", {}), true)  # D-214 at what speed this set walks / jogs / runs, and its steps
	if _def.has("retarget_from") and skel:
		for old: Node in model.find_children("*", "AnimationPlayer", true, false):
			old.get_parent().remove_child(old)
			old.free()
		var rest_key := _rest_key(model, skel)
		var rl := _base_clips(rest_key, model, skel)
		_add_extra_clips(rl, rest_key, model, skel)
		var rp := AnimationPlayer.new()
		rp.name = "AnimationPlayer"
		model.add_child(rp)
		rp.root_node = NodePath("..")
		rp.add_animation_library("", rl)
		rp.deterministic = true  # D-212 a bone the next clip doesn't move goes to rest, not where the last clip left it
		var rclips := {}
		for k: StringName in rl.get_animation_list():
			rclips[str(k)] = str(k)
		_def = _def.duplicate()
		_def.clips = rclips
	if _def.has("hide_mesh_re"):
		var hide := RegEx.create_from_string(str(_def.hide_mesh_re))
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if hide.search(str(mi.name)):
				mi.get_parent().remove_child(mi)
				mi.free()
	if _def.has("skin_texture"):
		_apply_skin(model)
	if skel and _def.has("hem_drop"):  # D-169 {mesh_re, m, band_m}: shorts let down over the gap above the cut skin
		var hem: Dictionary = _def.hem_drop
		var hem_re := RegEx.create_from_string(str(hem.mesh_re))
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mi.skin != null and mi.mesh is ArrayMesh and hem_re.search(str(mi.name)):
				mi.mesh = CharacterFit.drop_hem(mi, float(hem.m), float(hem.band_m))
				mi.set_meta("hem_dropped", true)
	if _def.get("clothes_two_sided", false) and _def.has("skin_mesh_re"):  # D-169: MakeHuman cuts the body away
		var bre := RegEx.create_from_string(str(_def.skin_mesh_re))   # under clothes, so a culled inside of a
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):  # sleeve / leg opening
			if mi.skin == null or mi.mesh == null or bre.search(str(mi.name)):              # showed straight through
				continue
			var cl: Dictionary = _def.get("cloth_look", {})  # D-170 (D-212: numbers now come from CharacterShading)
			for si in mi.mesh.get_surface_count():
				var cmat := mi.get_active_material(si) as BaseMaterial3D
				var fab := SurfaceDetail.rule_for(cmat, _def.get("cloth_detail", []))
				if not fab.is_empty():  # D-170 woven fabric detail (Poly Haven), shared shader material
					mi.set_surface_override_material(si, SurfaceDetail.cloth(cmat, fab, cl))
					continue
				if cmat and cmat.cull_mode != BaseMaterial3D.CULL_DISABLED:  # everything else: CharacterShading
					cmat = cmat.duplicate() as BaseMaterial3D
					cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
					mi.set_surface_override_material(si, cmat)
	var head_map: CharacterFit.HeadMap = null  # D-169 the body's skull and torso, for hair and wear to fit
	var body_map: CharacterFit.BodyMap = null
	CharacterFit.mutex.lock()  # session 12-11: the creator may be warming fits on a worker
	# D-216 Q: only when something will be fitted to them (reading a new body's shape took ~50 ms; its own hair needs no fit)
	var fits: bool = keep_models or not (_def.get("wear", []) as Array).is_empty() or _def.has("fit_collar") or _def.has("fit_sleeve") \
		or _def.has("follow_skin") or (_def.get("parts", []) as Array).any(func(pt: Dictionary) -> bool: return pt.has("skull"))
	if fits and skel and _def.has("skin_mesh_re"):
		var body_re := RegEx.create_from_string(str(_def.skin_mesh_re))
		var skinned: Array = []
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mi.skin == null:
				continue
			if body_re.search(str(mi.name)):
				head_map = CharacterFit.head_map(mi, skel)
				skinned.push_front(mi)
			else:
				skinned.append(mi)
		if not skinned.is_empty():
			body_map = CharacterFit.body_map(skinned, skel)
		if body_map != null and _def.has("fit_collar"):  # D-170 necklines drawn in onto the neck
			var fc: Dictionary = _def.fit_collar
			var top_re := RegEx.create_from_string(str(fc.mesh_re))
			for mi: MeshInstance3D in skinned:
				if top_re.search(str(mi.name)) and mi.mesh is ArrayMesh:
					mi.mesh = CharacterFit.fit_collar(mi, skel, body_map, float(fc.gap_m), float(fc.depth_m),
						float(fc.reach_m), float(fc.get("follow", 0.0)))
		if head_map != null and _def.has("fit_sleeve"):  # D-170 sleeves drawn onto the arm and moved by it
			var fs: Dictionary = _def.fit_sleeve
			var sl_re := RegEx.create_from_string(str(fs.mesh_re))
			for mi: MeshInstance3D in skinned.slice(1):
				if sl_re.search(str(mi.name)) and mi.mesh is ArrayMesh:
					mi.mesh = CharacterFit.fit_sleeve(mi, skinned[0], skel, float(fs.gap_m), float(fs.reach_m),
						float(fs.from_t))
		if head_map != null and _def.has("follow_skin"):  # session 12-08: garment edges bend with the skin
			var fk: Dictionary = _def.follow_skin
			var fk_re := RegEx.create_from_string(str(fk.mesh_re))
			for mi: MeshInstance3D in skinned.slice(1):
				if fk_re.search(str(mi.name)) and mi.mesh is ArrayMesh:
					mi.mesh = CharacterFit.follow_skin(mi, skinned[0], skel, float(fk.reach_m), float(fk.amount),
					int(fk.get("smooth_passes", 0)), float(fk.get("smooth_from", 0.72)))
	_head_map = head_map
	_body_map = body_map
	_build_parts(skel, model)
	if _def.get("fix_normals", false):
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is ArrayMesh and mi.skin != null and not mi.mesh.has_meta("fitted"):
				mi.mesh = _fixed_normals(mi.mesh as ArrayMesh)
	CharacterFit.mutex.unlock()
	if _def.has("anim_source"):
		var src := str(_def.anim_source)
		if not _anim_libs.has(src):
			var inst := (LookFiles.fetch(src) as PackedScene).instantiate()
			var aps := inst.find_children("*", "AnimationPlayer", true, false)
			if aps.size() > 0:
				_anim_libs[src] = (aps[0] as AnimationPlayer).get_animation_library("")
			inst.free()
		if _anim_libs.has(src):
			var ap := AnimationPlayer.new()
			ap.name = "AnimationPlayer"
			model.add_child(ap)
			ap.root_node = NodePath("..")
			ap.add_animation_library("", _anim_libs[src])
			if skel and _def.has("clip_set"):  # D-212 relaxed people clips beside the shared ones
				var more := AnimationLibrary.new()
				_add_extra_clips(more, _model_id, model, skel)
				ap.add_animation_library("more", more)
				ap.deterministic = true
				_def = _def.duplicate()
				_def.clips = (_def.clips as Dictionary).duplicate()
				for k: StringName in more.get_animation_list():
					_def.clips[str(k)] = "more/" + str(k)
	if _def.has("outfit"):
		var o: Dictionary = _def.outfit
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or not str(mi.name).begins_with(str(o.get("body_mesh", "Super"))):
				continue
			var src_mat := mi.mesh.surface_get_material(0) as BaseMaterial3D
			var m := ShaderMaterial.new()
			m.shader = OUTFIT_SHADER
			if src_mat:
				m.set_shader_parameter("albedo_tex", src_mat.albedo_texture)
				m.set_shader_parameter("normal_tex", src_mat.normal_texture)
			for k: String in ["skin", "shirt", "pants", "shoes"]:
				if o.has(k):
					var c: Array = o[k]
					m.set_shader_parameter(k + "_color", Color(c[0], c[1], c[2]))
			mi.material_override = m
	if _def.get("alpha_scissor", false):  # D-128: a texture with an alpha channel made the whole body see-through
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for si in (mi.mesh.get_surface_count() if mi.mesh else 0):
				var am := mi.get_active_material(si) as BaseMaterial3D
				if am and am.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					am = am.duplicate() as BaseMaterial3D
					am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mi.set_surface_override_material(si, am)
	var hairs: Array = _def.hair if typeof(_def.get("hair")) == TYPE_ARRAY else ([_def.hair] if _def.has("hair") else [])
	for hair_path: String in hairs:
		if skel == null:
			break
		var hair := (LookFiles.fetch(hair_path) as PackedScene).instantiate()
		for hm: MeshInstance3D in hair.find_children("*", "MeshInstance3D", true, false):
			var copy := hm.duplicate() as MeshInstance3D
			skel.add_child(copy)
			copy.skeleton = NodePath("..")
			if _def.has("hair_color"):
				var hc: Array = _def.hair_color
				var hmat := (hm.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
				hmat.albedo_color = Color(hc[0], hc[1], hc[2])
				copy.material_override = hmat
		hair.free()
	for p: Dictionary in _def.get("props", []):
		var bone := ArmIK.bone(skel, str(p.bone)) if skel else -1
		if bone < 0:
			continue
		var prop_mesh := _prop_mesh(str(p.from), str(p.node))
		if prop_mesh:
			var att := BoneAttachment3D.new()
			att.bone_name = skel.get_bone_name(bone)
			skel.add_child(att)
			var mesh := MeshInstance3D.new()
			mesh.name = str(p.node)
			mesh.mesh = prop_mesh
			var pos: Array = p.get("pos", [0, 0, 0])
			var rot: Array = p.get("rot_deg", [0, 0, 0])
			mesh.position = Vector3(pos[0], pos[1], pos[2])
			mesh.rotation_degrees = Vector3(rot[0], rot[1], rot[2])
			mesh.scale = Vector3.ONE * float(p.get("scale", 1.0))
			att.add_child(mesh)
	for g: Dictionary in _def.get("gear", []) + _def.get("extra_gear", []):  # D-140 extra_gear: an owner's additions
		var gb := ArmIK.bone(skel, str(g.bone)) if skel else -1
		if gb < 0:
			continue
		var att := BoneAttachment3D.new()
		att.bone_name = skel.get_bone_name(gb)
		skel.add_child(att)
		var gm := MeshInstance3D.new()
		gm.mesh = _gear_mesh(g)
		gm.set_meta("gear", true)
		if bool(g.get("rag", false)):
			gm.set_meta("rag", true)  # D-140 zombie rags (drawn only up close)
		if g.has("wobble") or bool(g.get("rag", false)):  # D-164 springy gear (GearWobble)
			gm.set_meta("wobble", g.get("wobble", [60.0, 6.0, 25.0]))
			gm.add_to_group("wobble")
		var pos: Array = g.get("pos", [0, 0, 0])
		var rot: Array = g.get("rot_deg", [0, 0, 0])
		var cm := 1.0  # D-128: Mixamo skeletons can sit in centimetres under a 0.01-scaled node; gear is in metres
		var k := (model.global_transform.affine_inverse() * skel.global_transform).basis.get_scale().x
		if k > 0.0 and k < 0.1:
			cm = 1.0 / k
		gm.position = Vector3(pos[0], pos[1], pos[2]) * cm
		gm.rotation_degrees = Vector3(rot[0], rot[1], rot[2])
		gm.scale = Vector3.ONE * cm
		att.add_child(gm)
	CharacterFit.mutex.lock()
	_build_wear(skel, model)
	CharacterFit.mutex.unlock()
	CharacterShading.apply(model, _def)  # D-212 occlusion, palette, dust, normal / gloss maps, no rim


# D-213 a hand-held prop's mesh, kept: reading the file again cost 45 ms for every raider.
static func _prop_mesh(from: String, node: String) -> Mesh:
	var key := from + "|" + node
	if not _prop_meshes.has(key):
		var inst := (LookFiles.fetch(from) as PackedScene).instantiate()
		var found := inst.find_child(node, true, false) as MeshInstance3D
		_prop_meshes[key] = found.mesh if found else null
		inst.free()
	return _prop_meshes[key]


# D-198 / D-212 this model's clips from other files that are on this machine: its "clip_set" (a shared list in
# "clip_sets"), then its own "retarget_extra".
func _extra_clips() -> Array:
	var all: Array = (_data.get("clip_sets", {}) as Dictionary).get(str(_def.get("clip_set", "")), []) + _def.get("retarget_extra", [])
	return all.filter(func(ex: Dictionary) -> bool: return ResourceLoader.exists(str(ex.from)))


# D-169: outfits of one body share its skeleton rest, so they share the retargeted clips.
func _rest_key(model: Node3D, skel: Skeleton3D) -> String:
	var rest_key := ""
	for bn: String in ["pelvis", "Head", "hand_l", "foot_l"]:
		var bi := ArmIK.bone(skel, bn)
		rest_key += str(skel.get_bone_global_rest(bi).origin.snappedf(0.0001)) if bi >= 0 else "-"
	return rest_key + str(model.get_path_to(skel))  # the clips' track paths start there


# The "retarget_from" clips on this skeleton (cached by HumanoidRetarget).
func _base_clips(rest_key: String, model: Node3D, skel: Skeleton3D) -> AnimationLibrary:
	var own: Dictionary = _def.clips.duplicate()
	for ex: Dictionary in _extra_clips():  # D-212 a better clip replaces the base one
		own.erase(str(ex.key))
	return HumanoidRetarget.library(rest_key + str(own.keys()), model, skel, str(_def.retarget_from),
		own, _def.get("relax_legs", {}), false, _def.get("level_head", {}))


func _extra_clip(ex: Dictionary, rest_key: String, model: Node3D, skel: Skeleton3D) -> AnimationLibrary:
	var key := str(ex.key)
	return HumanoidRetarget.library(rest_key + str(ex.from) + key, model, skel, str(ex.from),
		{key: str(ex.get("clip", "*"))}, {}, bool(ex.get("mirror", false)))


func _add_extra_clips(lib: AnimationLibrary, rest_key: String, model: Node3D, skel: Skeleton3D) -> void:
	_def = _def.duplicate()
	for ex: Dictionary in _extra_clips():
		var key := str(ex.key)
		if ex.has("ref_speed"):  # m/s the clip walks at on a 1.8 m body
			_def[key + "_ref_speed"] = float(ex.ref_speed) * height_m() / 1.8
		if lib.has_animation(key):
			continue
		var xl := _extra_clip(ex, rest_key, model, skel)
		if xl.has_animation(key):
			var xa := xl.get_animation(key)
			if bool(ex.get("loop", false)):  # D-209 locomotion clips (futsal jogs, ready stance)
				xa.loop_mode = Animation.LOOP_LINEAR
			if ex.has("in_place") and str(ex.in_place) != "false":
				if str(ex.in_place) == "whole":
					_nail_root(xa, skel)
				else:
					_flatten_root(xa)
			lib.add_animation(key, xa)


# D-212 an anim_set put on by HumanoidRetarget (rest poses matched) instead of copied bone for bone. "mirror": {key:
# file} are left-right swapped copies.
func _humanoid_set(model: Node3D, skel: Skeleton3D, anim_set: Dictionary) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var files := _set_files(anim_set)
	for key: String in files:
		var one := _set_clip(key, files[key], model, skel, anim_set)
		if one.has_animation(key):
			var a := one.get_animation(key)
			if (anim_set.get("in_place", []) as Array).has(key):
				_flatten_root(a)
			a.loop_mode = Animation.LOOP_LINEAR if (anim_set.get("loop", []) as Array).has(key) else Animation.LOOP_NONE
			lib.add_animation(key, a)
	return lib


# Clip key -> FBX path of an anim_set for this model, only the files on this machine.
func _set_files(anim_set: Dictionary) -> Dictionary:
	var files: Dictionary = (anim_set.get("files", {}) as Dictionary).duplicate()
	files.merge(_def.get("anim_override", {}), true)
	files.merge(anim_set.get("mirror", {}))
	var out := {}
	for key: String in files:
		var from := str(anim_set.get("dir", "")) + "/" + str(files[key])
		if ResourceLoader.exists(from):
			out[key] = from
	return out


func _set_clip(key: String, from: String, model: Node3D, skel: Skeleton3D, anim_set: Dictionary) -> AnimationLibrary:
	return HumanoidRetarget.library(_model_id + from + key, model, skel, from, {key: "*"}, {},
		(anim_set.get("mirror", {}) as Dictionary).has(key), anim_set.get("level_head", {}))


# D-213 the first body of a model froze the game for ~190 ms (its clips are fitted to its skeleton then). This fits
# them ahead of time, so set_model finds them cached: Godot's loader reads the files in the background, the main thread
# builds one of them a frame, and a worker thread does only the sums. The worker must never load or build anything:
# load() hangs there while the game is loading too, and closing the game then waits for good (FAILED).
# keep: hold the model file in memory as well.
static func warm_clips(ids: Array, keep: bool) -> void:
	if _data.is_empty():
		_data = DataLoader.load_json(DATA_PATH)
	for id: String in ids:
		if not keep and (_warm_done.has(id) or _warm_queue.any(func(j: Array) -> bool: return j[0] == id)):
			continue  # D-217 done, or already in line
		_warm_queue.append([id, keep])
	if not _warm_running:
		_warm_running = true
		_warm_run(_warm_gen)


static func warming() -> bool:
	return _warm_running


# D-216 its body comes without a hitch (or nothing is being prepared any more, so there is nothing to wait for).
static func is_warm(id: String) -> bool:
	return _warm_done.has(id) or not _warm_running


# Somebody is waiting for this one: it goes next.
static func warm_next(id: String) -> void:
	for i in _warm_queue.size():
		if _warm_queue[i][0] == id:
			_warm_queue.push_front(_warm_queue.pop_at(i))
			return


# The files the body of a model is built from, for AheadLoader (its clips: warm_clips).
static func files_of(id: String) -> Array:
	var def := model_def(id)
	var out := [str(def.get("path", "")), str(def.get("skin_texture", ""))]
	for pr: Dictionary in def.get("props", []):
		out.append(str(pr.from))
	return out.filter(func(p: String) -> bool: return p != "")


# The same and everything else its entry names: hair, hand-held things, fabrics, its weapons' own models (LookFiles, first round).
static func look_files(def: Dictionary) -> Array:
	var out := [str(def.get("path", "")), str(def.get("skin_texture", "")), str(def.get("anim_source", ""))]
	for pr: Dictionary in def.get("props", []) + def.get("parts", []):
		out.append(str(pr.from))
	for w: Dictionary in def.get("wear", []):
		if w.get("glb") is Dictionary:
			out.append(str((w.glb as Dictionary).get("path", "")))
	out.append_array(def.hair if def.get("hair") is Array else [str(def.get("hair", ""))])
	for id: Variant in def.get("weapon_ids_by_slot", []):
		if str(id) != "":
			out.append(str(GunPose.weapon(str(id)).get("model", "")))
	out.append_array(SurfaceDetail.files(def.get("cloth_detail", [])))
	if def.has("skin_texture"):
		out.append(SurfaceDetail.PORES)
	return out


# Second round: what the materials of its own model lead to.
static func more_look_files(def: Dictionary, scene: PackedScene) -> Array:
	if scene == null:
		return []
	var model := scene.instantiate()
	var out := []
	if str(def.get("anim_set", "")) == "mixamo_zombie":
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for s in (mi.mesh.get_surface_count() if mi.mesh and mi.skin else 0):
				if mi.get_active_material(s) is BaseMaterial3D:
					out.append_array(ZombieLook.files(mi.get_active_material(s)))
	else:
		out = CharacterShading.files(model, def)
		var skin := str(def.get("skin_texture", ""))
		if skin != "":   # the body wears this one instead of its own
			out.append(skin.get_base_dir().path_join(skin.get_file().replace("_diffuse", "_normal")))
	model.free()
	return out


# One model after the other. gen: release_caches ends a run by raising _warm_gen.
static func _warm_run(gen: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	while gen == _warm_gen and not _warm_queue.is_empty():
		var job: Array = _warm_queue.pop_front()
		var def: Dictionary = _data.get("models", {}).get(job[0], {})
		var anim_set: Dictionary = _data.get("anim_sets", {}).get(str(def.get("anim_set", "")), {})
		var humanoid := bool(anim_set.get("humanoid", false))
		if not def.has("path") or not (humanoid or def.has("retarget_from")) or not ResourceLoader.exists(str(def.path)):
			_warm_done[job[0]] = true
			continue
		var a := CharacterAnimator.new()  # never in the tree: only its clip helpers are used
		a._model_id = job[0]
		a._def = def
		var files := a._set_files(anim_set) if humanoid else {}
		var paths := {str(def.path): true}
		for f: String in files.values():
			paths[f] = true
		if not humanoid:
			paths[str(def.retarget_from)] = true
			for ex: Dictionary in a._extra_clips():
				paths[str(ex.from)] = true
		var scene: PackedScene = null
		var ok := true
		for path: String in paths:
			ok = ok and ResourceLoader.load_threaded_request(path) == OK
		for path: String in paths:
			while ok and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await tree.process_frame
				if gen != _warm_gen:
					a.free()
					return
			ok = ok and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED
			var ps: PackedScene = ResourceLoader.load_threaded_get(path) as PackedScene if ok else null
			ok = ps != null
			if not ok:
				break
			if path == str(def.path):
				scene = ps
			elif not HumanoidRetarget._held.has(path):
				HumanoidRetarget.hold(path, ps)
				await tree.process_frame
				if gen != _warm_gen:
					a.free()
					return
		if not ok:
			a.free()
			_warm_done[job[0]] = true
			continue
		var model := scene.instantiate() as Node3D
		_warm_nodes = [model, a]
		var skels := model.find_children("*", "Skeleton3D", true, false)
		if not skels.is_empty():
			_warm_task = WorkerThreadPool.add_task(_warm_fit.bind(a, model, skels[0], anim_set, files, gen), false, "fit character clips")
			while not WorkerThreadPool.is_task_completed(_warm_task):
				await tree.process_frame
				if gen != _warm_gen:
					return  # release_caches cleaned up
		if def.get("fix_normals", false):  # D-216
			for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				var src := mi.mesh as ArrayMesh
				if src == null or mi.skin == null or _fixed_meshes.has(src):
					continue
				var got := []
				_warm_task = WorkerThreadPool.add_task(_normals_task.bind(_normals_read(src), got), false, "mesh normals")
				while not WorkerThreadPool.is_task_completed(_warm_task):
					await tree.process_frame
					if gen != _warm_gen:
						return
				WorkerThreadPool.wait_for_task_completion(_warm_task)
				_warm_task = -1
				_fixed_meshes[src] = (got[0] as ImporterMesh).get_mesh()
				await tree.process_frame
				if gen != _warm_gen:
					return
		_warm_clean()
		if job[1]:
			_warm_scenes[job[0]] = scene
			var more := {}  # the other files its first body would read on the spot: weapon props, skin, their textures
			for pr: Dictionary in def.get("props", []):
				if not _prop_meshes.has(str(pr.from) + "|" + str(pr.node)):
					more[str(pr.from)] = true
			if def.has("skin_texture"):
				more[str(def.skin_texture)] = true
			for path: String in more:
				if ResourceLoader.load_threaded_request(path) != OK:
					continue
				while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					await tree.process_frame
					if gen != _warm_gen:
						return
				var res := ResourceLoader.load_threaded_get(path)
				if res is Texture2D:
					_warm_scenes[path] = res
				for pr: Dictionary in def.get("props", []):
					if str(pr.from) == path and res is PackedScene:
						_prop_mesh(path, str(pr.node))
				await tree.process_frame
				if gen != _warm_gen:
					return
		_warm_done[job[0]] = true
	if gen == _warm_gen:
		HumanoidRetarget.drop_held()
		_warm_running = false


static func _warm_fit(a: CharacterAnimator, model: Node3D, skel: Skeleton3D, anim_set: Dictionary, files: Dictionary, gen: int) -> void:
	if not files.is_empty():  # worker thread
		for key: String in files:
			if gen == _warm_gen:
				a._set_clip(key, files[key], model, skel, anim_set)
		return
	var rest_key := a._rest_key(model, skel)
	a._base_clips(rest_key, model, skel)
	for ex: Dictionary in a._extra_clips():
		if gen == _warm_gen:
			a._extra_clip(ex, rest_key, model, skel)


# Main thread: ends the worker's task (at most one clip's sums once _warm_gen has moved on) and frees what it read.
static func _warm_clean() -> void:
	if _warm_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_warm_task)
		_warm_task = -1
	for n: Node in _warm_nodes:
		n.free()
	_warm_nodes.clear()


# The mesh with smooth normals and tangents rebuilt (skin weights, UVs, materials and LODs kept); cached per source.
# In three steps so that warm_clips can do the middle one, 90 % of the time, on a worker (D-216: 40-150 ms a dancer).
static func _fixed_normals(src: ArrayMesh) -> ArrayMesh:
	if _fixed_meshes.has(src):
		return _fixed_meshes[src]
	var out := _normals_sums(_normals_read(src)).get_mesh()
	_fixed_meshes[src] = out
	return out


# Main thread: what the sums need, one entry a surface.
static func _normals_read(src: ArrayMesh) -> Array:
	var surfaces := []
	for si in src.get_surface_count():
		var eight := src.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		surfaces.append([src.surface_get_arrays(si), eight, src.surface_get_material(si)])
	return surfaces


static func _normals_task(surfaces: Array, into: Array) -> void:
	into.append(_normals_sums(surfaces))


# Any thread: touches no server.
static func _normals_sums(surfaces: Array) -> ImporterMesh:
	var im := ImporterMesh.new()  # through ImporterMesh so the distance LODs the import made are made again
	for e: Array in surfaces:
		var st := SurfaceTool.new()
		st.create_from_arrays(e[0])
		if e[1]:
			st.set_skin_weight_count(SurfaceTool.SKIN_8_WEIGHTS)  # MakeHuman skins use up to 8 bones per vertex
		st.generate_normals()
		st.generate_tangents()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, e[2], "", e[1])
	im.generate_lods(60.0, 25.0, [])
	return im


static func _gear_mesh(g: Dictionary) -> Mesh:
	var sz: Array = g.get("size", [0.1, 0.1, 0.1])
	var c: Array = g.get("color", [0.3, 0.3, 0.3])
	var key := "%s %s %s" % [g.get("shape", "box"), sz, c]
	if _gear_meshes.has(key):
		return _gear_meshes[key]
	if str(g.get("shape", "box")) == "rag":  # D-140 a torn cloth flap
		var rag := _rag_mesh(float(sz[0]), float(sz[1]), Color(c[0], c[1], c[2]))
		_gear_meshes[key] = rag
		return rag
	var mesh: PrimitiveMesh
	match str(g.get("shape", "box")):
		"cylinder", "cone":
			var cyl := CylinderMesh.new()
			cyl.bottom_radius = float(sz[0])
			cyl.top_radius = 0.0 if str(g.shape) == "cone" else float(sz[0])
			cyl.height = float(sz[1])
			cyl.radial_segments = 8
			cyl.rings = 1
			mesh = cyl
		"sphere":
			var sph := SphereMesh.new()
			sph.radius = float(sz[0])
			sph.height = float(sz[0]) * 2.0
			sph.radial_segments = 10
			sph.rings = 6
			mesh = sph
		_:
			var box := BoxMesh.new()
			box.size = Vector3(sz[0], sz[1], sz[2])
			mesh = box
	var mkey := "%s %s" % [c, g.get("metal", 0.0)]
	if not _gear_mats.has(mkey):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(c[0], c[1], c[2])
		mat.metallic = float(g.get("metal", 0.0))
		mat.roughness = 0.75
		_gear_mats[mkey] = mat
	mesh.material = _gear_mats[mkey]
	_gear_meshes[key] = mesh
	return mesh


# D-140: a ragged cloth flap `w` wide hanging `l` down from its top edge (strips of uneven length, curling out a
# little), double sided, rough and dark - zombie rags (gear shape "rag", size [w, l, -]).
static func _rag_mesh(w: float, l: float, col: Color) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strips := 6
	for i in strips:
		var x0 := -w * 0.5 + w * float(i) / strips
		var x1 := x0 + w / strips * 0.92
		var len_i := l * (0.55 + 0.45 * fposmod(sin(float(i) * 12.9898 + w * 78.233) * 43758.5453, 1.0))
		for r in 3:
			var y0 := -len_i * r / 3.0
			var y1 := -len_i * (r + 1) / 3.0
			var z0 := 0.012 * r * r
			var z1 := 0.012 * (r + 1) * (r + 1)
			var shrink := 0.12 * (r + 1)  # strips narrow toward their torn ends
			var a := Vector3(x0, y0, z0)
			var b := Vector3(x1, y0, z0)
			var cc := Vector3(x1 - (x1 - x0) * shrink, y1, z1)
			var d := Vector3(x0 + (x1 - x0) * shrink, y1, z1)
			for v: Vector3 in [a, b, cc, a, cc, d]:
				st.set_normal(Vector3.BACK)
				st.add_vertex(v)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 1.0
	mat.metallic_specular = 0.15
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


# Shows the weapon mesh listed for this slot in weapons_by_slot (or none); with weapon_ids_by_slot (D-128) it holds
# that weapon ID the way set_weapon does.
func set_weapon_slot(slot: int) -> void:
	if on_bike or _throw_style != "":
		slot = -1  # throwing a disc: no gun in the hand
	var names: Array = _def.get("weapons_by_slot", [])
	var want := str(names[slot]) if slot >= 0 and slot < names.size() else ""
	var ids: Array = _def.get("weapon_ids_by_slot", [])  # D-128: held with its real model + hand animations
	if want != "" and slot < ids.size() and str(ids[slot]) != "":
		set_weapon(want, str(ids[slot]))
		return
	_drop_gun()
	for mi in _props:
		mi.visible = str(mi.name) == want


# Shows the hand-held weapon mesh with this node name (D-087: any kit weapon - Pistol, SMG, Shotgun, Rifle, Knife,
# Axe, WoodenBat_Barbed ...), or nothing for "".
func set_weapon_mesh(want: String) -> void:
	if on_bike or _throw_style != "":
		want = ""
	_drop_gun()
	for mi in _props:
		mi.visible = str(mi.name) == want


# Weapon `id` (its kit mesh `mesh`) in hand with its animations (D-123); weapons without any (fists, thrown, NPC
# guns) are just shown as set_weapon_mesh does. A change holsters the old weapon, then draws the new one.
# Cheap to call every frame with the same arguments.
func set_weapon(mesh: String, id: String) -> void:
	if on_bike or _throw_style != "":
		mesh = ""
		id = ""
	if _switching:
		_next_mesh = mesh
		_next_id = id
		return
	if mesh == _gun_mesh and id == _gun_id:
		return
	if _held and _held.visible and _gun_def.has("holster") and mesh != _gun_mesh:
		_next_mesh = mesh
		_next_id = id
		_switching = true
		gun_action("holster")
		return
	_show_gun(mesh, id)


# Plays the held weapon's `kind` clip (draw / holster / reload / swing) over `seconds` (-1: its data seconds).
func gun_action(kind: String, seconds := -1.0) -> void:
	if not _gun_def.has(kind):
		return
	_act = kind
	var own := "fp_" + kind  # D-213: a first-person version of the clip
	_act_clip = GunPose.clip(str(_gun_def[own if _first_person and _gun_def.has(own) else kind]))
	_act_s = maxf(seconds if seconds > 0.0 else float(_gun_def.get(kind + "_s", 0.3)), 0.05)
	_act_t = 0.0
	if gun_parts and not _first_person:  # D-213 parts
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		gun_parts.attach(_held.get_instance(), kind == "reload" and cam != null
			and cam.global_position.distance_to(global_position) < PARTS_FAR_M)


func has_gun_action(kind: String) -> bool:
	return _gun_def.has(kind) and _held != null and _held.visible


# One shot's kick of the held gun (D-123).
func gun_kick() -> void:
	if not _gun_def.has("kick"):
		return
	_kick_clip = GunPose.clip(str(_gun_def.kick))
	_kick_s = maxf(float(_gun_def.get("kick_s", 0.2)), 0.05)
	_kick_t = 0.0
	if gun_parts:  # D-213 parts
		gun_parts.shot()


# D-219 gives the glowing surface of Dorn's things (railgun, relays) its shader; "charge" per instance lights it.
static func rail_glow(mi: MeshInstance3D, charge := 0.0) -> void:
	if _rail_glow == null:
		_rail_glow = ShaderMaterial.new()
		_rail_glow.shader = load("res://shaders/rail_glow.gdshader")
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m and m.resource_name == "rail_glow":
			mi.set_surface_override_material(i, _rail_glow)
			mi.set_instance_shader_parameter("charge", charge)


# D-219 how far the charged gun in hand is charged (0..1).
func set_charge(share: float) -> void:
	if _held:
		_held.set_instance_shader_parameter("charge", share)


func gun_action_playing() -> String:
	return _act


func _drop_gun() -> void:
	_gun_mesh = ""
	_gun_id = ""
	_gun_def = {}
	_act = ""
	_switching = false
	if gun_parts:  # D-213 parts
		gun_parts.attach(_held.get_instance(), false)
		gun_parts = null
	if _held:
		_held.visible = false


func _show_gun(mesh: String, id: String) -> void:
	_drop_gun()
	_gun_mesh = mesh
	_gun_id = id
	_held_src = null
	for mi in _props:
		mi.visible = false
		if str(mi.name) == mesh:
			_held_src = mi
	if mesh == "" or _held_src == null:
		return
	var def := GunPose.weapon(id)
	if def.is_empty() or not _ready_ik() or not _ready_left():
		_held_src.visible = true  # no animations: the clip's own hold
		return
	_gun_def = def
	if _held == null:
		_held = MeshInstance3D.new()
		_held.name = "HeldWeapon"
		if _first_person:
			_held.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_held)
	_real_mesh = _model_mesh(str(def.get("model", "")))
	if _real_mesh:
		_held.mesh = _real_mesh
		_held.material_override = null
		for i in _held.get_surface_override_material_count():
			_held.set_surface_override_material(i, null)
	else:
		_held.mesh = _held_src.mesh
		_held.material_override = _held_src.material_override
		for i in _held_src.get_surface_override_material_count():
			_held.set_surface_override_material(i, _held_src.get_surface_override_material(i))
	if _real_mesh and WeaponDB.has_weapon(id) and WeaponDB.get_weapon(id).has("charge"):  # D-219 the parts that glow
		rail_glow(_held)
	gun_parts = GunParts.make(id) if _real_mesh else null  # D-213 parts
	if gun_parts and _first_person:
		gun_parts.attach(_held.get_instance(), true)
	_held.material_overlay = WeaponWear.material(id)  # D-146 scratches, grime, tape, a mismatched part
	if gun_parts:  # D-213 parts: the wear stays on a part that moves
		(_held.material_overlay as ShaderMaterial).set_shader_parameter("rest_uv2", true)
	_held.visible = true
	_held_bone = -1
	_held_att = null
	var n: Node = _held_src.get_parent()
	while n != null and n != _skeleton:
		if n is BoneAttachment3D:
			_held_att = n
			_held_bone = _skeleton.find_bone(_held_att.bone_name)
			break
		n = n.get_parent()
	_held_left = false  # which arm the clip holds it with: is the attachment bone under the left forearm?
	var b := _held_bone
	while b >= 0:
		if b == _ik_l.lower:
			_held_left = true
		b = _skeleton.get_bone_parent(b)
	_axes_ready = false
	gun_action("draw")


# The mesh of a baked realistic weapon model (D-127), loaded once; null for "" or a missing file.
static func _model_mesh(path: String) -> Mesh:
	if path == "":
		return null
	if not _real_meshes.has(path):
		var mesh: Mesh = null
		var scene := LookFiles.fetch(path) as PackedScene if ResourceLoader.exists(path) else null
		if scene:
			var inst := scene.instantiate()
			var found := inst.find_children("*", "MeshInstance3D", true, false)
			if inst is MeshInstance3D:
				found.push_front(inst)
			if not found.is_empty():
				mesh = (found[0] as MeshInstance3D).mesh
			inst.free()
		_real_meshes[path] = mesh
	return _real_meshes[path]


func _ready_left() -> bool:
	if _skeleton == null:
		return false
	if _ik_l == null:
		_ik_l = ArmIK.find(_skeleton, _data.get("throw_rigs", []), "left")
	return _ik_l.valid


# Plays clip `key` (e.g. "attack") for `seconds`, over whatever update() would pick.
# from / rate (D-226): where in the clip it starts and how fast it plays; fade: s from the clip before.
func one_shot(key: String, seconds: float, from := 0.0, rate := 0.0, fade := 0.0) -> void:
	_oneshot_key = key
	_oneshot_left = seconds
	_oneshot_from = from
	_oneshot_rate = clampf(clip_length(key) / maxf(seconds, 0.1), 0.6, 1.6) if key == "stand_up" else (rate if rate > 0.0 else 1.0)  # D-214 F
	fade_s = fade
	_current = ""


# D-226 a one-shot ends here (the owner has another idea).
func end_one_shot(fade := 0.0) -> void:
	if _oneshot_left > 0.0:
		_oneshot_left = 0.0
		fade_s = fade


# A disc throw (D-117): plays style `style_id`'s swing from `from_t` (0 = address) to the end with disc `disc_id` in
# the hand until the release. Returns the seconds from now until the release (0 when this model can't do it).
func start_throw(style_id: String, disc_id: String, from_t := 0.0) -> float:
	if not _ready_ik():
		return 0.0
	_throw_clip = ThrowPose.clip(style_id)
	_throw_style = style_id
	_throw_t = clampf(from_t, 0.0, 1.0)
	_throw_hold = false
	_released = _throw_t >= _throw_clip.release
	set_weapon_mesh("")
	_show_disc(disc_id, not _released)
	return maxf(0.0, (_throw_clip.release - _throw_t) * _throw_clip.seconds)


# Holds style `style_id`'s swing at point t (0 address .. clip.reach full reach-back), disc in hand.
func pose_throw(style_id: String, disc_id: String, t: float) -> void:
	if not _ready_ik():
		return
	_throw_clip = ThrowPose.clip(style_id)
	_throw_style = style_id
	_throw_t = clampf(t, 0.0, 1.0)
	_throw_hold = true
	_released = false
	set_weapon_mesh("")
	_show_disc(disc_id, true)


func stop_throw() -> void:
	_throw_style = ""
	if _first_person and _model:
		_model.visible = true
	if _disc_node:
		_disc_node.visible = false


# Front end of the weapon mesh in hand along `forward` (global), on the barrel's centre line (D-122: the muzzle
# flash and tracers start here). INF when no weapon is shown.
func weapon_tip(forward: Vector3) -> Vector3:
	for k in _props.size() + 1:
		var mi: MeshInstance3D = _held if k == _props.size() else _props[k]
		if mi == null or not mi.visible:
			continue
		var box := mi.get_aabb()
		var xf := mi.global_transform
		var centre := xf * box.get_center()
		var far := -INF
		for i in 8:
			far = maxf(far, (xf * box.get_endpoint(i)).dot(forward))
		return centre + forward * (far - centre.dot(forward))
	return Vector3.INF


func throwing() -> bool:
	return _throw_style != ""


# Seconds until the disc leaves the hand in the swing that's playing (0 if it has, or nothing is playing).
func time_to_release() -> float:
	if _throw_style == "" or _released or _throw_hold:
		return 0.0
	return maxf(0.0, (_throw_clip.release - _throw_t) * _throw_clip.seconds)


func _ready_ik() -> bool:
	if _skeleton == null:
		return false
	if _ik == null:
		_ik = ArmIK.find(_skeleton, _data.get("throw_rigs", []))
	return _ik.valid


func _show_disc(disc_id: String, on: bool) -> void:
	if _disc_node == null:
		_disc_node = MeshInstance3D.new()
		_disc_node.name = "ThrowDisc"
		if _first_person:
			_disc_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_disc_node)
	if disc_id != _disc_id or _disc_node.mesh == null:
		_disc_id = disc_id
		_disc_node.mesh = DiscMesh.mesh(disc_id)
	_disc_node.visible = on


# After the clip is sampled: the swing on top (torso, throwing arm) and the disc in the hand (D-117).
func _apply_throw(delta: float) -> void:
	if _throw_style == "":
		return
	if not _throw_hold:
		_throw_t = minf(1.0, _throw_t + delta / _throw_clip.seconds)
		if not _released and _throw_t >= _throw_clip.release:
			_released = true
			if _disc_node:
				_disc_node.visible = false  # let go
	ThrowPose.sample_into(_throw_clip, _throw_t, _sample)
	if _first_person:  # the chibi arm swings below the camera, so first person shows only the disc (D-120)
		_fp_disc(delta)
		if not _throw_hold and _throw_t >= 1.0:
			stop_throw()
		return
	var node_to_skel := _skeleton.global_transform.affine_inverse() * global_transform
	var skel_to_node := node_to_skel.affine_inverse()
	if advanced:  # the clip re-sampled every bone this frame, so the swing goes on top of a fresh pose
		var fp: Dictionary = DiscFlightRules.styles_fp()
		var tw := _sample.twist * (float(fp.get("twist_scale", 0.35)) if _first_person else 1.0)
		var ln := _sample.lean * (float(fp.get("lean_scale", 0.3)) if _first_person else 1.0)
		_ik.bend(_skeleton, node_to_skel.basis, tw, ln)
		var arm := _ik.arm_length(_skeleton) * skel_to_node.basis.get_scale().x
		var target := skel_to_node * _ik.shoulder(_skeleton) + _sample.hand * arm
		_ik.reach(_skeleton, node_to_skel * target, node_to_skel.basis * _sample.pole)
		throw_ik_error = (skel_to_node * _ik.hand_tip(_skeleton)).distance_to(target)
	if _disc_node and _disc_node.visible:
		var tip := skel_to_node * _ik.hand_tip(_skeleton)
		var up := _sample.disc * Vector3.UP
		var dir: Vector3 = _sample.travel * _throw_clip.disc_lead if not _throw_hold and _sample.travel.length() > 0.3 else Vector3.FORWARD
		dir = dir - up * dir.dot(up)
		if dir.length() > 0.001:
			_disc_dir = _disc_dir.slerp(dir.normalized(), clampf(delta * 18.0, 0.0, 1.0)).normalized()
		var flat := _disc_dir - up * _disc_dir.dot(up)
		_disc_node.position = tip + (flat.normalized() if flat.length() > 0.001 else Vector3.ZERO) * GRIP_M
		_disc_node.basis = _sample.disc
	if not _throw_hold and _throw_t >= 1.0:
		stop_throw()


# First person (D-120): the body is hidden and the disc follows the swing on screen - the sampled hand offset
# scaled down (styles "fp" disc_swing_m per arm length) around a point in front of the camera (disc_anchor_m).
func _fp_disc(delta: float) -> void:
	var fp: Dictionary = DiscFlightRules.styles_fp()
	var a: Array = fp.get("disc_anchor_m", [0.16, -0.06, -0.62])
	var at := Transform3D(_sample.disc, Vector3(float(a[0]), float(a[1]), float(a[2])) + _sample.hand * float(fp.get("disc_swing_m", 0.28)))
	if _model:
		_model.visible = _fp_arms != null
	if _fp_arms and advanced:  # D-213: your own hand on the rim, open once the disc has left it
		var out := _disc_node == null or not _disc_node.visible
		_fp_arms.open_right = move_toward(_fp_arms.open_right, 1.0 if out else 0.0, delta * 8.0) if out else 0.0
		_fp_arms.pose(delta, _skeleton.global_transform.affine_inverse() * global_transform, at, "disc_golden_ace", 1.0,
			Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "", 0.0)
	if _disc_node == null or not _disc_node.visible:
		return
	_disc_node.transform = at


# Call every frame (all peers). health = current HP (replicated).
func update(delta: float, attacking: bool, dead: bool, health: float, armed := false, crouched := false) -> void:
	if _player == null:
		return
	var pos := global_position
	if limp >= 1.0:  # D-214 F: a ragdoll has the skeleton
		_last_pos = pos
		if _plant:
			_plant.reset()
		_last_health = health
		advanced = false
		return
	var went := 0.0  # D-214 m over the ground this frame
	if _last_pos != Vector3.INF and delta > 0.0:
		var by := Vector2(pos.x - _last_pos.x, pos.z - _last_pos.z)
		if fight and fight._rise_t >= 0.0:
			by = Vector2.ZERO  # getting up slides the Body to where its owner stands: that is no walking
		went = minf(by.length(), 12.0 * delta)
		_speed = lerpf(_speed, went / delta, clampf(delta * 8.0, 0.0, 1.0))
		if went > 0.15 * delta:
			var b := global_basis
			_heading = lerp_angle(_heading, wrapf(atan2(-by.x, -by.y) - atan2(b.z.x, b.z.z), -PI, PI), 1.0 if _moving <= 0.05 else clampf(delta * 10.0, 0.0, 1.0))
	_last_pos = pos
	_moving = _moving + delta if _speed > 0.15 else 0.0
	_cruise = lerpf(_cruise, _speed, clampf(delta * (8.0 if _moving < 0.8 or absf(_speed - _cruise) > 0.6 * maxf(_cruise, 1.0) else 1.8), 0.0, 1.0))
	if health < _last_health - 0.01 and not dead:
		_hit_left = hit_clip_s
	_last_health = health
	_hit_left = maxf(_hit_left - delta, 0.0)
	_oneshot_left = maxf(_oneshot_left - delta, 0.0)
	if dead:
		_play("death", 1.0, false)
		stop_throw()
	elif _throw_style != "":
		_play(_stance(), 1.0, false)  # the swing goes on top (D-117)
	elif _oneshot_left > 0.0:
		_play(_oneshot_key, _oneshot_rate, armed)
	elif attacking:
		_play("attack", 1.0, armed)
	elif _hit_left > 0.0:
		_play("hit", 1.0, armed)
		if _hit_from > 0.0:  # D-214 F: the clip stands still for its first half second
			_player.seek(minf(_hit_from, _player.current_animation_length * 0.3))
			_hit_from = 0.0
	elif loco_key != "" and _def.clips.has(loco_key):  # D-209: the owner picks the locomotion clip (futsal bots)
		_play(loco_key, loco_speed, false)
	elif on_bike:
		_play("ride" if _def.clips.has("ride") else "idle", 1.0, false)
	elif riding:
		_play(_stance(), 1.0, armed)
	elif crouched and _def.clips.has("crouch"):
		_play("crouch", 1.0, false)
	elif _cruise > float(_def.run_above_speed) * stride_mult * (0.88 if _current == "run" else 1.0):
		_play("run", _speed / (float(_def.run_ref_speed) * stride_mult), armed)
	elif _def.clips.has("jog") and _cruise > float(_def.get("jog_above_speed", 2.0)) * stride_mult * (0.88 if _current in ["jog", "run"] else 1.0):  # D-207 walk / jog / run
		_play("jog", _speed / (float(_def.get("jog_ref_speed", 3.8)) * stride_mult), armed)
	elif _speed > 0.15:
		_play("walk", _speed / (float(_def.walk_ref_speed) * stride_mult), armed)
	else:
		_play("idle", idle_rate, armed)

	_accum += delta
	advanced = false
	var cam := get_viewport().get_camera_3d()
	var cam_d := cam.global_position.distance_to(pos) if cam != null else 0.0
	var far := cam_d > _far_m
	_near_hands = cam_d < WeaponHands.near_m()  # D-213
	_walk_on(went)
	_odd = not _odd
	var rest := _rest_period(cam, cam_d, pos)  # D-221 F nobody looks: the pose waits
	if rest > 0.0:
		if _accum < rest:
			return
		_accum = minf(_accum, 0.5)
	if _accum >= _far_period if far else (_odd or (cam_d < _half_m and _full_rate(cam_d))):
		var step := _accum  # D-214 F
		_advance(_accum)
		_accum = 0.0
		advanced = true
		for i in _hidden_bones:
			_skeleton.set_bone_pose_scale(i, Vector3.ONE * 0.001)
		_apply_proportions()
		if _fade:
			_fade.apply(_skeleton, step)
		if body_pose and fight:
			body_pose.set("arms_busy", fight._w)
			body_pose.set("free", fight._rise_t < 0.0 or fight._rise_t > fight._rise_s * 0.5)
		if fight:  # D-214 F
			fight.near = cam_d < float(ZombieGait.tuning().hit.bones_m)
			fight.apply(step)
		_apply_self_view()
		_turn_bone("lean", _parent_right(), lean_back)
		_turn_bone("arms", _parent_right(), -lean_back)  # the arms still hang straight down
		_turn_bone("head", Vector3.UP, head_turn)
		if body_pose:
			body_pose.apply(_skeleton, self, step, cam_d)
		_plant_feet(step, cam_d)
		if after_feet:
			after_feet.apply_feet(_skeleton, self, step)
	_apply_throw(delta)
	if climb_pose == null:
		_apply_gun(delta)
	elif advanced:  # D-219
		climb_pose.apply(self, _skeleton, _data.get("throw_rigs", []))
	_apply_ride()


# D-221 N: in a crowd only the bodies right in front of you are posed every tick, the rest every second one.
static var _full_at := -1
static var _full_n := 0
static var _full_was := 0

func _full_rate(cam_d: float) -> bool:
	if not fight:
		return true  # players, dancers, friends
	var now := Engine.get_physics_frames()
	if now != _full_at:
		_full_at = now
		_full_was = _full_n
		_full_n = 0
	_full_n += 1
	return _full_was <= 6 or cam_d < 5.0


# D-221 F seconds between two poses for a body nobody can see properly (0 = as usual): hidden, out of the picture (its shadow may still fall
# into it, so near ones keep moving a little), or very far away. Numbers: character_models.json "unseen".
func _rest_period(cam: Camera3D, cam_d: float, pos: Vector3) -> float:
	if _first_person or cam == null or _unseen.is_empty():
		return 0.0
	if cam_d > float(_unseen.asleep_m) or not is_visible_in_tree():
		return float(_unseen.asleep_s)
	if cam_d > float(_unseen.from_m) and -cam.global_basis.z.dot(pos - cam.global_position) < float(_unseen.edge_cos) * cam_d:
		return float(_unseen.near_s if cam_d < float(_unseen.shadow_m) else _unseen.far_s)
	return float(_unseen.dot_s) if cam_d > float(_unseen.dot_m) else 0.0


func _find_legs() -> void:
	_plant = null
	_stride = null
	_legs = [] if _skeleton == null or _first_person else FootPlant.legs_of(_skeleton, self)
	_legs_path = String(_model.get_path_to(_skeleton)) if not _legs.is_empty() else ""
	_fade = null
	if not _legs.is_empty():
		_fade = ClipFade.new()
		_fade.setup(_skeleton, _legs_path, _legs[0].pelvis)
	if FootPlant._t.is_empty():
		FootPlant.tuning(_data.foot_plant)


# D-214 the walk / jog / run in play as StrideClip reads it (null: any other clip, or legs it doesn't know).
func _read_stride() -> void:
	var was := _stride
	_stride = null
	var loco := loco_key != "" and _current == loco_key and loco_way != INF  # D-226
	if _legs.is_empty() or not (loco or (loco_key == "" and _current in GAITS)):  # the owner's own clip runs at the owner's rate
		return
	var a := _player.get_animation(str(_def.clips[_current]))
	var s := StrideClip.of(a, _skeleton, _legs, _to_node(), _legs_path, loco_way if loco else 0.0)
	if s.stride <= 0.01:
		return
	_stride = s
	var phase: float = s.start[_start_foot] if was == null else _way_phase(was) - was.down_l + s.down_l  # same foot down
	_player.seek(fposmod(phase, 1.0) * s.length)
	_way = s.way_at(phase)


func _way_phase(s: StrideClip) -> float:
	return s.phase_at(_way)


func _to_node() -> Transform3D:
	return global_transform.affine_inverse() * _skeleton.global_transform


# D-214 `went` metres over the ground: on through the clip by as much as its own feet would cover.
func _walk_on(went: float) -> void:
	stands_l = 1.0
	stands_r = 1.0
	if _stride == null:
		return
	var scl := maxf(global_basis.get_scale().y, 0.01)
	var st: Dictionary = _def.get("stride", _data.stride)
	var want := clampf(pow(maxf(_cruise / (_stride.speed() * scl), 0.05), float(st.warp_exp)), float(st.warp_min), float(st.warp_max))
	if loco_key != "":
		want = 1.0  # D-226 side-steps and backpedals keep the clip's own steps
	_warp = want if _way == 0.0 else lerpf(_warp, want, 0.08)
	_way = fposmod(_way + went / (scl * _warp), _stride.stride)
	var phase := _stride.phase_at(_way)
	stands_l = StrideClip.curve(_stride.stand_l, phase)
	stands_r = StrideClip.curve(_stride.stand_r, phase)


func _advance(delta: float) -> void:
	if _stride:
		var to := _stride.phase_at(_way) * _stride.length
		_player.speed_scale = 1.0
		_player.advance(maxf(fposmod(to - _player.current_animation_position + _stride.length * 0.25, _stride.length) - _stride.length * 0.25, 0.00001))
		return
	# A clip that ends would let go of the bones, and what is laid over them each frame would pile up: hold its last frame.
	var clip := _player.current_animation
	if _fade and clip != "" and _player.get_animation(clip).loop_mode == Animation.LOOP_NONE:
		var rate := maxf(_player.speed_scale, 0.01)
		delta = clampf(delta, 0.00001, maxf((_player.current_animation_length - 0.002 - _player.current_animation_position) / rate, 0.00001))
	_player.advance(delta)


# D-214 how fast this body gets over the ground right now against its mean speed, by its own steps (evens out to 1).
# surge: how much of that it shows.
func pace(surge := 1.0) -> float:
	return _stride.pulse(_stride.phase_at(_way), surge) if _stride and limp <= 0.0 else 1.0


# D-214 feet on the ground: not for clips that aren't about standing or walking, nor on a vehicle.
func _plant_feet(delta: float, cam_d: float) -> void:
	if _legs.is_empty() or not plant_feet or delta <= 0.0:
		return
	var stand := _current in PLANTED and not (_current == "idle" and _throw_style != "")
	var want := 0.0
	if (stand or _stride) and not riding and not on_bike and _hidden_bones.is_empty() and is_visible_in_tree() \
			and (_stride != null or _speed < 3.0):
		want = 1.0 - limp
	if _plant == null:
		if want <= 0.0 or cam_d > float(FootPlant._t.near_m):
			return
		_plant = FootPlant.new()
		_plant.setup(_skeleton, _legs, _to_node())
		_plant.stance = stance
		for i in 2:
			_plant.feet[i].lift = foot_lift[i]
			_plant.feet[i].splay = foot_splay[i]
	if want > 0.0:
		want *= _plant.share(cam_d)
	var loose := fight != null and ((fight.striking != "" and fight._legs > 0.5) or _hit_left > 0.0)  # a swing, a bite, a stagger: the clip's own steps
	if fight and fight._rise_t >= 0.0:  # getting up: the ground from the moment it is nearly on its feet
		loose = true
		if fight._rise_t < fight._rise_s * 0.7:
			want = 0.0
	if want <= 0.0 and _plant.weight <= 0.0:
		_plant.reset()
		return
	# The frame the feet live in: this node without its lean and dip.
	var up := get_parent() as Node3D
	var base := global_transform
	if up:
		base = up.global_transform * Transform3D(Basis(Vector3.UP, rotation.y).scaled(scale), Vector3(position.x, 0.0, position.z))
	_plant.apply(_skeleton, base, delta, stands_l if _stride else -1.0, stands_r, _warp, _heading if loco_key == "" else 0.0, want, loose)


# D-211: shrinks / restores the self-view bones after the clip has posed them (clips carry no scale keys, so a bone
# shown again is set back to its proportion scale once).
func _apply_self_view() -> void:
	if _skeleton == null or (_self_shown == "" and not hide_head and not hide_arms):
		return
	_find_self_bones()
	var want := ("h" if hide_head else "") + ("a" if hide_arms else "")
	if want != _self_shown:
		for group: String in ["head", "arms"]:
			for i: int in _self_bones[group]:
				_skeleton.set_bone_pose_scale(i, Vector3.ONE)
		_apply_proportions()
		_self_shown = want
	for group: String in ["head", "arms"]:
		if (group == "head" and hide_head) or (group == "arms" and hide_arms):
			for i: int in _self_bones[group]:
				_skeleton.set_bone_pose_scale(i, Vector3.ONE * 0.001)


func _find_self_bones() -> void:
	if not _self_bones.is_empty():
		return
	var sv: Dictionary = _data.get("self_view", {})
	for group: String in ["head", "arms", "lean"]:
		var ids: Array = []
		for bn: String in sv.get(group, []):
			var i := ArmIK.bone(_skeleton, bn)
			if i >= 0 and not ids.has(i):
				ids.append(i)
		_self_bones[group] = ids


func _parent_right() -> Vector3:
	var p := get_parent() as Node3D
	return p.global_basis.x.normalized() if p else Vector3.RIGHT


# D-211: turns the group's bones by `angle` about a world axis, on top of what the clip posed this advance.
func _turn_bone(group: String, axis: Vector3, angle: float) -> void:
	if _skeleton == null or absf(angle) < 0.001:
		return
	_find_self_bones()
	var turn := Basis((_skeleton.global_basis.orthonormalized().inverse() * axis).normalized(), angle)
	for i: int in _self_bones[group]:
		var parent := _skeleton.get_bone_parent(i)
		var pb := _skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
		var own := pb * Basis(_skeleton.get_bone_pose_rotation(i))
		_skeleton.set_bone_pose_rotation(i, (pb.inverse() * turn * own).get_rotation_quaternion())


func _apply_ride() -> void:
	if ride_pose == null or not on_bike or not advanced or _skeleton == null or _first_person:
		return
	ride_pose.apply(self, _model, _skeleton, _data.get("throw_rigs", []))
	ride_error = ride_pose.error


# D-223 off the bike: the model stands on its node again.
func clear_ride_pose() -> void:
	ride_pose = null
	if _model and not _first_person:
		_model.position = Vector3.ZERO


# After the clip is sampled (D-123): the held weapon moved by the playing clips about the right-hand grip, the right
# hand on the grip and the left on the support point (or free).
func _apply_gun(delta: float) -> void:
	if _act != "":
		_act_t += delta / _act_s
		if _act_t >= 1.0:
			var was := _act
			_act = ""
			if was == "reload" and gun_parts and not _first_person:  # D-213 parts
				gun_parts.attach(_held.get_instance(), false)
			if was == "holster" and _switching:
				_switching = false
				_show_gun(_next_mesh, _next_id)
	_kick_t = minf(_kick_t + delta / _kick_s, 1.0)
	if _first_person and _model:  # first person: the arms come up while a weapon is held so it is in view
		var on := _held != null and _held.visible and _throw_style == ""
		_model.position = _fp_base + (Vector3(0.0, float(GunPose.data().get("fp_lift_m", 0.0)),
			-float(GunPose.data().get("fp_forward_m", 0.0))) if on else Vector3.ZERO)
		if _throw_style == "":  # D-127: the cartoon arms dwarf a real-size weapon - first person shows the weapon alone
			_model.visible = not (on and _real_mesh != null)
		if _fp_arms and _throw_style == "":  # D-213 your own arms: shown with a weapon and for fists
			_model.visible = on or fp_fists_on
			if fp_fists_on and not on and advanced:
				_fp_arms.pose_fists(_skeleton.global_transform.affine_inverse() * global_transform, fp_fist_r, fp_fist_l)
	var arms_hidden := _first_person and _real_mesh != null
	if _held == null or not _held.visible or _throw_style != "" or not advanced:
		return
	var node_to_skel := _skeleton.global_transform.affine_inverse() * global_transform
	var skel_to_node := node_to_skel.affine_inverse()
	if _held_att:
		_held_att.on_skeleton_update()  # the clip pose of this frame, before any IK
	var w_clip := global_transform.affine_inverse() * _held_src.global_transform
	if not _axes_ready:
		_find_axes(w_clip, skel_to_node * (_ik_l if _held_left else _ik).hand_tip(_skeleton))
	if _real_mesh:
		w_clip = w_clip * _real_fit
	var off := Vector3.ZERO
	var rot := Vector3.ZERO
	var left := 0.0
	var twist := 0.0
	if _act != "":
		GunPose.sample_into(_act_clip, _act_t, _gs)
		off = _gs.off
		rot = _gs.rot
		left = _gs.left
		twist = _gs.twist
	if _kick_t < 1.0 and _kick_clip:
		GunPose.sample_into(_kick_clip, _kick_t, _ks)
		var ks := float(_gun_def.get("kick_scale", 1.0)) * (float(GunPose.data().get("fp_kick_scale", 0.5)) if _first_person else 1.0)
		off += _ks.off * ks
		rot += _ks.rot * ks
		left = maxf(left, _ks.left)
	var left_at := _gs.left_at if _act != "" else Vector3.ZERO  # D-213 parts
	var right_at := Vector3.ZERO
	left = maxf(left, fp_left)  # D-213
	var w_base := w_clip
	var hold: Variant = _gun_def.get("fp_hold" if _first_person else "hold")
	if _first_person and fp_place_on:  # D-199: the Viewmodel's hip / aim-down-sights pose
		var scl := w_clip.basis.get_scale()
		_sight_local = _sight_point(scl.x)
		var bp := fp_place.basis * Basis(_side_ax, _up_ax, -_barrel_ax).transposed() * Basis.from_scale(scl)
		w_base = Transform3D(bp, fp_place.origin - bp * _sight_local)
	elif hold is Array:  # a set hold: grip at [x, y, z] arm lengths from the right shoulder, barrel ahead + pitch / yaw
		var h: Array = hold
		var sh := skel_to_node * _ik.shoulder(_skeleton)
		var arm := _ik.arm_length(_skeleton) * skel_to_node.basis.get_scale().x
		var canon := Basis(_side_ax, _up_ax, -_barrel_ax).transposed()
		var b := Basis.from_euler(Vector3(deg_to_rad(float(h[3])), deg_to_rad(float(h[4])), 0.0)) * canon \
			* Basis.from_scale(w_clip.basis.get_scale())
		var g := sh + Vector3(float(h[0]), float(h[1]), float(h[2])) * arm
		w_base = Transform3D(b, g - b * _grip_local)
	var g0 := w_base * _grip_local
	var r := Basis.from_euler(rot * (PI / 180.0))
	var wd := Transform3D(Basis(Vector3.UP, deg_to_rad(twist)), Vector3.ZERO) * Transform3D(r, g0 + off) \
		* Transform3D(Basis.IDENTITY, -g0) * w_base
	if twist != 0.0:
		_ik.bend(_skeleton, node_to_skel.basis, deg_to_rad(twist), 0.0)
	# Keep both grips within reach: pull the weapon in toward a shoulder it would leave the hand short of.
	var d := GunPose.data()
	var sup: Variant = _gun_def.get("support")
	var box := _held.get_aabb()
	var sup_local := Vector3.ZERO
	if sup is Array:
		var a: Array = sup
		sup_local = box.get_center() + _barrel_ax * (float(a[0]) - 0.5) * absf(box.size.dot(_barrel_ax)) \
			+ _up_ax * float(a[1]) * absf(box.size.dot(_up_ax)) + _side_ax * float(a[2]) * absf(box.size.dot(_side_ax))
	if gun_parts:  # D-213 parts: moves them and says where the hands go
		hand_sample.left = left
		hand_sample.left_at = left_at
		hand_sample.right_at = Vector3.ZERO
		hand_sample.left_grab = ""
		hand_sample.right_grab = ""
		gun_parts.pose(delta, _act_clip if _act != "" else null, _act_t, _kick_clip, _kick_t, sup_local, hand_sample)
		left = hand_sample.left
		left_at = hand_sample.left_at
		right_at = hand_sample.right_at
	var scale_k := skel_to_node.basis.get_scale().x
	var sh_r := skel_to_node * _ik.shoulder(_skeleton)
	var sh_l := skel_to_node * _ik_l.shoulder(_skeleton)
	var reach_r := _ik.arm_length(_skeleton) * scale_k * 0.96
	var reach_l := _ik_l.arm_length(_skeleton) * scale_k * 0.96
	for k in 0 if arms_hidden else 2:
		var gr := wd * _grip_local
		if gr.distance_to(sh_r) > reach_r:
			wd.origin += sh_r + (gr - sh_r).normalized() * reach_r - gr
		if sup is Array and left < 0.5:
			var sp := wd * (sup_local + left_at)  # D-213 parts
			if sp.distance_to(sh_l) > reach_l:
				wd.origin += (sh_l + (sp - sh_l).normalized() * reach_l - sp) * (1.0 - left * 2.0)
	_held.transform = wd
	if _fp_arms and _real_mesh:  # D-213: your own hands on it
		_fp_arms.open_right = 0.0
		_fp_arms.pose(delta, node_to_skel, wd, _gun_id, left, sup_local, left_at, right_at,
			hand_sample.left_grab if gun_parts else "", hand_sample.right_grab if gun_parts else "", gun_parts.trigger if gun_parts else 0.0)
	if arms_hidden:  # no hands on screen to place
		grip_error_r = 0.0
		grip_error_l = 0.0
		return
	var target_r := wd * (_grip_local + right_at)  # D-213 parts: + right_at / left_at
	if _near_hands and _real_mesh:  # D-213: fingers and wrists on the weapon
		if _body_hands == null:
			_body_hands = WeaponHands.find(_skeleton)
		if _body_hands.valid and _body_hands.place(_skeleton, node_to_skel, wd, _gun_id, _ik, _ik_l,
				node_to_skel.basis * GunPose._v3(d.get("pole_right", [0.8, -1, 0.5])),
				node_to_skel.basis * GunPose._v3(d.get("pole_left", [-0.8, -1, 0.5])), left if sup is Array else 1.0, left_at, right_at,
				skel_to_node * _ik_l.shoulder(_skeleton) + GunPose._v3(d.get("left_rest", [0, -0.9, -0.1])) * _ik_l.arm_length(_skeleton) * scale_k):
			grip_error_r = 0.0
			grip_error_l = 0.0
			return
	_ik.reach(_skeleton, node_to_skel * target_r, node_to_skel.basis * GunPose._v3(d.get("pole_right", [0.8, -1, 0.5])))
	grip_error_r = (skel_to_node * _ik.hand_tip(_skeleton)).distance_to(target_r)
	var arm_l := _ik_l.arm_length(_skeleton) * scale_k
	var free := skel_to_node * _ik_l.shoulder(_skeleton) + GunPose._v3(d.get("left_rest", [0, -0.9, -0.1])) * arm_l
	var target_l := free
	if sup is Array:
		target_l = (wd * (sup_local + left_at)).lerp(free, clampf(left, 0.0, 1.0))
	_ik_l.reach(_skeleton, node_to_skel * target_l, node_to_skel.basis * GunPose._v3(d.get("pole_left", [-0.8, -1, 0.5])))
	grip_error_l = (skel_to_node * _ik_l.hand_tip(_skeleton)).distance_to(target_l) if sup is Array and left < 0.01 else 0.0
	if gun_debug_on:
		gun_debug = "shR %s shL %s armR %.3f armL %.3f grip %s sup %s shL->sup %.3f len %.3f tipL %s" % [
			skel_to_node * _ik.shoulder(_skeleton), skel_to_node * _ik_l.shoulder(_skeleton), _ik.arm_length(_skeleton) * skel_to_node.basis.get_scale().x,
			arm_l, target_r, target_l, (skel_to_node * _ik_l.shoulder(_skeleton)).distance_to(target_l),
			absf(_held_src.get_aabb().size.dot(_barrel_ax)) * w_clip.basis.get_scale().x, skel_to_node * _ik_l.hand_tip(_skeleton)]
		gun_debug += " | muzzle dir %s up dir %s" % [(wd.basis * _barrel_ax).normalized(), (wd.basis * _up_ax).normalized()]
		gun_debug += " | bone %d %s src %s wclip %s bar %s up %s scale %s box %s path %s" % [_held_bone,
			_skeleton.get_bone_name(_held_bone) if _held_bone >= 0 else "-", global_transform.affine_inverse() * _held_src.global_position,
			w_clip.origin, _barrel_ax, _up_ax, w_clip.basis.get_scale(), _held_src.get_aabb(), _skeleton.get_path_to(_held_src)]


# D-199: the held weapon's sight point in its own space: centred across, fp_sight.y above its top, fp_sight.x ahead of
# the grip along the barrel (`scl` = the weapon's scale, so the metres stay metres).
func _sight_point(scl: float) -> Vector3:
	var box := _held.get_aabb()
	var top := -INF
	for i in 8:
		top = maxf(top, box.get_endpoint(i).dot(_up_ax))
	var k := 1.0 / maxf(scl, 0.0001)
	return _side_ax * box.get_center().dot(_side_ax) + _up_ax * (top + fp_sight.y * k) \
		+ _barrel_ax * (_grip_local.dot(_barrel_ax) + fp_sight.x * k)


# D-213: from the sight point to the right-hand grip in fp_place's axes (x right, y up, z back), metres.
func fp_grip_offset() -> Vector3:
	if _held == null or not _axes_ready:
		return Vector3.ZERO
	var d := (_grip_local - _sight_local) * _held.transform.basis.get_scale().x
	return Vector3(d.dot(_side_ax), d.dot(_up_ax), -d.dot(_barrel_ax))


# D-199: where the held weapon's sight point is now (global), INF with nothing in hand (tests).
func fp_sight_global() -> Vector3:
	if _held == null or not _held.visible or not _axes_ready:
		return Vector3.INF
	return _held.global_transform * _sight_local


# The weapon's own axes: barrel = its longest side, toward the end farther from the hand (muzzle / blade); up = the
# mesh's "up" from weapon_anims.json "meshes", else the other side pointing most up in the clip's hold; the grip is
# the mesh's "grip" point there, else where the clip has the hand.
func _find_axes(w_clip: Transform3D, hand: Vector3) -> void:
	var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var box := _held_src.get_aabb()
	var m: Dictionary = GunPose.data().get("meshes", {}).get(_gun_mesh, {})
	_grip_local = GunPose._v3(m.grip) if m.has("grip") else w_clip.affine_inverse() * hand
	var bi := 0
	for i in 3:
		if absf(box.size.dot(axes[i])) > absf(box.size.dot(axes[bi])):
			bi = i
	var lo := box.position.dot(axes[bi])  # the muzzle / blade is the end farther from the hand
	var hi := (box.position + box.size).dot(axes[bi])
	var g := _grip_local.dot(axes[bi])
	_barrel_ax = axes[bi] * (1.0 if hi - g >= g - lo else -1.0)
	if m.has("up"):
		_up_ax = GunPose._v3(m.up)
	else:
		var best := -1.0
		var ui := (bi + 1) % 3
		for i in 3:
			if i == bi:
				continue
			var v := (w_clip.basis * axes[i]).normalized()
			if absf(v.dot(Vector3.UP)) > best:
				best = absf(v.dot(Vector3.UP))
				ui = i
		_up_ax = axes[ui] * signf((w_clip.basis * axes[ui]).dot(Vector3.UP) + 0.0001)
	_side_ax = _barrel_ax.cross(_up_ax).normalized()
	if _real_mesh:  # D-127: the realistic model on the kit mesh's grip and axes, at its real size
		_real_fit = Transform3D(Basis(_side_ax, _up_ax, -_barrel_ax) * Basis.from_scale(Vector3.ONE / w_clip.basis.get_scale()),
			_grip_local)
		_grip_local = Vector3.ZERO
		_barrel_ax = Vector3.FORWARD
		_up_ax = Vector3.UP
		_side_ax = Vector3.RIGHT
	_axes_ready = true


# Shrinks these bones (names without the "mixamorig_" prefix, e.g. "LeftUpLeg") to nothing every frame.
func hide_bones(names: Array) -> void:
	if _skeleton == null:
		return
	for i in _skeleton.get_bone_count():
		if MixamoRetarget.strip(_skeleton.get_bone_name(i)) in names and not _hidden_bones.has(i):
			_hidden_bones.append(i)


# Undoes hide_bones() (a pooled body that's no longer a crawler).
func unhide_bones() -> void:
	for i in _hidden_bones:
		_skeleton.set_bone_pose_scale(i, Vector3.ONE)
	_hidden_bones.clear()


func skeleton() -> Skeleton3D:
	return _skeleton


# D-214 F: a big hit: the "hit" clip from where it really reacts, for this long.
func stagger(seconds: float, from_s: float) -> void:
	_hit_left = seconds
	_hit_from = from_s
	if _current == "hit":
		_current = ""


# D-214 F: back on its feet after a ragdoll (a reused body): the clips take the skeleton again.
func rouse() -> void:
	limp = 0.0
	_hit_left = 0.0
	_oneshot_left = 0.0
	_last_pos = Vector3.INF
	_last_health = INF
	if _skeleton:
		_skeleton.reset_bone_poses()
	if fight:
		fight.reset()
	if _player:
		_current = ""
		_play("idle", 1.0, false)


# Length in seconds of clip `key` on this model (0 when it has none).
func clip_length(key: String) -> float:
	var clip := str(_def.get("clips", {}).get(clip_remap.get(key, key), ""))
	return _player.get_animation(clip).length if _player and _player.has_animation(clip) else 0.0


func _play(key: String, speed: float, armed: bool) -> void:
	if clip_remap.has(key) and _def.clips.has(clip_remap[key]):
		key = str(clip_remap[key])
	var k := key + "_gun" if armed and _def.clips.has(key + "_gun") else key
	if k == "idle" and _def.clips.has("idle_b"):  # D-212 people standing around: either way round, each at its own point
		k = _current if _current in IDLES else IDLES.filter(func(i: String) -> bool: return _def.clips.has(i)).pick_random()
	var clip := str(_def.clips.get(k, ""))
	if not _player.has_animation(clip):
		return
	if _current != k or _stride == null:
		_player.speed_scale = clampf(speed, 0.3, 2.5)
	if _current == k:
		return
	var step := -1.0  # D-212 walk <-> jog <-> run carry on with the same foot
	if _current in GAITS and k in GAITS and _player.current_animation_length > 0.0:
		step = _player.current_animation_position / _player.current_animation_length
	elif k in IDLES:
		step = randf()
	if _fade:
		var was := _player.current_animation
		if was != "" and _player.has_animation(was) and limp <= 0.0:
			_fade.start(_player.get_animation(was), _player.current_animation_position, fade_s if fade_s > 0.0 else _blend * (1.5 if body_pose else 1.0))
		fade_s = 0.0
	_current = k
	_player.play(clip, 0.0 if _fade else _blend)
	if step < 0.0 and _player.get_animation(clip).loop_mode == Animation.LOOP_NONE:
		_player.seek(_oneshot_from if k == _oneshot_key and _oneshot_left > 0.0 else 0.0)  # an ended one-shot stays on its last frame (_advance): from the top again
	if step >= 0.0:
		_player.seek(step * _player.current_animation_length)
	_read_stride()


# D-212: the feet-apart ready stance (longboard, disc throws) where the model has one besides its relaxed idle.
func _stance() -> String:
	return "stance" if _def.clips.has("stance") else "idle"


# D-209: a clip that walks off (Mixamo root motion in the hips) kept in place, so a looping jog doesn't drift and snap
# back. D-212: only the steady travel from first to last key is taken out - the hips keep swaying over the planted
# foot (and a planted foot slides back at one speed instead of surging).
static func _flatten_root(a: Animation) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D or a.track_get_key_count(t) == 0:
			continue
		var travel: Vector3 = a.track_get_key_value(t, a.track_get_key_count(t) - 1) - a.track_get_key_value(t, 0)
		for k in a.track_get_key_count(t):
			var v: Vector3 = a.track_get_key_value(t, k)
			var gone := travel * (a.track_get_key_time(t, k) / maxf(a.length, 0.001))
			a.track_set_key_value(t, k, Vector3(v.x - gone.x, v.y, v.z - gone.z))


# D-226 "in_place": "whole": only the hips' height is left, the owner moves the body (tackles, falls, a kick at a run). Which of the track's numbers is the
# height the skeleton's rest pose tells (this rig's hips stand along their own x).
static func _nail_root(a: Animation, skel: Skeleton3D) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		var b := skel.find_bone(str(a.track_get_path(t)).get_slice(":", 1))
		if b < 0:
			continue
		var rest := skel.get_bone_rest(b).origin
		var up := rest.abs().max_axis_index()
		for k in a.track_get_key_count(t):
			var v: Vector3 = a.track_get_key_value(t, k)
			var out := rest
			out[up] = v[up]
			a.track_set_key_value(t, k, out)


func _bounds(node: Node) -> AABB:
	var out := AABB()
	var first := true
	for mi: Node in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if (m.skin == null and (_def.has("weapons_by_slot") or m.has_meta("gear"))) or m.has_meta("no_bounds"):
			continue  # weapons laid out beside the body (and gear, hair parts) would skew the height
		var box := _local_xform(m, node) * m.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


func _local_xform(n: Node, root: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	while n != root and n is Node3D:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


# The body's skin material from _def.skin_texture (+ skin_look); the source material is kept on the mesh so a
# restyle starts from it again.
func _apply_skin(model: Node3D) -> void:
	var skin_re := RegEx.create_from_string(str(_def.get("skin_mesh_re", ".")))
	var tex := LookFiles.fetch(str(_def.skin_texture)) as Texture2D
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if tex and mi.mesh and skin_re.search(str(mi.name)):
			if not mi.has_meta("skin_src"):
				mi.set_meta("skin_src", mi.get_active_material(0))
			var sm := mi.get_meta("skin_src") as BaseMaterial3D
			if sm:
				sm = sm.duplicate() as BaseMaterial3D
				sm.albedo_texture = tex
				var sl: Dictionary = _def.get("skin_look", {})  # D-168
				if not sl.is_empty():
					sm.roughness = float(sl.get("roughness", sm.roughness))
					sm.metallic_specular = float(sl.get("specular", sm.metallic_specular))
					if float(sl.get("sss", 0.0)) > 0.0:  # D-170 light through skin (all tiers, user's call)
						sm.subsurf_scatter_enabled = true
						sm.subsurf_scatter_strength = float(sl.sss)
						sm.subsurf_scatter_skin_mode = true
				if sl.has("pore_tile"):  # D-170 pores + creases, shared shader material
					mi.set_surface_override_material(0, SurfaceDetail.skin(tex, sm.albedo_color, sl))
				else:
					mi.set_surface_override_material(0, sm)


# Hair parts (MakeHuman hair copied onto the skeleton, fitted to this head, tinted). Nodes are marked "slot" so a
# restyle can swap them; the source meshes are read once per file.
func _build_parts(skel: Skeleton3D, model: Node3D) -> void:
	for part: Dictionary in _def.get("parts", []):
		if skel == null:
			break
		var key := str(part.from) + "|" + str(part.get("mesh_re", "."))
		if not _part_src.has(key):
			var pscene := LookFiles.fetch(str(part.from)) as PackedScene
			if pscene == null:
				continue
			var pinst := pscene.instantiate()
			var pre := RegEx.create_from_string(str(part.get("mesh_re", ".")))
			var srcs: Array = []
			for pm: MeshInstance3D in pinst.find_children("*", "MeshInstance3D", true, false):
				if pre.search(str(pm.name)):
					srcs.append(pm.duplicate())  # a detached copy: mesh, skin, materials
			pinst.free()
			_part_src[key] = srcs
		for pm: MeshInstance3D in _part_src[key]:
			var pc := pm.duplicate() as MeshInstance3D
			skel.add_child(pc)
			pc.skeleton = NodePath("..")
			pc.set_meta("no_bounds", true)
			pc.set_meta("slot", true)
			pc.layers = 2048
			if part.has("skull") and _head_map != null:
				var src_mesh: Mesh = pm.mesh
				if _def.get("fix_normals", false) and pm.mesh is ArrayMesh:
					src_mesh = _fixed_normals(pm.mesh as ArrayMesh)
				pc.mesh = CharacterFit.fit_hair(pm, src_mesh, part.skull, _head_map, skel, _def.get("hair_press", {}),
					_body_map)[0]
			if part.has("tint"):
				var pt: Array = part.tint
				var src_m := pm.get_active_material(0) as BaseMaterial3D
				var hm := ShaderMaterial.new()
				hm.shader = HAIR_SHADER
				if src_m:
					hm.set_shader_parameter("albedo_tex", src_m.albedo_texture)
					hm.set_shader_parameter("normal_tex", src_m.normal_texture)
					hm.set_shader_parameter("has_normal", src_m.normal_texture != null)
				hm.set_shader_parameter("tint", Color(pt[0], pt[1], pt[2]))
				pc.material_override = hm


# Fitted hats / goggles / hair cards (D-169 / D-170), marked "slot" for restyles.
func _build_wear(skel: Skeleton3D, _model_node: Node3D) -> void:
	var head_map := _head_map
	var body_map := _body_map
	for w: Dictionary in _def.get("wear", []):  # D-169 fitted hats / goggles / packs (built in the bone's own space)
		var wb := ArmIK.bone(skel, str(w.get("bone", "Head"))) if skel else -1
		var wm: ArrayMesh = null
		if wb >= 0 and w.has("glb"):  # D-170 a downloaded hat / goggles / hair fitted to this head
			var wc: Array = w.get("color", [1.0, 1.0, 1.0])
			wm = WearImport.fit(w, head_map, Color(wc[0], wc[1], wc[2]))
		elif wb >= 0:
			wm = CharacterFit.wear(w, head_map, body_map)
		if wm == null:
			continue
		var watt := BoneAttachment3D.new()
		watt.bone_name = skel.get_bone_name(wb)
		skel.add_child(watt)
		var wmi := MeshInstance3D.new()
		wmi.mesh = wm
		wmi.set_meta("gear", true)
		var tc: Array = w.get("color", [])
		if tc.size() >= 3:  # the fitted shape is shared across colours; the colour goes on here
			for si in wm.get_surface_count():
				var tm := _retint(wm.surface_get_material(si), Color(tc[0], tc[1], tc[2]))
				if tm != wm.surface_get_material(si):
					wmi.set_surface_override_material(si, tm)
		if w.has("fit"):  # session 12-11: appearance.json wear_fit - offset / turn / scale in the bone's space
			var wf: Dictionary = w.fit
			var r: Array = wf.get("rot_deg", [0, 0, 0])
			var o: Array = wf.get("offset_m", [0, 0, 0])
			wmi.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(r[0]), deg_to_rad(r[1]), deg_to_rad(r[2])))
				.scaled(Vector3.ONE * float(wf.get("scale", 1.0))), Vector3(o[0], o[1], o[2]))
		watt.add_child(wmi)
		watt.set_meta("slot", true)
		wmi.layers = 2048


# A wear surface's material in another colour (cached): CharacterFit kinds come from CharacterFit.material, hair
# cards and tinted GLB parts get a recoloured copy. Untintable materials come back as they are.
static func _retint(m: Material, c: Color) -> Material:
	if m == null:
		return m
	if m.has_meta("wear_kind"):
		return CharacterFit.material(str(m.get_meta("wear_kind")), c)
	if not (m.has_meta("wear_hair") or m.has_meta("wear_tint")):
		return m
	var key := "%d|%s" % [m.get_instance_id(), c.to_html()]
	if _tinted.has(key):
		return _tinted[key]
	var out := m.duplicate() as Material
	if m.has_meta("wear_hair"):
		(out as ShaderMaterial).set_shader_parameter("tint", Color(c.r, c.g, c.b))
	else:
		var bm := out as BaseMaterial3D
		bm.albedo_color = Color(c.r, c.g, c.b, bm.albedo_color.a)
	_tinted[key] = out
	return out


# keep_models (creator): the kept bodies other than the one shown, for warm_fits.
func kept_models() -> Array:
	var out: Array = []
	for sig: String in _models:
		var m: Node3D = _models[sig]
		if m != _model and is_instance_valid(m):
			out.append(m)
	return out


# Creator warm-up (worker thread, session 12-11): computes the hair / hat / extra fits for a kept, detached body
# (never the one being drawn) so the first press of each option is a cache hit. Pure fits only; locks per fit.
static func warm_fits(model: Node3D, dresses: Array) -> void:
	var d0: Dictionary = model.get_meta("def")
	var maps: Array = model.get_meta("maps")
	var head: CharacterFit.HeadMap = maps[0]
	var body: CharacterFit.BodyMap = maps[1]
	var skels := model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty() or head == null:
		return
	var skel: Skeleton3D = skels[0]
	for d: Dictionary in dresses:
		for part: Dictionary in d.get("parts", []):
			var key := str(part.from) + "|" + str(part.get("mesh_re", "."))
			if not _part_src.has(key) or not part.has("skull"):
				continue
			for pm: MeshInstance3D in _part_src[key]:
				CharacterFit.mutex.lock()
				var src_mesh: Mesh = pm.mesh
				if d0.get("fix_normals", false) and pm.mesh is ArrayMesh:
					src_mesh = _fixed_normals(pm.mesh as ArrayMesh)
				CharacterFit.fit_hair(pm, src_mesh, part.skull, head, skel, d.get("hair_press", {}), body)
				CharacterFit.mutex.unlock()
		for w: Dictionary in d.get("wear", []):
			CharacterFit.mutex.lock()
			if w.has("glb"):
				WearImport.fit(w, head, Color.WHITE)
			else:
				CharacterFit.wear(w, head, body)
			CharacterFit.mutex.unlock()


# The hair part sources for these dresses, read now (main thread) so warm_fits can use them.
func load_parts(dresses: Array) -> void:
	for d: Dictionary in dresses:
		for part: Dictionary in d.get("parts", []):
			var key := str(part.from) + "|" + str(part.get("mesh_re", "."))
			if _part_src.has(key):
				continue
			var pscene := LookFiles.fetch(str(part.from)) as PackedScene
			if pscene == null:
				continue
			var pinst := pscene.instantiate()
			var pre := RegEx.create_from_string(str(part.get("mesh_re", ".")))
			var srcs: Array = []
			for pm: MeshInstance3D in pinst.find_children("*", "MeshInstance3D", true, false):
				if pre.search(str(pm.name)):
					srcs.append(pm.duplicate())
			pinst.free()
			_part_src[key] = srcs
