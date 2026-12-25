extends SceneTree
# Tous les dessins de matière (shaders/) se compilent-ils ? À lancer avec une vraie image : sans écran, le moteur ne les compile pas.
#   xvfb-run -a godot --path . -s outils/shaders.gd      (il écrit SHADER ERROR et la ligne quand l'un d'eux est cassé)
var _n := 0
func _initialize() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(64, 64)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var cam := Camera3D.new()
	cam.position.z = 3.0
	v.add_child(cam)
	for f in DirAccess.get_files_at("res://shaders"):
		if not f.ends_with(".gdshader"): continue
		var s: Shader = load("res://shaders/" + f)
		var m := ShaderMaterial.new()
		m.shader = s
		match s.get_mode():
			Shader.MODE_SPATIAL:
				var q := MeshInstance3D.new()
				q.mesh = QuadMesh.new()
				q.material_override = m
				v.add_child(q)
			Shader.MODE_CANVAS_ITEM:
				var c := ColorRect.new()
				c.size = Vector2(8, 8)
				c.material = m
				v.add_child(c)
			Shader.MODE_SKY:
				var e := WorldEnvironment.new()
				e.environment = Environment.new()
				e.environment.background_mode = Environment.BG_SKY
				e.environment.sky = Sky.new()
				e.environment.sky.sky_material = m
				v.add_child(e)
		_n += 1
func _process(_dt: float) -> bool:
	if Engine.get_process_frames() < 12: return false
	print("SHADERS ", _n)
	return true
