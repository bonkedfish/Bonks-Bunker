# RenderDriver - D-221 F: Vulkan or Direct3D 12 for the exported Windows game. Vulkan is the default (project.godot): the same ride takes 2.7 GB of video
# memory instead of 5.2 (Direct3D 12 rounds every small buffer up to 64 KB). The way back to Direct3D 12, for a PC where Vulkan misbehaves:
#   - Settings, "Graphics driver" (from the next start on), or
#   - start the game with   --rendering-driver d3d12   (this one start only; Settings then keeps it), or
#   - nothing: without a working Vulkan Godot takes Direct3D 12 by itself (rendering_device/fallback_to_d3d12).
# Godot picks the driver before any script runs. The choice therefore lives in OVERRIDE, a file with one project setting that Godot reads at every start
# (project.godot application/config/project_settings_override). Deleting that file = back to the default.
# Does nothing in the editor or on other systems. Depends on: nothing.
class_name RenderDriver
extends RefCounted

const OVERRIDE := "user://render_driver.cfg"
const KEY := "rendering_device/driver.windows"
const DEFAULT := "vulkan"
const CHOICES := ["vulkan", "d3d12"]
const NAMES := {"vulkan": "Vulkan", "d3d12": "Direct3D 12"}


# The driver this game is running on.
static func used() -> String:
	return RenderingServer.get_current_rendering_driver_name()


# The one the next start will ask for.
static func choice() -> String:
	return read(OVERRIDE)


static func can_change() -> bool:
	return OS.has_feature("windows") and OS.has_feature("template") and DisplayServer.get_name() != "headless"


static func set_choice(driver: String) -> void:
	write(OVERRIDE, driver)


static func read(path: String) -> String:
	var cfg := ConfigFile.new()
	var d := str(cfg.get_value("rendering", KEY, DEFAULT)) if cfg.load(path) == OK else DEFAULT
	return d if d in CHOICES else DEFAULT


static func write(path: String, driver: String) -> void:
	if driver == DEFAULT:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("rendering", KEY, driver)
	cfg.save(path)
