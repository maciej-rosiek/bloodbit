extends Node3D

var pivot := Node3D.new()
var camera := Camera3D.new()

func _ready() -> void:
	pivot.rotation = Vector3(-0.8, 0, 0)
	camera.position.z = 10.0
	camera.fov = 45
	pivot.add_child(camera)
	add_child(pivot)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_SKY
	world.environment.sky = Sky.new()
	world.environment.sky.sky_material = ProceduralSkyMaterial.new()
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, -0.8, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := PlaneMesh.new()
	ground.size = Vector2(20, 20)
	add_mesh(ground, Vector3.ZERO, Color("ced4da"), 0.9)
	var bar := BoxMesh.new()
	bar.size = Vector3(6, 0.05, 0.06)
	var ball := SphereMesh.new()
	ball.radius = 0.25
	ball.height = 0.5
	var eases := [[Tween.TRANS_LINEAR, Tween.EASE_IN], [Tween.TRANS_CUBIC, Tween.EASE_IN], [Tween.TRANS_CUBIC, Tween.EASE_OUT], [Tween.TRANS_QUAD, Tween.EASE_IN_OUT], [Tween.TRANS_BACK, Tween.EASE_OUT], [Tween.TRANS_BOUNCE, Tween.EASE_OUT], [Tween.TRANS_ELASTIC, Tween.EASE_OUT]]
	for i in 7:
		var z := i * 0.7 - 3.0
		add_mesh(bar, Vector3(0, 0.03, z), Color("495057"))
		move(add_mesh(ball, Vector3(-3, 0.3, z), Color.from_hsv(i / 7.0, 0.7, 0.95), 0.4), "position:x", 3.0, 2.0, eases[i])
	var changes := [["rotation", Vector3(0, 1.5, 0.8)], ["scale", Vector3(0.3, 1.8, 0.3)], ["material_override:albedo_color", Color("e03131")]]
	var box := BoxMesh.new()
	box.size = Vector3(0.7, 0.7, 0.7)
	for i in 3:
		move(add_mesh(box, Vector3(i * 2 - 2, 0.7, 2.4), Color.WHITE, 0.4), changes[i][0], changes[i][1], 1.2, eases[3], 0.2)

func move(what: MeshInstance3D, path: String, end: Variant, seconds: float, ease: Array, delay := 0.0) -> void:
	var start: Variant = what.get_indexed(path)
	var tween := create_tween().set_loops().set_trans(ease[0]).set_ease(ease[1])
	tween.tween_property(what, path, end, seconds).set_delay(delay)
	tween.tween_property(what, path, start, seconds).set_delay(delay)

func add_mesh(mesh: Mesh, at: Vector3, colour: Color, roughness := 1.0) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.position = at
	made.material_override = StandardMaterial3D.new()
	made.material_override.albedo_color = colour
	made.material_override.roughness = roughness
	add_child(made)
	return made

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		pivot.rotation.y -= event.relative.x * 0.01
		pivot.rotation.x = clampf(pivot.rotation.x - event.relative.y * 0.01, -1.5, 0.0)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		camera.position.z *= 0.9
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		camera.position.z *= 1.1
