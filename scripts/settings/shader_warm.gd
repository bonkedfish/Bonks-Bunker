# ShaderWarm - D-221 F: builds the graphics pipelines of the whole game behind a black screen with a counting bar, once at the start, instead of in the middle
# of a ride: scenes/warm/*.scn (a file per shader: one triangle for every vertex layout it is used with, from tools/shaders/collect_shaders) come into a tiny world with a
# lamp, a flashlight, a probe and SSAO. A first start has to do real work here, later ones find the driver's cache.
# D-227, one kind of work after the other (mixed, a shader waited behind hundreds of pipelines: 18-23 s for 174 shaders, single frames of 1.2 to 5.7 s):
#   READ   the files and their shaders, on the main thread, as many a frame as fit in FRAME_MS. Nothing is in the world yet, so nobody asks for pipelines.
#   BUILD  everything goes into the world on a layer the camera does not see: the renderer builds the pipelines on its own threads and the picture keeps moving.
#          Over when no new one was counted for CALM_MS (or after PATIENCE_MS).
#   DRAW   a few a frame are drawn once; now nothing has to be waited for.
# Not on threads: making shaders beside the main thread ended in an access violation on a real card (FAILED.md, D-227).
# Added by the Graphics autoload in the exported game only (tests run without; environment variable BONKS_WARM=1 turns it on there too). Boot can wait on Graphics.warming().
# Static helpers build the scene's nodes. Depends on: FeatureWarm, FirstStart (compiled). Check: tests/warm_start_probe.tscn, tests/warm_probe.tscn.
class_name ShaderWarm
extends CanvasLayer

const DIR := "res://scenes/warm"
const FRAME_MS := 40.0
const ADD_MS := 12.0
const CALM_MS := 500
const PATIENCE_MS := 90000
const DRAWN_AT_ONCE := 8
const UNSEEN := 1 << 18     # render layer 19: nothing else is on it
const PER_FILE := 14.0      # pipelines a file makes, for the bar
const TAIL := 3  # frames after the last one
enum { READ, BUILD, DRAW, DONE }

static var _kept: Array[Material] = []  # a shader nobody uses is thrown out again, and loading one costs 70-100 ms in the middle of a ride

static var timing := false      # probe: fill times with [ms, ms of it reading the file, file, shader]
static var times: Array = []
var stage := READ
var _world: SubViewport
var _files := PackedStringArray()
var _file := 0
var _nodes: Array[Node] = []   # of all files, not drawn yet
var _added := 0
var _drawn := 0
var _built_from := 0           # pipelines there were before BUILD
var _built := 0
var _news_ms := 0              # when the last new one was counted
var _build_ms := 0
var _last := 0
var _tail := TAIL
var _t0 := 0
var _worst := 0.0
var _took := PackedFloat32Array([0, 0, 0])   # seconds each stage took
var _bar := ColorRect.new()
var _text := Label.new()


static func wanted() -> bool:
	return DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty() and not files().is_empty() \
		and (OS.has_feature("template") or OS.get_environment("BONKS_WARM") == "1")


static func files() -> PackedStringArray:
	var out := PackedStringArray()
	for f in ResourceLoader.list_directory(DIR):
		if f.ends_with(".scn"):
			out.append(DIR + "/" + f)
	out.sort()
	return out


func _ready() -> void:
	layer = 120
	process_mode = PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.add_theme_font_size_override("font_size", 20)
	_text.add_theme_color_override("font_color", Color(0.86, 0.9, 0.82))
	_text.text = "Preparing graphics"
	add_child(_text)
	_bar.color = Color(0.86, 0.9, 0.82, 0.8)
	_bar.set_anchors_preset(Control.PRESET_CENTER)
	_bar.offset_top = 2
	_bar.offset_bottom = 5
	_bar.offset_left = -200
	_bar.offset_right = -200
	add_child(_bar)
	_world = FeatureWarm.world(Graphics.values(), get_tree().root)
	for c in _world.get_children():
		if c is Camera3D:
			(c as Camera3D).cull_mask = 0xFFFFF & ~UNSEEN
		elif c is Light3D:
			(c as Light3D).shadow_caster_mask = 0xFFFFFFFF & ~UNSEEN
	add_child(_world)
	_files = files()
	_last = Time.get_ticks_usec()
	_t0 = _last


# One file: its shader is made now (asking a material for its RID does it), its nodes wait.
func _read() -> void:
	var t := Time.get_ticks_usec()
	var scene := (load(_files[_file]) as PackedScene).instantiate()
	var file_ms := (Time.get_ticks_usec() - t) / 1000.0
	var what := ""
	for n in scene.get_children():
		scene.remove_child(n)
		n.owner = null
		_keep(n)
		_nodes.append(n)
		if timing and what == "":
			what = _label(n)
	scene.free()
	if timing:
		times.append([(Time.get_ticks_usec() - t) / 1000.0, file_ms, _files[_file].get_file(), what])
	_file += 1


# (probe) which shader a node stands for.
static func _label(n: Node) -> String:
	for k: String in ["material_override", "material", "process_material"]:
		var m: Variant = n.get(k) if k in n else null
		if m is ShaderMaterial and m.shader:
			return m.shader.resource_path.get_file() if m.shader.resource_path != "" else "by a script, %d letters" % m.shader.code.length()
		if m is Material:
			return m.get_class()
	return n.get_class()


func _keep(n: Node) -> void:
	for k: String in ["material_override", "material", "process_material"]:
		if k in n and n.get(k) is Material:
			_kept.append(n.get(k))
			(n.get(k) as Material).get_rid()
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			if n.mesh.surface_get_material(i):
				_kept.append(n.mesh.surface_get_material(i))
				n.mesh.surface_get_material(i).get_rid()


func progress() -> float:
	var read := float(_file) / maxi(_files.size(), 1)
	if stage == READ:
		return read * 0.55
	if stage == BUILD:
		return 0.55 + 0.35 * minf(float(_built) / (PER_FILE * maxi(_files.size(), 1)), 1.0)
	return 0.9 + 0.1 * float(_drawn) / maxi(_nodes.size(), 1)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	_worst = maxf(_worst, ms)
	if stage < DONE:
		_took[stage] += ms / 1000.0
	match stage:
		READ:
			while _file < _files.size() and (Time.get_ticks_usec() - now) / 1000.0 < FRAME_MS:
				_read()
			if _file >= _files.size():
				stage = BUILD
				_built_from = FirstStart.compiled()
				_build_ms = Time.get_ticks_msec()
				_news_ms = _build_ms
		BUILD:
			_build(now)
		DRAW:
			for i in mini(DRAWN_AT_ONCE, _nodes.size() - _drawn):
				_see(_nodes[_drawn])
				_drawn += 1
			if _drawn >= _nodes.size():
				stage = DONE
		DONE:
			_tail -= 1
			if _tail < 0:
				var line := "ShaderWarm: %d shaders, %d nodes, %d pipelines in %.1f s (reading %.1f, building %.1f, drawing %.1f), longest frame %.0f ms, done %.1f s after the start, %d MB in memory" % [
					_files.size(), _nodes.size(), _built, (now - _t0) / 1000000.0, _took[0], _took[1], _took[2], _worst, now / 1000000.0, OS.get_static_memory_usage() / 1048576]
				print(line)
				Perf.note.event(line)
				queue_free()
			return
	_bar.offset_right = -200.0 + 400.0 * progress()
	_text.text = "Preparing graphics   %d %%\n\n\n\nThe first start takes a while. The next ones are quick." % roundi(progress() * 100.0)


func _build(from_us: int) -> void:
	while _added < _nodes.size() and (Time.get_ticks_usec() - from_us) / 1000.0 < ADD_MS:
		var n := _nodes[_added]
		if n is VisualInstance3D:
			(n as VisualInstance3D).layers = UNSEEN
		elif n is CanvasItem:
			(n as CanvasItem).visible = false
		_world.add_child(n)
		_added += 1
	var t := Time.get_ticks_msec()
	var built := FirstStart.compiled() - _built_from
	if built != _built or _added < _nodes.size():
		_built = built
		_news_ms = t
	if t - _news_ms > CALM_MS or t - _build_ms > PATIENCE_MS:
		stage = DRAW


func _see(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = 1
	elif n is CanvasItem:
		(n as CanvasItem).visible = true


# Closed before all were in the world.
func _exit_tree() -> void:
	for i in range(_added, _nodes.size()):
		_nodes[i].free()
	_nodes.resize(_added)


# --- the scene's nodes (collect_shaders) ------------------------------------------------------------------------------
# One node that makes the renderer use material `m`; null for kinds that need none.
static func holder(m: Material, mesh: Mesh) -> Node:
	var mode := Shader.MODE_SPATIAL
	if m is ShaderMaterial:
		mode = m.shader.get_mode()
	elif m is CanvasItemMaterial:
		mode = Shader.MODE_CANVAS_ITEM
	elif m is ParticleProcessMaterial:
		mode = Shader.MODE_PARTICLES
	match mode:
		Shader.MODE_SPATIAL:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = m
			mi.extra_cull_margin = 100.0
			return mi
		Shader.MODE_CANVAS_ITEM:
			var c := ColorRect.new()
			c.size = Vector2(4, 4)
			c.material = m
			return c
		Shader.MODE_PARTICLES:
			return particles(m)
		Shader.MODE_SKY:
			var we := WorldEnvironment.new()  # only there for the shader baker: the menu draws the sky at once anyway
			we.environment = Environment.new()
			we.environment.sky = Sky.new()
			we.environment.sky.sky_material = m
			return we
	return null


static func particles(m: Material) -> Node:
	var p := GPUParticles3D.new()
	p.amount = 1
	p.process_material = m
	p.draw_pass_1 = QuadMesh.new()
	return p


# One small triangle with the vertex layout `format` (0 = a plain primitive mesh's).
static func triangle(format: int, prim: int) -> Mesh:
	if format == 0:
		var q := QuadMesh.new()
		q.size = Vector2(0.1, 0.1)
		return q
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3(0.1, 0, 0), Vector3(0, 0.1, 0)])
	if format & Mesh.ARRAY_FORMAT_NORMAL:
		a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	if format & Mesh.ARRAY_FORMAT_TANGENT:
		a[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	if format & Mesh.ARRAY_FORMAT_COLOR:
		a[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
	if format & Mesh.ARRAY_FORMAT_TEX_UV:
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN])
	if format & Mesh.ARRAY_FORMAT_TEX_UV2:
		a[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN])
	for k in 4:
		if format & (Mesh.ARRAY_FORMAT_CUSTOM0 << k):
			var kind := (format >> (Mesh.ARRAY_FORMAT_CUSTOM_BASE + k * Mesh.ARRAY_FORMAT_CUSTOM_BITS)) & Mesh.ARRAY_FORMAT_CUSTOM_MASK
			if kind < Mesh.ARRAY_CUSTOM_R_FLOAT:
				var by := PackedByteArray()
				by.resize(3 * (4 if kind in [Mesh.ARRAY_CUSTOM_RGBA8_UNORM, Mesh.ARRAY_CUSTOM_RGBA8_SNORM, Mesh.ARRAY_CUSTOM_RG_HALF] else 8))
				a[Mesh.ARRAY_CUSTOM0 + k] = by
			else:
				var fl := PackedFloat32Array()
				fl.resize(3 * (kind - Mesh.ARRAY_CUSTOM_R_FLOAT + 1))
				a[Mesh.ARRAY_CUSTOM0 + k] = fl
	if format & Mesh.ARRAY_FORMAT_BONES:
		var per := 8 if format & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4
		var bones := PackedInt32Array()
		bones.resize(3 * per)
		var weights := PackedFloat32Array()
		weights.resize(3 * per)
		for i in 3:
			weights[i * per] = 1.0
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
	if format & Mesh.ARRAY_FORMAT_INDEX:
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2]) if prim != Mesh.PRIMITIVE_LINES else PackedInt32Array([0, 1])
	elif prim == Mesh.PRIMITIVE_LINES:
		return triangle(format | Mesh.ARRAY_FORMAT_INDEX, prim)
	var m := ArrayMesh.new()
	var flags := format & (Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	for k in 4:
		flags |= format & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM_BASE + k * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
	m.add_surface_from_arrays(prim, a, [], {}, flags)
	return m
