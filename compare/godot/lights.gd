extends Node3D

var pivot := Node3D.new()
var camera := Camera3D.new()
var lamp := OmniLight3D.new()
var time := 0.0

func _ready() -> void:
	pivot.rotation = Vector3(-0.75, 0.3, 0)
	camera.position.z = 11.0
	camera.fov = 45
	pivot.add_child(camera)
	add_child(pivot)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("0b0c0f")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("16181d")
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("bac8ff")
	sun.light_energy = 0.15
	sun.shadow_enabled = true
	add_child(sun)
	sun.look_at_from_position(Vector3(2, 6, -5), Vector3.ZERO)
	for side in [[-5.0, Color("ff6b6b")], [5.0, Color("4dabf7")]]:
		var spot := SpotLight3D.new()
		spot.light_color = side[1]
		spot.light_energy = 12.0
		spot.spot_range = 20.0
		spot.spot_angle = 23.0
		spot.shadow_enabled = true
		add_child(spot)
		spot.look_at_from_position(Vector3(side[0], 5, 3), Vector3(side[0] * 0.3, 0, -1))
	lamp.light_color = Color("ffd8a8")
	lamp.light_energy = 3.0
	lamp.omni_range = 12.0
	lamp.shadow_enabled = true
	add_child(lamp)
	var bulb := add_mesh(ball(0.08), Vector3.ZERO, Color("ffe8cc"))
	bulb.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bulb.reparent(lamp)
	var ground := PlaneMesh.new()
	ground.size = Vector2(24, 24)
	add_mesh(ground, Vector3.ZERO, Color("dee2e6"), 0.7)
	add_mesh(ball(0.6), Vector3(0, 0.6, 0), Color.WHITE, 0.25)
	var post := CylinderMesh.new()
	post.top_radius = 0.2
	post.bottom_radius = 0.2
	post.height = 1.6
	for i in 10:
		add_mesh(post, around(i / 10.0 * TAU, 2.6, 0.8), Color("dee2e6"), 0.7)

func _process(delta: float) -> void:
	time += delta
	lamp.position = around(time * 0.8, 1.5, 1.5)

func around(way: float, reach: float, height: float) -> Vector3:
	return Vector3(cos(way) * reach, height, sin(way) * reach)

func ball(radius: float) -> SphereMesh:
	var made := SphereMesh.new()
	made.radius = radius
	made.height = radius * 2
	return made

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
