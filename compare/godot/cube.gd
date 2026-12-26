extends Node3D

var pivot := Node3D.new()
var camera := Camera3D.new()
var cube: MeshInstance3D

func _ready() -> void:
	pivot.position.y = 0.8
	pivot.rotation = Vector3(-0.5, 0.6, 0)
	camera.position.z = 5.0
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
	ground.size = Vector2(12, 12)
	add_mesh(ground, Vector3.ZERO, Color("ced4da"))
	cube = add_mesh(BoxMesh.new(), Vector3(0, 1, 0), Color("e8590c"), 0.35)

func _process(delta: float) -> void:
	cube.rotate_y(delta)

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
